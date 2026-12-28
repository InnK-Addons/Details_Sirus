local AceLocale = LibStub ("AceLocale-3.0")
local Loc = AceLocale:GetLocale ("Details_Threat")

local _GetNumGroupMembers = GetNumGroupMembers --> wow api
local _UnitIsFriend = UnitIsFriend --> wow api
local _UnitName = UnitName --> wow api
local _UnitDetailedThreatSituation = UnitDetailedThreatSituation
local _IsInRaid = IsInRaid --> wow api
local _IsInGroup = IsInGroup --> wow api
local _UnitGroupRolesAssigned = DetailsFramework.UnitGroupRolesAssigned --> wow api
local GetUnitName = GetUnitName

local _ipairs = ipairs --> lua api
local _table_sort = table.sort --> lua api
local _cstr = string.format --> lua api
local _unpack = unpack
local _math_floor = math.floor
local _math_abs = math.abs
local max = math.max
local RAID_CLASS_COLORS = RAID_CLASS_COLORS

--> Create the plugin Object
local ThreatMeter = _detalhes:NewPluginObject ("Details_TinyThreat")
--> Main Frame
local ThreatMeterFrame = ThreatMeter.Frame

ThreatMeter:SetPluginDescription (Loc ["Small tool for track the threat you and other raid members have in your current target."])

local function CreatePluginFrames ()

	--> catch Details! main object
	local _detalhes = _G._detalhes
	local DetailsFrameWork = _detalhes.gump

	--> defaults
	ThreatMeter.RowWidth = 294
	ThreatMeter.RowHeight = 14
	--> amount of row wich can be displayed
	ThreatMeter.CanShow = 0
	--> all rows already created
	ThreatMeter.Rows = {}
	--> current shown rows
	ThreatMeter.ShownRows = {}
	-->
	ThreatMeter.Actived = false

	--> localize functions
	ThreatMeter.percent_color = ThreatMeter.percent_color

	ThreatMeter.GetOnlyName = ThreatMeter.GetOnlyName

	--> window reference
	local instance
	local player

	--> OnEvent Table
	function ThreatMeter:OnDetailsEvent (event, ...)

		if (event == "DETAILS_STARTED") then
			ThreatMeter:RefreshRows()

		elseif (event == "HIDE") then --> plugin hidded, disabled
			ThreatMeter.Actived = false
			ThreatMeter:Cancel()

		elseif (event == "SHOW") then

			instance = ThreatMeter:GetInstance (ThreatMeter.instance_id)

			ThreatMeter.RowWidth = instance.baseframe:GetWidth()-6

			ThreatMeter:UpdateContainers()
			ThreatMeter:UpdateRows()

			ThreatMeter:SizeChanged()

			player = GetUnitName ("player", true)

			ThreatMeter.Actived = false

			if (ThreatMeter:IsInCombat() or UnitAffectingCombat ("player")) then
				if (not ThreatMeter.initialized) then
					return
				end
				ThreatMeter.Actived = true
				ThreatMeter:Start()
			end

		elseif (event == "COMBAT_PLAYER_ENTER") then
			if (ThreatMeter.Enabled and not ThreatMeter.Actived) then
				ThreatMeter.Actived = true
				ThreatMeter:Start()
			end

		elseif (event == "DETAILS_INSTANCE_ENDRESIZE" or event == "DETAILS_INSTANCE_SIZECHANGED") then

			local what_window = (...)
			if (what_window == instance) then
				ThreatMeter:SizeChanged()
				ThreatMeter:RefreshRows()
			end

		elseif (event == "DETAILS_OPTIONS_MODIFIED") then
			local what_window = (...)
			if (what_window == instance) then
				ThreatMeter:RefreshRows()
			end

		elseif (event == "DETAILS_INSTANCE_STARTSTRETCH") then
			if not instance or not instance.baseframe then return end
			ThreatMeterFrame:SetFrameStrata ("TOOLTIP")
			ThreatMeterFrame:SetFrameLevel (instance.baseframe:GetFrameLevel()+1)

		elseif (event == "DETAILS_INSTANCE_ENDSTRETCH") then
			ThreatMeterFrame:SetFrameStrata ("MEDIUM")

		elseif (event == "PLUGIN_DISABLED") then
			ThreatMeter:Cancel()
			ThreatMeterFrame:UnregisterEvent ("PLAYER_TARGET_CHANGED")
			ThreatMeterFrame:UnregisterEvent ("PLAYER_REGEN_DISABLED")
			ThreatMeterFrame:UnregisterEvent ("PLAYER_REGEN_ENABLED")

		elseif (event == "PLUGIN_ENABLED") then
			ThreatMeterFrame:RegisterEvent ("PLAYER_TARGET_CHANGED")
			ThreatMeterFrame:RegisterEvent ("PLAYER_REGEN_DISABLED")
			ThreatMeterFrame:RegisterEvent ("PLAYER_REGEN_ENABLED")
		end
	end

	ThreatMeterFrame:SetWidth (300)
	ThreatMeterFrame:SetHeight (100)

	function ThreatMeter:UpdateContainers()
		for _, row in _ipairs (ThreatMeter.Rows) do
			row:SetContainer (instance.baseframe)
		end
	end

	function ThreatMeter:UpdateRows()
		for _, row in _ipairs (ThreatMeter.Rows) do
			row.width = ThreatMeter.RowWidth
		end
	end

	function ThreatMeter:HideBars()
		for _, row in _ipairs (ThreatMeter.Rows) do
			row:Hide()
		end
	end

	local RoleIconCoord = {
		["TANK"] = {0, 0.28125, 0.328125, 0.625},
		["HEALER"] = {0.3125, 0.59375, 0, 0.296875},
		["DAMAGER"] = {0.3125, 0.59375, 0.328125, 0.625},
		["NONE"] = {0.3125, 0.59375, 0.328125, 0.625}
	}

	function ThreatMeter:SizeChanged()

		local instance = ThreatMeter:GetPluginInstance()

		local w, h = instance:GetSize()
		ThreatMeterFrame:SetWidth (w)
		ThreatMeterFrame:SetHeight (h)

		ThreatMeter.CanShow = _math_floor ( h / (ThreatMeter.RowHeight+1))

		for i = #ThreatMeter.Rows+1, ThreatMeter.CanShow do
			ThreatMeter:NewRow (i)
		end

		ThreatMeter.ShownRows = {}

		for i = 1, ThreatMeter.CanShow do
			ThreatMeter.ShownRows [#ThreatMeter.ShownRows+1] = ThreatMeter.Rows[i]
			if (_detalhes.in_combat) then
				ThreatMeter.Rows[i]:Show()
			end
			ThreatMeter.Rows[i].width = w-5
		end

		for i = #ThreatMeter.ShownRows+1, #ThreatMeter.Rows do
			ThreatMeter.Rows [i]:Hide()
		end

	end

	local SharedMedia = LibStub:GetLibrary ("LibSharedMedia-3.0")

	function ThreatMeter:RefreshRow (row)

		local instance = ThreatMeter:GetPluginInstance()

		if (instance) then
			local font = SharedMedia:Fetch ("font", instance.row_info.font_face, true) or instance.row_info.font_face

			row.textsize = instance.row_info.font_size
			row.textfont = font
			row.texture = instance.row_info.texture
			row.shadow = instance.row_info.textL_outline

			row.width = instance.baseframe:GetWidth()-5
		end
	end

	function ThreatMeter:RefreshRows()
		for i = 1, #ThreatMeter.Rows do
			ThreatMeter:RefreshRow (ThreatMeter.Rows [i])
		end
	end

	function ThreatMeter:NewRow (i)
		local newrow = DetailsFrameWork:NewBar (ThreatMeterFrame, nil, "DetailsThreatRow"..i, nil, 300, 14)
		newrow:SetPoint (3, -((i-1)*15))
		newrow.lefttext = "bar " .. i
		newrow.color = "skyblue"
		newrow.fontsize = 9.9
		newrow.fontface = "GameFontHighlightSmall"
		newrow:SetIcon ("Interface\\LFGFRAME\\UI-LFG-ICON-PORTRAITROLES", RoleIconCoord ["DAMAGER"])
		ThreatMeter.Rows [#ThreatMeter.Rows+1] = newrow

		ThreatMeter:RefreshRow (newrow)

		newrow:Hide()

		return newrow
	end

	local sort = function (table1, table2)
		if (table1[2] > table2[2]) then
			return true
		else
			return false
		end
	end

	local read_threat = function (unit, threat_table)
		local isTanking, status, threatpct, _, threatvalue = _UnitDetailedThreatSituation (unit, "target")
		if (status) then
			threat_table [2] = threatpct or 0
			threat_table [3] = isTanking
			threat_table [6] = threatvalue or 0
		else
			threat_table [2] = 0
			threat_table [3] = false
			threat_table [6] = 0
		end
	end

	local actorsByUnit = {}
	local actors = {}

	local function ReadUnit(unit)
		local name = GetUnitName(unit, true)
		if not name then
			return
		end
		local actor = actorsByUnit[unit]
		if not actor or actor.unitName ~= name then
			local _, class = UnitClass(unit == "pet" and "player" or unit)
			local role = unit == "pet" and "DAMAGER" or _UnitGroupRolesAssigned(unit)
			actor = {unit == "pet" and name .. " *PET*" or name, 0, false, role, class, 0}
			actor.unitName = name
			actorsByUnit[unit] = actor
		end
		read_threat(unit, actor)
		actors[#actors + 1] = actor
		return actor
	end

	local Threater = function()
		local options = ThreatMeter.options
		if #ThreatMeter.ShownRows == 0 then
			return
		end

		if (ThreatMeter.Actived and UnitExists ("target") and not _UnitIsFriend ("player", "target")) then
			wipe(actors)
			local me
			if _IsInRaid() then
				for i = 1, _GetNumGroupMembers() do
					local unit = "raid" .. i
					local actor = ReadUnit(unit)
					if actor and UnitIsUnit(unit, "player") then
						me = actor
					end
				end
			else
				if _IsInGroup() then
					for i = 1, GetNumSubgroupMembers() do
						ReadUnit("party" .. i)
					end
				elseif UnitExists("pet") then
					ReadUnit("pet")
				end
				me = ReadUnit("player")
			end

			_table_sort(actors, sort)
			if not actors[1] or actors[1][2] < 1 then
				ThreatMeter:HideBars()
				return
			end

			local shownMe = false

			local pullRow = ThreatMeter.ShownRows [1]
			if me and actors[1][6] > 0 then

				local myThreat = me [6] or 0

				local topThreat = actors[1]
				local aggro = topThreat [6] * (CheckInteractDistance ("target", 3) and 1.1 or 1.3)

				pullRow:SetLeftText (Loc ["Pull Aggro At"])
				local realPercent = _math_floor (aggro / max (topThreat [6], 0.01) * 100)
				pullRow:SetRightText ("+" .. ThreatMeter:ToK2 (aggro - myThreat) .. " (" .. _math_floor (_math_abs ((myThreat / aggro * 100) - realPercent)) .. "%)") --
				pullRow:SetValue (100)

				local myPercentToAggro = myThreat / aggro * 100

				local r, g = ThreatMeter:percent_color (myPercentToAggro)
				pullRow:SetColor (r, g, 0)
				pullRow._icon:SetTexture ([[Interface\PVPFrame\Icon-Combat]])
				pullRow._icon:SetTexCoord (0, 1, 0, 1)

				pullRow:Show()
			else
				if (pullRow) then
					pullRow:Hide()
				end
			end

			for index = 2, #ThreatMeter.ShownRows do
				local thisRow = ThreatMeter.ShownRows [index]
				local threat_actor = actors[index-1]

				if (threat_actor) then
					thisRow._icon:SetTexCoord(_unpack(RoleIconCoord[threat_actor[4]] or RoleIconCoord.NONE))

					thisRow:SetLeftText (ThreatMeter:GetOnlyName (threat_actor [1]))

					local pct = threat_actor [2]

					thisRow:SetRightText (ThreatMeter:ToK2 (threat_actor [6]) .. " (" .. _cstr ("%.1f", pct) .. "%)")
					thisRow:SetValue (pct)

					if (options.useplayercolor and threat_actor == me) then
						thisRow:SetColor (_unpack (options.playercolor))

					elseif (options.useclasscolors) then
						local color = RAID_CLASS_COLORS [threat_actor [5]]
						if (color) then
							thisRow:SetColor (color.r, color.g, color.b)
						else
							thisRow:SetColor (1, 1, 1, 1)
						end
					else
						if (index == 2) then
							thisRow:SetColor (pct*0.01, _math_abs (pct-100)*0.01, 0, 1)
						else
							local r, g = ThreatMeter:percent_color (pct, true)
							thisRow:SetColor (r, g, 0, 1)
						end
					end

					if (not thisRow.statusbar:IsShown()) then
						thisRow:Show()
					end
					if (threat_actor == me) then
						shownMe = true
					end
				else
					thisRow:Hide()
				end
			end

			if (not shownMe) then
				--> show my self into last bar
				local threat_actor = me
				if (threat_actor) then
					if (threat_actor [2] and threat_actor[2] > 0.1) then
						local thisRow = ThreatMeter.ShownRows [#ThreatMeter.ShownRows]
						thisRow:SetLeftText (player)
						thisRow._icon:SetTexCoord(_unpack(RoleIconCoord[threat_actor[4]] or RoleIconCoord.NONE))
						thisRow:SetRightText(ThreatMeter:ToK2 (threat_actor[6]) .. " (" .. _cstr ("%.1f", threat_actor[2]) .. "%)")
						thisRow:SetValue(threat_actor[2])

						if (options.useplayercolor) then
							thisRow:SetColor(_unpack(options.playercolor))
						else
							local r, g = ThreatMeter:percent_color(threat_actor [2], true)
							thisRow:SetColor(r, g, 0, .3)
						end
					end
				end
			end

		end

	end

	function ThreatMeter:TargetChanged()
		if (not ThreatMeter.Actived) then
			return
		end
		if (_UnitName ("target") and not _UnitIsFriend ("player", "target")) then
			Threater()
		else
			ThreatMeter:HideBars()
		end
	end

	function ThreatMeter:Tick()
		Threater()
	end

	function ThreatMeter:Start()
		ThreatMeter:HideBars()
		if (ThreatMeter.Actived) then
			if (ThreatMeter.job_thread) then
				ThreatMeter:CancelTimer (ThreatMeter.job_thread)
				ThreatMeter.job_thread = nil
			end

			wipe(actorsByUnit)
			wipe(actors)
			local job_thread = ThreatMeter:ScheduleRepeatingTimer ("Tick", ThreatMeter.options.updatespeed)
			ThreatMeter.job_thread = job_thread
		end
	end

	function ThreatMeter:End()
		ThreatMeter:HideBars()
		if (ThreatMeter.job_thread) then
			ThreatMeter:CancelTimer (ThreatMeter.job_thread)
			ThreatMeter.job_thread = nil
		end
	end

	function ThreatMeter:Cancel()
		ThreatMeter:HideBars()
		if (ThreatMeter.job_thread) then
			ThreatMeter:CancelTimer (ThreatMeter.job_thread)
			ThreatMeter.job_thread = nil
		end
		ThreatMeter.Actived = false
	end

end

local build_options_panel = function()

	local options_frame = ThreatMeter:CreatePluginOptionsFrame ("ThreatMeterOptionsWindow",Loc ["Tiny Threat Options"], 1)

	local menu = {
		{
			type = "range",
			get = function() return ThreatMeter.saveddata.updatespeed end,
			set = function (self, fixedparam, value) ThreatMeter.saveddata.updatespeed = value end,
			min = 0.2,
			max = 3,
			step = 0.2,
			desc = (Loc ["How fast the window get updates."]),
			name = (Loc ["Update Speed"]),
			usedecimals = true,
		},
		{
			type = "toggle",
			get = function() return ThreatMeter.saveddata.useplayercolor end,
			set = function (self, fixedparam, value) ThreatMeter.saveddata.useplayercolor = value end,
			desc = (Loc ["When enabled, your bar get the following color."]),
			name = (Loc ["Player Color Enabled"])
		},
		{
			type = "color",
			get = function() return ThreatMeter.saveddata.playercolor end,
			set = function (self, r, g, b, a)
				local current = ThreatMeter.saveddata.playercolor
				current[1], current[2], current[3], current[4] = r, g, b, a
			end,
			desc = (Loc ["If Player Color is enabled, your bar have this color."]),
			name = (Loc ["Color"])
		},
		{
			type = "toggle",
			get = function() return ThreatMeter.saveddata.useclasscolors end,
			set = function (self, fixedparam, value) ThreatMeter.saveddata.useclasscolors = value end,
			desc = (Loc ["When enabled, threat bars uses the class color of the character."]),
			name = (Loc ["Use Class Colors"])
		},
	}

	_detalhes.gump:BuildMenu (options_frame, menu, 15, -65, 260)

end

ThreatMeter.OpenOptionsPanel = function()
	if (not ThreatMeterOptionsWindow) then
		build_options_panel()
	end
	ThreatMeterOptionsWindow:Show()
end

function ThreatMeter:OnEvent (_, event, ...)

	if (event == "PLAYER_TARGET_CHANGED") then
		ThreatMeter:TargetChanged()

	elseif (event == "PLAYER_REGEN_DISABLED") then
		if (ThreatMeter.Enabled and not ThreatMeter.Actived) then
			ThreatMeter.Actived = true
			ThreatMeter:Start()
		end

	elseif (event == "PLAYER_REGEN_ENABLED") then
		ThreatMeter:End()
		ThreatMeter.Actived = false
		--print ("tiny theat: regen enabled")

	elseif (event == "ADDON_LOADED") then
		local AddonName = (...)
		if (AddonName == "Details_TinyThreat") then

			--> create widgets
			CreatePluginFrames ()

			local MINIMAL_DETAILS_VERSION_REQUIRED = 1

			--> Install
			local install, saveddata = _G._detalhes:InstallPlugin ("RAID", Loc ["STRING_PLUGIN_NAME"], "Interface\\Icons\\Ability_Paladin_ShieldofVengeance", ThreatMeter, "DETAILS_PLUGIN_TINY_THREAT", MINIMAL_DETAILS_VERSION_REQUIRED, "Accidev", "v1.08")
			if (type (install) == "table" and install.error) then
				print (install.error)
			end

			--> Register needed events
			_G._detalhes:RegisterEvent (ThreatMeter, "COMBAT_PLAYER_ENTER")
			_G._detalhes:RegisterEvent (ThreatMeter, "DETAILS_INSTANCE_ENDRESIZE")
			_G._detalhes:RegisterEvent (ThreatMeter, "DETAILS_INSTANCE_SIZECHANGED")
			_G._detalhes:RegisterEvent (ThreatMeter, "DETAILS_INSTANCE_STARTSTRETCH")
			_G._detalhes:RegisterEvent (ThreatMeter, "DETAILS_INSTANCE_ENDSTRETCH")
			_G._detalhes:RegisterEvent (ThreatMeter, "DETAILS_OPTIONS_MODIFIED")

			ThreatMeterFrame:RegisterEvent ("PLAYER_TARGET_CHANGED")
			ThreatMeterFrame:RegisterEvent ("PLAYER_REGEN_DISABLED")
			ThreatMeterFrame:RegisterEvent ("PLAYER_REGEN_ENABLED")
			-- _GetNumGroupMembers = GetNumGroupMembers
			--> Saved data
			ThreatMeter.saveddata = saveddata or {}

			ThreatMeter.saveddata.updatespeed = ThreatMeter.saveddata.updatespeed or 1
			ThreatMeter.saveddata.useplayercolor = ThreatMeter.saveddata.useplayercolor or false
			ThreatMeter.saveddata.playercolor = ThreatMeter.saveddata.playercolor or {1, 1, 1}
			ThreatMeter.saveddata.useclasscolors = ThreatMeter.saveddata.useclasscolors or false

			ThreatMeter.options = ThreatMeter.saveddata

			--> Register slash commands
			SLASH_DETAILS_TINYTHREAT1, SLASH_DETAILS_TINYTHREAT2 = "/tinythreat", "/tt"

			function SlashCmdList.DETAILS_TINYTHREAT (msg, editbox)

				local command, rest = msg:match("^(%S*)%s*(.-)$")

				if (command == Loc ["STRING_SLASH_SPEED"]) then

					if (rest) then
						local speed = tonumber (rest)
						if (speed) then
							if (speed > 3) then
								speed = 3
							elseif (speed < 0.3) then
								speed = 0.3
							end

							ThreatMeter.saveddata.updatespeed = speed
							ThreatMeter:Msg (Loc ["STRING_SLASH_SPEED_CHANGED"] .. speed)
						else
							ThreatMeter:Msg (Loc ["STRING_SLASH_SPEED_CURRENT"] .. ThreatMeter.saveddata.updatespeed)
						end
					end

				else
					ThreatMeter:Msg (Loc ["STRING_COMMAND_LIST"])
					print ("|cffffaeae/tinythreat " .. Loc ["STRING_SLASH_SPEED"] .. "|r: " .. Loc ["STRING_SLASH_SPEED_DESC"])

				end
			end
			ThreatMeter.initialized = true
		end

	end
end

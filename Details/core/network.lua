local _detalhes = _G._detalhes
local _

_detalhes.network = {}

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> local pointers

local _UnitName = UnitName
local _GetRealmName = GetRealmName
local _table_wipe = table.wipe
local _math_min = math.min
local _string_len = string.len

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> constants

DETAILS_PREFIX_NETWORK = "DTLS"


local CONST_HIGHFIVE_REQUEST = "HI"
local CONST_HIGHFIVE_DATA = "HF"

local CONST_ITEMLEVEL_DATA = "IL"

local CONST_WIPE_CALL = "WI"

local CONST_GUILD_SYNC = "GS"

local CONST_CLOUD_REQUEST = "CR"
local CONST_CLOUD_FOUND = "CF"
local CONST_CLOUD_DATARQ = "CD"
local CONST_CLOUD_DATARC = "CE"


_detalhes.network.ids = {
	["HIGHFIVE_REQUEST"] = CONST_HIGHFIVE_REQUEST,
	["HIGHFIVE_DATA"] = CONST_HIGHFIVE_DATA,
	["ITEMLEVEL_DATA"] = CONST_ITEMLEVEL_DATA,
	["CLOUD_REQUEST"] = CONST_CLOUD_REQUEST,
	["CLOUD_FOUND"] = CONST_CLOUD_FOUND,
	["CLOUD_DATARQ"] = CONST_CLOUD_DATARQ,
	["CLOUD_DATARC"] = CONST_CLOUD_DATARC,

	["WIPE_CALL"] = CONST_WIPE_CALL,

	["GUILD_SYNC"] = CONST_GUILD_SYNC,
}

local plugins_registred = {}

local temp = {}

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> comm functions
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> item level
function _detalhes:SendCharacterData()
	--> only send if in group
	if (not IsInGroup() and not IsInRaid()) then
		return
	end
	--> check the player level
	local playerLevel = UnitLevel ("player")
	if (not playerLevel) then
		return
	elseif (playerLevel < 60) then
		return
	end

	--> delay to sent information again
	if (_detalhes.LastPlayerInfoSync and _detalhes.LastPlayerInfoSync+10 > GetTime()) then
		--do not send info if recently sent
		return
	end

	--> get player item level
	local equipped = C_Inspect.GetAvgItemLevel ("player")

	--> get player talents
	local talents = {}

	--> get the spec ID
	local spec = DetailsFramework.GetSpecialization()
	local currentSpec
	if (spec) then
		local specID = DetailsFramework.GetSpecializationInfo (spec)
		if (specID and specID ~= 0) then
			currentSpec = specID
		end
	end

	--> get the character serial number
	local serial = UnitGUID ("player")

	if (IsInRaid()) then
		_detalhes:SendRaidData (CONST_ITEMLEVEL_DATA, serial, equipped, talents, currentSpec)
			if (_detalhes.debug) then
			_detalhes:Msg ("(debug) sent ilevel data to Raid")
		end

	elseif (IsInGroup()) then
		_detalhes:SendPartyData (CONST_ITEMLEVEL_DATA, serial, equipped, talents, currentSpec)
			if (_detalhes.debug) then
			_detalhes:Msg ("(debug) sent ilevel data to Party")
		end
	end

	_detalhes.LastPlayerInfoSync = GetTime()
end

function _detalhes.network.ItemLevel_Received (player, realm, core_version, serial, itemlevel, talents, spec)
	_detalhes:IlvlFromNetwork (player, realm, core_version, serial, itemlevel, talents, spec)
end

--high five
function _detalhes.network.HighFive_Request()
	return _detalhes:SendRaidData (CONST_HIGHFIVE_DATA, _detalhes.userversion)
end

function _detalhes.network.HighFive_DataReceived (player, realm, core_version, user_version)
	if (_detalhes.sent_highfive and _detalhes.sent_highfive + 30 > GetTime()) then
		_detalhes.users [#_detalhes.users+1] = {player, realm, (user_version or "") .. " (" .. core_version .. ")"}
	end
end

function _detalhes.network.Cloud_Request (player, realm, core_version, ...)
	if not _detalhes.in_combat then return end
	if (_detalhes.debug) then
		_detalhes:Msg ("(debug)", player, _detalhes.host_of, _detalhes:CaptureIsAllEnabled(), core_version == _detalhes.realversion)
	end
	if (player ~= _detalhes.playername) then
		if (not _detalhes.host_of and _detalhes:CaptureIsAllEnabled() and core_version == _detalhes.realversion) then
			if (realm ~= _GetRealmName()) then
				player = player .."-"..realm
			end
			_detalhes.host_of = player
					if (_detalhes.debug) then
				_detalhes:Msg ("(debug) sent 'okey' answer for a cloud parser request.")
			end
			_detalhes:SendCommMessage (DETAILS_PREFIX_NETWORK, _detalhes:Serialize (_detalhes.network.ids.CLOUD_FOUND, _UnitName ("player"), _GetRealmName(), _detalhes.realversion), "WHISPER", player)
		end
	end
end

function _detalhes.network.Cloud_Found (player, realm, core_version, ...)
	if not _detalhes.in_combat or _detalhes.host_by then
		return
	end

	if (realm ~= _GetRealmName()) then
		player = player .."-"..realm
	end
	_detalhes.host_by = player

	if (_detalhes.debug) then
			_detalhes:Msg ("(debug) cloud found for disabled captures.")
	end

	_detalhes.cloud_process = _detalhes:ScheduleRepeatingTimer ("RequestCloudData", 10)
	_detalhes.last_data_requested = _detalhes._tempo
end

local captureKeys = {"damage", "heal", "energy", "miscdata"}

function _detalhes:NeedsCloudData (attribute, subAttribute)
	local capture = captureKeys[attribute]
	if not capture or not self:GetInternalSubAttributeName (attribute, subAttribute) then return false end
	if not self:CaptureGet (capture) then return true end
	-- Shield attribution requires aura events. Other healing rows are captured locally.
	return attribute == 2 and subAttribute == 6 and not self:CaptureGet ("aura")
end

function _detalhes.network.Cloud_DataRequest (atributo, subatributo)
	if not _detalhes.in_combat or not _detalhes.host_of or not captureKeys[atributo] then return end

	local atributo_name = _detalhes:GetInternalSubAttributeName (atributo, subatributo)
	if not atributo_name then return end
	local combat = _detalhes.tabela_vigente
	local container = combat[atributo]._ActorTable
	if #container == 0 then return end

	local data, exportKey, count
	local view = {sub_atributo = subatributo, showing = combat}
	local options = {key = atributo_name, modo = _detalhes.modos.group}
	if atributo == 1 then
		data = _detalhes.atributo_damage:RefreshWindow (view, combat, nil, options)
	elseif atributo == 2 then
		data = _detalhes.atributo_heal:RefreshWindow (view, combat, nil, options)
	elseif atributo == 3 then
		options.key = "received"
		local top
		data, exportKey, top, count = _detalhes.atributo_energy:RefreshWindow (view, combat, nil, options)
	elseif atributo == 4 then
		data = _detalhes.atributo_misc:RefreshWindow (view, combat, nil, options)
	end

	if data then
		local key = exportKey or atributo_name
		for i = 1, _math_min (6, count or #container) do
			local actor = container[i]
			if actor.grupo and type (actor[key]) == "number" then
				temp[#temp+1] = {actor.nome, actor[key]}
			end
		end
		_detalhes:SendCommMessage (DETAILS_PREFIX_NETWORK, _detalhes:Serialize (CONST_CLOUD_DATARC, atributo, atributo_name, temp), "WHISPER", _detalhes.host_of)
		_table_wipe (temp)
	end
end

local function getCloudActor (container, name)
	local actor = container:PegarCombatente (nil, name)
	if actor then return actor end
	if name == _detalhes.playername or name == _detalhes.playername .. "-" .. _GetRealmName() then
		return container:PegarCombatente (UnitGUID ("player"), name, 0x511, true)
	end

	local raid = IsInRaid()
	local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
	for i = 1, count do
		local unit = (raid and "raid" or "party") .. i
		local member, realm = _UnitName (unit)
		if member and (name == member or (realm and realm ~= "" and name == member .. "-" .. realm)) then
			return container:PegarCombatente (UnitGUID (unit), name, raid and 0x514 or 0x512, true)
		end
	end
end

function _detalhes.network.Cloud_DataReceived (atributo, atributo_name, data)
	if not _detalhes.in_combat or not _detalhes.host_by or not captureKeys[atributo] or type (data) ~= "table" then return end

	local subAttribute
	for index, key in ipairs (_detalhes.sub_atributos[atributo].internal) do
		if key == atributo_name then
			subAttribute = index
			break
		end
	end
	if not subAttribute or not _detalhes:NeedsCloudData (atributo, subAttribute) then return end

	local powerType = atributo == 3 and _detalhes.atributo_energy.power_types[subAttribute]
	local combat = _detalhes.tabela_vigente
	local container = combat[atributo]
	for i = 1, _math_min (6, #data) do
		local row = data[i]
		if type (row) == "table" and type (row[1]) == "string" and type (row[2]) == "number" and row[2] >= 0 then
			local actor = getCloudActor (container, row[1])
			if actor then
				if atributo == 3 then
					actor:SetCloudReceived (combat, powerType, row[2])
				elseif atributo == 4 then
					actor:SetCloudCounter (combat, atributo_name, row[2])
				else
					actor[atributo_name] = row[2]
				end
				container.need_refresh = true
			end
		end
	end
end

function _detalhes.network.Wipe_Call (player, realm, core_version, ...)
	if (UnitIsGroupLeader (player)) then
		if (UnitIsInMyGuild (player)) then
			_detalhes:CallWipe()
		end
	end
end

--guild sync R = someone pressed the sync button
--guild sync L = list of fights IDs
--guild sync G = requested a list of encounters
--guild sync A = received missing encounters, add them

local guildSyncSending = {}
local playerNotFoundPattern = "^" .. ERR_CHAT_PLAYER_NOT_FOUND_S:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("%%%%s", "(.+)") .. "$"

local function onGuildSyncChunkSent (target)
	local sending = guildSyncSending [target]
	if (sending) then
		sending.lastSent = GetTime()
	end
end

ChatFrame_AddMessageEventFilter ("CHAT_MSG_SYSTEM", function (_, _, msg)
	local name = msg and msg:match (playerNotFoundPattern)
	local sending = name and guildSyncSending [name]
	if (not sending) then
		return
	end
	if (sending.task) then
		sending.task:Cancel()
		sending.task = nil
	end
	return GetTime() - sending.lastSent < 10
end)

function _detalhes.network.GuildSync (player, realm, core_version, type, data)
	local localPlayerName = UnitName ("player")
	if (localPlayerName == player) then
		return
	end

	if (core_version ~= _detalhes.realversion) then
		if (core_version > _detalhes.realversion) then
			--_detalhes:Msg ("your Details! is out dated and cannot perform the action, please update it.")
		end
		return false
	end

	if (type == "R") then --RoS - somebody requested IDs of stored encounters
		_detalhes.LastGuildSyncDataTime1 = _detalhes.LastGuildSyncDataTime1 or 0

		--build our table and send to the player
		if (_detalhes.LastGuildSyncDataTime1 > GetTime()) then
			--return false
		end

		local IDs = _detalhes.storage:GetIDsToGuildSync()
		if (IDs and IDs [1]) then
			local from = localPlayerName
			local realm = GetRealmName()
			_detalhes:SendCommMessage (DETAILS_PREFIX_NETWORK, _detalhes:Serialize (CONST_GUILD_SYNC, from, realm, _detalhes.realversion, "L", IDs), "WHISPER", player)
		end

		_detalhes.LastGuildSyncDataTime1 = GetTime() + 60
		return true

	elseif (type == "L") then --RoC - the player received the IDs list and send back which IDs he doesn't have
		local MissingIDs = _detalhes.storage:CheckMissingIDsToGuildSync (data)

		if (MissingIDs and MissingIDs [1]) then
			local from = localPlayerName
			local realm = GetRealmName()
			_detalhes:SendCommMessage (DETAILS_PREFIX_NETWORK, _detalhes:Serialize (CONST_GUILD_SYNC, from, realm, _detalhes.realversion, "G", MissingIDs), "WHISPER", player)
		end
		return true

	elseif (type == "G") then --RoS - the 'server' send the encounter dps table to the player which requested
		local EncounterData = _detalhes.storage:BuildEncounterDataToGuildSync (data)

		if (EncounterData and EncounterData [1]) then
			local sending = guildSyncSending [player]
			if (sending and sending.task) then
				sending.task:Cancel()
			end
			sending = {lastSent = GetTime()}
			guildSyncSending [player] = sending

			local task = C_Timer.NewTicker (4, function (task)
				task.TickID = task.TickID + 1
				local data = task.EncounterData [task.TickID]

				if (not data) then
					task:Cancel()
					sending.task = nil
					return
				end

				local from = UnitName ("player")
				local realm = GetRealmName()
				_detalhes:SendCommMessage (DETAILS_PREFIX_NETWORK, _detalhes:Serialize (CONST_GUILD_SYNC, from, realm, _detalhes.realversion, "A", data), "WHISPER", task.Target, nil, onGuildSyncChunkSent, task.Target)
							if (_detalhes.debug) then
					_detalhes:Msg ("(debug) [RoS-EncounterSync] send-task sending data #" .. task.TickID .. ".")
				end
			end)

			task.TickID = 0
			task.EncounterData = EncounterData
			task.Target = player
			sending.task = task
		end
		return true

	elseif (type == "A") then --RoC - the player received the dps table and should now add it to the db
		_detalhes.storage:AddGuildSyncData (data, player)
		return true

	end

end



_detalhes.network.functions = {
	[CONST_HIGHFIVE_REQUEST] = _detalhes.network.HighFive_Request,
	[CONST_HIGHFIVE_DATA] = _detalhes.network.HighFive_DataReceived,
	[CONST_ITEMLEVEL_DATA] = _detalhes.network.ItemLevel_Received,

	[CONST_CLOUD_REQUEST] = _detalhes.network.Cloud_Request,
	[CONST_CLOUD_FOUND] = _detalhes.network.Cloud_Found,
	[CONST_CLOUD_DATARQ] = _detalhes.network.Cloud_DataRequest,
	[CONST_CLOUD_DATARC] = _detalhes.network.Cloud_DataReceived,
	[CONST_WIPE_CALL] = _detalhes.network.Wipe_Call,

	[CONST_GUILD_SYNC] = _detalhes.network.GuildSync,
}

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> register comm

function _detalhes:CommReceived (_, data, _, source)

	local _, prefix, player, realm, dversion, arg6, arg7, arg8, arg9 =  _detalhes:Deserialize (data)
	-- player = source
	if (_detalhes.debug) then
		_detalhes:Msg ("(debug) network received:", prefix, "length:", _string_len (data))
	end

	--event
	_detalhes:SendEvent ("COMM_EVENT_RECEIVED", nil, _string_len (data), prefix, player, realm, dversion, arg6, arg7, arg8, arg9)

	--print ("comm received", prefix, _detalhes.network.functions [prefix])

	local func = _detalhes.network.functions [prefix]
	if (func) then
		--todo: this call should be safe
		func (player, realm, dversion, arg6, arg7, arg8, arg9)
	else
		func = plugins_registred [prefix]
		--print ("plugin comm?", func, player, realm, dversion, arg6, arg7, arg8, arg9)
		if (func) then
			--todo: this call should be safe
			func (player, realm, dversion, arg6, arg7, arg8, arg9)
		else
					if (_detalhes.debug) then
				_detalhes:Msg ("comm prefix not found:", prefix)
			end
		end
	end
end

_detalhes:RegisterComm ("DTLS", "CommReceived")

--> hook the send comm message so we can trigger events when sending data
--> this adds overhead, but easily catches all outgoing comm messages
hooksecurefunc (Details, "SendCommMessage", function (context, addonPrefix, serializedData, channel)
	--unpack data
	local _, prefix, player, realm, dversion, arg6, arg7, arg8, arg9 =  _detalhes:Deserialize (serializedData)
	--send the event
	_detalhes:SendEvent ("COMM_EVENT_SENT", nil, _string_len (serializedData), prefix, player, realm, dversion, arg6, arg7, arg8, arg9)
end)

function _detalhes:RegisterPluginComm (prefix, func)
	assert (type (prefix) == "string" and _string_len (prefix) >= 2 and _string_len (prefix) <= 4, "RegisterPluginComm expects a string with 2-4 characters on #1 argument.")
	assert (type (func) == "function" or (type (func) == "string" and type (self [func]) == "function"), "RegisterPluginComm expects a function or function name on #2 argument.")
	assert (plugins_registred [prefix] == nil, "Prefix " .. prefix .. " already in use 1.")
	assert (_detalhes.network.functions [prefix] == nil, "Prefix " .. prefix .. " already in use 2.")

	if (type (func) == "string") then
		plugins_registred [prefix] = self [func]
	else
		plugins_registred [prefix] = func
	end
	return true
end

function _detalhes:UnregisterPluginComm (prefix)
	plugins_registred [prefix] = nil
	return true
end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> send functions

function _detalhes:SendPluginCommMessage (prefix, channel, ...)

	if (channel == "RAID") then
		_detalhes:SendCommMessage (prefix, _detalhes:Serialize (self.__version, ...), "RAID")
	elseif (channel == "PARTY") then
		_detalhes:SendCommMessage (prefix, _detalhes:Serialize (self.__version, ...), "PARTY")
	else
		_detalhes:SendCommMessage (prefix, _detalhes:Serialize (self.__version, ...), channel)
	end

	return true
end


function _detalhes:SendHomeRaidData (type, ...)
	if (IsInRaid () and IsInInstance()) then
		_detalhes:SendCommMessage (DETAILS_PREFIX_NETWORK, _detalhes:Serialize (type, _UnitName ("player"), _GetRealmName(), _detalhes.realversion, ...), "RAID")
	end
end

function _detalhes:SendRaidData (type, ...)
	_detalhes:SendCommMessage (DETAILS_PREFIX_NETWORK, _detalhes:Serialize (type, _UnitName ("player"), _GetRealmName(), _detalhes.realversion, ...), "RAID")
	if (_detalhes.debug) then
		_detalhes:Msg ("(debug) sent comm to LOCAL raid group")
	end
end

function _detalhes:SendPartyData (type, ...)
	_detalhes:SendCommMessage (DETAILS_PREFIX_NETWORK, _detalhes:Serialize (type, _UnitName ("player"), _GetRealmName(), _detalhes.realversion, ...), "PARTY")
	if (_detalhes.debug) then
		_detalhes:Msg ("(debug) sent comm to LOCAL party group")
	end
end

function _detalhes:SendRaidOrPartyData (type, ...)
	if (IsInRaid()) then
		_detalhes:SendRaidData (type, ...)
	elseif (IsInGroup()) then
		_detalhes:SendPartyData (type, ...)
	end
end

function _detalhes:SendGuildData (type, ...)
	if not IsInGuild() then return end --> fix from Tim@WoWInterface
	_detalhes:SendCommMessage (DETAILS_PREFIX_NETWORK, _detalhes:Serialize (type, _UnitName ("player"), _GetRealmName(), _detalhes.realversion, ...), "GUILD")
end



-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> cloud

function _detalhes:SendCloudRequest()
	if self.in_combat then self:SendRaidOrPartyData (self.network.ids.CLOUD_REQUEST) end
end

function _detalhes:ScheduleSendCloudRequest()
	_detalhes:ScheduleTimer ("SendCloudRequest", 1)
end

function _detalhes:RequestCloudData()
	if not self.in_combat or not self.host_by then return end
	self.last_data_requested = self._tempo
	for index = 1, #self.tabela_instancias do
		local instancia = self.tabela_instancias[index]
		if instancia.ativa and self:NeedsCloudData (instancia.atributo, instancia.sub_atributo) then
			self:SendCommMessage (DETAILS_PREFIX_NETWORK, self:Serialize (CONST_CLOUD_DATARQ, instancia.atributo, instancia.sub_atributo), "WHISPER", self.host_by)
			break
		end
	end
end

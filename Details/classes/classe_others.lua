--lua locals
local _cstr = string.format
local _math_floor = math.floor
local _table_sort = table.sort
local _setmetatable = setmetatable
local _getmetatable = getmetatable
local _ipairs = ipairs
local _pairs = pairs
local _math_min = math.min
local _unpack = unpack
local _type = type
--api locals
local _GetSpellInfo = _detalhes.GetSpellDisplayInfo
local GameTooltip = GameTooltip
local _IsInRaid = IsInRaid
local _IsInGroup = IsInGroup
local _GetNumGroupMembers = GetNumGroupMembers
local _UnitAura = UnitAura
local _UnitGUID = UnitGUID
local _UnitName = UnitName

local UnitIsUnit = UnitIsUnit

local _string_replace = _detalhes.string.replace --details api

local _detalhes = 		_G._detalhes
local AceLocale = LibStub ("AceLocale-3.0")
local Loc = AceLocale:GetLocale ( "Details" )

local gump = 			_detalhes.gump
local _
local container_habilidades = 	_detalhes.container_habilidades
local atributo_misc =		_detalhes.atributo_misc

--local container_friendlyfire = _detalhes.container_type.CONTAINER_FRIENDLYFIRE

local modo_GROUP = _detalhes.modos.group
local modo_ALL = _detalhes.modos.all

local class_type = _detalhes.atributos.misc



local UsingCustomLeftText = false
local UsingCustomRightText = false

local TooltipMaximizedMethod = 1

local info = _detalhes.janela_info
local keyName
local sub_attribute_keys = _detalhes.sub_atributos [class_type].internal

local headerColor = "yellow"

function _detalhes.SortIfHaveKey (table1, table2)
	if (table1[keyName] and table2[keyName]) then
		return table1[keyName] > table2[keyName]
	elseif (table1[keyName] and not table2[keyName]) then
		return true
	else
		return false
	end
end

function _detalhes.SortGroupIfHaveKey (table1, table2)
	if (table1.grupo and table2.grupo) then
		if (table1[keyName] and table2[keyName]) then
			return table1[keyName] > table2[keyName]
		elseif (table1[keyName] and not table2[keyName]) then
			return true
		else
			return false
		end
	elseif (table1.grupo and not table2.grupo) then
		return true
	elseif (not table1.grupo and table2.grupo) then
		return false
	else
		if (table1[keyName] and table2[keyName]) then
			return table1[keyName] > table2[keyName]
		elseif (table1[keyName] and not table2[keyName]) then
			return true
		else
			return false
		end
	end
end

function atributo_misc:NovaTabela (serial, nome, link)

	local _new_miscActor = {
		last_event = 0,
		tipo = class_type, --> atributo 4 = misc
		pets = {} --> pets? okey pets
	}
	_setmetatable (_new_miscActor, atributo_misc)

	return _new_miscActor
end

function atributo_misc:CreateBuffTargetObject()
	return {
		uptime = 0,
		actived = false,
		activedamt = 0,
		refreshamt = 0,
		appliedamt = 0,
	}
end

local counterEffects = {interrupt = "interrompeu_oque", dispell = "dispell_oque", cc_break = "cc_break_oque"}

local function ensureCounter (actor, key)
	local targets, spells = key .. "_targets", key .. "_spells"
	actor[targets] = actor[targets] or {}
	actor[spells] = actor[spells] or container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
	local effects = counterEffects[key]
	if effects then
		actor[effects] = actor[effects] or {}
	end
end

local function updateCounterTotals (combat, actor, key, amount)
	-- These actions are already included in the owner's counter.
	if (key == "interrupt" or key == "dispell") and (actor.owner or actor.ownerName) then return end
	local totals = combat.totals[class_type]
	totals[key] = totals[key] + amount
	if actor.grupo then
		local groupTotals = combat.totals_grupo[class_type]
		groupTotals[key] = groupTotals[key] + amount
	end
end

-- Group snapshots carry cumulative counts, with no spell or target details.
function atributo_misc:SetCloudCounter (combat, key, value)
	if key == "dead" then return end
	local count = _math_floor (value)
	local delta = count - _math_floor (self[key] or 0)
	if delta <= 0 then return end
	ensureCounter (self, key)
	self[key] = count
	updateCounterTotals (combat, self, key, delta)
end

local backgroundColor = {0, 0, 0, 1}
local backgroud_bar_damage = {value = 100, texture = [[Interface\AddOns\Details\images\bar_serenity]], color = {1, 0, 0, 0.1}}
--local backgroud_bar_heal = {value = 100, texture = [[Interface\AddOns\Details\images\bar_background]], color = {0, 0, 0, 1}}

local function deathMaxHealth(events, fallback)
	local maximum = fallback or 0
	for i = #events, 1, -1 do
		local event = events[i]
		if event.maxHealth and event.maxHealth > 0 then return event.maxHealth end
		if event[1] == true or event[1] == false then
			maximum = math.max(maximum, event[5] or 0)
		end
	end
	return maximum
end

local function deathHealthPercent(event, fallback)
	if event[1] == true and (event[10] or 0) > 0 then return 0 end
	local maximum = event.maxHealth
	if not maximum or maximum <= 0 then maximum = fallback end
	local health = event[5]
	if not maximum or maximum <= 0 or not health or health <= 0 then return 0 end
	return _math_min(100, math.max(1, _math_floor(health * 100 / maximum + 0.5)))
end

local function deathHitAmount(event)
	local amount, overkill = event[3] or 0, event[10] or 0
	if overkill <= 0 then return amount end
	if not event.maxHealth and event[5] and event[5] > 0 and amount == event[5] + (event[7] or 0) + overkill then
		amount = amount - overkill
	end
	return _detalhes.show_totalhitdamage_on_overkill and amount + overkill or amount
end

local function deathProtection(event)
	return event[1] == 5 or (event[1] == false and event[7] == true)
end

local function protectionName(event)
	if event[2] == 0 then return Loc["ABSORB_UNASSIGNED"] end
	local spell = _GetSpellInfo(event[2])
	if event[1] == 5 and _detalhes.SuppressedAbsorbs[event[2]] then return spell end
	return "~" .. spell
end

local function deathTimeOffset(time, deathTime)
	local delta = time - deathTime
	return math.abs(delta) < 0.05 and 0 or delta
end

local function deathKillingEvent(events, deathTime)
	local last
	for i = #events, 1, -1 do
		local e = events[i]
		if e[1] == 6 or (e[1] == true and (e[10] or 0) > 0) then return e end
		if e[1] == true and (e[3] or 0) > (e[7] or 0) then
			if not last and (not deathTime or math.abs(deathTime - e[4]) <= 1) then last = e end
		end
	end
	return last
end

local function deathCauseName(event)
	if not event or not event[2] or event[2] == 0 then return Loc["DEATH_NO_CAUSE"] end
	return (event.inferred and "~" or "") .. _GetSpellInfo(event[2])
end

_detalhes.DeathMaxHealth = deathMaxHealth
_detalhes.DeathHealthPercent = deathHealthPercent
_detalhes.DeathHitAmount = deathHitAmount
_detalhes.IsDeathProtection = deathProtection
_detalhes.DeathProtectionName = protectionName
_detalhes.DeathKillingEvent = deathKillingEvent
_detalhes.DeathCauseName = deathCauseName
_detalhes.DeathTimeOffset = deathTimeOffset

local blue = {0.12, 0.49, 0.82, 0.85}
local divider = {value = 100, color = {.3, .3, .3, 1}, specialSpark = false, texture = [[Interface\AddOns\Details\images\bar_serenity]]}
local measure
local media = LibStub("LibSharedMedia-3.0")

local function fitDeathTooltip(tip, minimum)
	local n = tip.Indexes or 0
	if type(n) ~= "number" or n < 1 then return end
	local face = _detalhes.tooltip.fontface
	local path = media:Fetch("font", face) or STANDARD_TEXT_FONT
	local room = _math_floor((UIParent:GetHeight() - 24) / n)
	local size = math.max(6, _math_min(_detalhes.tooltip.fontsize or 12, room - 2))
	if not measure then
		measure = UIParent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		measure:Hide()
	end
	measure:SetFont(path, size)
	measure:SetText("Ag")
	local rowHeight = _math_min(room, math.max(14, math.ceil(measure:GetStringHeight()) + 2))
	local width = minimum
	for i = 1, n do
		local left, right, icon = tip.LeftTextTable[i], tip.RightTextTable[i], tip.LeftIconTable[i]
		local w = rowHeight + 30
		if icon then icon[2], icon[3] = rowHeight, rowHeight end
		if left and left[1] then
			measure:SetText(left[1])
			w = w + measure:GetStringWidth()
		end
		if right and right[1] then
			measure:SetText(right[1])
			w = w + measure:GetStringWidth()
		end
		width = math.max(width, w)
	end
	measure:SetText("")
	tip:SetOption("TextFont", face)
	tip:SetOption("TextSize", size)
	tip:SetOption("LeftTextHeight", rowHeight)
	tip:SetOption("RightTextHeight", rowHeight)
	tip:SetOption("StatusBarHeightMod", rowHeight - 20)
	tip:SetOption("FixedWidth", _math_min(math.ceil(width), UIParent:GetWidth() - 16))
end

function _detalhes.ShowDeathTooltip(tip)
	tip:ShowCooltip()
	local frame = tip.frame1
	if type(frame) ~= "table" or not frame.GetLeft or not frame:GetLeft() then return end
	local scale = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
	local dx = math.max(0, 3 - frame:GetLeft()) - math.max(0, frame:GetRight() + 3 - UIParent:GetWidth() * scale)
	local dy = math.max(0, 3 - frame:GetBottom()) - math.max(0, frame:GetTop() + 3 - UIParent:GetHeight() * scale)
	if dx ~= 0 or dy ~= 0 then
		local point, relative, anchor, x, y = frame:GetPoint(1)
		frame:ClearAllPoints()
		frame:SetPoint(point, relative, anchor, x + dx, y + dy)
	end
end

local function deathLine(tip, left, right, icon, hp, color)
	tip:AddLine(left, right, 1, "white", "white")
	tip:AddIcon(icon, 1, 1, 16, 16)
	tip:AddStatusBar(hp, 1, color, hp > 0, color == "red" and backgroud_bar_damage or nil)
end

function _detalhes:BuildDeathTooltip(tip, death, minimum)
	local events, at = death[1], death[2]
	local maximum = deathMaxHealth(events, death[5])
	local resurrect, cooldown, shownCooldown
	local cause = deathKillingEvent(events, at)
	tip:Reset()
	tip:SetType("tooltipbar")
	tip:AddLine(Loc["STRING_REPORT_LEFTCLICK"], nil, 1, _unpack(self.click_to_report_color))
	tip:AddIcon([[Interface\TUTORIALFRAME\UI-TUTORIAL-FRAME]], 1, 1, 16, 16, 0.015625, 0.13671875, 0.4375, 0.59765625)
	tip:AddStatusBar(0, 1, 1, 1, 1, 1, false, divider)
	for i = 1, #events do
		local e = events[i]
		local kind, time, amount = e[1], e[4], e[3] or 0
		if kind == 2 then
			resurrect = resurrect or e
		elseif kind == 3 then
			cooldown = e
		elseif time and time + 12 > at and (kind ~= false or e[7] or amount > self.deathlog_healingdone_min) then
			local hp = deathHealthPercent(e, maximum)
			local spell, _, icon = _GetSpellInfo(e[2])
			local elapsed = _cstr("%.1fs ", deathTimeOffset(time, at))
			local source = " (|cFFC6B0D9" .. (e[6] or "?") .. "|r)"
			if deathProtection(e) then
				local label = protectionName(e) .. (kind == false and source or "")
				deathLine(tip, elapsed .. label, Loc["STRING_ABSORBED"] .. " " .. self:ToK(amount), icon, hp, blue)
			elseif kind == true then
				local over = e[10] or 0
				local suffix = over > 0 and _cstr(" (%s |cFFFF8800overkill|r)", self:ToK(over)) or ""
				if e == cause then spell = "|cFFFFFF00" .. spell .. "|r" end
				deathLine(tip, elapsed .. spell .. source, _cstr("-%s%s (%s%%)", self:ToK(deathHitAmount(e)), suffix, hp), icon, hp, e[9] and "darkorange" or "red")
			elseif kind == false then
				deathLine(tip, elapsed .. spell .. source, _cstr("+%s (%s%%)", self:ToK(amount), hp), icon, hp, "green")
			elseif kind == 1 or kind == 4 then
				local stacks = kind == 4 and _cstr("[x%d] ", amount) or ""
				local label = kind == 4 and Loc["DEATH_DEBUFF"] or Loc["DEATH_DEFENSE"]
				deathLine(tip, elapsed .. stacks .. spell .. source, _cstr("%s (%d%%)", label, hp), icon, hp, kind == 4 and "purple" or "yellow")
				if kind == 1 then shownCooldown = e end
			elseif kind == 6 then
				local who = e[2] ~= 0 and e[6] and e[6] ~= death[3] and source or ""
				deathLine(tip, elapsed .. "|cFFFFFF00" .. deathCauseName(e) .. "|r" .. who, "0%", icon, 0, "red")
			end
		end
	end
	if not cause then
		deathLine(tip, Loc["DEATH_NO_CAUSE"], "0%", [[Interface\Icons\INV_Misc_QuestionMark]], 0, "red")
	end
	tip:AddLine(death[6] .. " " .. Loc["STRING_TIME_OF_DEATH"], nil, 1, "white")
	tip:AddIcon([[Interface\AddOns\Details\images\small_icons]], 1, 1, 16, 16, .75, 1, 0, 1)
	tip:AddStatusBar(0, 1, 1, 1, 1, 1, false, divider)
	if resurrect then
		local spell, _, icon = _GetSpellInfo(resurrect[2])
		tip:AddLine(_cstr("+%.1fs %s (%s)", deathTimeOffset(resurrect[4], at), spell, resurrect[6] or "?"), nil, 1, "white")
		tip:AddIcon(icon)
		tip:AddStatusBar(0, 1, 1, 1, 1, 1, false, divider)
	end
	if cooldown and cooldown[3] == 1 and (not shownCooldown or cooldown[4] ~= shownCooldown[4] or cooldown[2] ~= shownCooldown[2]) then
		local spell, _, icon = _GetSpellInfo(cooldown[2])
		tip:AddLine(_cstr("%.1fs %s (%s)", deathTimeOffset(cooldown[4], at), spell, Loc["STRING_LAST_COOLDOWN"]))
		tip:AddIcon(icon)
		tip:AddStatusBar(0, 1, 1, 1, 1, 1, false, divider)
	end
	fitDeathTooltip(tip, minimum)
	tip:SetOption("LeftBorderSize", -4)
	tip:SetOption("RightBorderSize", 5)
end

function _detalhes:ToolTipDead (instancia, morte, esta_barra, keydown)
	local GameCooltip = GameCooltip
	self:BuildDeathTooltip(GameCooltip, morte, tonumber(self.death_tooltip_width) or 300)
	GameCooltip:SetOption ("StatusBarTexture", [[Interface\AddOns\Details\images\BantoBar]])
	GameCooltip:SetWallpaper (1, [[Interface\SPELLBOOK\Spellbook-Page-1]], {.6, 0.1, 0.64453125, 0}, {.8, .8, .8, 0.2}, true)

	GameCooltip:SetBackdrop (1, _detalhes.tooltip_backdrop, backgroundColor, _detalhes.tooltip_border_color)

	local myPoint = _detalhes.tooltip.anchor_point
	local anchorPoint = _detalhes.tooltip.anchor_relative
	local x_Offset = _detalhes.tooltip.anchor_offset[1]
	local y_Offset = _detalhes.tooltip.anchor_offset[2]

	if (_detalhes.tooltip.anchored_to == 1) then
		GameCooltip:SetHost (esta_barra, myPoint, anchorPoint, x_Offset, y_Offset)
	else
		GameCooltip:SetHost (DetailsTooltipAnchor, myPoint, anchorPoint, x_Offset, y_Offset)
	end

	_detalhes.ShowDeathTooltip(GameCooltip)

end

local function RefreshBarraMorte (morte, barra, instancia)
	atributo_misc:DeadAtualizarBarra (morte, morte.minha_barra, barra.colocacao, instancia, true)
end

--objeto death:
--[1] tabela [2] time [3] nome [4] classe [5] maxhealth [6] time of death
--[1] true damage/ false heal [2] spellid [3] amount [4] time [5] current health [6] source

local report_table = {}
local ReportSingleDeathFunc = function (IsCurrent, IsReverse, AmtLines)

	AmtLines = AmtLines + 1

	local t = {}
	for i = 1, _math_min (#report_table, AmtLines) do
		local table = report_table [i]
		t [#t+1] = table [1] .. table [4] .. table [2] .. table [3]
	end

	local title = tremove (t, 1)
	t = _detalhes.table.reverse (t)
	tinsert (t, 1, title)

	_detalhes:SendReportLines (t)

end

function atributo_misc:ReportSingleDeadLine (morte, instancia)


	local max_health = deathMaxHealth(morte[1], morte[5])
	local time_of_death = morte [2]


	wipe (report_table)
	local report_array = report_table
	report_array[1] = {_cstr ("Details! %s %s %s %s", Loc ["STRING_REPORT_SINGLE_DEATH"], morte [3], Loc ["STRING_ACTORFRAME_REPORTAT"], morte [6]), "", "", ""}

	if not deathKillingEvent(morte[1], time_of_death) then
		report_array[#report_array+1] = {"0.0s ", Loc["DEATH_NO_CAUSE"], "", "0% "}
	end
	for index = #morte[1], 1, -1 do
		local evento = morte[1][index]
		if evento[1] == 6 then
			local actor = evento[2] ~= 0 and evento[6] and evento[6] ~= morte[3] and " (" .. evento[6] .. ")" or ""
			report_array[#report_array+1] = {"0.0s ", deathCauseName(evento), actor, "0% "}
		elseif deathProtection(evento) then
			local elapsed = _cstr("%.1fs ", deathTimeOffset(evento[4], time_of_death))
			local source = evento[1] == false and " (" .. (evento[6] or "?") .. ")" or ""
			report_array[#report_array+1] = {elapsed, protectionName(evento), source, Loc["STRING_ABSORBED"] .. " " .. _detalhes:ToK(evento[3]) .. " "}
		elseif evento[1] == true then
			if (evento [3]) then
				local elapsed = _cstr ("%.1f", deathTimeOffset(evento[4], time_of_death)) .."s"
				local spelllink = _detalhes:GetSpellLink (evento [2])
				local source = evento[6] or "?"
				local amount = deathHitAmount(evento)
				local hp = deathHealthPercent (evento, max_health)

				local over = (evento[10] or 0) > 0 and " (" .. _detalhes:ToK(evento[10]) .. " overkill)" or ""
				report_array[#report_array+1] = {elapsed .. " ", spelllink, " (" .. source .. ")", _cstr ("-%s%s (%s%%) ", _detalhes:ToK (amount), over, hp)}
			end

		elseif evento[1] == false then

			local amount = evento [3]

			if (amount > _detalhes.deathlog_healingdone_min) then
				local elapsed = _cstr ("%.1f", deathTimeOffset(evento[4], time_of_death)) .."s"
				local spell = _detalhes.report_heal_links and _detalhes:GetSpellLink (evento [2]) or _GetSpellInfo (evento [2])
				local source = evento[6] or "?"
				local hp = deathHealthPercent (evento, max_health)
				report_array[#report_array+1] = {elapsed .. " ", spell, " (" .. source .. ")", _cstr ("+%s (%s%%) ", _detalhes:ToK (amount), hp)}
			end

		elseif (type (evento [1]) == "number" and evento [1] == 4) then --> debuff

			local elapsed = _cstr ("%.1f", deathTimeOffset(evento[4], time_of_death)) .."s"
			local spelllink = _detalhes:GetSpellLink (evento [2])
			local source = evento[6] or "?"
			local stacks = evento [3]
			local hp = deathHealthPercent (evento, max_health)

			report_array[#report_array+1] = {elapsed .. " ", "x" .. stacks .. "" .. spelllink, " (" .. source .. ")", "(" .. hp .. "%) "}
		end
	end

	_detalhes:SendReportWindow (ReportSingleDeathFunc, nil, nil, true)
end

function atributo_misc:ReportSingleCooldownLine (misc_actor, instancia)

	local reportar

	if (instancia.segmento == -1) then --overall
		reportar = {_cstr ("Details!: %s - %s %s", misc_actor.nome, Loc ["STRING_OVERALL"], Loc ["STRING_ATTRIBUTE_MISC_DEFENSIVE_COOLDOWNS"])}
	else
		reportar = {_cstr ("Details!: %s - %s", misc_actor.nome, Loc ["STRING_ATTRIBUTE_MISC_DEFENSIVE_COOLDOWNS"])}
	end

	local cooldowns = misc_actor.cooldowns_defensive_spells._ActorTable
	local cooldowns_used = {}

	for spellid, spell in _pairs (cooldowns) do
		cooldowns_used [#cooldowns_used+1] = {spellid, spell.counter, spell}
	end
	_table_sort (cooldowns_used, _detalhes.Sort2)

	for i, spell in _ipairs (cooldowns_used) do

		local spelllink = _detalhes:GetSpellLink (spell [1])
		reportar [#reportar+1] = spelllink .. ": " .. spell [2]

		for target_name, amount in _pairs (spell[3].targets) do
			if (target_name ~= misc_actor.nome and target_name ~= Loc ["STRING_RAID_WIDE"] and amount > 0) then
				reportar [#reportar+1] = "  -" .. target_name .. ": " .. amount
			end
		end

	end

	return _detalhes:Reportar (reportar, {_no_current = true, _no_inverse = true, _custom = true})
end

local buff_format_name = function (spellid)
	if (_type (spellid) == "string") then
		return spellid
	end
	return _detalhes:GetSpellLink (spellid)
end
local buff_format_amount = function (t)
	local total, percent = unpack (t)
	local m, s = _math_floor (total / 60), _math_floor (total % 60)
	return _cstr ("%.1f%% (%dm %ds)", percent, m, s)
end
local sort_buff_report = function (t1, t2)
	return t1[2][1] > t2[2][1]
end

function atributo_misc:ReportSingleBuffUptimeLine (misc_actor, instance)
	local report_table = {_cstr ("Details!: %s - %s", misc_actor.nome, Loc ["STRING_ATTRIBUTE_MISC_BUFF_UPTIME"])}

	local buffs = {}
	local combat_time = instance.showing:GetCombatTime()

	for spellid, spell in _pairs (misc_actor.buff_uptime_spells._ActorTable) do
		local percent = spell.uptime / combat_time * 100
		if (percent < 99.5) then
			buffs [#buffs+1] = {spellid, {spell.uptime, percent}}
		end
	end

	_table_sort (buffs, sort_buff_report)
	_detalhes:FormatReportLines (report_table, buffs, buff_format_name, buff_format_amount)
	return _detalhes:Reportar (report_table, {_no_current = true, _no_inverse = true, _custom = true})
end

function atributo_misc:ReportSingleDebuffUptimeLine (misc_actor, instance)
	local report_table = {_cstr ("Details!: %s - %s", misc_actor.nome, Loc ["STRING_ATTRIBUTE_MISC_DEBUFF_UPTIME"])}

	local debuffs = {}
	local combat_time = instance.showing:GetCombatTime()

	for spellid, spell in _pairs (misc_actor.debuff_uptime_spells._ActorTable) do
		local uptime = _math_min (spell.uptime, combat_time)
		debuffs [#debuffs+1] = {spellid, {uptime, info.Percent (uptime, combat_time)}}
	end

	_table_sort (debuffs, sort_buff_report)
	_detalhes:FormatReportLines (report_table, debuffs, buff_format_name, buff_format_amount)

	return _detalhes:Reportar (report_table, {_no_current = true, _no_inverse = true, _custom = true})
end

function atributo_misc:DeadAtualizarBarra (morte, qual_barra, colocacao, instancia, forcar)

	morte ["dead"] = true --> marca que esta tabela � uma tabela de mortes, usado no controla na hora de montar o tooltip
	local esta_barra = instancia.barras[qual_barra] --> pega a refer�ncia da barra na janela

	if (not esta_barra) then
		return
	end

	if (not forcar and esta_barra.minha_tabela == morte and esta_barra.colocacao == colocacao and not (esta_barra.hidden or esta_barra.fading_in or esta_barra.faded)) then
		if (esta_barra.mouse_over and not instancia.baseframe.isMoving) then
			gump:UpdateTooltip (qual_barra, esta_barra, instancia)
		end
		return
	end

	esta_barra.minha_tabela = morte

	morte.nome = morte [3] --> evita dar erro ao redimencionar a janela
	morte.minha_barra = qual_barra
	esta_barra.colocacao = colocacao

	if (not _getmetatable (morte)) then
		_setmetatable (morte, {__call = RefreshBarraMorte})
		morte._custom = true
	end

	esta_barra.texto_esquerdo:SetText (colocacao .. ". " .. morte [3]:gsub (("%-.*"), ""))
	esta_barra.texto_direita:SetText (morte [6])

	esta_barra:SetValue (100)
	if (esta_barra.hidden or esta_barra.fading_in or esta_barra.faded) then
		gump:Fade (esta_barra, "out")
	end

	--> seta a cor da barra e a cor do texto caso eles esteja mostrando com a cor da classe
	local r, g, b, a = _unpack (_detalhes.class_colors [morte[4]])
	_detalhes:SetBarColors (esta_barra, instancia, r, g, b, a)

	if (instancia.row_info.use_spec_icons) then
		local nome = morte[3]
		local spec = instancia.showing (1, nome) and instancia.showing (1, nome).spec or (instancia.showing (2, nome) and instancia.showing (2, nome).spec)
		if (spec) then
			esta_barra.icone_classe:SetTexture (instancia.row_info.spec_file)
			esta_barra.icone_classe:SetTexCoord (_unpack (_detalhes.class_specs_coords [spec]))
		else
			esta_barra.icone_classe:SetTexture (instancia.row_info.icon_file)
			esta_barra.icone_classe:SetTexCoord (_unpack (CLASS_ICON_TCOORDS [morte[4]]))
		end
	else
		esta_barra.icone_classe:SetTexture (instancia.row_info.icon_file)
		esta_barra.icone_classe:SetTexCoord (_unpack (CLASS_ICON_TCOORDS [morte[4]]))
	end
	esta_barra.icone_classe:SetVertexColor (1, 1, 1)

	if (esta_barra.mouse_over and not instancia.baseframe.isMoving) then --> precisa atualizar o tooltip
		gump:UpdateTooltip (qual_barra, esta_barra, instancia)
	end

	esta_barra.texto_esquerdo:SetSize (esta_barra:GetWidth() - esta_barra.texto_direita:GetStringWidth() - 20, 15)

end

function atributo_misc:RefreshWindow (instancia, tabela_do_combate, forcar, exportar, refresh_needed)

	local showing = tabela_do_combate [class_type] --> o que esta sendo mostrado -> [1] - dano [2] - cura --> pega o container com ._NameIndexTable ._ActorTable

	if (#showing._ActorTable < 1) then --> n�o h� barras para mostrar
		return _detalhes:EsconderBarrasNaoUsadas (instancia, showing), "", 0, 0
	end

	local total = 0
	instancia.top = 0

	local sub_atributo = instancia.sub_atributo --> o que esta sendo mostrado nesta inst�ncia
	local conteudo = showing._ActorTable
	local amount = #conteudo
	local modo = instancia.modo

	if (exportar and _type (exportar) ~= "boolean") then
		keyName = exportar.key
		modo = exportar.modo
	else
		keyName = sub_attribute_keys [sub_atributo]
	end

	if (keyName == "dead") then
		local mortes = tabela_do_combate.last_events_tables
		--> n�o precisa reordenar, uma vez que sempre vai da na ordem do �ltimo a morrer at� o primeiro
		-- _table_sort (mortes, function (m1, m2) return m1[2] < m2[2] end) -- [1] = tabela com a morte [2] = tempo [3] = nome do jogador
		instancia.top = 1
		total = #mortes

		if (exportar) then
			return mortes
		end

		if (total < 1) then
			instancia:EsconderScrollBar()
			return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh
		end

		--estra mostrando ALL ent�o posso seguir o padr�o correto? primeiro, atualiza a scroll bar...
		instancia:AtualizarScrollBar (total)

		--depois faz a atualiza��o normal dele atrav�s dos_ iterators
		local qual_barra = 1

		for i = instancia.barraS[1], instancia.barraS[2], 1 do --> vai atualizar s� o range que esta sendo mostrado
			if (mortes[i]) then --> corre��o para um raro e desconhecido problema onde mortes[i] � nil
				atributo_misc:DeadAtualizarBarra (mortes[i], qual_barra, i, instancia, forcar)
				qual_barra = qual_barra+1
			end
		end

		return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh

	else

		if (modo == modo_ALL) then --> mostrando ALL

			_table_sort (conteudo, _detalhes.SortIfHaveKey)

			--> n�o mostrar resultados com zero
			for i = amount, 1, -1 do --> de tr�s pra frente
				if (not conteudo[i][keyName] or conteudo[i][keyName] < 1) then
					amount = amount - 1
				else
					break
				end
			end

			--> pega o total ja aplicado na tabela do combate
			if keyName == "buff_uptime" or keyName == "debuff_uptime" then
				for i = 1, amount do
					total = total + conteudo[i][keyName]
				end
			else
				total = tabela_do_combate.totals [class_type] [keyName]
			end

			--> grava o total
			instancia.top = _math_floor (conteudo[1][keyName] or 0)

		elseif (modo == modo_GROUP) then --> mostrando GROUP

			--if (refresh_needed) then
				_table_sort (conteudo, _detalhes.SortGroupIfHaveKey)
			--end
			for index, player in _ipairs (conteudo) do
				if (player.grupo) then --> � um player e esta em grupo
					if (not player[keyName] or player[keyName] < 1) then --> dano menor que 1, interromper o loop
						amount = index - 1
						break
					elseif (index == 1) then --> esse IF aqui, precisa mesmo ser aqui? n�o daria pra pega-lo com uma chave [1] nad grupo == true?
						instancia.top = _math_floor (conteudo[1][keyName])
					end

					total = total + _math_floor (player[keyName])
				else
					amount = index-1
					break
				end
			end

		end
	end

	--> refaz o mapa do container
	showing:remapear()

	if (exportar) then
		return total, keyName, instancia.top, amount
	end

	if (amount < 1) then --> n�o h� barras para mostrar
		instancia:EsconderScrollBar() --> precisaria esconder a scroll bar
		return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh
	end

	--estra mostrando ALL ent�o posso seguir o padr�o correto? primeiro, atualiza a scroll bar...
	instancia:AtualizarScrollBar (amount)

	--depois faz a atualiza��o normal dele atrav�s dos_ iterators
	local qual_barra = 1
	local barras_container = instancia.barras
	local percentage_type = instancia.row_info.percent_type
	local bars_show_data = instancia.row_info.textR_show_data
	local bars_brackets = instancia:GetBarBracket()
	local bars_separator = instancia:GetBarSeparator()
	local use_animations = _detalhes.is_using_row_animations and (not instancia.baseframe.isStretching and not forcar)

	if (total == 0) then
		total = 0.00000001
	end

	UsingCustomLeftText = instancia.row_info.textL_enable_custom_text
	UsingCustomRightText = instancia.row_info.textR_enable_custom_text

	if (instancia.bars_sort_direction == 1) then --top to bottom
		for i = instancia.barraS[1], instancia.barraS[2], 1 do --> vai atualizar s� o range que esta sendo mostrado
			conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, nil, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
			qual_barra = qual_barra+1
		end

	elseif (instancia.bars_sort_direction == 2) then --bottom to top
		for i = instancia.barraS[2], instancia.barraS[1], -1 do --> vai atualizar s� o range que esta sendo mostrado
			if (conteudo[i]) then
				conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, nil, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
				qual_barra = qual_barra+1
			end
		end

	end

	if (use_animations) then
		instancia:fazer_animacoes (qual_barra-1)
	end

	--> beta, hidar barras n�o usadas durante um refresh for�ado
	if (forcar) then
		if (instancia.modo == 2) then --> group
			for i = qual_barra, instancia.rows_fit_in_window  do
				gump:Fade (instancia.barras [i], "in", 0.3)
			end
		end
	end

	return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh

end

local actor_class_color_r, actor_class_color_g, actor_class_color_b

function atributo_misc:AtualizaBarra (instancia, barras_container, qual_barra, lugar, total, sub_atributo, forcar, keyName, is_dead, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)

	local esta_barra = barras_container [qual_barra] --> pega a refer�ncia da barra na janela

	if (not esta_barra) then
		return
	end

	local tabela_anterior = esta_barra.minha_tabela

	esta_barra.minha_tabela = self
	esta_barra.colocacao = lugar

	self.minha_barra = esta_barra
	self.colocacao = lugar

	local meu_total = _math_floor (self [keyName] or 0) --> total
	if (not meu_total) then
		return
	end

	local instancia_top = instancia.top
	local porcentagem = meu_total / total * 100
	if (not percentage_type or percentage_type == 1) then
		porcentagem = _cstr ("%.1f", meu_total / total * 100)
	elseif (percentage_type == 2) then
		porcentagem = _cstr ("%.1f", meu_total / instancia_top * 100)
	end

	local esta_porcentagem = _math_floor ((meu_total/instancia_top) * 100)

	if (not bars_show_data [1]) then
		meu_total = ""
	end
	if (not bars_show_data [3]) then
		porcentagem = ""
	else
		porcentagem = porcentagem .. "%"
	end

	local rightText = tostring (meu_total)
	if porcentagem ~= "" then
		rightText = rightText .. bars_brackets[1] .. porcentagem .. bars_brackets[2]
	end
	if (UsingCustomRightText) then
		esta_barra.texto_direita:SetText (_string_replace (instancia.row_info.textR_custom_text, meu_total, "", porcentagem, self, instancia.showing, instancia, rightText))
	else
		esta_barra.texto_direita:SetText (rightText)
	end

	if (esta_barra.mouse_over and not instancia.baseframe.isMoving) then --> precisa atualizar o tooltip
		gump:UpdateTooltip (qual_barra, esta_barra, instancia)
	end

	actor_class_color_r, actor_class_color_g, actor_class_color_b = self:GetBarColor()

	return self:RefreshBarra2 (esta_barra, instancia, tabela_anterior, forcar, esta_porcentagem, qual_barra, barras_container, use_animations)
end

atributo_misc.RefreshBarra2 = _detalhes.atributo_energy.RefreshBarra2

function atributo_misc:RefreshBarra (esta_barra, instancia, from_resize)
	local class, enemy, arena_enemy, arena_ally = self.classe, self.enemy, self.arena_enemy, self.arena_ally

	if (from_resize) then
		actor_class_color_r, actor_class_color_g, actor_class_color_b = self:GetBarColor()
	end

	--> icon
	self:SetClassIcon (esta_barra.icone_classe, instancia, class)
	--> texture color
	self:SetBarColors (esta_barra, instancia, actor_class_color_r, actor_class_color_g, actor_class_color_b)
	--> left text
	self:SetBarLeftText (esta_barra, instancia, enemy, arena_enemy, arena_ally, UsingCustomLeftText)

	esta_barra.texto_esquerdo:SetSize (esta_barra:GetWidth() - esta_barra.texto_direita:GetStringWidth() - 20, 15)
end

--------------------------------------------- // TOOLTIPS // ---------------------------------------------


---------> TOOLTIPS BIFURCA��O ~tooltip
function atributo_misc:ToolTip (instancia, numero, barra, keydown)
	--> seria possivel aqui colocar o icone da classe dele?
	GameTooltip:ClearLines()
	GameTooltip:AddLine (barra.colocacao..". "..self.nome)

	if (instancia.sub_atributo == 3) then --> interrupt
		return self:ToolTipInterrupt (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 1) then --> cc_break
		return self:ToolTipCC (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 2) then --> ress
		return self:ToolTipRess (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 4) then --> dispell
		return self:ToolTipDispell (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 5) then --> mortes
		return self:ToolTipDead (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 6) then --> defensive cooldowns
		return self:ToolTipDefensiveCooldowns (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 7) then --> buff uptime
		return self:ToolTipBuffUptime (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 8) then --> debuff uptime
		return self:ToolTipDebuffUptime (instancia, numero, barra, keydown)
	end
end

--> tooltip locals
local r, g, b
local barAlha = .6

function atributo_misc:ToolTipDead (instancia, numero, barra, keydown)


end

function atributo_misc:ToolTipCC (instancia, numero, barra, keydown)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local meu_total = _math_floor (self.cc_break)
	local habilidades = self.cc_break_spells._ActorTable

	--> habilidade usada para tirar o CC
	local icon_size = _detalhes.tooltip.icon_size
	local lineHeight = _detalhes.tooltip.line_height
	local icon_border = _detalhes.tooltip.icon_border_texcoord

	for _spellid, _tabela in _pairs (habilidades) do

		--> quantidade
		local nome_magia, _, icone_magia = _GetSpellInfo (_spellid)
		GameCooltip:AddLine (nome_magia, _tabela.cc_break .. " (" .. _cstr ("%.1f", _tabela.cc_break / meu_total * 100) .. "%)")
		GameCooltip:AddIcon (icone_magia, nil, nil, lineHeight, lineHeight, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
		_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

		--> o que quebrou
		for spellid_quebrada, amt_quebrada in _pairs (_tabela.cc_break_oque) do
			local nome_magia, _, icone_magia = _GetSpellInfo (spellid_quebrada)
			GameCooltip:AddLine (nome_magia, amt_quebrada .. "  ")
			GameCooltip:AddIcon ([[Interface\Buttons\UI-GroupLoot-Pass-Down]], nil, 1, 14, 14)
			GameCooltip:AddIcon (icone_magia, nil, 2, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
			GameCooltip:AddStatusBar (100, 1, 1, 0, 0, .2)
		end

		--> em quem quebrou
		for target_name, amount in _pairs (_tabela.targets) do
			GameCooltip:AddLine (target_name .. ": ", amount .. "  ")

			local classe = _detalhes:GetClass (target_name)
			GameCooltip:AddIcon ([[Interface\AddOns\Details\images\espadas]], nil, 1, lineHeight, lineHeight)
			if (classe) then
				GameCooltip:AddIcon ([[Interface\AddOns\Details\images\classes_small]], nil, 2, lineHeight, lineHeight, unpack (_detalhes.class_coords [classe]))
			else
				GameCooltip:AddIcon ("Interface\\LFGFRAME\\LFGROLE_BW", nil, 2, lineHeight, lineHeight, .25, .5, 0, 1)
			end

			_detalhes:AddTooltipBackgroundStatusbar()
		end
	end


	return true
end

local function collectActionSpells (actor, combat, key, counter)
	local counts, rows = {}, {}
	local function collect (source)
		local spells = source and source[key]
		if not spells then return end
		for id, spell in _pairs (spells._ActorTable) do
			counts[id] = (counts[id] or 0) + (spell[counter] or 0)
		end
	end
	collect (actor)
	for _, petName in _ipairs (actor.pets) do
		collect (combat (class_type, petName))
	end
	for id, amount in _pairs (counts) do
		rows[#rows+1] = {id, amount}
	end
	_table_sort (rows, _detalhes.Sort2)
	return rows
end

function atributo_misc:ToolTipDispell (instancia, numero, barra, keydown)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local meu_total = _math_floor (self ["dispell"])

--> habilidade usada para dispelar
	local meus_dispells = collectActionSpells (self, instancia.showing, "dispell_spells", "dispell")

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELLS"], headerColor, #meus_dispells, [[Interface\ICONS\Spell_Arcane_ArcaneTorrent]], 0.078125, 0.9375, 0.078125, 0.953125)
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	local icon_size = _detalhes.tooltip.icon_size
	local icon_border = _detalhes.tooltip.icon_border_texcoord

	if (#meus_dispells > 0) then
		for i = 1, _math_min (25, #meus_dispells) do
			local esta_habilidade = meus_dispells[i]
			local nome_magia, _, icone_magia = _GetSpellInfo (esta_habilidade[1])
			GameCooltip:AddLine (nome_magia, esta_habilidade[2].." (".._cstr("%.1f", esta_habilidade[2]/meu_total*100).."%)")
			GameCooltip:AddIcon (icone_magia, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
			_detalhes:AddTooltipBackgroundStatusbar()
		end
	else
		GameCooltip:AddLine (Loc ["STRING_NO_SPELL"])
	end

--> quais habilidades foram dispaladas
	local buffs_dispelados = {}
	for _spellid, amt in _pairs (self.dispell_oque) do
		buffs_dispelados [#buffs_dispelados+1] = {_spellid, amt}
	end
	_table_sort (buffs_dispelados, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_DISPELLED"], headerColor, #buffs_dispelados, [[Interface\ICONS\Spell_Arcane_ManaTap]], 0.078125, 0.9375, 0.078125, 0.953125)
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	if (#buffs_dispelados > 0) then
		for i = 1, _math_min (25, #buffs_dispelados) do
			local esta_habilidade = buffs_dispelados[i]
			local nome_magia, _, icone_magia = _GetSpellInfo (esta_habilidade[1])
			GameCooltip:AddLine (nome_magia, esta_habilidade[2].." (".._cstr("%.1f", esta_habilidade[2]/meu_total*100).."%)")
			GameCooltip:AddIcon (icone_magia, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
			_detalhes:AddTooltipBackgroundStatusbar()
		end
	end

--> alvos dispelados

	local alvos_dispelados = {}
	for target_name, amount in _pairs (self.dispell_targets) do
		alvos_dispelados [#alvos_dispelados + 1] = {target_name, _math_floor (amount), amount / meu_total * 100}
	end
	_table_sort (alvos_dispelados, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_TARGETS"], headerColor, #alvos_dispelados, [[Interface\ICONS\ACHIEVEMENT_GUILDPERK_EVERYONES A HERO_RANK2]], 0.078125, 0.9375, 0.078125, 0.953125)
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	for i = 1, _math_min (25, #alvos_dispelados) do
		if (alvos_dispelados[i][2] < 1) then
			break
		end

		GameCooltip:AddLine (alvos_dispelados[i][1], _detalhes:comma_value (alvos_dispelados[i][2]) .." (".._cstr ("%.1f", alvos_dispelados[i][3]).."%)")
		_detalhes:AddTooltipBackgroundStatusbar()

		local targetActor = instancia.showing[4]:PegarCombatente (_, alvos_dispelados[i][1])

		if (targetActor) then
			local classe = targetActor.classe
			if (not classe) then
				classe = "UNKNOW"
			end
			if (classe == "UNKNOW") then
				GameCooltip:AddIcon ("Interface\\LFGFRAME\\LFGROLE_BW", nil, nil, 14, 14, .25, .5, 0, 1)
			else
				GameCooltip:AddIcon ("Interface\\AddOns\\Details\\images\\classes_small", nil, nil, 14, 14, _unpack (_detalhes.class_coords [classe]))
			end
		end
	end

--> Pet
	local meus_pets = self.pets
	if (#meus_pets > 0) then --> teve ajudantes

		local quantidade = {} --> armazena a quantidade de pets iguais
		local totais = {} --> armazena o dano total de cada objeto

		for index, nome in _ipairs (meus_pets) do
			if (not quantidade [nome]) then
				quantidade [nome] = 1

				local my_self = instancia.showing[class_type]:PegarCombatente (nil, nome)
				if (my_self and my_self.dispell) then
					totais [#totais+1] = {nome, _math_floor (my_self.dispell)}
				end
			else
				quantidade [nome] = quantidade [nome]+1
			end
		end

		local added_logo = false

		_table_sort (totais, _detalhes.Sort2)

		local ismaximized = false
		if (keydown == "alt" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 5) then
			ismaximized = true
		end

		for index, _table in _ipairs (totais) do

			if (_table [2] > 0 and (index < 3 or ismaximized)) then

				if (not added_logo) then
					added_logo = true

					_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_PETS"], headerColor, #totais, [[Interface\COMMON\friendship-heart]], 0.21875, 0.78125, 0.09375, 0.6875)
					_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
				end

				local n = _table [1]:gsub (("%s%<.*"), "")
				GameCooltip:AddLine (n, _table [2] .. " (" .. _math_floor (_table [2]/meu_total*100) .. "%)")
				_detalhes:AddTooltipBackgroundStatusbar()
				GameCooltip:AddIcon ([[Interface\AddOns\Details\images\classes_small]], 1, 1, 14, 14, 0.25, 0.49609375, 0.75, 1)
			end
		end

	end

	return true
end

local UnitReaction = UnitReaction
local UnitDebuff = UnitDebuff

local function closeActiveAuras (key)
	local combat = _detalhes.tabela_vigente
	local spellKey = key .. "_spells"
	local total, groupTotal = 0, 0
	for _, actor in _ipairs (combat[class_type]._ActorTable) do
		local spells = actor[spellKey]
		if spells then
			for _, spell in _pairs (spells._ActorTable) do
				if spell.actived and spell.actived_at then
					local elapsed = _detalhes._tempo - spell.actived_at
					spell.uptime = spell.uptime + elapsed
					actor[key] = actor[key] + elapsed
					spell.actived, spell.actived_at = false, nil
					if key == "debuff_uptime" then
						spell.activedamt, spell.activeTargets = 0, nil
					end
				end
			end
			total = total + actor[key]
			if actor.grupo then groupTotal = groupTotal + actor[key] end
		end
	end
	combat.totals[class_type][key] = total
	combat.totals_grupo[class_type][key] = groupTotal
end

function _detalhes:CloseEnemyDebuffsUptime()
	local combat = _detalhes.tabela_vigente
	local misc_container = combat [4]._ActorTable

	for _, actor in _ipairs (misc_container) do
		if (actor.boss_debuff) then
			for target_name, target in _pairs (actor.debuff_uptime_targets) do
				if (target.actived and target.actived_at) then
					local elapsed = _detalhes._tempo - target.actived_at
					target.uptime = target.uptime + elapsed
					actor.debuff_uptime = actor.debuff_uptime + elapsed
					updateCounterTotals (combat, actor, "debuff_uptime", elapsed)
					target.actived = false
					target.activedamt = 0
					target.actived_at = nil
				end
			end
		end
	end

	return
end

function _detalhes:CatchRaidDebuffUptime (in_or_out) -- "DEBUFF_UPTIME_IN"

	if (in_or_out == "DEBUFF_UPTIME_OUT") then
		return closeActiveAuras ("debuff_uptime")
	end

	local cacheGetTime = GetTime()

	if (_IsInRaid()) then

		local checked = {}

		for raidIndex = 1, _GetNumGroupMembers() do

			local target = "raid"..raidIndex.."target"
			local his_target = _UnitGUID (target)

			if (his_target and not checked [his_target]) then
				local rect = UnitReaction (target, "player")
				if (rect and rect <= 4) then

					checked [his_target] = true

					for debuffIndex = 1, 41 do
						local name, _, _, _, _, _, _, unitCaster, _, _, spellid = UnitDebuff (target, debuffIndex)
						if (name and unitCaster) then
							local playerGUID = _UnitGUID (unitCaster)
							if (playerGUID) then

								local playerName, realmName = _UnitName (unitCaster)
								if (realmName and realmName ~= "") then
									playerName = playerName .. "-" .. realmName
								end

								_detalhes.parser:add_debuff_uptime (nil, cacheGetTime, playerGUID, playerName, 0x00000417, his_target, _UnitName (target), 0x842, spellid, name, in_or_out)
							end
						end
					end
				end
			end
		end

	elseif (_IsInGroup()) then

		local checked = {}

		for raidIndex = 1, GetNumSubgroupMembers() do
			local his_target = _UnitGUID ("party"..raidIndex.."target")
			local rect = UnitReaction ("party"..raidIndex.."target", "player")
			if (his_target and not checked [his_target] and rect and rect <= 4) then

				checked [his_target] = true

				for debuffIndex = 1, 40 do
					local name, _, _, _, _, _, _, unitCaster, _, _, spellid  = UnitDebuff ("party"..raidIndex.."target", debuffIndex)
					if (name and unitCaster) then
						local playerName, realmName = _UnitName (unitCaster)
						local playerGUID = _UnitGUID (unitCaster)
						if (playerGUID) then
							if (realmName and realmName ~= "") then
								playerName = playerName .. "-" .. realmName
							end

							_detalhes.parser:add_debuff_uptime (nil, cacheGetTime, playerGUID, playerName, 0x00000417, his_target, _UnitName ("party"..raidIndex.."target"), 0x842, spellid, name, in_or_out)
						end
					end
				end
			end
		end

		local his_target = _UnitGUID ("playertarget")
		local rect = UnitReaction ("playertarget", "player")
		if (his_target and not checked [his_target] and rect and rect <= 4) then
			for debuffIndex = 1, 40 do
				local name, _, _, _, _, _, _, unitCaster, _, _, spellid  = UnitDebuff ("playertarget", debuffIndex)
				if (name and unitCaster) then
					local playerName, realmName = _UnitName (unitCaster)
					local playerGUID = _UnitGUID (unitCaster)
					if (playerGUID) then
						if (realmName and realmName ~= "") then
							playerName = playerName .. "-" .. realmName
						end
						_detalhes.parser:add_debuff_uptime (nil, cacheGetTime, playerGUID, playerName, 0x00000417, his_target, _UnitName ("playertarget"), 0x842, spellid, name, in_or_out)
					end
				end
			end
		end

	else
		local his_target = _UnitGUID ("playertarget")
		if (his_target) then
			local reaction = UnitReaction ("playertarget", "player")
			if (reaction and reaction <= 4) then
				for debuffIndex = 1, 40 do
					local name, _, _, _, _, _, _, unitCaster, _, _, spellid  = UnitDebuff ("playertarget", debuffIndex)
					if (name and unitCaster) then
						local playerName, realmName = _UnitName (unitCaster)
						local playerGUID = _UnitGUID (unitCaster)
						if (playerGUID) then
							if (realmName and realmName ~= "") then
								playerName = playerName .. "-" .. realmName
							end
							_detalhes.parser:add_debuff_uptime (nil, cacheGetTime, playerGUID, playerName, 0x00000417, his_target, _UnitName ("playertarget"), 0x842, spellid, name, in_or_out)
						end
					end
				end
			end
		end
	end
end

--called from control on leave / enter combat
function _detalhes:CatchRaidBuffUptime (in_or_out)

	if in_or_out == "BUFF_UPTIME_OUT" then
		return closeActiveAuras ("buff_uptime")
	end

	if (_IsInRaid()) then

		local pot_usage = {}

		--> raid groups
		local cacheGetTime = GetTime()

		for raidIndex = 1, _GetNumGroupMembers() do
			local RaidIndex = "raid" .. raidIndex
			local playerGUID = _UnitGUID (RaidIndex)

			if (playerGUID) then

				local playerName, realmName = _UnitName (RaidIndex)
				if (realmName and realmName ~= "") then
					playerName = playerName .. "-" .. realmName
				end

				for buffIndex = 1, 41 do
					local name, _, _, _, _, _, _, unitCaster, _, _, spellid = _UnitAura (RaidIndex, buffIndex, nil, "HELPFUL")
					if (name and unitCaster and UnitExists (unitCaster) and UnitExists (RaidIndex) and UnitIsUnit (unitCaster, RaidIndex)) then
						_detalhes.parser:add_buff_uptime (nil, cacheGetTime, playerGUID, playerName, 0x00000514, playerGUID, playerName, 0x00000514, spellid, name, in_or_out)

						if (in_or_out == "BUFF_UPTIME_IN") then
							if (_detalhes.PotionList [spellid]) then
								pot_usage [playerName] = spellid
								--
							-- print(spellid,1423)
							end
						end
					end
				end
			end
		end

		if (in_or_out == "BUFF_UPTIME_IN") then
			local string_output = "pre-potion: " --> localize-me

			for playername, potspellid in _pairs (pot_usage) do
				local name, _, icon = _GetSpellInfo (potspellid)
				local _, class = UnitClass (playername)
				local class_color = ""
				if (class and RAID_CLASS_COLORS [class]) then
					class_color = RAID_CLASS_COLORS [class].colorStr
				end
				string_output = string_output .. _cstr ("|c%s%s|r |T%s:14:14:0:0:64:64:0:64:0:64|t ", class_color, playername, icon)
			end

			_detalhes.pre_pot_used = string_output
		end

	elseif (_IsInGroup()) then

		local pot_usage = {}
		local cacheGetTime = GetTime()

		--party members
		for groupIndex = 1, GetNumSubgroupMembers() do
			for buffIndex = 1, 41 do
				local name, _, _, _, _, _, _, unitCaster, _, _, spellid  = _UnitAura ("party"..groupIndex, buffIndex, nil, "HELPFUL")
				if (name and unitCaster and UnitExists (unitCaster) and UnitExists ("party" .. groupIndex) and UnitIsUnit (unitCaster, "party" .. groupIndex)) then

					local playerName, realmName = _UnitName ("party"..groupIndex)
					local playerGUID = _UnitGUID ("party"..groupIndex)

					if (playerGUID) then
						if (realmName and realmName ~= "") then
							playerName = playerName .. "-" .. realmName
						end

						if (in_or_out == "BUFF_UPTIME_IN") then
							if (_detalhes.PotionList [spellid]) then
								pot_usage [playerName] = spellid
								--
								-- print(spellid,1474)
							end
						end

						_detalhes.parser:add_buff_uptime (nil, cacheGetTime, playerGUID, playerName, 0x00000417, playerGUID, playerName, 0x00000417, spellid, name, in_or_out)
					end
				end
			end
		end

		--player it self
		for buffIndex = 1, 41 do
			local name, _, _, _, _, _, _, unitCaster, _, _, spellid  = _UnitAura ("player", buffIndex, nil, "HELPFUL")
			if (name and unitCaster and UnitExists (unitCaster) and UnitIsUnit (unitCaster, "player")) then
				local playerName = _UnitName ("player")
				local playerGUID = _UnitGUID ("player")
				if (playerGUID) then
					if (in_or_out == "BUFF_UPTIME_IN") then
						if (_detalhes.PotionList [spellid]) then
							--
							-- print(spellid,1496)
							pot_usage [playerName] = spellid
						end
					end

					_detalhes.parser:add_buff_uptime (nil, cacheGetTime, playerGUID, playerName, 0x00000417, playerGUID, playerName, 0x00000417, spellid, name, in_or_out)
				end
			end
		end

		if (in_or_out == "BUFF_UPTIME_IN") then
			local string_output = "pre-potion: "

			for playername, potspellid in _pairs (pot_usage) do
				local name, _, icon = _GetSpellInfo (potspellid)
				local _, class = UnitClass (playername)
				local class_color = ""
				if (class and RAID_CLASS_COLORS [class]) then
					class_color = RAID_CLASS_COLORS [class].colorStr
				end
				string_output = string_output .. _cstr ("|c%s%s|r |T%s:14:14:0:0:64:64:0:64:0:64|t ", class_color, playername, icon)
			end

			_detalhes.pre_pot_used = string_output
		end

	else

		local pot_usage = {}

		for buffIndex = 1, 41 do
			local name, _, _, _, _, _, _, unitCaster, _, _, spellid  = _UnitAura ("player", buffIndex, nil, "HELPFUL")
			if (name and unitCaster and UnitExists (unitCaster) and UnitIsUnit (unitCaster, "player")) then
				local playerName = _UnitName ("player")
				local playerGUID = _UnitGUID ("player")

				if (playerGUID) then
					if (in_or_out == "BUFF_UPTIME_IN") then
						if (_detalhes.PotionList [spellid]) then
							pot_usage [playerName] = spellid
							--
							-- print(spellid,1537)
						end
					end
					_detalhes.parser:add_buff_uptime (nil, GetTime(), playerGUID, playerName, 0x00000417, playerGUID, playerName, 0x00000417, spellid, name, in_or_out)
				end
			end
		end

		--[
		if (in_or_out == "BUFF_UPTIME_IN") then
			local string_output = "pre-potion: "
			for playername, potspellid in _pairs (pot_usage) do
				local name, _, icon = _GetSpellInfo (potspellid)
				local _, class = UnitClass (playername)
				local class_color = ""
				if (class and RAID_CLASS_COLORS [class]) then
					class_color = RAID_CLASS_COLORS [class].colorStr
				end
				string_output = string_output .. _cstr ("|c%s%s|r |T%s:14:14:0:0:64:64:0:64:0:64|t ", class_color, playername, icon)
			end

			_detalhes.pre_pot_used = string_output
		end

		--]]
		-- _detalhes:Msg (string_output)

	end
end

function atributo_misc:ToolTipDebuffUptime (instancia, numero, barra)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local minha_tabela = self.debuff_uptime_spells._ActorTable

--> habilidade usada para interromper
	local debuffs_usados = {}

	local _combat_time = instancia.showing:GetCombatTime()

	for _spellid, _tabela in _pairs (minha_tabela) do
		debuffs_usados [#debuffs_usados+1] = {_spellid, _math_min (_tabela.uptime, _combat_time)}
	end
	--_table_sort (debuffs_usados, Sort2Reverse)
	_table_sort (debuffs_usados, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELLS"], headerColor, #debuffs_usados, _detalhes.tooltip_spell_icon.file, unpack (_detalhes.tooltip_spell_icon.coords))
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	local icon_size = _detalhes.tooltip.icon_size
	local icon_border = _detalhes.tooltip.icon_border_texcoord

	if (#debuffs_usados > 0) then
		for i = 1, _math_min (30, #debuffs_usados) do
			local esta_habilidade = debuffs_usados[i]

			if (esta_habilidade[2] > 0) then
				local nome_magia, _, icone_magia = _GetSpellInfo (esta_habilidade[1])

				local minutos, segundos = _math_floor (esta_habilidade[2]/60), _math_floor (esta_habilidade[2]%60)
				if (minutos > 0) then
					GameCooltip:AddLine (nome_magia, _cstr ("%dm %ds (%.1f%%)", minutos, segundos, esta_habilidade[2] / _combat_time * 100))
					_detalhes:AddTooltipBackgroundStatusbar (false, esta_habilidade[2] / _combat_time * 100)
				else
					GameCooltip:AddLine (nome_magia, _cstr ("%ds (%.1f%%)", segundos, esta_habilidade[2] / _combat_time * 100))
					_detalhes:AddTooltipBackgroundStatusbar (false, esta_habilidade[2] / _combat_time * 100)
				end

				GameCooltip:AddIcon (icone_magia, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
			end
		end
	else
		GameCooltip:AddLine (Loc ["STRING_NO_SPELL"])
	end

	return true

end

function atributo_misc:ToolTipBuffUptime (instancia, numero, barra)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local minha_tabela = self.buff_uptime_spells._ActorTable

--> habilidade usada para interromper
	local buffs_usados = {}

	local _combat_time = instancia.showing:GetCombatTime()

	for _spellid, _tabela in _pairs (minha_tabela) do
		buffs_usados [#buffs_usados+1] = {_spellid, _tabela.uptime}
	end
	--_table_sort (buffs_usados, Sort2Reverse)
	_table_sort (buffs_usados, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELLS"], headerColor, #buffs_usados, _detalhes.tooltip_spell_icon.file, unpack (_detalhes.tooltip_spell_icon.coords))
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	local icon_size = _detalhes.tooltip.icon_size
	local icon_border = _detalhes.tooltip.icon_border_texcoord

	if (#buffs_usados > 0) then
		for i = 1, _math_min (30, #buffs_usados) do
			local esta_habilidade = buffs_usados[i]

			local percent = esta_habilidade[2] / _combat_time * 100

			if (esta_habilidade[2] > 0 and percent < 99.5) then
				local nome_magia, _, icone_magia = _GetSpellInfo (esta_habilidade[1])

				local minutos, segundos = _math_floor (esta_habilidade[2]/60), _math_floor (esta_habilidade[2]%60)
				if (esta_habilidade[2] >= _combat_time) then
					--GameCooltip:AddLine (nome_magia, minutos .. "m " .. segundos .. "s" .. " (" .. _cstr ("%.1f", esta_habilidade[2] / _combat_time * 100) .. "%)", nil, "gray", "gray")
					--GameCooltip:AddStatusBar (100, nil, 1, 0, 1, .3, false)
				elseif (minutos > 0) then
					GameCooltip:AddLine (nome_magia, _cstr ("%dm %ds (%.1f%%)", minutos, segundos, percent))
					_detalhes:AddTooltipBackgroundStatusbar (false, percent)
				else
					GameCooltip:AddLine (nome_magia, _cstr ("%ds (%.1f%%)", segundos, percent))
					_detalhes:AddTooltipBackgroundStatusbar (false, percent)
				end

				GameCooltip:AddIcon (icone_magia, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
			end
		end
	else
		GameCooltip:AddLine (Loc ["STRING_NO_SPELL"])
	end

	return true

end

function atributo_misc:ToolTipDefensiveCooldowns (instancia, numero, barra)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local meu_total = _math_floor (self ["cooldowns_defensive"])
	local minha_tabela = self.cooldowns_defensive_spells._ActorTable

--> spells
	local cooldowns_usados = {}

	for _spellid, _tabela in _pairs (minha_tabela) do
		cooldowns_usados [#cooldowns_usados+1] = {_spellid, _tabela.counter}
	end
	_table_sort (cooldowns_usados, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELLS"], headerColor, #cooldowns_usados, _detalhes.tooltip_spell_icon.file, unpack (_detalhes.tooltip_spell_icon.coords))
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	local icon_size = _detalhes.tooltip.icon_size
	local icon_border = _detalhes.tooltip.icon_border_texcoord
	local lineHeight = _detalhes.tooltip.line_height

	if (#cooldowns_usados > 0) then
		for i = 1, _math_min (25, #cooldowns_usados) do
			local esta_habilidade = cooldowns_usados[i]
			local nome_magia, _, icone_magia = _GetSpellInfo (esta_habilidade[1])
			GameCooltip:AddLine (nome_magia, esta_habilidade[2].." (".._cstr("%.1f", esta_habilidade[2]/meu_total*100).."%)")
			GameCooltip:AddIcon (icone_magia, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
			_detalhes:AddTooltipBackgroundStatusbar()
		end
	else
		GameCooltip:AddLine (Loc ["STRING_NO_SPELL"])
	end

--> targets
	local meus_alvos = self.cooldowns_defensive_targets
	local alvos = {}

	for target_name, amount in _pairs (meus_alvos) do
		alvos [#alvos+1] = {target_name, amount}
	end
	_table_sort (alvos, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_TARGETS"], headerColor, #alvos, _detalhes.tooltip_target_icon.file, unpack (_detalhes.tooltip_target_icon.coords))
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	if (#alvos > 0) then
		for i = 1, _math_min (25, #alvos) do
			GameCooltip:AddLine (_detalhes:GetOnlyName (alvos[i][1]) .. ": ", alvos[i][2], 1, "white", "white")
			_detalhes:AddTooltipBackgroundStatusbar()

			GameCooltip:AddIcon ("Interface\\Icons\\PALADIN_HOLY", nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)

			local targetActor = instancia.showing[4]:PegarCombatente (_, alvos[i][1])
			if (targetActor) then
				local classe = targetActor.classe
				if (not classe) then
					classe = "UNKNOW"
				end
				if (classe == "UNKNOW") then
					GameCooltip:AddIcon ("Interface\\LFGFRAME\\LFGROLE_BW", nil, nil, 14, 14, .25, .5, 0, 1)
				else
					local specID = _detalhes:GetSpec (alvos[i][1])
					if (specID) then
						local texture, l, r, t, b = _detalhes:GetSpecIcon (specID, false)
						GameCooltip:AddIcon (texture, 1, 1, lineHeight, lineHeight, l, r, t, b)
					else
						GameCooltip:AddIcon ("Interface\\AddOns\\Details\\images\\classes_small", nil, nil, 14, 14, _unpack (_detalhes.class_coords [classe]))
					end
				end
			end

		end
	end

	return true

end

function atributo_misc:ToolTipRess (instancia, numero, barra)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local meu_total = self ["ress"]
	local minha_tabela = self.ress_spells._ActorTable
	local lineHeight = _detalhes.tooltip.line_height
	local icon_border = _detalhes.tooltip.icon_border_texcoord

--> habilidade usada para interromper
	local meus_ress = {}

	for _spellid, _tabela in _pairs (minha_tabela) do
		meus_ress [#meus_ress+1] = {_spellid, _tabela.ress}
	end
	_table_sort (meus_ress, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELLS"], headerColor, #meus_ress, _detalhes.tooltip_spell_icon.file, unpack (_detalhes.tooltip_spell_icon.coords))
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	if (#meus_ress > 0) then
		for i = 1, _math_min (3, #meus_ress) do
			local esta_habilidade = meus_ress[i]
			local nome_magia, _, icone_magia = _GetSpellInfo (esta_habilidade[1])
			GameCooltip:AddLine (nome_magia, esta_habilidade[2] .. " (" .. _cstr ("%.1f", floor (esta_habilidade[2]) / floor (meu_total) * 100).."%)")
			GameCooltip:AddIcon (icone_magia, nil, nil, lineHeight, lineHeight, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
			_detalhes:AddTooltipBackgroundStatusbar()
		end
	else
		GameCooltip:AddLine (Loc ["STRING_NO_SPELL"])
	end

--> quem foi que o cara reviveu
	local meus_alvos = self.ress_targets
	local alvos = {}

	for target_name, amount in _pairs (meus_alvos) do
		alvos [#alvos+1] = {target_name, amount}
	end
	_table_sort (alvos, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_TARGETS"], headerColor, #alvos, _detalhes.tooltip_target_icon.file, unpack (_detalhes.tooltip_target_icon.coords))
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	if (#alvos > 0) then
		for i = 1, _math_min (3, #alvos) do
			GameCooltip:AddLine (alvos[i][1], alvos[i][2])
			_detalhes:AddTooltipBackgroundStatusbar()

			local targetActor = instancia.showing[4]:PegarCombatente (_, alvos[i][1])
			if (targetActor) then
				local classe = targetActor.classe
				if (not classe) then
					classe = "UNKNOW"
				end
				if (classe == "UNKNOW") then
					GameCooltip:AddIcon ("Interface\\LFGFRAME\\LFGROLE_BW", nil, nil, lineHeight, lineHeight, .25, .5, 0, 1)
				else
					local specID = _detalhes:GetSpec (alvos[i][1])
					if (specID) then
						local texture, l, r, t, b = _detalhes:GetSpecIcon (specID, false)
						GameCooltip:AddIcon (texture, 1, 1, lineHeight, lineHeight, l, r, t, b)
					else
						GameCooltip:AddIcon ("Interface\\AddOns\\Details\\images\\classes_small", nil, nil, lineHeight, lineHeight, _unpack (_detalhes.class_coords [classe]))
					end
				end
			end

		end
	end

	return true

end

function atributo_misc:ToolTipInterrupt (instancia, numero, barra,keydown)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local meu_total = _math_floor (self.interrupt)

	local icon_size = _detalhes.tooltip.icon_size
	local icon_border = _detalhes.tooltip.icon_border_texcoord

--> habilidade usada para interromper
	local meus_interrupts = collectActionSpells (self, instancia.showing, "interrupt_spells", "counter")

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELLS"], headerColor, #meus_interrupts, _detalhes.tooltip_spell_icon.file, unpack (_detalhes.tooltip_spell_icon.coords))
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	if (#meus_interrupts > 0) then
		for i = 1, _math_min (25, #meus_interrupts) do
			local esta_habilidade = meus_interrupts[i]
			local nome_magia, _, icone_magia = _GetSpellInfo (esta_habilidade[1])
			GameCooltip:AddLine (nome_magia, esta_habilidade[2].." (".._cstr("%.1f", esta_habilidade[2]/meu_total*100).."%)")
			GameCooltip:AddIcon (icone_magia, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
			_detalhes:AddTooltipBackgroundStatusbar()
		end
	else
		GameCooltip:AddLine (Loc ["STRING_NO_SPELL"])
	end

--> quais habilidades foram interrompidas
	local habilidades_interrompidas = {}

	for _spellid, amt in _pairs (self.interrompeu_oque) do
		habilidades_interrompidas [#habilidades_interrompidas+1] = {_spellid, amt}
	end
	_table_sort (habilidades_interrompidas, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELL_INTERRUPTED"] .. ":", headerColor, #habilidades_interrompidas, _detalhes.tooltip_target_icon.file, unpack (_detalhes.tooltip_target_icon.coords))
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

	if (#habilidades_interrompidas > 0) then
		for i = 1, _math_min (25, #habilidades_interrompidas) do
			local esta_habilidade = habilidades_interrompidas[i]
			local nome_magia, _, icone_magia = _GetSpellInfo (esta_habilidade[1])
			GameCooltip:AddLine (nome_magia, esta_habilidade[2].." (".._cstr("%.1f", esta_habilidade[2]/meu_total*100).."%)")
			GameCooltip:AddIcon (icone_magia, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
			_detalhes:AddTooltipBackgroundStatusbar()
		end
	end

--> Pet
	local meus_pets = self.pets
	if (#meus_pets > 0) then --> teve ajudantes

		local quantidade = {} --> armazena a quantidade de pets iguais
		local totais = {} --> armazena o dano total de cada objeto

		for index, nome in _ipairs (meus_pets) do
			if (not quantidade [nome]) then
				quantidade [nome] = 1

				local my_self = instancia.showing[class_type]:PegarCombatente (nil, nome)
				if (my_self and my_self.interrupt) then
					totais [#totais+1] = {nome, _math_floor (my_self.interrupt)}
				end
			else
				quantidade [nome] = quantidade [nome]+1
			end
		end

		local added_logo = false

		_table_sort (totais, _detalhes.Sort2)

		local ismaximized = false
		if (keydown == "alt" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 5) then
			ismaximized = true
		end

		for index, _table in _ipairs (totais) do

			if (_table [2] > 0 and (index < 3 or ismaximized)) then

				if (not added_logo) then
					added_logo = true

					_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_PETS"], headerColor, #totais, [[Interface\COMMON\friendship-heart]], 0.21875, 0.78125, 0.09375, 0.6875)
					_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
				end

				local n = _table [1]:gsub (("%s%<.*"), "")
				GameCooltip:AddLine (n, _table [2] .. " (" .. _math_floor (_table [2]/meu_total*100) .. "%)")
				_detalhes:AddTooltipBackgroundStatusbar()
				GameCooltip:AddIcon ([[Interface\AddOns\Details\images\classes_small]], 1, 1, 14, 14, 0.25, 0.49609375, 0.75, 1)
			end
		end

	end

	return true
end


--------------------------------------------- // JANELA DETALHES // ---------------------------------------------


local breakdown_keys = {
	[3] = {total = "interrupt", count = "counter", spells = "interrupt_spells", targets = "interrupt_targets", what = "interrompeu_oque"},
	[4] = {total = "dispell", count = "dispell", spells = "dispell_spells", targets = "dispell_targets", what = "dispell_oque"},
}

local function AddMiscSpells (rows, actor, keys, total, petName)
	local container = actor and actor [keys.spells]
	if (not container) then
		return
	end
	local suffix = petName and " (|cFFDDDDDD" .. petName:gsub (" <.*", "") .. "|r)"
	for spellid, spell in _pairs (container._ActorTable) do
		local count = spell [keys.count] or 0
		local name, _, icon = info.GetSpellInfo (spellid)
		rows [#rows+1] = {spellid, count, info.Percent (count, total), suffix and name .. suffix or name, icon, petName and actor}
	end
end

---------> DETALHES BIFURCA��O
function atributo_misc:MontaInfo()
	local keys = breakdown_keys [info.sub_atributo]
	if (not keys) then
		return
	end


	local meu_total = _math_floor (self [keys.total] or 0)

	if (not meu_total or meu_total <= 0) then
		return
	end

	local barras = info.barras1
	local instancia = info.instancia

	local meus_interrupts = {}

	AddMiscSpells (meus_interrupts, self, keys, meu_total)
	for _, petName in _ipairs (self.pets) do
		AddMiscSpells (meus_interrupts, instancia.showing (class_type, petName), keys, meu_total, petName)
	end

	_table_sort (meus_interrupts, _detalhes.Sort2)

	local amt = #meus_interrupts
	gump:JI_AtualizaContainerBarras (amt)

	local max_ = meus_interrupts [1] and meus_interrupts [1][2] or 0

	local barra
	for index, tabela in _ipairs (meus_interrupts) do

		barra = barras [index]

		if (not barra) then --> se a barra n�o existir, criar ela ent�o
			barra = gump:CriaNovaBarraInfo1 (instancia, index)

			barra.textura:SetStatusBarColor (1, 1, 1, 1) --> isso aqui � a parte da sele��o e descele��o
			barra.on_focus = false --> isso aqui � a parte da sele��o e descele��o
		end

		if (index == 1) then
			barra.textura:SetValue (100)
		else
			barra.textura:SetValue (info.Percent (tabela[2], max_)) --> muito mais rapido...
		end

		barra.texto_esquerdo:SetText (index..instancia.divisores.colocacao..tabela[4]) --seta o texto da esqueda
		barra.texto_direita:SetText (_cstr ("%s %s%.1f%%%s", tabela[2], instancia.divisores.abre, tabela[3], instancia.divisores.fecha)) --seta o texto da direita

		barra.icone:SetTexture (tabela[5])

		barra.minha_tabela = self --> grava o jogador na barrinho... � estranho pq todas as barras v�o ter o mesmo valor do jogador
		barra.show = tabela[1] --> grava o spellid na barra
		barra:Show() --> mostra a barra

		barra.other_actor = tabela[6]
		self:FocusLock (barra, barra.show)
	end

	--> Alvos do interrupt
	local meus_alvos = {}
	for target_name, amount in _pairs (self [keys.targets]) do
		meus_alvos [#meus_alvos+1] = {target_name, amount}
	end
	_table_sort (meus_alvos, _detalhes.Sort2)

	local amt_alvos = #meus_alvos
	if (amt_alvos < 1) then
		return
	end
	gump:JI_AtualizaContainerAlvos (amt_alvos)

	local max_alvos = meus_alvos[1][2]

	local barra
	for index, tabela in _ipairs (meus_alvos) do

		barra = info.barras2 [index]

		if (not barra) then
			barra = gump:CriaNovaBarraInfo2 (instancia, index)
			barra.textura:SetStatusBarColor (1, 1, 1, 1)
		end

		if (index == 1) then
			barra.textura:SetValue (100)
		else
			barra.textura:SetValue (tabela[2]/max_alvos*100)
		end

		barra.texto_esquerdo:SetText (index..instancia.divisores.colocacao..tabela[1]) --seta o texto da esqueda
		barra.texto_direita:SetText (_cstr ("%s %s%.1f%%%s", tabela[2], instancia.divisores.abre, tabela[2]/meu_total*100, instancia.divisores.fecha)) --seta o texto da direita

		info.UpdateTargetBar (barra, self, tabela[1])
	end

end

------ Detalhe Info Interrupt
function atributo_misc:MontaDetalhes (spellid, barra)
	local keys = breakdown_keys [info.sub_atributo]
	if (not keys) then
		return
	end


	for _, barra in _ipairs (info.barras3) do
		barra:Hide()
	end

	local container = (barra.other_actor or self) [keys.spells]
	local esta_magia = container and container._ActorTable [spellid]
	if (not esta_magia or not esta_magia [keys.what]) then
		return
	end

	--> icone direito superior
	local _, _, icone = info.GetSpellInfo (spellid)
	info.spell_icone:SetTexture (icone)

	local total = _math_floor (self [keys.total] or 0)



	local barras = info.barras3
	local instancia = info.instancia

	local habilidades_alvos = {}
	for spellid, amt in _pairs (esta_magia [keys.what]) do
		habilidades_alvos [#habilidades_alvos+1] = {spellid, amt}
	end
	_table_sort (habilidades_alvos, _detalhes.Sort2)
	local max_ = habilidades_alvos[1] and habilidades_alvos[1][2] or 0

	local barra
	for index, tabela in _ipairs (habilidades_alvos) do
		barra = barras [index]

		if (not barra) then --> se a barra n�o existir, criar ela ent�o
			barra = gump:CriaNovaBarraInfo3 (instancia, index)
			barra.textura:SetStatusBarColor (1, 1, 1, 1) --> isso aqui � a parte da sele��o e descele��o
		end

		if (index == 1) then
			barra.textura:SetValue (100)
		else
			barra.textura:SetValue (tabela[2]/max_*100) --> muito mais rapido...
		end

		local nome, _, icone = info.GetSpellInfo (tabela[1])

		barra.texto_esquerdo:SetText (index..instancia.divisores.colocacao..nome) --seta o texto da esqueda
		barra.texto_direita:SetText (_cstr ("%s %s%.1f%%%s", tabela[2], instancia.divisores.abre, info.Percent (tabela[2], total), instancia.divisores.fecha)) --seta o texto da direita

		barra.icone:SetTexture (icone)

		barra:Show() --> mostra a barra

		if (index == 15) then
			break
		end
	end

end

function atributo_misc:MontaTooltipAlvos (esta_barra, index, instancia)
	local keys = breakdown_keys [info.sub_atributo]
	if (not keys) then
		return false
	end
	local spells = info.GetTargetSpells (self, esta_barra.nome_inimigo, (instancia or info.instancia).showing, keys.spells)
	local title = info.sub_atributo == 3 and Loc ["STRING_SPELL_INTERRUPTED"] or Loc ["STRING_DISPELLED"]
	return info.AddTargetSpellLines (spells, esta_barra, index, title, _math_floor (self [keys.total] or 0))
end

--controla se o dps do jogador esta travado ou destravado
function atributo_misc:Iniciar (iniciar)
	return false --retorna se o dps esta aberto ou fechado para este jogador
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> core functions

	--> atualize a funcao de abreviacao
		function atributo_misc:UpdateSelectedToKFunction()
			TooltipMaximizedMethod = _detalhes.tooltip.maximize_method
			headerColor = _detalhes.tooltip.header_text_color
		end


function atributo_misc:subtract_total (combat_table)
	for _, key in _ipairs (sub_attribute_keys) do
		if self[key] then
			updateCounterTotals (combat_table, self, key, -_math_floor (self[key]))
		end
	end
end

local somar_keys = function (habilidade, habilidade_tabela1)
	for key, value in _pairs (habilidade) do
		if (_type (value) == "number") then
			if (key ~= "id" and key ~= "spellschool") then
				habilidade_tabela1 [key] = (habilidade_tabela1 [key] or 0) + value
			end
		end
	end
end
local somar_alvos = function (container1, container2)
	for target_name, amount in _pairs (container2) do
		container1 [target_name] = (container1 [target_name] or 0) + amount
	end
end
local somar_habilidades = function (container1, container2, what_key)
	for spellid, habilidade in _pairs (container2._ActorTable) do
		local habilidade_tabela1 = container1:PegaHabilidade (spellid, true, nil, false)
		somar_alvos (habilidade_tabela1.targets, habilidade.targets)
		somar_keys (habilidade, habilidade_tabela1)
		if (what_key and habilidade [what_key]) then
			local counts = habilidade_tabela1 [what_key] or {}
			habilidade_tabela1 [what_key] = counts
			somar_alvos (counts, habilidade [what_key])
		end
	end
end

local connect_counter = function (shadow, actor, host_combat, key)
	local what_key = counterEffects[key]
	local targets_key, spells_key = key .. "_targets", key .. "_spells"
	ensureCounter (shadow, key)
	-- GetOrderNumber adds a fractional tie-breaker to individual fights.
	local amount = _math_floor (actor[key])
	shadow[key] = (shadow[key] or 0) + amount
	updateCounterTotals (host_combat, actor, key, amount)

	somar_alvos (shadow [targets_key], actor [targets_key])
	somar_habilidades (shadow [spells_key], actor [spells_key], what_key)
	if (what_key and actor [what_key]) then
		somar_alvos (shadow [what_key], actor [what_key])
	end
end

function atributo_misc:r_connect_shadow (actor, no_refresh, combat_object)

	local host_combat = combat_object or _detalhes.tabela_overall

	--> criar uma shadow desse ator se ainda n�o tiver uma
	local overall_misc = host_combat [4]
	if (not actor.nome) then
		actor.nome = "unknown"
	end
	local shadow = overall_misc:GetShadowOf (actor)

	--> aplica a meta e indexes
	if (not no_refresh) then
		_detalhes.refresh:r_atributo_misc (actor, shadow)
	end

	--> pets (add unique pet names)
	for _, petName in _ipairs (actor.pets) do
		DetailsFramework.table.addunique (shadow.pets, petName)
	end

	if (actor.spell_cast) then
		if (not shadow.spell_cast) then
			shadow.spell_cast = {}
		end

		for spellid, amount in _pairs (actor.spell_cast) do
			shadow.spell_cast [spellid] = (shadow.spell_cast [spellid] or 0) + amount
		end
	end

	if (actor.cc_done) then
		if (not shadow.cc_done_targets) then
			shadow.cc_done = 0
			shadow.cc_done_targets = {}
			shadow.cc_done_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
		end

		shadow.cc_done = shadow.cc_done + _math_floor (actor.cc_done)

		somar_alvos (shadow.cc_done_targets, actor.cc_done_targets)
		somar_habilidades (shadow.cc_done_spells, actor.cc_done_spells)
	end

	if (actor.cooldowns_defensive) then
		connect_counter (shadow, actor, host_combat, "cooldowns_defensive")
	end

	if (actor.buff_uptime) then
		if (not shadow.buff_uptime_targets) then
			shadow.buff_uptime = 0
			shadow.buff_uptime_targets = {}
			shadow.buff_uptime_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
		end

		shadow.buff_uptime = shadow.buff_uptime + actor.buff_uptime
		updateCounterTotals (host_combat, actor, "buff_uptime", actor.buff_uptime)
		somar_alvos (shadow.buff_uptime_targets, actor.buff_uptime_targets)
		somar_habilidades (shadow.buff_uptime_spells, actor.buff_uptime_spells)
	end


	if (actor.debuff_uptime) then
		if (not shadow.debuff_uptime_targets) then
			shadow.debuff_uptime = 0
			if (actor.boss_debuff) then
				shadow.debuff_uptime_targets = {}
				shadow.boss_debuff = true
				shadow.damage_twin = actor.damage_twin
				shadow.spellschool = actor.spellschool
				shadow.damage_spellid = actor.damage_spellid
				shadow.debuff_uptime = 0
			else
				shadow.debuff_uptime_targets = {}
			end
			shadow.debuff_uptime_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
		end

		shadow.debuff_uptime = shadow.debuff_uptime + actor.debuff_uptime
		updateCounterTotals (host_combat, actor, "debuff_uptime", actor.debuff_uptime)

		for target_name, amount in _pairs (actor.debuff_uptime_targets) do
			if (_type (amount) == "table") then --> boss debuff
				local t = shadow.debuff_uptime_targets [target_name]
				if (not t) then
					shadow.debuff_uptime_targets [target_name] = atributo_misc:CreateBuffTargetObject()
					t = shadow.debuff_uptime_targets [target_name]
				end
				t.uptime = t.uptime + amount.uptime
				t.activedamt = t.activedamt + amount.activedamt
				t.refreshamt = t.refreshamt + amount.refreshamt
				t.appliedamt = t.appliedamt + amount.appliedamt
			else
				shadow.debuff_uptime_targets [target_name] = (shadow.debuff_uptime_targets [target_name] or 0) + amount
			end
		end

		somar_habilidades (shadow.debuff_uptime_spells, actor.debuff_uptime_spells)
	end

	if (actor.interrupt) then
		connect_counter (shadow, actor, host_combat, "interrupt")
	end
	if (actor.ress) then
		connect_counter (shadow, actor, host_combat, "ress")
	end
	if (actor.dispell) then
		connect_counter (shadow, actor, host_combat, "dispell")
	end
	if (actor.cc_break) then
		connect_counter (shadow, actor, host_combat, "cc_break")
	end

	return shadow

end

function atributo_misc:ColetarLixo (lastevent)
	return _detalhes:ColetarLixo (class_type, lastevent)
end

function _detalhes.refresh:r_atributo_misc (este_jogador, shadow)
	_setmetatable (este_jogador, _detalhes.atributo_misc)
	este_jogador.__index = _detalhes.atributo_misc

	-- Older snapshots could have a number without the corresponding containers.
	for _, key in _ipairs (sub_attribute_keys) do
		if key ~= "dead" and este_jogador[key] then
			ensureCounter (este_jogador, key)
		end
	end

	--> refresh spell cast
	if (este_jogador.spell_cast) then
		if (shadow and not shadow.spell_cast) then
			shadow.spell_cast = {}
		end
	end

	--> refresh cc done
	if (este_jogador.cc_done) then
		if (shadow and not shadow.cc_done_targets) then
			shadow.cc_done = 0
			shadow.cc_done_targets = {}
			shadow.cc_done_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
		end
		_detalhes.refresh:r_container_habilidades (este_jogador.cc_done_spells, shadow and shadow.cc_done_spells)
	end

	--> refresh interrupts
	if (este_jogador.interrupt_targets) then
		if (shadow and not shadow.interrupt_targets) then
			shadow.interrupt = 0
			shadow.interrupt_targets = {}
			shadow.interrupt_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
			shadow.interrompeu_oque = {}
		end
		_detalhes.refresh:r_container_habilidades (este_jogador.interrupt_spells, shadow and shadow.interrupt_spells)
	end

	--> refresh buff uptime
	if (este_jogador.buff_uptime_targets) then
		if (shadow and not shadow.buff_uptime_targets) then
			shadow.buff_uptime = 0
			shadow.buff_uptime_targets = {}
			shadow.buff_uptime_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
		end
		_detalhes.refresh:r_container_habilidades (este_jogador.buff_uptime_spells, shadow and shadow.buff_uptime_spells)
	end

	--> refresh buff uptime
	if (este_jogador.debuff_uptime_targets) then
		if (shadow and not shadow.debuff_uptime_targets) then
			shadow.debuff_uptime = 0
			if (este_jogador.boss_debuff) then
				shadow.debuff_uptime_targets = {}
				shadow.boss_debuff = true
				shadow.damage_twin = este_jogador.damage_twin
				shadow.spellschool = este_jogador.spellschool
				shadow.damage_spellid = este_jogador.damage_spellid
				shadow.debuff_uptime = 0
			else
				shadow.debuff_uptime_targets = {}
			end
			shadow.debuff_uptime_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
		end
		_detalhes.refresh:r_container_habilidades (este_jogador.debuff_uptime_spells, shadow and shadow.debuff_uptime_spells)
	end

	--> refresh cooldowns defensive
	if (este_jogador.cooldowns_defensive_targets) then
		if (shadow and not shadow.cooldowns_defensive_targets) then
			shadow.cooldowns_defensive = 0
			shadow.cooldowns_defensive_targets = {}
			shadow.cooldowns_defensive_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
		end
		_detalhes.refresh:r_container_habilidades (este_jogador.cooldowns_defensive_spells, shadow and shadow.cooldowns_defensive_spells)
	end

	--> refresh ressers
	if (este_jogador.ress_targets) then
		if (shadow and not shadow.ress_targets) then
			shadow.ress = 0
			shadow.ress_targets = {}
			shadow.ress_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
		end
		_detalhes.refresh:r_container_habilidades (este_jogador.ress_spells, shadow and shadow.ress_spells)
	end

	--> refresh dispells
	if (este_jogador.dispell_targets) then
		if (shadow and not shadow.dispell_targets) then
			shadow.dispell = 0
			shadow.dispell_targets = {}
			shadow.dispell_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS) --> cria o container das habilidades usadas para interromper
			shadow.dispell_oque = {}
		end
		_detalhes.refresh:r_container_habilidades (este_jogador.dispell_spells, shadow and shadow.dispell_spells)
	end

	--> refresh cc_breaks
	if (este_jogador.cc_break_targets) then
		if (shadow and not shadow.cc_break) then
			shadow.cc_break = 0
			shadow.cc_break_targets = {}
			shadow.cc_break_spells = container_habilidades:NovoContainer (_detalhes.container_type.CONTAINER_MISC_CLASS)
			shadow.cc_break_oque = {}
		end
		_detalhes.refresh:r_container_habilidades (este_jogador.cc_break_spells, shadow and shadow.cc_break_spells)
	end
end

function _detalhes.clear:c_atributo_misc (este_jogador)

	este_jogador.__index = nil
	este_jogador.shadow = nil
	este_jogador.links = nil
	este_jogador.minha_barra = nil

	if (este_jogador.cc_done_targets) then
		_detalhes.clear:c_container_habilidades (este_jogador.cc_done_spells)
	end

	if (este_jogador.interrupt_targets) then
		_detalhes.clear:c_container_habilidades (este_jogador.interrupt_spells)
	end

	if (este_jogador.cooldowns_defensive_targets) then
		_detalhes.clear:c_container_habilidades (este_jogador.cooldowns_defensive_spells)
	end

	if (este_jogador.buff_uptime_targets) then
		_detalhes.clear:c_container_habilidades (este_jogador.buff_uptime_spells)
	end

	if (este_jogador.debuff_uptime_targets) then
		_detalhes.clear:c_container_habilidades (este_jogador.debuff_uptime_spells)
	end

	if (este_jogador.ress_targets) then
		_detalhes.clear:c_container_habilidades (este_jogador.ress_spells)
	end

	if (este_jogador.cc_break_targets) then
		_detalhes.clear:c_container_habilidades (este_jogador.cc_break_spells)
	end

	if (este_jogador.dispell_targets) then
		_detalhes.clear:c_container_habilidades (este_jogador.dispell_spells)
	end

end


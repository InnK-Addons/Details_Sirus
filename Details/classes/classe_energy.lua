
--lua locals
local _cstr = string.format
local _math_floor = math.floor
local _table_sort = table.sort
local _setmetatable = setmetatable
local _ipairs = ipairs
local _pairs = pairs
local _unpack = unpack
local _type = type
--api locals
local _GetSpellInfo = _detalhes.GetSpellDisplayInfo
local GameTooltip = GameTooltip
local _IsInRaid = IsInRaid
local _IsInGroup = IsInGroup

local _string_replace = _detalhes.string.replace --details api

local _detalhes = 		_G._detalhes
local AceLocale = LibStub ("AceLocale-3.0")
local Loc = AceLocale:GetLocale ( "Details" )
local _

local gump = 			_detalhes.gump

local container_habilidades = 	_detalhes.container_habilidades
local atributo_energy =		_detalhes.atributo_energy

local container_energy = _detalhes.container_type.CONTAINER_ENERGY_CLASS

local modo_GROUP = _detalhes.modos.group

local class_type = _detalhes.atributos.e_energy


local ToKFunctions = _detalhes.ToKFunctions
local SelectedToKFunction = ToKFunctions [1]
local UsingCustomLeftText = false
local UsingCustomRightText = false

local FormatTooltipNumber = ToKFunctions [8]
local TooltipMaximizedMethod = 1

local headerColor = "yellow"

local actor_class_color_r, actor_class_color_g, actor_class_color_b

local info = _detalhes.janela_info
local keyName


function atributo_energy:NovaTabela (serial, nome, link)

	--> constructor

	local _new_energyActor = {

		last_event = 0,
		tipo = class_type,

		total = 0,
		passiveover = 0,
		received = 0,

		last_value = nil,

		pets = {},
		targets = {},
		spells = container_habilidades:NovoContainer (container_energy),
	}

	_setmetatable (_new_energyActor, atributo_energy)

	return _new_energyActor
end

-- Keep one actor per unit. The first resource retains the legacy layout.
-- Secondary resources can use the same spell and target without sharing totals.
function atributo_energy:GetPowerData (powerType, create)
	if not self.powertype and create then
		self.powertype = powerType
	end
	if self.powertype == powerType then
		return self
	end

	local data = self.otherPowers and self.otherPowers[powerType]
	if not data and create then
		data = {
			powertype = powerType,
			total = 0,
			received = 0,
			targets = {},
			spells = container_habilidades:NovoContainer (container_energy),
		}
		self.otherPowers = self.otherPowers or {}
		self.otherPowers[powerType] = data
	end
	return data
end

local power_table = {0, 1, 3, 6, 2, 12}
atributo_energy.power_types = power_table

local function sort_energy (a, b)
	if a.report_value == b.report_value then
		return a.nome < b.nome
	end
	return a.report_value > b.report_value
end

--> refresh function

function atributo_energy:RefreshWindow (instancia, tabela_do_combate, forcar, exportar)

	local showing = tabela_do_combate [class_type]

	if (#showing._ActorTable < 1) then --> n�o h� barras para mostrar
		return _detalhes:EsconderBarrasNaoUsadas (instancia, showing), "", 0, 0
	end

	local total = 0
	instancia.top = 0

	local sub_atributo = instancia.sub_atributo
	local conteudo = showing._ActorTable
	local amount = 0
	local modo = instancia.modo
	local power_type = power_table [sub_atributo]
	local field = "received"
	if _type (exportar) == "table" then
		field = exportar.key or field
		modo = exportar.modo or modo
	end

	-- Reports and bars read the same value from the sorted actor list.
	keyName = "report_value"
	for _, actor in _ipairs (conteudo) do
		local data = actor:GetPowerData (power_type)
		local value = data and data[field] or 0
		if value >= 1 and (modo ~= modo_GROUP or actor.grupo) then
			amount = amount + 1
			total = total + value
			actor.report_value = value
		else
			actor.report_value = 0
		end
	end
	_table_sort (conteudo, sort_energy)
	instancia.top = conteudo[1].report_value
	showing:remapear()

	if (exportar) then
		return total, keyName, instancia.top, amount
	end

	if (amount < 1) then --> n�o h� barras para mostrar
		instancia:EsconderScrollBar()
		return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh
	end

	instancia:AtualizarScrollBar (amount)

	local qual_barra = 1
	local barras_container = instancia.barras
	local percentage_type = instancia.row_info.percent_type
	local bars_show_data = instancia.row_info.textR_show_data
	local bars_brackets = instancia:GetBarBracket()
	local bars_separator = instancia:GetBarSeparator()
	local baseframe = instancia.baseframe

	local use_animations = _detalhes.is_using_row_animations and (not baseframe.isStretching and not forcar and not baseframe.isResizing)

	if (total == 0) then
		total = 0.00000001
	end

	local myPos
	local following = instancia.following.enabled

	if (following) then
		myPos = showing._NameIndexTable [_detalhes.playername]
		if myPos and myPos > amount then
			myPos = nil
		end
	end

	local combat_time = instancia.showing:GetCombatTime()
	UsingCustomLeftText = instancia.row_info.textL_enable_custom_text
	UsingCustomRightText = instancia.row_info.textR_enable_custom_text

	local use_total_bar = false
	if (instancia.total_bar.enabled) then
		use_total_bar = true

		if (instancia.total_bar.only_in_group and (not _IsInGroup() and not _IsInRaid())) then
			use_total_bar = false
		end
	end

	if (instancia.bars_sort_direction == 1) then --top to bottom

		if (use_total_bar and instancia.barraS[1] == 1) then

			qual_barra = 2
			local iter_last = _detalhes:ShowTotalBar (instancia, total, combat_time)

			if (following and myPos and myPos > instancia.rows_fit_in_window and instancia.barraS[2] < myPos) then
				for i = instancia.barraS[1], iter_last-1, 1 do --> vai atualizar s� o range que esta sendo mostrado
					conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
					qual_barra = qual_barra+1
				end

				conteudo[myPos]:AtualizaBarra (instancia, barras_container, qual_barra, myPos, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
				qual_barra = qual_barra+1
			else
				for i = instancia.barraS[1], iter_last, 1 do --> vai atualizar s� o range que esta sendo mostrado
					conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
					qual_barra = qual_barra+1
				end
			end

		else
			if (following and myPos and myPos > instancia.rows_fit_in_window and instancia.barraS[2] < myPos) then
				for i = instancia.barraS[1], instancia.barraS[2]-1, 1 do --> vai atualizar s� o range que esta sendo mostrado
					conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
					qual_barra = qual_barra+1
				end

				conteudo[myPos]:AtualizaBarra (instancia, barras_container, qual_barra, myPos, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
				qual_barra = qual_barra+1
			else
				for i = instancia.barraS[1], instancia.barraS[2], 1 do --> vai atualizar s� o range que esta sendo mostrado
					conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
					qual_barra = qual_barra+1
				end
			end
		end

	elseif (instancia.bars_sort_direction == 2) then --bottom to top

		if (use_total_bar and instancia.barraS[1] == 1) then

			qual_barra = 2
			local iter_last = _detalhes:ShowTotalBar (instancia, total, combat_time)

			if (following and myPos and myPos > instancia.rows_fit_in_window and instancia.barraS[2] < myPos) then
				for i = iter_last-1, instancia.barraS[1], -1 do --> vai atualizar s� o range que esta sendo mostrado
					conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
					qual_barra = qual_barra+1
				end

				conteudo[myPos]:AtualizaBarra (instancia, barras_container, qual_barra, myPos, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
				qual_barra = qual_barra+1
			else
				for i = iter_last, instancia.barraS[1], -1 do --> vai atualizar s� o range que esta sendo mostrado
					conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
					qual_barra = qual_barra+1
				end
			end
		else
			if (following and myPos and myPos > instancia.rows_fit_in_window and instancia.barraS[2] < myPos) then
				for i = instancia.barraS[2]-1, instancia.barraS[1], -1 do --> vai atualizar s� o range que esta sendo mostrado
					conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
					qual_barra = qual_barra+1
				end

				conteudo[myPos]:AtualizaBarra (instancia, barras_container, qual_barra, myPos, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
				qual_barra = qual_barra+1
			else
				for i = instancia.barraS[2], instancia.barraS[1], -1 do --> vai atualizar s� o range que esta sendo mostrado
					conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator) --> inst�ncia, index, total, valor da 1� barra
					qual_barra = qual_barra+1
				end
			end
		end

	end

	if (use_animations) then
		instancia:fazer_animacoes (qual_barra-1)
	end

	if (forcar) then
		if (instancia.modo == 2) then --> group
			for i = qual_barra, instancia.rows_fit_in_window  do
				gump:Fade (instancia.barras [i], "in", 0.3)
			end
		end
	end

	return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh

end

function atributo_energy:AtualizaBarra (instancia, barras_container, qual_barra, lugar, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)

	local esta_barra = barras_container [qual_barra] --> pega a refer�ncia da barra na janela

	if (not esta_barra) then
		return
	end

	local tabela_anterior = esta_barra.minha_tabela

	esta_barra.minha_tabela = self
	esta_barra.colocacao = lugar

	self.minha_barra = esta_barra
	self.colocacao = lugar

	local esta_e_energy_total = self [keyName] --> total de dano que este jogador deu
	local instancia_top = instancia.top

--	local porcentagem = esta_e_energy_total / total * 100
	local porcentagem
	if (percentage_type == 1) then
		porcentagem = _cstr ("%.1f", esta_e_energy_total / total * 100)
	elseif (percentage_type == 2) then
		porcentagem = _cstr ("%.1f", esta_e_energy_total / instancia_top * 100)
	end

	local esta_porcentagem = _math_floor ((esta_e_energy_total/instancia_top) * 100)

	local formated_energy = SelectedToKFunction (_, esta_e_energy_total)

	if (not bars_show_data [1]) then
		formated_energy = ""
	end
	if (not bars_show_data [3] or not porcentagem) then
		porcentagem = ""
	else
		porcentagem = porcentagem .. "%"
	end

	local rightText = formated_energy
	if porcentagem ~= "" then
		rightText = rightText .. bars_brackets[1] .. porcentagem .. bars_brackets[2]
	end
	if (UsingCustomRightText) then
		esta_barra.texto_direita:SetText (_string_replace (instancia.row_info.textR_custom_text, formated_energy, "", porcentagem, self, instancia.showing, instancia, rightText))
	else
		esta_barra.texto_direita:SetText (rightText)
	end

	if (esta_barra.mouse_over and not instancia.baseframe.isMoving) then --> precisa atualizar o tooltip
		gump:UpdateTooltip (qual_barra, esta_barra, instancia)
	end

	actor_class_color_r, actor_class_color_g, actor_class_color_b = self:GetBarColor()

	return self:RefreshBarra2 (esta_barra, instancia, tabela_anterior, forcar, esta_porcentagem, qual_barra, barras_container, use_animations)
end

atributo_energy.RefreshBarra2 = _detalhes.RefreshBarra2

function atributo_energy:RefreshBarra (esta_barra, instancia, from_resize)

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


function atributo_energy:ToolTip(instancia, numero, barra, keydown)
	return self:ToolTipRegenRecebido (instancia, numero, barra, keydown)
end

--> tooltip locals
local r, g, b
local barAlha = .6

local energy_tooltips_table = {}
local energy_tooltips_hash = {}

local reset_tooltips_table = function()
	for i = 1, #energy_tooltips_table do
		local t = energy_tooltips_table [i]
		t[1], t[2], t[3] = "", 0, ""
	end

	for k, v in _pairs (energy_tooltips_hash) do
		energy_tooltips_hash [k] = nil
	end
end

function atributo_energy:ToolTipRegenRecebido (instancia, numero, barra, keydown)

	reset_tooltips_table()

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local tabela_do_combate = instancia.showing
	local container = tabela_do_combate [class_type]
	local selected = self:GetPowerData (power_table[instancia.sub_atributo])
	if not selected or selected.received <= 0 then return end
	local total_regenerado = selected.received
	local name = self.nome

	--> spells:
	local i = 1

	for index, actor in _ipairs (container._ActorTable) do
		local data = actor:GetPowerData (selected.powertype)
		if data then

			for spellid, spell in _pairs (data.spells._ActorTable) do
				local on_self = spell.targets [name]
				if (on_self) then
					local already_tracked = energy_tooltips_hash [spellid]
					if (already_tracked) then
						local t = energy_tooltips_table [already_tracked]
						t[2] = t[2] + on_self
					else
						local t = energy_tooltips_table [i]
						if (not t) then
							energy_tooltips_table [i] = {}
							t = energy_tooltips_table [i]
						end
						t[1], t[2], t[3] = spellid, on_self, ""
						energy_tooltips_hash [spellid] = i
						i = i + 1
					end
				end
			end

		end
	end

	i = i - 1
	_table_sort (energy_tooltips_table, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELLS"], headerColor, i, [[Interface\HELPFRAME\ReportLagIcon-Spells]], 0.21875, 0.78125, 0.21875, 0.78125)

	local ismaximized = false
	if (keydown == "shift" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 3) then
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)
		_detalhes:AddTooltipHeaderStatusbar (r, g, b, 1)
		ismaximized = true
	else
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay1)
		_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
	end

	local max = i
	if (max > 3) then
		max = 3
	end

	if (ismaximized) then
		max = 99
	end

	local icon_size = _detalhes.tooltip.icon_size
	local icon_border = _detalhes.tooltip.icon_border_texcoord

	for o = 1, math.min (i, max) do
		local spell = energy_tooltips_table [o]

		if (spell [2] < 1) then
			break
		end

		local nome_magia, _, icone_magia = _GetSpellInfo (spell [1])
		GameCooltip:AddLine (nome_magia, FormatTooltipNumber (_,  spell [2]).." (".._cstr("%.1f", (spell [2]/total_regenerado) * 100).."%)")
		GameCooltip:AddIcon (icone_magia, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
		_detalhes:AddTooltipBackgroundStatusbar (false, spell [2] / energy_tooltips_table [1][2] * 100)
	end

	--> players
	reset_tooltips_table()
	i = 1

	for index, actor in _ipairs (container._ActorTable) do
		local data = actor:GetPowerData (selected.powertype)
		if data then

			local on_self = data.targets [name]
			if (on_self) then
				local t = energy_tooltips_table [i]
				if (not t) then
					energy_tooltips_table [i] = {}
					t = energy_tooltips_table [i]
				end
				t[1], t[2], t[3] = actor.nome, on_self, actor.classe
				i = i + 1
			end

		end
	end

	i = i - 1
	_table_sort (energy_tooltips_table, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_PLAYERS"], headerColor, i, [[Interface\HELPFRAME\HelpIcon-HotIssues]], 0.21875, 0.78125, 0.21875, 0.78125)

	local ismaximized = false
	if (keydown == "ctrl" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 4) then
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_ctrl]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)
		_detalhes:AddTooltipHeaderStatusbar (r, g, b, 1)
		ismaximized = true
	else
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_ctrl]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay1)
		_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
	end

	max = i
	if (max > 3) then
		max = 3
	end

	if (ismaximized) then
		max = 99
	end

	for o = 1, math.min (i, max) do

		local source = energy_tooltips_table [o]

		if (source [2] < 1) then
			break
		end

		GameCooltip:AddLine (source [1], FormatTooltipNumber (_,  source [2]).." (".._cstr("%.1f", (source [2] / total_regenerado) * 100).."%)")
		_detalhes:AddTooltipBackgroundStatusbar()

		local classe = source [3]
		if (not classe) then
			classe = "UNKNOW"
		end
		if (classe == "UNKNOW") then
			GameCooltip:AddIcon ("Interface\\LFGFRAME\\LFGROLE_BW", nil, nil, icon_size.W, icon_size.H, .25, .5, 0, 1)
		else
			GameCooltip:AddIcon ("Interface\\AddOns\\Details\\images\\classes_small", nil, nil, icon_size.W, icon_size.H, _unpack (_detalhes.class_coords [classe]))
		end

	end

	--> player generators
	local allGeneratorSpells = {}
	local allGenerated = 0
	for spellid, spellObject in _pairs (self.spells._ActorTable) do
		allGeneratorSpells[#allGeneratorSpells+1] = {spellObject, spellObject.total}
		allGenerated = allGenerated + spellObject.total
	end

	table.sort (allGeneratorSpells, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (self.nome .. " Generators", headerColor, #allGeneratorSpells, [[Interface\HELPFRAME\HelpIcon-HotIssues]], 0.21875, 0.78125, 0.21875, 0.78125)
	_detalhes:AddTooltipHeaderStatusbar (r, g, b, 1)

	for i = 1, #allGeneratorSpells do
		local thisGenerator = allGeneratorSpells [i]
		local spellName, _, spellIcon = GetSpellInfo (thisGenerator[1].id)
		GameCooltip:AddLine (spellName, FormatTooltipNumber (_,  thisGenerator[2]) .. " (" .. _cstr ("%.1f", (thisGenerator[2] / allGenerated) * 100).."%)")
		GameCooltip:AddIcon (spellIcon, nil, nil, icon_size.W, icon_size.H, .1, .9, .1, .9)
		_detalhes:AddTooltipBackgroundStatusbar()
	end

	return true
end

--------------------------------------------- // JANELA DETALHES // ---------------------------------------------

---------> DETALHES BIFURCA��O
function atributo_energy:MontaInfo()
	if (info.sub_atributo <= 4) then
		return self:MontaInfoRegenRecebido()
	end
end

---------> DETALHES bloco da direita BIFURCA��O
function atributo_energy:MontaDetalhes (spellid, barra)
	if (info.sub_atributo <= 4) then
		return self:MontaDetalhesRegenRecebido (spellid, barra)
	end
end

function atributo_energy:MontaInfoRegenRecebido()

	reset_tooltips_table()

	local barras = info.barras1

	local instancia = info.instancia

	local tabela_do_combate = instancia.showing
	local container = tabela_do_combate [class_type]

	local selected = self:GetPowerData (power_table[instancia.sub_atributo])
	if not selected or selected.received <= 0 then return end
	local total_regenerado = selected.received
	local my_name = self.nome

	--> spells:
	local i = 1

	for index, actor in _ipairs (container._ActorTable) do
		local data = actor:GetPowerData (selected.powertype)
		if data then

			for spellid, spell in _pairs (data.spells._ActorTable) do
				local on_self = spell.targets [my_name]

				if (on_self) then
					local already_tracked = energy_tooltips_hash [spellid]
					if (already_tracked) then
						local t = energy_tooltips_table [already_tracked]
						t[2] = t[2] + on_self
					else
						local t = energy_tooltips_table [i]
						if (not t) then
							energy_tooltips_table [i] = {}
							t = energy_tooltips_table [i]
						end
						t[1], t[2], t[3] = spellid, on_self, ""
						energy_tooltips_hash [spellid] = i
						i = i + 1
					end
				end
			end

		end
	end

	i = i - 1
	_table_sort (energy_tooltips_table, _detalhes.Sort2)


	local amt = i

	if (amt < 1) then
		return true
	end

	gump:JI_AtualizaContainerBarras (amt)
	local max_ = energy_tooltips_table [1][2]

	for index, tabela in _ipairs (energy_tooltips_table) do

		if (tabela [2] < 1) then
			break
		end

		local barra = barras [index]

		if (not barra) then
			barra = gump:CriaNovaBarraInfo1 (instancia, index)
			barra.textura:SetStatusBarColor (1, 1, 1, 1)
			barra.on_focus = false
		end

		local spellname, _, spellicon = info.GetSpellInfo (tabela [1])
		local percent = info.Percent (tabela [2], total_regenerado)

		self:UpdadeInfoBar (barra, index, tabela[1], spellname, tabela[2], _detalhes:comma_value (tabela[2]), max_, percent, spellicon)

	end

	--> players:

	reset_tooltips_table()
	i = 1

	for index, actor in _ipairs (container._ActorTable) do
		local data = actor:GetPowerData (selected.powertype)
		if data then

			local on_self = data.targets [my_name]
			if (on_self) then
				local t = energy_tooltips_table [i]
				if (not t) then
					energy_tooltips_table [i] = {}
					t = energy_tooltips_table [i]
				end
				t[1], t[2], t[3] = actor.nome, on_self, actor.classe
				i = i + 1
			end

		end
	end

	i = i - 1
	_table_sort (energy_tooltips_table, _detalhes.Sort2)

	local amt_fontes = i
	gump:JI_AtualizaContainerAlvos (amt_fontes)

	local max_fontes = energy_tooltips_table[1][2]

	local barra
	for index, tabela in _ipairs (energy_tooltips_table) do

		if (tabela [2] < 1) then
			break
		end

		barra = info.barras2 [index]

		if (not barra) then
			barra = gump:CriaNovaBarraInfo2 (instancia, index)
			barra.textura:SetStatusBarColor (1, 1, 1, 1)
		end

		if (index == 1) then
			barra.textura:SetValue (100)
		else
			barra.textura:SetValue (tabela[2]/max_fontes*100)
		end

		barra.texto_esquerdo:SetText (index..instancia.divisores.colocacao..tabela[1])
		barra.texto_direita:SetText (_cstr ("%s (%.1f%%)", _detalhes:comma_value (tabela[2]), info.Percent (tabela[2], total_regenerado)))
		info.UpdateTargetBar (barra, self, tabela[1])
	end

end

function atributo_energy:MontaDetalhesRegenRecebido (nome, barra)

	for _, barra in _ipairs (info.barras3) do
		barra:Hide()
	end

	local sources = {}

	local barras = info.barras3
	local instancia = info.instancia

	local tabela_do_combate = info.instancia.showing
	local container = tabela_do_combate [class_type]

	local selected = self:GetPowerData (power_table[instancia.sub_atributo])
	if not selected or selected.received <= 0 then return end
	local total_regenerado = selected.received

	local spellid = nome
	local who_name = self.nome

	--> who is regenerating with the spell -> nome

	for index, actor in _ipairs (container._ActorTable) do
		local data = actor:GetPowerData (selected.powertype)
		if data then
			local spell = data.spells._ActorTable [spellid]
			if (spell) then
				local on_self = spell.targets [who_name]
				if (on_self) then
					sources [#sources+1] = {actor.nome, on_self, actor.classe}
				end
			end
		end
	end

	_table_sort (sources, _detalhes.Sort2)
	local max_ = sources [1] and sources [1][2] or 0

	local barra
	for index, tabela in _ipairs (sources) do

		if (tabela [2] < 1) then
			break
		end

		barra = barras [index]

		if (not barra) then --> se a barra n�o existir, criar ela ent�o
			barra = gump:CriaNovaBarraInfo3 (instancia, index)
			barra.textura:SetStatusBarColor (1, 1, 1, 1)
		end

		if (index == 1) then
			barra.textura:SetValue (100)
		else
			barra.textura:SetValue (tabela[2] / max_ * 100)
		end

		barra.texto_esquerdo:SetText (index .. "." .. tabela [1])
		barra.texto_direita:SetText (_detalhes:comma_value (tabela[2]) .." (" .. _cstr("%.1f", info.Percent (tabela[2], total_regenerado)) .."%)")

		local color = _detalhes.class_colors [tabela[3]]
		if (color) then
			barra.textura:SetStatusBarColor (_unpack (color))
		else
			barra.textura:SetStatusBarColor (1, 1, 1, 1)
		end
		barra.icone:SetTexture ("Interface\\AddOns\\Details\\images\\classes_small")

		barra.icone:SetTexCoord (_unpack (_detalhes.class_coords [tabela[3]] or _detalhes.class_coords.UNKNOW))

		barra:Show() --> mostra a barra

		if (index == 15) then
			break
		end
	end
end

function atributo_energy:MontaTooltipAlvos (esta_barra, index)
	local actor = info.instancia.showing (class_type, esta_barra.nome_inimigo)
	local powerType = power_table[info.instancia.sub_atributo]
	local selected = self:GetPowerData (powerType)
	local source = actor and actor:GetPowerData (powerType)
	if not source or not selected or selected.received <= 0 then return false end
	local spells = info.GetTargetSpells (source, self.nome)
	for _, spell in _ipairs (spells) do
		local name, _, icon = info.GetSpellInfo (spell[1])
		GameTooltip:AddDoubleLine (name .. ": ", _cstr ("%s (%.1f%%)", _detalhes:comma_value (spell[2]), info.Percent (spell[2], selected.received)), 1, 1, 1, 1, 1, 1)
		GameTooltip:AddTexture (icon)
	end
	return #spells > 0
end


--controla se o dps do jogador esta travado ou destravado
function atributo_energy:Iniciar (iniciar)
	return false --retorna se o dps esta aberto ou fechado para este jogador
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> core functions

	--> atualize a funcao de abreviacao
		function atributo_energy:UpdateSelectedToKFunction()
			SelectedToKFunction = ToKFunctions [_detalhes.ps_abbreviation]
			FormatTooltipNumber = ToKFunctions [_detalhes.tooltip.abbreviation]
			TooltipMaximizedMethod = _detalhes.tooltip.maximize_method
			headerColor = _detalhes.tooltip.header_text_color
		end

local function update_totals (combat, actor, data, sign)
	local powerType = data.powertype
	if not powerType or actor.owner or actor.ownerName then
		return
	end
	local amount = sign * (data.total + (data.cloud_received or 0))
	local totals = combat.totals[class_type]
	totals[powerType] = (totals[powerType] or 0) + amount
	if actor.grupo then
		local groupTotals = combat.totals_grupo[class_type]
		groupTotals[powerType] = (groupTotals[powerType] or 0) + amount
	end
end

-- Group snapshots contain cumulative receipts, with no spell or source attribution.
function atributo_energy:SetCloudReceived (combat, powerType, value)
	local data = self:GetPowerData (powerType, true)
	local delta = value - data.received
	if delta <= 0 then return end
	data.received = value
	data.cloud_received = (data.cloud_received or 0) + delta
	local totals, groupTotals = combat.totals[class_type], combat.totals_grupo[class_type]
	totals[powerType] = (totals[powerType] or 0) + delta
	if self.grupo then
		groupTotals[powerType] = (groupTotals[powerType] or 0) + delta
	end
end

function atributo_energy:subtract_total (combat)
	update_totals (combat, self, self, -1)
	if self.otherPowers then
		for _, data in _pairs (self.otherPowers) do
			update_totals (combat, self, data, -1)
		end
	end
end

local function merge_power (combat, shadow, actor, data)
	if not data.powertype then return end
	local destination = shadow:GetPowerData (data.powertype, true)
	destination.total = destination.total + data.total
	destination.received = destination.received + data.received
	if data.cloud_received then
		destination.cloud_received = (destination.cloud_received or 0) + data.cloud_received
	end
	update_totals (combat, actor, data, 1)
	for name, amount in _pairs (data.targets) do
		destination.targets[name] = (destination.targets[name] or 0) + amount
	end
	for spellid, spell in _pairs (data.spells._ActorTable) do
		local destSpell = destination.spells:PegaHabilidade (spellid, true, "SPELL_ENERGIZE", false)
		_detalhes.habilidade_e_energy.Merge (destSpell, spell)
	end
end

function atributo_energy:r_connect_shadow (actor, no_refresh, combat_object)
	local host_combat = combat_object or _detalhes.tabela_overall
	local shadow = host_combat[class_type]:GetShadowOf (actor)
	if not no_refresh then
		_detalhes.refresh:r_atributo_energy (actor)
	end
	for _, petName in _ipairs (actor.pets) do
		DetailsFramework.table.addunique (shadow.pets, petName)
	end

	merge_power (host_combat, shadow, actor, actor)
	if actor.otherPowers then
		for _, data in _pairs (actor.otherPowers) do
			merge_power (host_combat, shadow, actor, data)
		end
	end
	return shadow
end

function atributo_energy:ColetarLixo (lastevent)
	return _detalhes:ColetarLixo (class_type, lastevent)
end

function _detalhes.refresh:r_atributo_energy (este_jogador, shadow)
	_setmetatable (este_jogador, _detalhes.atributo_energy)
	este_jogador.__index = _detalhes.atributo_energy

	_detalhes.refresh:r_container_habilidades (este_jogador.spells)
	if este_jogador.otherPowers then
		for _, data in _pairs (este_jogador.otherPowers) do
			_detalhes.refresh:r_container_habilidades (data.spells)
		end
	end
end

function _detalhes.clear:c_atributo_energy (este_jogador)
	este_jogador.__index = nil
	este_jogador.shadow = nil
	este_jogador.links = nil
	este_jogador.minha_barra = nil

	este_jogador.report_value = nil
	_detalhes.clear:c_container_habilidades (este_jogador.spells)
	if este_jogador.otherPowers then
		for _, data in _pairs (este_jogador.otherPowers) do
			_detalhes.clear:c_container_habilidades (data.spells)
		end
	end
end


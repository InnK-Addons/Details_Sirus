--errors ~pet

local _detalhes = 		_G._detalhes
local Loc = LibStub ("AceLocale-3.0"):GetLocale ( "Details" )
local SharedMedia = LibStub:GetLibrary("LibSharedMedia-3.0")

local gump = 			_detalhes.gump
local _
--lua locals
--local _string_len = string.len
local _math_floor = math.floor
local _ipairs = ipairs
local _pairs = pairs
local _type = type
local _table_sort = table.sort
--api locals
local _CreateFrame = CreateFrame
local _GetCursorPosition = GetCursorPosition
local _unpack = unpack

local sub_atributos = _detalhes.sub_atributos

local info = _detalhes.janela_info
local container3_bars_pointFunc

local SummaryWidgets = {}
local IconTexCoord = {5/64, 59/64, 5/64, 59/64}

local CONST_BAR_HEIGHT = 20
local CONST_TARGET_HEIGHT = 18

local PLAYER_DETAILS_WINDOW_WIDTH = 890
local PLAYER_DETAILS_WINDOW_HEIGHT = 574

local PLAYER_DETAILS_STATUSBAR_HEIGHT = 20
local PLAYER_DETAILS_STATUSBAR_ALPHA = 1

local containerSettings = {
	spells = {
		width = 419,
		height = 290,
		point = {"TOPLEFT", DetailsPlayerDetailsWindow, "TOPLEFT", 2, -76},
		scrollHeight = 264,
	},
	targets = {
		width = 418,
		height = 150,
		point = {"BOTTOMLEFT", DetailsPlayerDetailsWindow, "BOTTOMLEFT", 2, 6 + PLAYER_DETAILS_STATUSBAR_HEIGHT},
	},
}

local spellInfoSettings = {
	width = 430,
	amount = 6,
}

_detalhes.player_details_tabs = {}
info.currentTabsInUse =  {}

local _GetSpellInfo = _detalhes.GetSpellDisplayInfo

info.GetSpellInfo = _GetSpellInfo

function info.GetActorTime (actor, instance, combatTime)
	local overall = instance and instance.segmento == -1
	local capture = _detalhes.capture_real
	local paused = (actor.tipo == 1 and not capture.damage) or (actor.tipo == 2 and not capture.heal and not capture.aura)
	if overall or paused or not actor.Tempo or (_detalhes.time_type == 2 and actor.grupo) then
		local elapsed = combatTime or (instance and instance.showing and instance.showing:GetCombatTime()) or 0
		if overall and elapsed == 0 and actor.tipo and actor.nome then
			local current = _detalhes.tabela_vigente (actor.tipo, actor.nome)
			if current and current.Tempo then return current:Tempo() end
		end
		return elapsed
	end
	return actor:Tempo()
end

function info.Percent (amount, total)
	return total and total > 0 and amount / total * 100 or 0
end

local function SetRowFocus (row, selected)
	if (row.on_focus == selected) then
		return
	end
	row.on_focus = selected
	if (selected) then
		row.textura.bg:SetTexture (1, .82, .25, .35)
	else
		row.textura.bg:SetTexture (1, 1, 1, .08)
	end
	row:SetAlpha ((selected or row.mouse_over) and 1 or .9)
end

info.SetRowFocus = SetRowFocus

local targetSpellRows = {}

local function CollectTargetSpells (targetSpells, actor, target, spellKey, targetKey, count, petName)
	local container = actor and actor [spellKey]
	if (not container) then
		return count
	end
	for spellid, spell in _pairs (container._ActorTable) do
		local targets = spell [targetKey]
		local amount = targets and targets [target]
		if (amount and amount > 0) then
			count = count + 1
			local row = targetSpells [count]
			if (not row) then
				row = {}
				targetSpells [count] = row
			end
			row[1], row[2], row[3] = spellid, amount, petName
		end
	end
	return count
end

function info.GetTargetSpells (actor, target, combat, spellKey, targetKey, targetSpells)
	targetSpells = targetSpells or targetSpellRows
	spellKey = spellKey or "spells"
	targetKey = targetKey or "targets"
	local count = CollectTargetSpells (targetSpells, actor, target, spellKey, targetKey, 0)
	if (combat and actor and actor.pets) then
		for _, petName in _ipairs (actor.pets) do
			local pet = combat (actor.tipo, petName)
			if (pet and pet ~= actor) then
				count = CollectTargetSpells (targetSpells, pet, target, spellKey, targetKey, count, (petName:gsub (" <.*", "")))
			end
		end
	end
	for i = #targetSpells, count + 1, -1 do
		targetSpells [i] = nil
	end
	_table_sort (targetSpells, _detalhes.Sort2)
	return targetSpells
end

function info.AddTargetSpellLines (spells, bar, index, title, total, formatAmount, duration)
	if (#spells == 0) then
		return false
	end
	GameTooltip:AddLine (index .. ". " .. bar.nome_inimigo)
	GameTooltip:AddLine (title .. ":")
	GameTooltip:AddLine (" ")
	for i, spell in _ipairs (spells) do
		local name, _, icon = _GetSpellInfo (spell[1])
		if (spell[3]) then
			name = name .. " (" .. spell[3] .. ")"
		end
		local amount = spell[2]
		local value = amount
		if (duration) then
			value = _detalhes:comma_value (duration > 0 and _math_floor (amount / duration) or 0)
		elseif (formatAmount) then
			value = formatAmount (_detalhes, amount)
		end
		local label = i < 8 and string.format ("%d. |T%s:0|t %s", i, icon, name) or string.format ("%d. %s", i, name)
		local color = i < 8 and 1 or .65
		GameTooltip:AddDoubleLine (label, string.format ("%s (%.1f%%)", value, info.Percent (amount, total)), color, color, color, color, color, color)
	end
	return true
end

local function ShowTargetTooltip (row)
	local actor = row.minha_tabela
	if (not actor or not row.nome_inimigo) then
		return
	end
	local build = row.spellid == "enemies" and actor.MontaTooltipDamageTaken or actor.MontaTooltipAlvos
	GameTooltip:SetOwner (row, "ANCHOR_TOPRIGHT")
	if (build and build (actor, row, row._index, info.instancia)) then
		GameTooltip:Show()
	else
		GameTooltip:Hide()
	end
end

function info.UpdateTargetBar (row, actor, target, mode)
	row.minha_tabela, row.nome_inimigo, row.spellid = actor, target, mode
	if (row.mouse_over) then
		ShowTargetTooltip (row)
	end
	row:Show()
end

------------------------------------------------------------------------------------------------------------------------------
--self = instancia
--jogador = classe_damage ou classe_heal

function Details:GetBreakdownTabsInUse()
	return info.currentTabsInUse
end

function Details:GetBreakdownTabByName(tabName, tablePool)
	tablePool = tablePool or _detalhes.player_details_tabs
	for index = 1, #tablePool do
		local tab = tablePool[index]
		if (tab.tabname == tabName) then
			return tab, index
		end
	end
end

--return the combat being used to show the data in the opened breakdown window
function Details:GetCombatFromBreakdownWindow()
	return info.instancia and info.instancia.showing
end

--return the window that requested to open the player breakdown window
function Details:GetActiveWindowFromBreakdownWindow()
	return info.instancia
end

--return if the breakdown window is showing damage or heal
function Details:GetDisplayTypeFromBreakdownWindow()
	return info.atributo, info.sub_atributo
end

--return the actor object in use by the breakdown window
function Details:GetPlayerObjectFromBreakdownWindow()
	return info.jogador
end

function Details:GetBreakdownWindow()
	return Details.janela_info
end

--english alias
--window object from Details:GetWindow(n) and playerObject from Details:GetPlayer(playerName, attribute)
function Details:OpenPlayerBreakdown (windowObject, playerObject)
	windowObject:AbreJanelaInfo (playerObject)
end

local function HasNumericValues (values, count)
	if (_type (values) ~= "table") then return false end
	for i = 1, count do
		if (_type (values[i]) ~= "number") then return false end
	end
	return true
end

local function SetProfileTexture (texture, path, coords)
	texture:SetTexture (path)
	if (HasNumericValues (coords, 4)) then
		texture:SetTexCoord (_unpack (coords, 1, 4))
	else
		texture:SetTexCoord (0, 1, 0, 1)
	end
	texture:Show()
end

function _detalhes:AbreJanelaInfo (jogador, from_att_change, refresh, ShiftKeyDown, ControlKeyDown)

	if (not _detalhes.row_singleclick_overwrite [self.atributo] or not _detalhes.row_singleclick_overwrite [self.atributo][self.sub_atributo]) then
		_detalhes:FechaJanelaInfo()
		return
	elseif (_type (_detalhes.row_singleclick_overwrite [self.atributo][self.sub_atributo]) == "function") then
		if (from_att_change) then
			_detalhes:FechaJanelaInfo()
			return
		end
		return _detalhes.row_singleclick_overwrite [self.atributo][self.sub_atributo] (_, jogador, self, ShiftKeyDown, ControlKeyDown)
	end

	if (self.modo == _detalhes._detalhes_props["MODO_RAID"]) then
		_detalhes:FechaJanelaInfo()
		return
	end

	--> _detalhes.info_jogador armazena o jogador que esta sendo mostrado na janela de detalhes
	if (info.jogador and info.jogador == jogador and self and info.atributo and self.atributo == info.atributo and self.sub_atributo == info.sub_atributo and not refresh) then
		_detalhes:FechaJanelaInfo() --> se clicou na mesma barra ent�o fecha a janela de detalhes
		return
	elseif (not jogador) then
		_detalhes:FechaJanelaInfo()
		return
	end

	if (info.barras1) then
		for index, barra in _ipairs (info.barras1) do
			barra.other_actor = nil
		end
	end

	if (info.barras2) then
		for index, barra in _ipairs (info.barras2) do
			barra.icone:SetTexture (nil)
			barra.icone:SetTexCoord (0, 1, 0, 1)
		end
	end

	--> passar os par�metros para dentro da tabela da janela.
	if (info.mostrando_mouse_over and info.jogador) then
		info.jogador.detalhes = nil
	end

	info.ativo = true --> sinaliza o addon que a janela esta aberta
	info.atributo = self.atributo --> instancia.atributo -> grava o atributo (damage, heal, etc)
	info.sub_atributo = self.sub_atributo --> instancia.sub_atributo -> grava o sub atributo (damage done, dps, damage taken, etc)
	info.jogador = jogador --> de qual jogador (objeto classe_damage)
	info.instancia = self --> salva a refer�ncia da inst�ncia que pediu o info

	info.target_text = Loc ["STRING_TARGETS"] .. ":"
	info.target_persecond = false

	info.mostrando, info.showing, info.selectedSource = nil, nil, nil
	info.mostrando_mouse_over = false

	local nome = info.jogador.nome --> nome do jogador
	local atributo_nome = sub_atributos[info.atributo].lista [info.sub_atributo] .. " " .. Loc ["STRING_ACTORFRAME_REPORTOF"] --> // nome do atributo // precisa ser o sub atributo correto???

	--> removendo o nome da realm do jogador
	if (nome:find ("-")) then
		nome = nome:gsub (("-.*"), "")
	end

	if (info.instancia.atributo == 1 and info.instancia.sub_atributo == 6) then --> enemy
		atributo_nome = sub_atributos [info.atributo].lista [1] .. " " .. Loc ["STRING_ACTORFRAME_REPORTOF"]
	end

	local profile
	if (not _detalhes.ignore_nicktag and _detalhes.IsPlayer (jogador)) then
		profile = NickTag:GetNicknameTable (jogador.nome, true)
	end
	if (_type (profile) == "table" and _type (profile[1]) == "string" and profile[1] ~= "") then
		nome = profile[1]
	end

	local avatar = _type (profile) == "table" and _type (profile[2]) == "string" and profile[2] ~= ""
	info.nome:SetText (nome)
	info.atributo_nome:SetText (atributo_nome)
	if (avatar) then
		SetProfileTexture (info.avatar, profile[2], profile[3])
		if (_type (profile[4]) == "string" and profile[4] ~= "") then
			SetProfileTexture (info.avatar_bg, profile[4], profile[5])
			local color = profile[6]
			if (HasNumericValues (color, 3)) then
				info.avatar_bg:SetVertexColor (_unpack (color, 1, 3))
			else
				info.avatar_bg:SetVertexColor (1, 1, 1)
			end
			info.avatar_bg:SetAlpha (.65)
		else
			info.avatar_bg:Hide()
		end

		info.avatar_nick:SetText (nome)
		info.avatar_attribute:SetText (atributo_nome)
		info.avatar_attribute:SetPoint ("CENTER", info.avatar_nick, "CENTER", 0, 14)
		info.avatar_nick:Show()
		info.avatar_attribute:Show()
		info.nome:Hide()
		info.atributo_nome:Hide()
	else
		info.avatar:Hide()
		info.avatar_bg:Hide()
		info.avatar_nick:Hide()
		info.avatar_attribute:Hide()
		info.nome:Show()
		info.atributo_nome:Show()
	end

	info.atributo_nome:SetPoint ("CENTER", info.nome, "CENTER", 0, 14)

	info.no_targets:Hide()
	info.no_targets.text:Hide()
	gump:TrocaBackgroundInfo (info)

	gump:HidaAllBarrasInfo()
	gump:HidaAllBarrasAlvo()
	gump:HidaAllDetalheInfo()

	gump:JI_AtualizaContainerBarras (-1)
	gump:JI_AtualizaContainerAlvos (0)

	local classe = jogador.classe

	if (not classe) then
		classe = "monster"
	end

	--info.classe_icone:SetTexture ("Interface\\AddOns\\Details\\images\\"..classe:lower()) --> top left
	info.classe_icone:SetTexture ("Interface\\AddOns\\Details\\images\\classes") --> top left
	info.SetClassIcon (jogador, classe)

	if (_detalhes.player_details_window.skin == "WoWClassic") then
		if (jogador.grupo and IsInRaid() and not avatar) then
			for i = 1, GetNumGroupMembers() do
				local playerName, realmName = UnitName ("raid" .. i)
				if (realmName and realmName ~= "") then
					playerName = playerName .. "-" .. realmName
				end
				if (playerName == jogador.nome) then
					SetPortraitTexture (info.classe_icone, "raid" .. i)
					info.classe_icone:SetTexCoord (0, 1, 0, 1)
					break
				end
			end
		end
	end

	info:ShowTabs()
	gump:Fade (info, 0)
	if info.selectedTab == "Summary" then
		return jogador:MontaInfo()
	end
end

-- for beta todo: info background need a major rewrite
local set_right_panel_layout = function (tipo)
	info.bg1_sec_texture:SetTexture (.05, .05, .05, .4)
	info.bg3_sec_texture:Show()
	info.bg2_sec_texture:Show()
	info.tipo = tipo
	for i = 1, spellInfoSettings.amount do
		info ["right_background" .. i]:Hide()
	end
end

local set_taken_layout = function()
	set_right_panel_layout (2)
	info.targets:SetText (Loc ["STRING_TARGETS"] .. ":")
	info.no_targets:Show()
	info.no_targets.text:Show()
	info.apoio_icone_esquerdo:Hide()
	info.apoio_icone_direito:Hide()
	info.report_direita:Show()
end

function gump:TrocaBackgroundInfo()

	info.bg3_sec_texture:Hide()
	info.bg2_sec_texture:Hide()

	info.apoio_icone_esquerdo:Show()
	info.apoio_icone_direito:Show()

	info.report_direita:Hide()

	for i = 1, spellInfoSettings.amount do
		info ["right_background" .. i]:Show()
	end

	if (info.atributo == 1) then --> DANO

		if (info.sub_atributo == 1 or info.sub_atributo == 2) then --> damage done / dps
			info.bg1_sec_texture:SetTexture (nil)
			info.tipo = 1

			if (info.sub_atributo == 2) then
				info.targets:SetText (Loc ["STRING_TARGETS"] .. " " .. Loc ["STRING_ATTRIBUTE_DAMAGE_DPS"] .. ":")
				info.target_persecond = true
			else
				info.targets:SetText (Loc ["STRING_TARGETS"] .. ":")
			end

		elseif (info.sub_atributo == 3) then --> damage taken
			set_taken_layout()

		elseif (info.sub_atributo == 4) then --> friendly fire
			set_right_panel_layout (3)
			info.targets:SetText (Loc ["STRING_SPELLS"] .. ":")

			info.apoio_icone_esquerdo:Hide()
			info.apoio_icone_direito:Hide()
			info.report_direita:Show()

		elseif (info.sub_atributo == 6) then --> enemies
			set_right_panel_layout (3)
			info.targets:SetText (Loc ["STRING_DAMAGE_TAKEN_FROM"])
		end

	elseif (info.atributo == 2) then --> HEALING
		if (info.sub_atributo == 1 or info.sub_atributo == 2 or info.sub_atributo == 3) then --> damage done / dps
			info.bg1_sec_texture:SetTexture (nil)
			info.tipo = 1

			if (info.sub_atributo == 3) then
				info.targets:SetText (Loc ["STRING_OVERHEALED"] .. ":")
				info.target_text = Loc ["STRING_OVERHEALED"] .. ":"
			elseif (info.sub_atributo == 2) then
				info.targets:SetText (Loc ["STRING_TARGETS"] .. " " .. Loc ["STRING_ATTRIBUTE_HEAL_HPS"] .. ":")
				info.target_persecond = true
			else
				info.targets:SetText (Loc ["STRING_TARGETS"] .. ":")
			end

		elseif (info.sub_atributo == 4) then --> Healing taken
			set_taken_layout()
		end

	elseif (info.atributo == 3) then --> REGEN
		info.bg1_sec_texture:SetTexture (nil)
		info.tipo = 2
		info.target_text = Loc ["STRING_CUSTOM_SOURCE"]
		info.targets:SetText (info.target_text)

	elseif (info.atributo == 4) then --> MISC
		info.bg1_sec_texture:SetTexture (nil)
		info.tipo = 2

		info.targets:SetText (Loc ["STRING_TARGETS"] .. ":")
	end
end

--> self � qualquer coisa que chamar esta fun��o
------------------------------------------------------------------------------------------------------------------------------
-- � chamado pelo click no X e pelo reset do historico
function _detalhes:FechaJanelaInfo (fromEscape)
	if (info.ativo) then --> se a janela tiver aberta
		--janela_info:Hide()
		if (fromEscape) then
			gump:Fade (info, "in")
		else
			gump:Fade (info, 1)
		end
		info.ativo = false --> sinaliza o addon que a janela esta agora fechada

		if (info.mostrando_mouse_over and info.jogador) then
			info.jogador.detalhes = nil
		end
		info.mostrando, info.showing, info.selectedSource = nil, nil, nil
		info.mostrando_mouse_over = false
		info.jogador = nil
		info.atributo = nil
		info.sub_atributo = nil
		info.instancia = nil

		info.nome:SetText ("")
		info.atributo_nome:SetText ("")

		gump:JI_AtualizaContainerAlvos (0)
		gump:JI_AtualizaContainerBarras (-1) --> reseta o frame das barras
	end
end

--> esconde todas as barras das skills na janela de info
------------------------------------------------------------------------------------------------------------------------------
function gump:HidaAllBarrasInfo()
	local barras = _detalhes.janela_info.barras1
	for index = 1, #barras, 1 do
		barras [index]:Hide()
		barras [index].textura:SetStatusBarColor (1, 1, 1, 1)
		barras [index].mouse_over = false
		SetRowFocus (barras [index], false)
	end
end

--> esconde todas as barras dos alvos do jogador
------------------------------------------------------------------------------------------------------------------------------
function gump:HidaAllBarrasAlvo()
	local barras = _detalhes.janela_info.barras2
	for index = 1, #barras, 1 do
		local row = barras [index]
		row:Hide()
		row.mouse_over = false
		row.minha_tabela, row.nome_inimigo, row.spellid = nil, nil, nil
	end
end

--> esconde as 5 barras a direita na janela de info
------------------------------------------------------------------------------------------------------------------------------
function gump:HidaAllDetalheInfo()
	for i = 1, spellInfoSettings.amount do
		gump:HidaDetalheInfo (i)
	end
	for _, barra in _ipairs (info.barras3) do
		barra:Hide()
	end
	_detalhes.janela_info.spell_icone:SetTexture ("")
end


--> seta os scripts da janela de informa��es
local mouse_down_func = function (self, button)
	if (button == "LeftButton") then
		info:StartMoving()
		info.isMoving = true
	elseif (button == "RightButton" and not self.isMoving) then
		_detalhes:FechaJanelaInfo()
	end
end

local mouse_up_func = function (self, button)
	if (info.isMoving) then
		info:StopMovingOrSizing()
		info.isMoving = false
	end
end

------------------------------------------------------------------------------------------------------------------------------
local function seta_scripts (este_gump)

	--> Janela
	este_gump:SetScript ("OnMouseDown", mouse_down_func)
	este_gump:SetScript ("OnMouseUp", mouse_up_func)

	este_gump.container_barras.gump:SetScript ("OnMouseDown", mouse_down_func)
	este_gump.container_barras.gump:SetScript ("OnMouseUp", mouse_up_func)

	este_gump.container_detalhes:SetScript ("OnMouseDown", mouse_down_func)
	este_gump.container_detalhes:SetScript ("OnMouseUp", mouse_up_func)

	este_gump.container_alvos.gump:SetScript ("OnMouseDown", mouse_down_func)
	este_gump.container_alvos.gump:SetScript ("OnMouseUp", mouse_up_func)

	--> bot�o fechar
	este_gump.close_button:SetScript ("OnClick", function (self)
		_detalhes:FechaJanelaInfo()
	end)
end



------------------------------------------------------------------------------------------------------------------------------
function gump:HidaDetalheInfo (index)
	local info = _detalhes.janela_info.grupos_detalhes [index]
	info.nome:SetText ("")
	info.nome2:SetText ("")
	info.dano:SetText ("")
	info.dano_porcento:SetText ("")
	info.dano_media:SetText ("")
	info.dano_dps:SetText ("")
	info.bg:Hide()
end

--> cria a barra de detalhes a direita da janela de informa��es
------------------------------------------------------------------------------------------------------------------------------

local detalhe_infobg_onenter = function (self)
	gump:Fade (self.overlay, "OUT")
	gump:Fade (self.reportar, "OUT")
end

local detalhe_infobg_onleave = function (self)
	gump:Fade (self.overlay, "IN")
	gump:Fade (self.reportar, "IN")
end

local detalhes_inforeport_onenter = function (self)
	gump:Fade (self:GetParent().overlay, "OUT")
	gump:Fade (self, "OUT")
end
local detalhes_inforeport_onleave = function (self)
	gump:Fade (self:GetParent().overlay, "IN")
	gump:Fade (self, "IN")
end

function gump:CriaDetalheInfo (index)
	local info = {}

	info.bg = _CreateFrame ("StatusBar", "DetailsPlayerDetailsWindow_DetalheInfoBG" .. index, _detalhes.janela_info.container_detalhes)
	info.bg:EnableMouse(true)
	info.bg:SetStatusBarTexture ("Interface\\AddOns\\Details\\images\\bar_detalhes2")
	info.bg:SetStatusBarColor (1, 1, 1, .84)
	info.bg:SetMinMaxValues (0, 100)
	info.bg:SetValue (100)
	info.bg:SetSize (320, 47)

	info.nome = info.bg:CreateFontString (nil, "OVERLAY", "GameFontNormal")
	info.nome2 = info.bg:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")
	info.dano = info.bg:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")
	info.dano_porcento = info.bg:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")
	info.dano_media = info.bg:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")
	info.dano_dps = info.bg:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")

	info.bg.overlay = info.bg:CreateTexture ("DetailsPlayerDetailsWindow_DetalheInfoBG_Overlay" .. index, "ARTWORK")
	info.bg.overlay:SetTexture ("Interface\\AddOns\\Details\\images\\overlay_detalhes")
	info.bg.overlay:SetWidth (341)
	info.bg.overlay:SetHeight (61)
	info.bg.overlay:SetPoint ("TOPLEFT", info.bg, "TOPLEFT", -7, 6)
	gump:Fade (info.bg.overlay, 1)

	info.bg.reportar = gump:NewDetailsButton (info.bg, nil, nil, _detalhes.Reportar, _detalhes.janela_info, 10+index, 16, 16,
	"Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", nil, "DetailsJanelaInfoReport1")
	info.bg.reportar:SetPoint ("BOTTOMLEFT", info.bg.overlay, "BOTTOMRIGHT",  -33, 10)
	gump:Fade (info.bg.reportar, 1)

	info.bg:SetScript ("OnEnter", detalhe_infobg_onenter)
	info.bg:SetScript ("OnLeave", detalhe_infobg_onleave)

	info.bg.reportar:SetScript ("OnEnter", detalhes_inforeport_onenter)
	info.bg.reportar:SetScript ("OnLeave", detalhes_inforeport_onleave)

	info.bg_end = info.bg:CreateTexture ("DetailsPlayerDetailsWindow_DetalheInfoBG_bg_end" .. index, "BACKGROUND")
	info.bg_end:SetHeight (47)
	info.bg_end:SetTexture ("Interface\\AddOns\\Details\\images\\bar_detalhes2_end")

	_detalhes.janela_info.grupos_detalhes [index] = info
end

function info:SetDetailInfoConfigs (texture, color, x, y)
	for i = 1, spellInfoSettings.amount do
		if (texture) then
			info.grupos_detalhes [i].bg:SetStatusBarTexture (texture)
		end

		if (color) then
			local texture = info.grupos_detalhes [i].bg:GetStatusBarTexture()
			texture:SetVertexColor (unpack (color))
		end

		if (x or y) then
			gump:SetaDetalheInfoAltura (i, x, y)
		end
	end
end

--> determina qual a pocis�o que a barra de detalhes vai ocupar
------------------------------------------------------------------------------------------------------------------------------
function gump:SetaDetalheInfoAltura (index, xmod, ymod)
	local info = _detalhes.janela_info.grupos_detalhes [index]

	local altura = {-10, -63, -118, -173, -228, -279}


	altura = altura [index]

	local background

	local y = -74 - ((index-1) * 79.5)

	if (index == 1) then
		_detalhes.janela_info.right_background1:SetPoint ("TOPLEFT", _detalhes.janela_info, "TOPLEFT", 357 + (xmod or 0), y)
		background = _detalhes.janela_info.right_background1

	elseif (index == 2) then
		_detalhes.janela_info.right_background2:SetPoint ("TOPLEFT", _detalhes.janela_info, "TOPLEFT", 357 + (xmod or 0), y)
		background = _detalhes.janela_info.right_background2

	elseif (index == 3) then
		_detalhes.janela_info.right_background3:SetPoint ("TOPLEFT", _detalhes.janela_info, "TOPLEFT", 357 + (xmod or 0), y)
		background = _detalhes.janela_info.right_background3

	elseif (index == 4) then
		_detalhes.janela_info.right_background4:SetPoint ("TOPLEFT", _detalhes.janela_info, "TOPLEFT", 357 + (xmod or 0), y)
		background = _detalhes.janela_info.right_background4

	elseif (index == 5) then
		_detalhes.janela_info.right_background5:SetPoint ("TOPLEFT", _detalhes.janela_info, "TOPLEFT", 357 + (xmod or 0), y)
		background = _detalhes.janela_info.right_background5

	elseif (index == 6) then
		_detalhes.janela_info.right_background6:SetPoint ("TOPLEFT", _detalhes.janela_info, "TOPLEFT", 357 + (xmod or 0), y)
		background = _detalhes.janela_info.right_background6

	end

	background:SetHeight (75)

	--3 textos da esquerda e direita
	local y = -3
	local x = 3
	local right = -1

	info.nome:SetPoint ("TOPLEFT", background, "TOPLEFT", x, y + (-2))
	info.dano:SetPoint ("TOPLEFT", background, "TOPLEFT", x, y + (-24))
	info.dano_media:SetPoint ("TOPLEFT", background, "TOPLEFT", x, y + (-44))

	info.nome2:SetPoint ("TOPRIGHT", background, "TOPRIGHT", -x + right,  y + (-2))
	info.dano_porcento:SetPoint ("TOPRIGHT", background, "TOPRIGHT", -x + right, y + (-24))
	info.dano_dps:SetPoint ("TOPRIGHT", background, "TOPRIGHT", -x + right, y + (-44))

	info.bg:SetPoint ("TOPLEFT", background, "TOPLEFT", 1, -1)
	info.bg:SetHeight (background:GetHeight() - 2)
	info.bg:SetWidth (background:GetWidth())

	info.bg_end:SetPoint ("LEFT", info.bg, "LEFT", info.bg:GetValue()*2.19, 0)
	info.bg_end:SetHeight (background:GetHeight()+2)
	info.bg_end:SetWidth (6)
	info.bg_end:SetAlpha (.75)

	info.bg.overlay:SetWidth (background:GetWidth() + 24)
	info.bg.overlay:SetHeight (background:GetHeight() + 16)

	info.bg:Hide()
end

--> seta o conte�do da barra de detalhes
------------------------------------------------------------------------------------------------------------------------------
function gump:SetaDetalheInfoTexto (index, p, arg1, arg2, arg3, arg4, arg5, arg6)
	local info = _detalhes.janela_info.grupos_detalhes [index]

	if (p) then
		if (_type (p) == "table") then
			info.bg:SetValue (p.p)
			info.bg:SetStatusBarColor (p.c[1], p.c[2], p.c[3], p.c[4] or 1)
		else
			info.bg:SetValue (p)
			info.bg:SetStatusBarColor (1, 1, 1, .5)
		end

		info.bg_end:Show()
		info.bg_end:SetPoint ("LEFT", info.bg, "LEFT", (info.bg:GetValue() * (info.bg:GetWidth( ) / 100)) - 3, 0) -- 2.19
		info.bg:Show()
	end

	if (info.IsPet) then
		info.bg.PetIcon:Hide()
		info.bg.PetText:Hide()
		info.bg.PetDps:Hide()
		gump:Fade (info.bg.overlay, "IN")
		info.IsPet = false
	end

	if (arg1) then
		info.nome:SetText (arg1)
	end

	if (arg2) then
		info.dano:SetText (arg2)
	end

	if (arg3) then
		info.dano_porcento:SetText (arg3)
	end

	if (arg4) then
		info.dano_media:SetText (arg4)
	end

	if (arg5) then
		info.dano_dps:SetText (arg5)
	end

	if (arg6) then
		info.nome2:SetText (arg6)
	end

	info.nome:Show()
	info.dano:Show()
	info.dano_porcento:Show()
	info.dano_media:Show()
	info.dano_dps:Show()
	info.nome2:Show()

end

--> cria as 5 caixas de detalhes infos que ser�o usados
------------------------------------------------------------------------------------------------------------------------------
local function cria_barras_detalhes()
	_detalhes.janela_info.grupos_detalhes = {}
	for i = 1, spellInfoSettings.amount do
		gump:CriaDetalheInfo (i)
		gump:SetaDetalheInfoAltura (i)
	end
end


--> cria os textos em geral da janela info
------------------------------------------------------------------------------------------------------------------------------
local function cria_textos (este_gump, SWW)
	este_gump.nome = este_gump:CreateFontString (nil, "OVERLAY", "QuestFont_Large")
	este_gump.nome:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", 105, -54)

	este_gump.atributo_nome = este_gump:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")

	este_gump.targets = SWW:CreateFontString (nil, "OVERLAY", "QuestFont_Large")
	este_gump.targets:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", 24, -273)
	este_gump.targets:SetText (Loc ["STRING_TARGETS"] .. ":")

	este_gump.avatar = este_gump:CreateTexture (nil, "ARTWORK")
	este_gump.avatar_bg = este_gump:CreateTexture (nil, "BORDER")
	este_gump.avatar_attribute = este_gump:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")
	este_gump.avatar_nick = este_gump:CreateFontString (nil, "OVERLAY", "QuestFont_Large")

	este_gump.avatar:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", 60, -10)
	este_gump.avatar:SetSize (128, 64)
	este_gump.avatar_bg:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", 60, -12)
	este_gump.avatar_bg:SetSize (275, 60)

	este_gump.avatar_nick:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", 195, -54)

	este_gump.avatar:Hide()
	este_gump.avatar_bg:Hide()
	este_gump.avatar_nick:Hide()

end


local function resizeSummaryScroll (container)
	local height = math.max (container:GetHeight(), container.ultimo * container.rowHeight)
	container.gump:SetSize (container:GetWidth(), height)
	local maxScroll = height - container:GetHeight()
	if (container.slider:GetValue() > maxScroll) then
		container.slider:SetValue (maxScroll)
	end
	container.slider:Update()
	if container.slider:GetValue() < maxScroll then
		container.baixo:Enable()
	else
		container.baixo:Disable()
	end
end

local function updateSummaryScroll (container, amount)
	amount = math.max (amount, 0)
	if (container.ultimo ~= amount) then
		container.ultimo = amount
		resizeSummaryScroll (container)
	end
end

--> esquerdo superior
local function cria_container_barras (este_gump, SWW)

	local container_barras_window = _CreateFrame ("ScrollFrame", "Details_Info_ContainerBarrasScroll", SWW)
	local container_barras = _CreateFrame ("Frame", "Details_Info_ContainerBarras", container_barras_window)

	container_barras:SetAllPoints (container_barras_window)
	container_barras:SetWidth (300)
	container_barras:SetHeight (150)
	container_barras:EnableMouse (true)
	container_barras:SetMovable (true)

	container_barras_window:SetWidth (300)
	container_barras_window:SetHeight (145)
	container_barras_window:SetScrollChild (container_barras)
	container_barras_window:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", 21, -76)

	gump:NewScrollBar (container_barras_window, container_barras, 6, -17)
	container_barras_window.slider:Altura (117)
	container_barras_window.slider:cimaPoint (0, 1)
	container_barras_window.slider:baixoPoint (0, -3)

	container_barras_window.gump = container_barras
	container_barras_window.ultimo = 0
	container_barras_window.rowHeight = CONST_BAR_HEIGHT + 1
	container_barras_window:SetScript ("OnSizeChanged", resizeSummaryScroll)
	resizeSummaryScroll (container_barras_window)
	este_gump.container_barras = container_barras_window

end

function gump:JI_AtualizaContainerBarras (amt)
	updateSummaryScroll (info.container_barras, amt)
end

function gump:JI_AtualizaContainerAlvos (amt)
	updateSummaryScroll (info.container_alvos, amt)
end

--> container direita
local function cria_container_detalhes (este_gump, SWW)
	local container_detalhes = _CreateFrame ("Frame", "Details_Info_ContainerDetalhes", SWW)

	container_detalhes:SetPoint ("TOPRIGHT", este_gump, "TOPRIGHT", -74, -76)
	container_detalhes:SetWidth (220)
	container_detalhes:SetHeight (270)
	container_detalhes:EnableMouse (true)
	container_detalhes:SetResizable (false)
	container_detalhes:SetMovable (true)

	este_gump.container_detalhes = container_detalhes
end

--> esquerdo inferior
local function cria_container_alvos (este_gump, SWW)
	local container_alvos_window = _CreateFrame ("ScrollFrame", "Details_Info_ContainerAlvosScroll", SWW)
	local container_alvos = _CreateFrame ("Frame", "Details_Info_ContainerAlvos", container_alvos_window)

	container_alvos:SetAllPoints (container_alvos_window)
	container_alvos:SetWidth (300)
	container_alvos:SetHeight (100)
	container_alvos:EnableMouse (true)
	container_alvos:SetMovable (true)

	container_alvos_window:SetWidth (300)
	container_alvos_window:SetHeight (100)
	container_alvos_window:SetScrollChild (container_alvos)
	container_alvos_window:SetPoint ("BOTTOMLEFT", este_gump, "BOTTOMLEFT", 20, 6) --56 default

	gump:NewScrollBar (container_alvos_window, container_alvos, 7, 4)
	container_alvos_window.slider:Altura (88)
	container_alvos_window.slider:cimaPoint (0, 1)
	container_alvos_window.slider:baixoPoint (0, -3)

	container_alvos_window.gump = container_alvos
	container_alvos_window.ultimo = 0
	container_alvos_window.rowHeight = CONST_TARGET_HEIGHT + 1
	container_alvos_window:SetScript ("OnSizeChanged", resizeSummaryScroll)
	resizeSummaryScroll (container_alvos_window)
	este_gump.container_alvos = container_alvos_window
end


local default_icon_change = function (jogador, classe)
	local coords = _detalhes.class_coords [classe]
	if (not coords or classe == "UNKNOW" or classe == "UNGROUPPLAYER") then
		coords = jogador.enemy and _detalhes.class_coords [_detalhes.faction_against]
	end
	info.classe_icone:SetTexture ([[Interface\AddOns\Details\images\classes]])
	info.classe_icone:SetTexCoord (_unpack (coords or _detalhes.class_coords ["MONSTER"]))
	info.classe_iconePlus:SetTexture()
	if (jogador.enemy and coords) then
		if (_detalhes.faction_against == "Horde") then
			info.nome:SetTextColor (1, 91/255, 91/255, 1)
		else
			info.nome:SetTextColor (151/255, 215/255, 1, 1)
		end
	else
		info.nome:SetTextColor (1, 1, 1, 1)
	end
end

function _detalhes:InstallPDWSkin (skin_name, func)
	if (not skin_name) then
		return false -- sem nome
	elseif (_detalhes.playerdetailwindow_skins [skin_name]) then
		return false -- ja existe
	end

	_detalhes.playerdetailwindow_skins [skin_name] = func
	return true
end

function _detalhes:ApplyPDWSkin (skin_name)

--already built
	if (not DetailsPlayerDetailsWindow.Loaded) then
		if (skin_name) then
			_detalhes.player_details_window.skin = skin_name
		end
		return
	end

--hide extra frames
	local window = DetailsPlayerDetailsWindow
	if (window.extra_frames) then
		for framename, frame in _pairs (window.extra_frames) do
			frame:Hide()
		end
	end

	local config = _detalhes.player_details_window
	local scale = math.max (0.6, math.min (1.6, tonumber (config.scale) or 1))
	window.ScaleBar:SetValue (scale)
	window:SetScale (scale)

	local skins = _detalhes.playerdetailwindow_skins
	skin_name = skin_name or config.skin
	if (not skins [skin_name]) then
		_detalhes:Msg ("skin not found.")
		skin_name = "WoWClassic"
	end
	local success, err = pcall (skins.WoWClassic.func)
	if (success and skin_name ~= "WoWClassic") then
		success, err = pcall (skins [skin_name].func)
	end
	if (not success) then
		_detalhes:Msg ("error occurred on skin call():", err)
		if (skin_name ~= "WoWClassic") then
			skin_name = "WoWClassic"
			pcall (skins.WoWClassic.func)
		end
	end
	config.skin = skin_name
	resizeSummaryScroll(window.container_barras)
	resizeSummaryScroll(window.container_alvos)
	info.summary_actor = nil
	if (info:IsShown() and info.jogador and info.SetClassIcon) then
		info.SetClassIcon (info.jogador, info.jogador.classe)
	end

	_detalhes:ApplyRPSkin (skin_name)
end

function _detalhes:SetPlayerDetailsWindowTexture (texture)
	DetailsPlayerDetailsWindow.bg1:SetTexture (texture)
end

function _detalhes:SetPDWBarConfig (texture)
	local window = DetailsPlayerDetailsWindow

	if (texture) then
		_detalhes.player_details_window.bar_texture = texture
		local texture = SharedMedia:Fetch ("statusbar", texture)

		for _, bar in _ipairs (window.barras1) do
			bar.textura:SetStatusBarTexture (texture)
		end
		for _, bar in _ipairs (window.barras2) do
			bar.textura:SetStatusBarTexture (texture)
		end
		for _, bar in _ipairs (window.barras3) do
			bar.textura:SetStatusBarTexture (texture)
		end
	end
end

local default_skin = function()
	local window = DetailsPlayerDetailsWindow
	window.bg1:SetTexture ([[Interface\AddOns\Details\images\info_window_background]])
	window.bg1:SetSize (1024, 512)
	window.bg1:SetAlpha (1)
	window.bg1:SetVertexColor (1, 1, 1)
	window:SetBackdrop (nil)
	window:SetBackdropColor (1, 1, 1, 1)
	window:SetBackdropBorderColor (1, 1, 1, 1)
	window.bg_icone_bg:Show()
	window.bg_icone:Show()

	window.leftbars1_backgound:SetPoint ("TOPLEFT", window.container_barras, "TOPLEFT", -3, 3)
	window.leftbars1_backgound:SetPoint ("BOTTOMRIGHT", window.container_barras, "BOTTOMRIGHT", 3, -3)
	window.leftbars2_backgound:SetPoint ("TOPLEFT", window.container_alvos, "TOPLEFT", -3, 23)
	window.leftbars2_backgound:SetPoint ("BOTTOMRIGHT", window.container_alvos, "BOTTOMRIGHT", 3, 0)
	window.leftbars1_backgound:SetAlpha (1)
	window.leftbars2_backgound:SetAlpha (1)
	for i = 1, spellInfoSettings.amount do
		window ["right_background" .. i]:SetAlpha (1)
	end

	window.close_button:GetNormalTexture():SetDesaturated (false)

	window.title_string:ClearAllPoints()
	window.title_string:SetPoint ("CENTER", window, "CENTER")
	window.title_string:SetPoint ("TOP", window, "TOP", 0, -18)
	window.title_string:SetParent (window)
	window.title_string:SetTextColor (.890, .729, .015, 1)

	window.classe_icone:SetParent (window)
	window.classe_icone:SetPoint ("TOPLEFT", window, "TOPLEFT", 4, 0)
	window.classe_icone:SetWidth (64)
	window.classe_icone:SetHeight (64)
	window.classe_icone:SetDrawLayer ("BACKGROUND", 1)
	window.classe_icone:SetAlpha (1)

	window.close_button:SetWidth (32)
	window.close_button:SetHeight (32)
	window.close_button:SetPoint ("TOPRIGHT", window, "TOPRIGHT", 5, -8)

	window.options_button:SetPoint ("TOPRIGHT", window, "TOPRIGHT", -26, -16)
	window.options_button:SetSize (16, 16)

	window.avatar:SetParent (window)

	_detalhes:SetPDWBarConfig (_detalhes.player_details_window.bar_texture or "Skyline")

	--bar container
	window.container_barras:SetSize (300, 145)
	window.container_barras:SetPoint ("TOPLEFT", window, "TOPLEFT", 20, -76)

	--target container
	window.container_alvos:SetPoint ("BOTTOMLEFT", window, "BOTTOMLEFT", 20, 6 + PLAYER_DETAILS_STATUSBAR_HEIGHT)
	window.container_alvos:SetSize (300, 100)

	--icons
	window.SetClassIcon = default_icon_change
	window.apoio_icone_direito:SetBlendMode ("BLEND")
	window.apoio_icone_esquerdo:SetBlendMode ("BLEND")

	--texts
	window.targets:SetPoint ("TOPLEFT", window.container_alvos, "TOPLEFT", 4, 18)
	window.nome:SetPoint ("TOPLEFT", window, "TOPLEFT", 105, -54)

	--report button
	window.topleft_report:SetPoint ("BOTTOMLEFT", window.container_barras, "TOPLEFT",  33, 3)

	--no targets texture
	window.no_targets:SetPoint ("BOTTOMLEFT", window.container_alvos, "BOTTOMLEFT", 0, 0)
	window.no_targets:SetSize (301, 100)
	window.no_targets:SetAlpha (1)

	--right panel textures
	window.bg2_sec_texture:SetPoint ("TOPLEFT", window.bg1_sec_texture, "TOPLEFT", 8, 0)
	window.bg2_sec_texture:SetPoint ("BOTTOMRIGHT", window.bg1_sec_texture, "BOTTOMRIGHT", -30, 0)

	window.bg3_sec_texture:SetPoint ("TOPLEFT", window.bg2_sec_texture, "TOPLEFT", 0, 0)
	window.bg3_sec_texture:SetPoint ("BOTTOMRIGHT", window.bg2_sec_texture, "BOTTOMRIGHT", 0, 0)
	window.bg3_sec_texture:SetTexture (0, 0, 0, 1)

	--the 5 spell details blocks
	for i, infoblock in _ipairs (_detalhes.janela_info.grupos_detalhes) do
		infoblock.bg:SetSize (219, 47) --219 original
	end
	local xLocation = {-85, -136, -191, -246, -301, -356}
	local heightTable = {43, 48, 48, 48, 48, 48}

	for i = 1, spellInfoSettings.amount do
		window ["right_background" .. i]:SetPoint ("TOPLEFT", window, "TOPLEFT", 357, xLocation [i]) --357 original
		window ["right_background" .. i]:SetSize (220, heightTable [i]) --220
	end

	--info container
	info:SetDetailInfoConfigs ("Interface\\AddOns\\Details\\images\\bar_detalhes2", {1, 1, 1, 0.5}, 0, 0)

	window.bg1_sec_texture:SetPoint ("TOPLEFT", window.bg1, "TOPLEFT", 348, -86)
	window.bg1_sec_texture:SetHeight (262)
	window.bg1_sec_texture:SetWidth (264)

	--container bars 3
	local x_start = 61
	local y_start = -10
	local janela = window.container_detalhes

	container3_bars_pointFunc = function (barra, index)
		local y = (index-1) * 17
		y = y*-1
		barra:SetPoint ("LEFT", janela, "LEFT", x_start, 0)
		barra:SetPoint ("RIGHT", janela, "RIGHT", 65, 0)
		barra:SetPoint ("TOP", janela, "TOP", 0, y+y_start)
	end

	for index, barra in _ipairs (window.barras3) do
		container3_bars_pointFunc (barra, index)
	end

	--scrollbar
	window.container_barras.cima:SetNormalTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Up")
	window.container_barras.cima:SetPushedTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Down")
	window.container_barras.cima:SetDisabledTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Disabled")
	do
		local texture = window.container_barras.cima:GetNormalTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_barras.cima, "CENTER", 0, 0)
	end
	do
		local texture = window.container_barras.cima:GetPushedTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_barras.cima, "CENTER", 0, 0)
	end
	do
		local texture = window.container_barras.cima:GetDisabledTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_barras.cima, "CENTER", 0, 0)
	end
	window.container_barras.cima:SetSize (29, 32)
	window.container_barras.cima:SetBackdrop (nil)

	window.container_barras.baixo:SetNormalTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Up")
	window.container_barras.baixo:SetPushedTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Down")
	window.container_barras.baixo:SetDisabledTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Disabled")
	do
		local texture = window.container_barras.baixo:GetNormalTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_barras.baixo, "CENTER", 0, 0)
	end
	do
		local texture = window.container_barras.baixo:GetPushedTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_barras.baixo, "CENTER", 0, 0)
	end
	do
		local texture = window.container_barras.baixo:GetDisabledTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_barras.baixo, "CENTER", 0, 0)
	end
	window.container_barras.baixo:SetSize (29, 32)
	window.container_barras.baixo:SetBackdrop (nil)

	window.container_barras.slider:SetBackdrop (nil)

	window.container_barras.slider:Altura (117)
	window.container_barras.slider:cimaPoint (0, 1)
	window.container_barras.slider:baixoPoint (0, -3)
	window.container_barras.slider.thumb:SetTexture ("Interface\\Buttons\\UI-ScrollBar-Knob")
	window.container_barras.slider.thumb:SetTexCoord (0, 1, 0, 1)
	window.container_barras.slider.thumb:SetSize (29, 30)
	window.container_barras.slider.thumb:SetVertexColor (1, 1, 1, 1)

	--
	window.container_alvos.cima:SetNormalTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Up")
	window.container_alvos.cima:SetPushedTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Down")
	window.container_alvos.cima:SetDisabledTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Disabled")
	do
		local texture = window.container_alvos.cima:GetNormalTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_alvos.cima, "CENTER", 0, 0)
	end
	do
		local texture = window.container_alvos.cima:GetPushedTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_alvos.cima, "CENTER", 0, 0)
	end
	do
		local texture = window.container_alvos.cima:GetDisabledTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_alvos.cima, "CENTER", 0, 0)
	end
	window.container_alvos.cima:SetSize (29, 32)
	window.container_alvos.cima:SetBackdrop (nil)

	window.container_alvos.baixo:SetNormalTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Up")
	window.container_alvos.baixo:SetPushedTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Down")
	window.container_alvos.baixo:SetDisabledTexture ("Interface\\BUTTONS\\UI-ScrollBar-ScrollUpButton-Disabled")
	do
		local texture = window.container_alvos.baixo:GetNormalTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_alvos.baixo, "CENTER", 0, 0)
	end
	do
		local texture = window.container_alvos.baixo:GetPushedTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_alvos.baixo, "CENTER", 0, 0)
	end
	do
		local texture = window.container_alvos.baixo:GetDisabledTexture()
		texture:ClearAllPoints()
		texture:SetPoint ("CENTER", window.container_alvos.baixo, "CENTER", 0, 0)
	end
	window.container_alvos.baixo:SetSize (29, 32)
	window.container_alvos.baixo:SetBackdrop (nil)

	window.container_alvos.slider:SetBackdrop (nil)

	window.container_alvos.slider:Altura (88)
	window.container_alvos.slider:cimaPoint (0, 1)
	window.container_alvos.slider:baixoPoint (0, -3)

	window.container_alvos.slider.thumb:SetTexture ("Interface\\Buttons\\UI-ScrollBar-Knob")
	window.container_alvos.slider.thumb:SetTexCoord (0, 1, 0, 1)
	window.container_alvos.slider.thumb:SetSize (29, 30)
	window.container_alvos.slider.thumb:SetVertexColor (1, 1, 1, 1)

end
_detalhes:InstallPDWSkin ("WoWClassic", {func = default_skin, author = "Accidev", version = "v1.0", desc = "Default skin."})

local elvui_skin = function()
	local window = DetailsPlayerDetailsWindow
	window.bg1:SetTexture ([[Interface\AddOns\Details\images\background]], true)
	window.bg1:SetAlpha (0.7)
	window.bg1:SetVertexColor (0.27, 0.27, 0.27)
	window.bg1:SetVertTile (true)
	window.bg1:SetHorizTile (true)
	window.bg1:SetSize (PLAYER_DETAILS_WINDOW_WIDTH, PLAYER_DETAILS_WINDOW_HEIGHT)

	window:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1})
	window:SetBackdropColor (1, 1, 1, 1)
	window:SetBackdropBorderColor (0, 0, 0, 1)
	window.bg_icone_bg:Hide()
	window.bg_icone:Hide()
	local bgs_alpha = 0.6

	window.leftbars1_backgound:SetPoint ("TOPLEFT", window.container_barras, "TOPLEFT", -2, 3)
	window.leftbars1_backgound:SetPoint ("BOTTOMRIGHT", window.container_barras, "BOTTOMRIGHT", 3, -3)
	window.leftbars2_backgound:SetPoint ("TOPLEFT", window.container_alvos, "TOPLEFT", -2, 23)
	window.leftbars2_backgound:SetPoint ("BOTTOMRIGHT", window.container_alvos, "BOTTOMRIGHT", 4, 0)

	window.leftbars1_backgound:SetAlpha (bgs_alpha)
	window.leftbars2_backgound:SetAlpha (bgs_alpha)

	for i = 1, spellInfoSettings.amount do
		window ["right_background" .. i]:SetAlpha (bgs_alpha)
	end

	window.close_button:GetNormalTexture():SetDesaturated (true)

	local titlebar = window.extra_frames ["ElvUITitleBar"]
	if (not titlebar) then
		titlebar = _detalhes:CreateWindowTitleBar (window)
		window.extra_frames ["ElvUITitleBar"] = titlebar

		local name_bg_texture = window:CreateTexture (nil, "background")
		name_bg_texture:SetTexture ([[Interface\PetBattles\_PetBattleHorizTile]], true)
		name_bg_texture:SetHorizTile (true)
		name_bg_texture:SetTexCoord (0, 1, 126/256, 19/256)
		name_bg_texture:SetPoint ("TOPLEFT", window, "TOPLEFT", 2, -22)
		--name_bg_texture:SetPoint ("TOPRIGHT", window, "TOPRIGHT", -2, -22)
		name_bg_texture:SetPoint ("BOTTOMRIGHT", window, "BOTTOMRIGHT")
		name_bg_texture:SetHeight (54)
		name_bg_texture:SetVertexColor (0, 0, 0, 0.2)
		window.extra_frames ["ElvUINameTexture"] = name_bg_texture
	else
		titlebar:Show()
		window.extra_frames ["ElvUINameTexture"]:Show()
	end

	window.title_string:ClearAllPoints()
	window.title_string:SetPoint ("CENTER", window, "CENTER")
	window.title_string:SetPoint ("TOP", window, "TOP", 0, -7)
	window.title_string:SetParent (titlebar)
	window.title_string:SetTextColor (.8, .8, .8, 1)

	window.classe_icone:SetParent (titlebar)
	window.classe_icone:SetDrawLayer ("overlay")
	window.classe_icone:SetPoint ("TOPLEFT", window, "TOPLEFT", 2, -25)
	window.classe_icone:SetWidth (49)
	window.classe_icone:SetHeight (49)
	window.classe_icone:SetAlpha (1)

	window.close_button:SetWidth (20)
	window.close_button:SetHeight (20)
	window.close_button:SetPoint ("TOPRIGHT", window, "TOPRIGHT", 0, -3)

	window.options_button:SetPoint ("TOPRIGHT", window, "TOPRIGHT", -17, -7)
	window.options_button:SetSize (12, 12)

	window.avatar:SetParent (titlebar)

	--bar container
	window.container_barras:SetPoint (unpack (containerSettings.spells.point))
	window.container_barras:SetSize (containerSettings.spells.width, containerSettings.spells.height)

	--target container
	window.container_alvos:SetPoint (unpack (containerSettings.targets.point))
	window.container_alvos:SetSize (containerSettings.targets.width, containerSettings.targets.height)

	--texts
	window.targets:SetPoint ("TOPLEFT", window.container_alvos, "TOPLEFT", 3, 18)
	window.nome:SetPoint ("TOPLEFT", window, "TOPLEFT", 105, -48)

	--report button
	window.topleft_report:SetPoint ("BOTTOMLEFT", window.container_barras, "TOPLEFT",  43, 2)

	--icons
	window.apoio_icone_direito:SetBlendMode ("ADD")
	window.apoio_icone_esquerdo:SetBlendMode ("ADD")

	--no targets texture
	window.no_targets:SetPoint ("BOTTOMLEFT", window.container_alvos, "BOTTOMLEFT", 0, 0)
	window.no_targets:SetSize (418, 150)
	window.no_targets:SetAlpha (0.4)

	--right panel textures
	window.bg2_sec_texture:SetPoint ("TOPLEFT", window.bg1_sec_texture, "TOPLEFT", 7, 0)
	window.bg2_sec_texture:SetPoint ("BOTTOMRIGHT", window.bg1_sec_texture, "BOTTOMRIGHT", -30, 0)

	window.bg3_sec_texture:SetPoint ("TOPLEFT", window.bg2_sec_texture, "TOPLEFT", 0, 0)
	window.bg3_sec_texture:SetPoint ("BOTTOMRIGHT", window.bg2_sec_texture, "BOTTOMRIGHT", 0, 0)
	window.bg3_sec_texture:SetTexture (0, 0, 0, 0.3)

	--the 5 spell details blocks - not working
	for i, infoblock in _ipairs (_detalhes.janela_info.grupos_detalhes) do
		infoblock.bg:SetSize (330, 47)
	end
	local xLocation = {-85, -136, -191, -246, -301, -356}
	local heightTable = {50, 50, 50, 50, 50, 48}

	for i = 1, spellInfoSettings.amount do
		window ["right_background" .. i]:SetPoint ("TOPLEFT", window, "TOPLEFT", 351, xLocation [i])
		window ["right_background" .. i]:SetSize (spellInfoSettings.width, heightTable [i])

	end

	--seta configs dos 5 blocos da direita
	info:SetDetailInfoConfigs ("Interface\\AddOns\\Details\\images\\bar_serenity", {1, 1, 1, 0.35}, -6 + 100, 0)

	window.bg1_sec_texture:SetPoint ("TOPLEFT", window.bg1, "TOPLEFT", 446, -86)
	-- vstavka 337
	window.bg1_sec_texture:SetWidth (410)
	window.bg1_sec_texture:SetHeight (362)

	--container 3 bars
	local y_start = -10

	local janela = window.container_detalhes

	container3_bars_pointFunc = function (barra, index)
		local y = (index-1) * 17
		y = y*-1

		barra:SetPoint ("LEFT", info.bg1_sec_texture, "LEFT", 0, 0)
		barra:SetPoint ("RIGHT", info.bg1_sec_texture, "RIGHT", 0, 0)

		barra:SetPoint ("TOP", janela, "TOP", 0, y+y_start)
	end

	for index, barra in _ipairs (window.barras3) do
		container3_bars_pointFunc (barra, index)
	end

	--scrollbar
	do
		--get textures
		local normalTexture = window.container_barras.cima:GetNormalTexture()
		local pushedTexture = window.container_barras.cima:GetPushedTexture()
		local disabledTexture = window.container_barras.cima:GetDisabledTexture()

		--set the new textures
		normalTexture:SetTexture ([[Interface\Buttons\Arrow-Up-Up]])
		pushedTexture:SetTexture ([[Interface\Buttons\Arrow-Up-Down]])
		disabledTexture:SetTexture ([[Interface\Buttons\Arrow-Up-Disabled]])

		normalTexture:SetPoint ("TOPLEFT", window.container_barras.cima, "TOPLEFT", 1, 0)
		normalTexture:SetPoint ("BOTTOMRIGHT", window.container_barras.cima, "BOTTOMRIGHT", 1, 0)
		pushedTexture:SetPoint ("TOPLEFT", window.container_barras.cima, "TOPLEFT", 1, 0)
		pushedTexture:SetPoint ("BOTTOMRIGHT", window.container_barras.cima, "BOTTOMRIGHT", 1, 0)
		disabledTexture:SetPoint ("TOPLEFT", window.container_barras.cima, "TOPLEFT", 1, 0)
		disabledTexture:SetPoint ("BOTTOMRIGHT", window.container_barras.cima, "BOTTOMRIGHT", 1, 0)

		disabledTexture:SetAlpha (0.5)

		window.container_barras.cima:SetSize (16, 16)
		window.container_barras.cima:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1, bgFile = [[Interface\AddOns\Details\images\background]]})
		window.container_barras.cima:SetBackdropColor (0, 0, 0, 0.3)
		window.container_barras.cima:SetBackdropBorderColor (0, 0, 0, 1)
	end

	do
		--get textures
		local normalTexture = window.container_barras.baixo:GetNormalTexture()
		local pushedTexture = window.container_barras.baixo:GetPushedTexture()
		local disabledTexture = window.container_barras.baixo:GetDisabledTexture()

		--set the new textures
		normalTexture:SetTexture ([[Interface\Buttons\Arrow-Down-Up]])
		pushedTexture:SetTexture ([[Interface\Buttons\Arrow-Down-Down]])
		disabledTexture:SetTexture ([[Interface\Buttons\Arrow-Down-Disabled]])

		normalTexture:SetPoint ("TOPLEFT", window.container_barras.baixo, "TOPLEFT", 1, -4)
		normalTexture:SetPoint ("BOTTOMRIGHT", window.container_barras.baixo, "BOTTOMRIGHT", 1, -4)

		pushedTexture:SetPoint ("TOPLEFT", window.container_barras.baixo, "TOPLEFT", 1, -4)
		pushedTexture:SetPoint ("BOTTOMRIGHT", window.container_barras.baixo, "BOTTOMRIGHT", 1, -4)

		disabledTexture:SetPoint ("TOPLEFT", window.container_barras.baixo, "TOPLEFT", 1, -4)
		disabledTexture:SetPoint ("BOTTOMRIGHT", window.container_barras.baixo, "BOTTOMRIGHT", 1, -4)

		disabledTexture:SetAlpha (0.5)

		window.container_barras.baixo:SetSize (16, 16)
		window.container_barras.baixo:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1, bgFile = [[Interface\AddOns\Details\images\background]]})
		window.container_barras.baixo:SetBackdropColor (0, 0, 0, 0.3)
		window.container_barras.baixo:SetBackdropBorderColor (0, 0, 0, 1)
	end

	window.container_barras.slider:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1, bgFile = [[Interface\AddOns\Details\images\background]]})
	window.container_barras.slider:SetBackdropColor (0, 0, 0, 0.35)
	window.container_barras.slider:SetBackdropBorderColor (0, 0, 0, 1)

	window.container_barras.slider:Altura (containerSettings.spells.scrollHeight)
	window.container_barras.slider:cimaPoint (0, 13)
	window.container_barras.slider:baixoPoint (0, -13)

	window.container_barras.slider.thumb:SetTexture ([[Interface\AddOns\Details\images\icons2]])
	window.container_barras.slider.thumb:SetTexCoord (482/512, 492/512, 104/512, 120/512)
	window.container_barras.slider.thumb:SetSize (12, 12)
	window.container_barras.slider.thumb:SetVertexColor (0.6, 0.6, 0.6, 0.95)

	--


	do
		local f = window.container_alvos

		--get textures
		local normalTexture = f.cima:GetNormalTexture()
		local pushedTexture = f.cima:GetPushedTexture()
		local disabledTexture = f.cima:GetDisabledTexture()

		--set the new textures
		normalTexture:SetTexture ([[Interface\Buttons\Arrow-Up-Up]])
		pushedTexture:SetTexture ([[Interface\Buttons\Arrow-Up-Down]])
		disabledTexture:SetTexture ([[Interface\Buttons\Arrow-Up-Disabled]])

		normalTexture:SetPoint ("TOPLEFT", f.cima, "TOPLEFT", 1, 0)
		normalTexture:SetPoint ("BOTTOMRIGHT", f.cima, "BOTTOMRIGHT", 1, 0)
		pushedTexture:SetPoint ("TOPLEFT", f.cima, "TOPLEFT", 1, 0)
		pushedTexture:SetPoint ("BOTTOMRIGHT", f.cima, "BOTTOMRIGHT", 1, 0)
		disabledTexture:SetPoint ("TOPLEFT", f.cima, "TOPLEFT", 1, 0)
		disabledTexture:SetPoint ("BOTTOMRIGHT", f.cima, "BOTTOMRIGHT", 1, 0)

		disabledTexture:SetAlpha (0.5)

		f.cima:SetSize (16, 16)
		f.cima:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1, bgFile = [[Interface\AddOns\Details\images\background]]})
		f.cima:SetBackdropColor (0, 0, 0, 0.3)
		f.cima:SetBackdropBorderColor (0, 0, 0, 1)
	end

	do
		local f = window.container_alvos

		--get textures
		local normalTexture = f.baixo:GetNormalTexture()
		local pushedTexture = f.baixo:GetPushedTexture()
		local disabledTexture = f.baixo:GetDisabledTexture()

		--set the new textures
		normalTexture:SetTexture ([[Interface\Buttons\Arrow-Down-Up]])
		pushedTexture:SetTexture ([[Interface\Buttons\Arrow-Down-Down]])
		disabledTexture:SetTexture ([[Interface\Buttons\Arrow-Down-Disabled]])

		normalTexture:SetPoint ("TOPLEFT", f.baixo, "TOPLEFT", 1, -4)
		normalTexture:SetPoint ("BOTTOMRIGHT", f.baixo, "BOTTOMRIGHT", 1, -4)

		pushedTexture:SetPoint ("TOPLEFT", f.baixo, "TOPLEFT", 1, -4)
		pushedTexture:SetPoint ("BOTTOMRIGHT", f.baixo, "BOTTOMRIGHT", 1, -4)

		disabledTexture:SetPoint ("TOPLEFT", f.baixo, "TOPLEFT", 1, -4)
		disabledTexture:SetPoint ("BOTTOMRIGHT", f.baixo, "BOTTOMRIGHT", 1, -4)

		disabledTexture:SetAlpha (0.5)

		f.baixo:SetSize (16, 16)
		f.baixo:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1, bgFile = [[Interface\AddOns\Details\images\background]]})
		f.baixo:SetBackdropColor (0, 0, 0, 0.3)
		f.baixo:SetBackdropBorderColor (0, 0, 0, 1)
	end

	window.container_alvos.slider:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1, bgFile = [[Interface\AddOns\Details\images\background]]})
	window.container_alvos.slider:SetBackdropColor (0, 0, 0, 0.35)
	window.container_alvos.slider:SetBackdropBorderColor (0, 0, 0, 1)

	window.container_alvos.slider:Altura (137)
	window.container_alvos.slider:cimaPoint (0, 13)
	window.container_alvos.slider:baixoPoint (0, -13)

	window.container_alvos.slider.thumb:SetTexture ([[Interface\AddOns\Details\images\icons2]])
	window.container_alvos.slider.thumb:SetTexCoord (482/512, 492/512, 104/512, 120/512)
	window.container_alvos.slider.thumb:SetSize (12, 12)
	window.container_alvos.slider.thumb:SetVertexColor (0.6, 0.6, 0.6, 0.95)

	--class icon
	window.SetClassIcon = function (player, class)
		window.nome:SetTextColor (1, 1, 1, 1)
		if (player.spellicon) then
			window.classe_icone:SetTexture(player.spellicon)
			window.classe_icone:SetTexCoord(.1, .9, .1, .9)
	
		elseif (player.spec and _detalhes.class_specs_coords [player.spec]) then

		-- if (player.spec) then
			window.classe_icone:SetTexture ([[Interface\AddOns\Details\images\spec_icons_normal_alpha]])
			window.classe_icone:SetTexCoord (_unpack (_detalhes.class_specs_coords [player.spec]))
			--esta_barra.icone_classe:SetVertexColor (1, 1, 1)
		else
			local coords = CLASS_ICON_TCOORDS [class]
			if (coords) then
				info.classe_icone:SetTexture ([[Interface\Glues\CHARACTERCREATE\UI-CHARACTERCREATE-CLASSES]])
				local l, r, t, b = unpack (coords)
				info.classe_icone:SetTexCoord (l+0.01953125, r-0.01953125, t+0.01953125, b-0.01953125)
			else

				local c = _detalhes.class_coords ["MONSTER"]
				info.classe_icone:SetTexture ("Interface\\AddOns\\Details\\images\\classes")
				info.classe_icone:SetTexCoord (c[1], c[2], c[3], c[4])
			end
		end
	end
end
_detalhes:InstallPDWSkin ("ElvUI", {func = elvui_skin, author = "Accidev", version = "v1.0", desc = "Skin compatible with ElvUI addon."})

--> search key: ~create ~inicio ~start
function gump:CriaJanelaInfo()

	--> cria a janela em si
	local este_gump = info
	este_gump.Loaded = true

	este_gump:SetFrameStrata ("HIGH")
	este_gump:SetToplevel (true)

	este_gump.extra_frames = {}

	--> fehcar com o esc
	tinsert (UISpecialFrames, este_gump:GetName())

	--> propriedades da janela
	este_gump:SetPoint ("CENTER", UIParent)

	este_gump:SetWidth (PLAYER_DETAILS_WINDOW_WIDTH)
	este_gump:SetHeight (PLAYER_DETAILS_WINDOW_HEIGHT)

	este_gump:EnableMouse (true)
	este_gump:SetResizable (false)
	este_gump:SetMovable (true)

	este_gump.SummaryWindowWidgets = CreateFrame ("Frame", "DetailsPlayerDetailsWindowSummaryWidgets", este_gump)
	local SWW = este_gump.SummaryWindowWidgets
	SWW:SetAllPoints()
	SummaryWidgets[#SummaryWidgets+1] = SWW

	local scaleConfig = setmetatable ({}, {
		__index = function (_, key) return Details.player_details_window [key] end,
		__newindex = function (_, key, value) Details.player_details_window [key] = value end,
	})
	este_gump.ScaleBar = Details.gump:CreateScaleBar (este_gump, scaleConfig)

	--> joga a janela para a global
	_detalhes.janela_info = este_gump

	--> icone da classe no canto esquerdo superior
	este_gump.classe_icone = este_gump:CreateTexture (nil, "BACKGROUND")
	este_gump.classe_icone:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", 4, 0)
	este_gump.classe_icone:SetWidth (64)
	este_gump.classe_icone:SetHeight (64)
	este_gump.classe_icone:SetDrawLayer ("BACKGROUND", 1)
	--> complemento do icone
	este_gump.classe_iconePlus = este_gump:CreateTexture (nil, "BACKGROUND")
	este_gump.classe_iconePlus:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", 4, 0)
	este_gump.classe_iconePlus:SetWidth (64)
	este_gump.classe_iconePlus:SetHeight (64)
	este_gump.classe_iconePlus:SetDrawLayer ("BACKGROUND", 2)

	--> top left
	este_gump.bg1 = este_gump:CreateTexture ("DetailsPSWBackground", "BORDER")
	este_gump.bg1:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", 0, 0)
	este_gump.bg1:SetDrawLayer ("BORDER", 1)

	--> bot�o de fechar
	este_gump.close_button = _CreateFrame ("Button", nil, este_gump, "UIPanelCloseButton")
	este_gump.close_button:SetWidth (32)
	este_gump.close_button:SetHeight (32)
	este_gump.close_button:SetPoint ("TOPRIGHT", este_gump, "TOPRIGHT", 5, -8)
	este_gump.close_button:SetText ("X")
	este_gump.close_button:SetFrameLevel (este_gump:GetFrameLevel()+5)


	--> �cone da magia selecionada para mais detalhes
	este_gump.bg_icone_bg = este_gump:CreateTexture (nil, "ARTWORK")
	este_gump.bg_icone_bg:SetPoint ("TOPRIGHT", este_gump, "TOPRIGHT",  -15, -12)
	este_gump.bg_icone_bg:SetTexture ("Interface\\AddOns\\Details\\images\\icone_bg_fundo")
	este_gump.bg_icone_bg:SetDrawLayer ("ARTWORK", -1)
	este_gump.bg_icone_bg:Show()

	este_gump.bg_icone = este_gump:CreateTexture (nil, "OVERLAY")
	este_gump.bg_icone:SetPoint ("TOPRIGHT", este_gump, "TOPRIGHT",  -15, -12)
	este_gump.bg_icone:SetTexture ("Interface\\AddOns\\Details\\images\\icone_bg")
	este_gump.bg_icone:Show()

	--> bot�o de op��es
	local open_options = function()
		_detalhes:OpenOptionsWindow (info.instancia, false, 6)
		_detalhes:OpenOptionsWindow (info.instancia, false, 6)
	end
	este_gump.options_button = gump:CreateButton (este_gump, open_options, 16, 16, nil, nil, nil, [[Interface\Buttons\UI-OptionsButton]])
	este_gump.options_button:SetPoint ("TOPRIGHT", este_gump, "TOPRIGHT", -26, -16)
	este_gump.options_button:SetAlpha (0.5)
--	este_gump.options_button.button:GetNormalTexture():SetDesaturated (true)
	este_gump.options_button.tooltip = "Select Skin"

	--> desativando o bot�o de config
	este_gump.options_button:Hide()

	--> titulo
	gump:NewLabel (este_gump, este_gump, nil, "title_string", Loc ["STRING_PLAYER_DETAILS"], "GameFontHighlightLeft", 12, {227/255, 186/255, 4/255})
	este_gump.title_string:SetPoint ("CENTER", este_gump, "CENTER")
	este_gump.title_string:SetPoint ("TOP", este_gump, "TOP", 0, -18)

	este_gump.spell_icone = este_gump:CreateTexture (nil, "ARTWORK")
	este_gump.spell_icone:SetPoint ("BOTTOMRIGHT", este_gump.bg_icone, "BOTTOMRIGHT",  -19, 2)
	este_gump.spell_icone:SetWidth (35)
	este_gump.spell_icone:SetHeight (34)
	este_gump.spell_icone:SetDrawLayer ("ARTWORK", 0)
	este_gump.spell_icone:Show()
	este_gump.spell_icone:SetTexCoord (4/64, 60/64, 4/64, 60/64)

	--> coisinhas do lado do icone
	este_gump.apoio_icone_esquerdo = este_gump:CreateTexture (nil, "ARTWORK")
	este_gump.apoio_icone_direito = este_gump:CreateTexture (nil, "ARTWORK")
	este_gump.apoio_icone_esquerdo:SetTexture ("Interface\\PaperDollInfoFrame\\PaperDollSidebarTabs")
	este_gump.apoio_icone_direito:SetTexture ("Interface\\PaperDollInfoFrame\\PaperDollSidebarTabs")

	local apoio_altura = 13/256
	este_gump.apoio_icone_esquerdo:SetTexCoord (0, 1, 0, apoio_altura)
	este_gump.apoio_icone_direito:SetTexCoord (0, 1, apoio_altura+(1/256), apoio_altura+apoio_altura)

	este_gump.apoio_icone_esquerdo:SetPoint ("BOTTOMRIGHT", este_gump.bg_icone, "BOTTOMLEFT",  42, 0)
	este_gump.apoio_icone_direito:SetPoint ("BOTTOMLEFT", este_gump.bg_icone, "BOTTOMRIGHT",  -17, 0)

	este_gump.apoio_icone_esquerdo:SetWidth (64)
	este_gump.apoio_icone_esquerdo:SetHeight (13)
	este_gump.apoio_icone_direito:SetWidth (64)
	este_gump.apoio_icone_direito:SetHeight (13)


-------------------------------------------------

	local alpha_bgs = 1

	-- backgrounds das 5 boxes do lado direito
		local right_background_X = 457
		local right_background_Y = {-85, -136, -191, -246, -301, -356}

		for i = 1, spellInfoSettings.amount do
			local right_background1 = CreateFrame ("Frame", "DetailsPlayerDetailsWindow_right_background" .. i, SWW)
			right_background1:EnableMouse (false)
			right_background1:SetPoint ("TOPLEFT", este_gump, "TOPLEFT", right_background_X, right_background_Y [i])
			right_background1:SetSize (220, 43)
			Details.gump:ApplyStandardBackdrop (right_background1)
			este_gump ["right_background" .. i] = right_background1
		end

	-- fundos especiais de friendly fire e outros
		este_gump.bg1_sec_texture = SWW:CreateTexture ("DetailsPlayerDetailsWindow_BG1_SEC_Texture", "BORDER")
		este_gump.bg1_sec_texture:SetDrawLayer ("BORDER", 4)
		este_gump.bg1_sec_texture:SetPoint ("TOPLEFT", este_gump.bg1, "TOPLEFT", 450, -86)
		este_gump.bg1_sec_texture:SetHeight (462)
		-- vstavka 300
		este_gump.bg1_sec_texture:SetWidth (264)

		este_gump.bg2_sec_texture = SWW:CreateTexture ("DetailsPlayerDetailsWindow_BG2_SEC_Texture", "BORDER")
		este_gump.bg2_sec_texture:SetDrawLayer ("BORDER", 3)
		este_gump.bg2_sec_texture:SetPoint ("TOPLEFT", este_gump.bg1_sec_texture, "TOPLEFT", 8, 0)
		este_gump.bg2_sec_texture:SetPoint ("BOTTOMRIGHT", este_gump.bg1_sec_texture, "BOTTOMRIGHT", -30, 0)
		este_gump.bg2_sec_texture:Hide()

		este_gump.bg3_sec_texture = SWW:CreateTexture ("DetailsPlayerDetailsWindow_BG3_SEC_Texture", "BORDER")
		este_gump.bg3_sec_texture:SetDrawLayer ("BORDER", 2)
		este_gump.bg3_sec_texture:SetPoint ("TOPLEFT", este_gump.bg2_sec_texture, "TOPLEFT", 0, 0)
		este_gump.bg3_sec_texture:SetPoint ("BOTTOMRIGHT", este_gump.bg2_sec_texture, "BOTTOMRIGHT", 0, 0)
		--este_gump.bg3_sec_texture:SetTexture (0, 0, 0, 1)
		este_gump.bg3_sec_texture:Hide()

		este_gump.no_targets = SWW:CreateTexture ("DetailsPlayerDetailsWindow_no_targets", "overlay")
		este_gump.no_targets:SetPoint ("BOTTOMLEFT", este_gump, "BOTTOMLEFT", 20, 6)
		este_gump.no_targets:SetSize (301, 100)
		este_gump.no_targets:SetTexture ([[Interface\QUESTFRAME\UI-QUESTLOG-EMPTY-TOPLEFT]])
		este_gump.no_targets:SetTexCoord (0.015625, 1, 0.01171875, 0.390625)
		este_gump.no_targets:SetDesaturated (true)
		este_gump.no_targets:SetAlpha (.7)
		este_gump.no_targets.text = SWW:CreateFontString (nil, "overlay", "GameFontNormal")
		este_gump.no_targets.text:SetPoint ("CENTER", este_gump.no_targets, "CENTER")
		este_gump.no_targets.text:SetText (Loc ["STRING_NO_TARGET_BOX"])
		este_gump.no_targets.text:SetTextColor (1, 1, 1, .4)
		este_gump.no_targets:Hide()

	--> cria os textos da janela
	cria_textos (este_gump, SWW)

	--> cria o frama que vai abrigar as barras das habilidades
	cria_container_barras (este_gump, SWW)

	--> cria o container que vai abrirgar as 5 barras de detalhes
	cria_container_detalhes (este_gump, SWW)

	--> cria o container onde vai abrigar os alvos do jogador
	cria_container_alvos (este_gump, SWW)

	local leftbars1_backgound = CreateFrame ("Frame", "DetailsPlayerDetailsWindow_Left_SpellsBackground", SWW)
	leftbars1_backgound:EnableMouse (false)
	leftbars1_backgound:SetSize (303, 149)
	leftbars1_backgound:SetAlpha (alpha_bgs)
	leftbars1_backgound:SetFrameLevel (SWW:GetFrameLevel())
	Details.gump:ApplyStandardBackdrop (leftbars1_backgound)
	este_gump.leftbars1_backgound = leftbars1_backgound

	local leftbars2_backgound = CreateFrame ("Frame", "DetailsPlayerDetailsWindow_Left_TargetBackground", SWW)
	leftbars2_backgound:EnableMouse (false)
	leftbars2_backgound:SetSize (303, 122)
	leftbars2_backgound:SetAlpha (alpha_bgs)
	leftbars2_backgound:SetFrameLevel (SWW:GetFrameLevel())
	Details.gump:ApplyStandardBackdrop (leftbars2_backgound)
	este_gump.leftbars2_backgound = leftbars2_backgound

	leftbars1_backgound:SetPoint ("TOPLEFT", este_gump.container_barras, "TOPLEFT", -3, 3)
	leftbars1_backgound:SetPoint ("BOTTOMRIGHT", este_gump.container_barras, "BOTTOMRIGHT", 3, -3)
	leftbars2_backgound:SetPoint ("TOPLEFT", este_gump.container_alvos, "TOPLEFT", -3, 23)
	leftbars2_backgound:SetPoint ("BOTTOMRIGHT", este_gump.container_alvos, "BOTTOMRIGHT", 3, 0)

	--> cria as 5 barras de detalhes a direita da janela
	cria_barras_detalhes()

	--> seta os scripts dos frames da janela
	seta_scripts (este_gump)

	--> vai armazenar os objetos das barras de habilidade
	este_gump.barras1 = {}

	--> vai armazenar os objetos das barras de alvos
	este_gump.barras2 = {}

	--> vai armazenar os objetos das barras da caixa especial da direita
	este_gump.barras3 = {}

	este_gump.SetClassIcon = default_icon_change

	--> bot�o de reportar da caixa da esquerda, onde fica as barras principais
	este_gump.report_esquerda = gump:NewDetailsButton (SWW, este_gump, nil, _detalhes.Reportar, este_gump, 1, 16, 16,
	"Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", nil, "DetailsJanelaInfoReport2")
	--este_gump.report_esquerda:SetPoint ("BOTTOMLEFT", este_gump.container_barras, "TOPLEFT",  281, 3)
	este_gump.report_esquerda:SetPoint ("BOTTOMLEFT", este_gump.container_barras, "TOPLEFT",  33, 3)
	este_gump.report_esquerda:SetFrameLevel (este_gump:GetFrameLevel()+2)
	este_gump.topleft_report = este_gump.report_esquerda

	--> bot�o de reportar da caixa dos alvos
	este_gump.report_alvos = gump:NewDetailsButton (SWW, este_gump, nil, _detalhes.Reportar, este_gump, 3, 16, 16,
	"Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", nil, "DetailsJanelaInfoReport3")
	este_gump.report_alvos:SetPoint ("BOTTOMRIGHT", este_gump.container_alvos, "TOPRIGHT",  -2, -1)
	este_gump.report_alvos:SetFrameLevel (3) --> solved inactive problem

	--> bot�o de reportar da caixa da direita, onde est�o os 5 quadrados
	este_gump.report_direita = gump:NewDetailsButton (SWW, este_gump, nil, _detalhes.Reportar, este_gump, 2, 16, 16,
	"Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", "Interface\\COMMON\\VOICECHAT-ON", nil, "DetailsJanelaInfoReport4")
	este_gump.report_direita:SetPoint ("TOPRIGHT", este_gump, "TOPRIGHT",  -10, -70)
	este_gump.report_direita:Show()

	--> statusbar
	local statusBar = CreateFrame ("Frame", nil, este_gump)
	statusBar:SetPoint ("BOTTOMLEFT", este_gump, "BOTTOMLEFT")
	statusBar:SetPoint ("BOTTOMRIGHT", este_gump, "BOTTOMRIGHT")
	statusBar:SetHeight (PLAYER_DETAILS_STATUSBAR_HEIGHT)
	DetailsFramework:ApplyStandardBackdrop (statusBar)
	statusBar:SetAlpha (PLAYER_DETAILS_STATUSBAR_ALPHA)

	statusBar.Text = DetailsFramework:CreateLabel (statusBar)
	statusBar.Text:SetPoint ("LEFT", 2, 0)

	function este_gump:SetStatusbarText (text, fontSize, fontColor)
		if (not text) then
			este_gump:SetStatusbarText ("Details! Damage Meter | Use '/details stats' for statistics", 10, "gray")
			return
		end
		statusBar.Text.text = text
		statusBar.Text.fontsize = fontSize
		statusBar.Text.fontcolor = fontColor
	end

	--set default text
	este_gump:SetStatusbarText()

	--> apply default skin
	_detalhes:ApplyPDWSkin()

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> tabs

	local red = "FFFFAAAA"
	local green = "FFAAFFAA"

	--> tabs:
	--> tab default

	local iconTableSummary = {
		texture = [[Interface\AddOns\Details\images\icons]],
		coords = {238/512, 255/512, 0, 18/512},
		width = 16,
		height = 16,
	}

	_detalhes:CreatePlayerDetailsTab ("Summary", Loc ["STRING_SPELLS"], --[1] tab name [2] localized name
			function (tabOBject, playerObject) --[2] condition
				if (playerObject) then
					return true
				else
					return false
				end
			end,
			nil, --[3] fill function
			function() --[4] onclick
				for _, tab in _ipairs (_detalhes.player_details_tabs) do
					tab.frame:Hide()
				end
			end,
			nil, --[5] oncreate
			iconTableSummary --icon table
	)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> ~auras

	local auras_tab_create = function (tab, frame)
		local DF = _detalhes.gump
		local scroll_line_amount = 22
		local scroll_width = 410
		local scrollHeight = 445
		local scroll_line_height = 19
		local text_size = 10

		local debuffScrollStartX = 445

		local headerOffsetsBuffs = {
			--buff label, uptime, applications, refreshes, wa
			6, 190, 290, 336, 380
		}

		local headerOffsetsDebuffs = {
			--debuff label, uptime, applications, refreshes, wa
			426, 630, 729, 775, 820
		}

		local line_onenter = function (self)
			GameTooltip:SetOwner (self, "ANCHOR_TOPRIGHT")
			_detalhes:GameTooltipSetSpellByID (self.spellID)
			GameTooltip:Show()
			self:SetBackdropColor (1, 1, 1, .2)
		end

		local line_onleave = function (self)
			GameTooltip:Hide()
			self:SetBackdropColor (unpack (self.BackgroundColor))
		end

		local line_onclick = function (self)

		end

		--buff scroll
		--icon - name - applications - refreshes - uptime
		--

		local wa_button = function (self, mouseButton, spellID, auraType)
			if spellID then
			local spellName, _, spellIcon = GetSpellInfo (spellID)
			_detalhes:OpenAuraPanel (spellID, spellName, spellIcon, nil, auraType == "BUFF" and 4 or 2, 1)
			else
				print("У вас не установлен аддон WeakAuras")
			end
		end

		local scroll_createline = function (self, index)
			local line = CreateFrame ("button", "$parentLine" .. index, self)
			line:SetPoint ("TOPLEFT", self, "TOPLEFT", 1, -((index-1)*(scroll_line_height+1)))
			line:SetSize (scroll_width -2, scroll_line_height)
			line:SetScript ("OnEnter", line_onenter)
			line:SetScript ("OnLeave", line_onleave)
			line:SetScript ("OnClick", line_onclick)

			line:SetBackdrop ({bgFile = [[Interface\Tooltips\UI-Tooltip-Background]], tileSize = 64, tile = true})
			line:SetBackdropColor (0, 0, 0, 0.2)

			local icon = line:CreateTexture ("$parentIcon", "overlay")
			icon:SetSize (scroll_line_height -2 , scroll_line_height - 2)
			local name = line:CreateFontString ("$parentName", "overlay", "GameFontNormal")
			local uptime = line:CreateFontString ("$parentUptime", "overlay", "GameFontNormal")
			local apply = line:CreateFontString ("$parentApplications", "overlay", "GameFontNormal")
			local refresh = line:CreateFontString ("$parentRefreshes", "overlay", "GameFontNormal")

			local waButton = DF:CreateButton (line, wa_button, 18, 18)
			waButton:SetIcon ([[Interface\AddOns\WeakAuras\Media\Textures\icon]])

			DF:SetFontSize (name, text_size)
			DF:SetFontSize (uptime, text_size)
			DF:SetFontSize (apply, text_size)
			DF:SetFontSize (refresh, text_size)

			icon:SetPoint ("LEFT", line, "LEFT", 2, 0)
			name:SetPoint ("LEFT", icon, "RIGHT", 2, 0)
			uptime:SetPoint ("LEFT", line, "LEFT", 186, 0)
			apply:SetPoint ("LEFT", line, "LEFT", 276, 0)
			refresh:SetPoint ("LEFT", line, "LEFT", 322, 0)
			waButton:SetPoint ("LEFT", line, "LEFT", 372, 0)

			line.Icon = icon
			line.Name = name
			line.Uptime = uptime
			line.Apply = apply
			line.Refresh = refresh
			line.WaButton = waButton

			name:SetJustifyH ("LEFT")
			name:SetWidth(162)
			name:SetWordWrap(false)
			uptime:SetJustifyH ("LEFT")

			apply:SetJustifyH ("CENTER")
			refresh:SetJustifyH ("CENTER")
			apply:SetWidth (26)
			refresh:SetWidth (26)

			return line
		end

		local line_bg_color = {{1, 1, 1, .1}, {1, 1, 1, 0}}

		local scroll_buff_refresh = function (self, data, offset, total_lines)

			local haveWA = _G.WeakAuras

			for i = 1, total_lines do
				local index = i + offset
				local aura = data [index]

				if (aura) then
					local line = self:GetLine (i)
					line.spellID = aura.spellID
					line.Icon:SetTexture (aura [1])

					line.Icon:SetTexCoord (.1, .9, .1, .9)

					line.Name:SetText (aura [2])
					line.Uptime:SetText (DF:IntegerToTimer (aura [3]) .. " (|cFFBBAAAA" .. floor (aura [6]) .. "%|r)")
					line.Apply:SetText (aura [4])
					line.Refresh:SetText (aura [5])

					if (haveWA) then
						line.WaButton:Enable()
						line.WaButton:SetClickFunction (wa_button, aura.spellID, line.AuraType)
					else
						line.WaButton:Disable()
					end

					if (i%2 == 0) then
						line:SetBackdropColor (unpack (line_bg_color [1]))
						line.BackgroundColor = line_bg_color [1]
					else
						line:SetBackdropColor (unpack (line_bg_color [2]))
						line.BackgroundColor = line_bg_color [2]
					end
				end
			end
		end

		local create_titledesc_frame = function (anchorWidget, desc)
			local f = CreateFrame ("Button", nil, frame)
			f:SetSize (40, 20)
			f:SetPoint ("CENTER", anchorWidget, "CENTER")
			f:SetScript ("OnEnter", function()
				GameTooltip:SetOwner (f, "ANCHOR_TOPRIGHT")
				GameTooltip:AddLine (desc)
				GameTooltip:Show()
			end)
			f:SetScript ("OnLeave", function()
				GameTooltip:Hide()
			end)
			return f
		end



		local buffLabel = DF:CreateLabel (frame, Loc["Buff Name"])
		buffLabel:SetPoint (headerOffsetsBuffs[1], -10)
		local uptimeLabel = DF:CreateLabel (frame, Loc["Uptime"])
		uptimeLabel:SetPoint (headerOffsetsBuffs[2], -10)

		local appliedLabel = DF:CreateLabel (frame, "A")
		appliedLabel:SetPoint (headerOffsetsBuffs[3], -10)
		create_titledesc_frame (appliedLabel.widget, Loc["applications"])

		local refreshedLabel = DF:CreateLabel (frame, "R")
		refreshedLabel:SetPoint (headerOffsetsBuffs[4], -10)
		create_titledesc_frame (refreshedLabel.widget, Loc["refreshes"])

		local waLabel = DF:CreateLabel (frame, "WA")
		waLabel:SetPoint (headerOffsetsBuffs[5], -10)
		create_titledesc_frame (waLabel.widget, Loc["create weak aura"])

		local function scroll_auras(self, offset)
			FauxScrollFrame_OnVerticalScroll(self, offset, self.LineHeight + 1, self.Refresh)
		end

		local buffScroll = DF:CreateScrollBox (frame, "$parentBuffUptimeScroll", scroll_buff_refresh, {}, scroll_width, scrollHeight, scroll_line_amount, scroll_line_height)
		buffScroll:SetPoint ("TOPLEFT", frame, "TOPLEFT", 5, -30)
		for i = 1, scroll_line_amount do
			local line = buffScroll:CreateLine (scroll_createline)
			line.AuraType = "BUFF"
		end
		DF:ReskinSlider (buffScroll)
		buffScroll:SetScript("OnVerticalScroll", scroll_auras)
		tab.BuffScroll = buffScroll

		--debuff scroll
		--icon - name - applications - refreshes - uptime
		--

		local debuffLabel = DF:CreateLabel (frame, Loc["Debuff Name"])
		debuffLabel:SetPoint (headerOffsetsDebuffs[1], -10)
		local uptimeLabel2 = DF:CreateLabel (frame, Loc["Uptime"])
		uptimeLabel2:SetPoint (headerOffsetsDebuffs[2], -10)

		local appliedLabel2 = DF:CreateLabel (frame, "A")
		appliedLabel2:SetPoint (headerOffsetsDebuffs[3], -10)
		create_titledesc_frame (appliedLabel2.widget, Loc["applications"])

		local refreshedLabel2 = DF:CreateLabel (frame, "R")
		refreshedLabel2:SetPoint (headerOffsetsDebuffs[4], -10)
		create_titledesc_frame (refreshedLabel2.widget, Loc["refreshes"])

		local waLabel2 = DF:CreateLabel (frame, "WA")
		waLabel2:SetPoint (headerOffsetsDebuffs[5], -10)
		create_titledesc_frame (waLabel2.widget, Loc["create weak aura"])



		local debuffScroll = DF:CreateScrollBox (frame, "$parentDebuffUptimeScroll", scroll_buff_refresh, {}, scroll_width, scrollHeight, scroll_line_amount, scroll_line_height)
		debuffScroll:SetPoint ("TOPLEFT", frame, "TOPLEFT", debuffScrollStartX, -30)
		for i = 1, scroll_line_amount do
			local line = debuffScroll:CreateLine (scroll_createline)
			line.AuraType = "DEBUFF"
		end
		DF:ReskinSlider (debuffScroll)
		debuffScroll:SetScript("OnVerticalScroll", scroll_auras)

		tab.DebuffScroll = debuffScroll
	end

	local function fill_auras(scroll, spells, combatTime)
		local rows = {}
		if spells and spells._ActorTable then
			for id, spell in _pairs(spells._ActorTable) do
				local name, _, icon = _GetSpellInfo(id)
				local uptime = spell.uptime or 0
				rows[#rows+1] = {icon, name, uptime, spell.appliedamt or 0, spell.refreshamt or 0, info.Percent(uptime, combatTime), spellID = id}
			end
		end
		_table_sort(rows, _detalhes.Sort3)
		scroll:SetData(rows)
		_G[scroll:GetName() .. "ScrollBar"]:SetValue(0)
		FauxScrollFrame_SetOffset(scroll, 0)
		scroll:Refresh()
	end

	local auras_tab_fill = function (tab, player, combat)
		local misc = combat:GetActor(4, player.nome)
		local duration = combat:GetCombatTime()
		fill_auras(tab.BuffScroll, misc and misc.buff_uptime_spells, duration)
		fill_auras(tab.DebuffScroll, misc and misc.debuff_uptime_spells, duration)
	end

	local iconTableAuras = {
		texture = [[Interface\AddOns\Details\images\icons]],
		coords = {257/512, 278/512, 0/512, 19/512},
		width = 16,
		height = 16,
	}

	_detalhes:CreatePlayerDetailsTab ("Auras", --[1] tab name
		Loc["Auras"],  --[2] localized name
		function (tabOBject, playerObject)  --[2] condition
			return true
		end,

		auras_tab_fill, --[3] fill function

		nil, --[4] onclick

		auras_tab_create, --[5] oncreate
		iconTableAuras --icon table
	)


----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> ~compare

		local target_texture = [[Interface\Icons\Ability_Hunter_SniperShot]]
		local empty_text = ""

		local negative = red .. "-"
		local positive = green .. "+"

		local bar_color = {.5, .5, .5, .4} -- bar of the second and 3rd player
		local bar_color_on_enter = {.9, .9, .9, .9}

		local frame_backdrop = {edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1, bgFile = [[Interface\AddOns\Details\images\background]], tileSize = 64, tile = true}
		local frame_backdrop_color = {0, 0, 0, 0.35}
		local frame_backdrop_border_color = {0, 0, 0, 0}

		local spell_compare_frame_width = {284, 273, 273}
		local spellBars, targetBars = 15, 12
		local spell_compare_frame_height = spellBars * 15 + 14
		local target_compare_frame_height = targetBars * 15 + 14

		local faction_spells = {
			[31803] = 53742, [53742] = 31803,
			[42463] = 53739, [53739] = 42463,
			[31804] = 53733, [53733] = 31804,
			[31893] = 53719, [53719] = 31893,
			[32221] = 53718, [53718] = 32221,
			[31898] = 53726, [53726] = 31898,
			[32220] = 53725, [53725] = 32220,
		}

		local xLocation = 2
		local yLocation = -20

		local clear_compare_bar = function (bar)
			local data = bar [3]
			data[1], data[2], data[3], data[4], data[5] = nil, nil, nil, nil, nil
			bar [1]:SetTexture (nil)
			bar [2].lefttext:SetText (empty_text)
			bar [2].lefttext:SetTextColor (.5, .5, .5, 1)
			bar [2].righttext:SetText ("")
			bar [2].righttext2:SetText ("")
			bar [2]:SetValue (0)
			bar [2]:SetBackdropColor (1, 1, 1, 0)
		end

		local function difference(first, other)
			if not first or not other then return "-" end
			if first == other then return "0%" end
			if other <= 0 then return "-" end
			local delta = (first - other) * 100 / other
			local value = _math_floor(math.abs(delta) + 0.5)
			if value == 0 then return "0%" end
			if value > 999 then return "|c" .. green .. ">999%|r" end
			return "|c" .. (delta > 0 and positive or negative) .. value .. "%|r"
		end

		local function sort_comparison(a, b)
			if a[2] ~= b[2] then return a[2] > b[2] end
			if a[1] == b[1] then return (a[3] or "") < (b[3] or "") end
			if _type(a[1]) == _type(b[1]) then return a[1] < b[1] end
			return tostring(a[1]) < tostring(b[1])
		end

		local function spell_ranks(rows)
			local ranks = {}
			for index, row in _ipairs(rows) do
				local source = row[3] or false
				local spells = ranks[source]
				if not spells then
					spells = {}
					ranks[source] = spells
				end
				spells[row[1]] = index
			end
			return ranks
		end

		local function matching_rank(ranks, mainRanks, row)
			local source = row[3] or false
			local spells = ranks[source]
			if not spells then return end
			local id = row[1]
			if spells[id] then return spells[id] end
			local other = faction_spells[id]
			if other and not mainRanks[source][other] then return spells[other] end
		end

		local function collect_spells(rows, actor, key, pet)
			local spells = actor and actor.spells and actor.spells._ActorTable
			if not spells then return end
			for id, spell in _pairs(spells) do
				local amount = spell[key] or 0
				if key == "total" or amount > 0 then
					rows[#rows+1] = {id, amount, pet, spell, actor.nome}
				end
			end
		end

		local function comparison_column(actor, tab)
			local spells, targets, ranks = {}, {}, {}
			collect_spells(spells, actor, tab.spellKey)
			if actor.pets then
				for _, name in _ipairs(actor.pets) do
					local pet = tab.combat(actor.tipo, name)
					if pet and pet ~= actor then
						collect_spells(spells, pet, tab.spellKey, (name:gsub(" <.*", "")))
					end
				end
			end
			for name, amount in _pairs(actor[tab.targetKey] or {}) do
				targets[#targets+1] = {name, amount}
			end
			_table_sort(spells, sort_comparison)
			_table_sort(targets, sort_comparison)
			for index, row in _ipairs(targets) do ranks[row[1]] = index end
			local factor = 1
			if info.sub_atributo == 2 then
				local seconds = info.GetActorTime(actor, info.instancia) or 0
				factor = seconds > 0 and 1 / seconds or 0
			end
			return {actor = actor, spells = spells, targets = targets, factor = factor,
				lastEvent = actor.last_event, total = actor[tab.totalKey],
				spellRanks = spell_ranks(spells), targetRanks = ranks}
		end

		local function spell_label(row)
			local name, _, icon = _GetSpellInfo(row[1])
			if row[3] then name = name .. " (|cFFCCBBBB" .. row[3] .. "|r)" end
			return name, icon
		end

		local function show_amount(bar, amount, first, top)
			if first then
				bar.righttext2:SetText(_detalhes:ToK2Min(amount))
				bar.righttext:SetText(difference(first, amount))
			else
				bar.righttext:SetText(_detalhes:ToK2Min(amount))
			end
			bar:SetValue(info.Percent(amount, top))
		end

		local function reset_color(status, column)
			if column == 1 then
				status:SetStatusBarColor(.5, .5, .5, 1)
			else
				status:SetStatusBarColor(_unpack(bar_color))
			end
		end

		local function render_comparison_row(bar, column, row, rank, first, top, target, number)
			if not row then return clear_compare_bar(bar) end
			local texture, status, data = bar[1], bar[2], bar[3]
			local name
			if target then
				name = row[1]
				texture:SetTexture(target_texture)
				texture:SetDesaturated(true)
				texture:SetAlpha(.7)
				data[1], data[2], data[3], data[4] = column.actor.nome, name, row[2], column.actor
			else
				local icon
				name, icon = spell_label(row)
				texture:SetTexture(icon)
				texture:SetTexCoord(_unpack(IconTexCoord))
				local spell = row[4]
				local hits = spell.counter or 0
				data[1] = hits
				data[2] = hits > 0 and row[2] / hits or 0
				data[3] = _math_floor(info.Percent(spell.c_amt or 0, hits))
				data[4], data[5] = row[1], row[5]
			end
			status.lefttext:SetText(rank .. ". " .. name)
			status.lefttext:SetTextColor(1, 1, 1, 1)
			status:SetBackdropColor(1, 1, 1, 0.1)
			reset_color(status, number)
			show_amount(status, row[2] * column.factor, first, top * column.factor)
		end

		local function hide_comparison(frames)
			local hovered = frames[1].hovered
			frames[1].hovered = nil
			for n, frame in _ipairs(frames) do
				frame.tooltip:Hide()
				if hovered then reset_color(frame.bars[hovered.index][2], n) end
			end
		end

		local function refresh_rows(self)
			local columns = self.tab.columns
			local frames, target = self.columns, self.isTarget
			local key = target and "targets" or "spells"
			local main = columns[1]
			local rows = main[key]
			local count = #self.bars
			local offset = math.min(math.max(0, #rows - count), FauxScrollFrame_GetOffset(self))
			local hovered = self.hovered
			hide_comparison(frames)
			for n, frame in _ipairs(frames) do
				local column = columns[n]
				local list = column and column[key]
				local top = list and list[1] and list[1][2] or 0
				for i = 1, count do
					local index = i + offset
					local base = rows[index]
					local rank, first
					if base and column then
						if n == 1 then
							rank = index
						else
							first = base[2] * main.factor
							if target then
								rank = column.targetRanks[base[1]]
							else
								rank = matching_rank(column.spellRanks, main.spellRanks, base)
							end
						end
					end
					render_comparison_row(frame.bars[i], column, rank and list[rank], rank, first, top, target, n)
				end
			end
			if hovered and hovered:IsVisible() then hovered:GetScript("OnEnter")(hovered) end
		end

		local function update_list(frame, size, reset)
			frame.updating = true
			local offset = reset and 0 or math.min(FauxScrollFrame_GetOffset(frame), math.max(0, size - #frame.bars))
			FauxScrollFrame_Update(frame, size, #frame.bars, 15)
			_G[frame:GetName() .. "ScrollBar"]:SetValue(offset * 15)
			FauxScrollFrame_SetOffset(frame, offset)
			frame:Show()
			frame.updating = nil
			refresh_rows(frame)
		end

		local function compare_fill(tab, player, combat)
			local boxes, targets = DetailsPlayerComparisonBox1, DetailsPlayerComparisonTarget1
			local reset = tab.combat ~= combat or not tab.columns or tab.columns[1].actor ~= player or tab.mode ~= info.sub_atributo
			tab.combat, tab.mode = combat, info.sub_atributo
			tab.spellKey, tab.targetKey = "total", "targets"
			local mode = player.tipo == 2 and "STRING_ATTRIBUTE_HEAL_DONE" or "STRING_ATTRIBUTE_DAMAGE_DONE"
			if tab.mode == 2 then
				mode = player.tipo == 2 and "STRING_ATTRIBUTE_HEAL_HPS" or "STRING_ATTRIBUTE_DAMAGE_DPS"
			elseif player.tipo == 2 and tab.mode == 3 then
				tab.spellKey, tab.targetKey, mode = "overheal", "targets_overheal", "STRING_ATTRIBUTE_HEAL_OVERHEAL"
			elseif player.tipo == 2 and tab.mode == 6 then
				tab.spellKey, tab.targetKey, mode = "totalabsorb", "targets_absorbs", "STRING_ABSORBED"
			end
			tab.totalKey = tab.spellKey == "overheal" and "totalover" or tab.spellKey
			local columns = {comparison_column(player, tab)}
			tab.columns = columns
			tab.spells_amt = #columns[1].spells
			local mainName = _detalhes:GetOnlyName(player.nome)
			boxes.name_label:SetText(mainName)
			boxes.name_label_percent:SetText(Loc[mode])
			for n = 2, 3 do
				local box = boxes.columns[n]
				local actor = tab.players[n - 1]
				if actor then columns[n] = comparison_column(actor, tab) end
				box.player = actor and actor.nome
				box.name_label:SetText(actor and _detalhes:GetOnlyName(actor.nome) or "")
				box.name_label_percent:SetText(actor and mainName .. " %" or "")
				if actor then box.NoPLayersToShow:Hide() else box.NoPLayersToShow:Show() end
			end
			boxes.player = player.nome
			update_list(boxes, tab.spells_amt, reset)
			update_list(targets, #columns[1].targets, reset)
		end

		local function refresh_changed(tab)
			for _, column in _ipairs(tab.columns) do
				local actor = column.actor
				if column.total ~= actor[tab.totalKey] or column.lastEvent ~= actor.last_event then
					compare_fill(tab, tab.player, tab.combat)
					return true
				end
			end
		end

		local function scroll_rows(self)
			if not self.updating and self.tab.columns and not refresh_changed(self.tab) then
				refresh_rows(self)
			end
		end

		local targetSkills = {{}, {}, {}}

		local function place_tooltip(frame, status, height)
			local tip = frame.tooltip
			local scale = status:GetEffectiveScale() / UIParent:GetEffectiveScale()
			tip:SetScale(math.min(scale, (UIParent:GetHeight() - 12) / height))
			tip:SetHeight(height)
			tip:ClearAllPoints()
			tip:SetPoint("BOTTOMLEFT", status, "TOPLEFT", -18, 5)
			tip:Show()
		end

		local function start_hover(self, group)
			local data = self:GetParent().bars[self.index][3]
			if group.hovered then hide_comparison(group.columns) end
			if not group.tab.columns then return end
			refresh_changed(group.tab)
			if not data[4] then return end
			group.hovered = self
			return group.tab
		end

		local function on_enter_target(self)
			local group = DetailsPlayerComparisonTarget1
			local tab = start_hover(self, group)
			if not tab then return end
			local target = group.bars[self.index][3][2]
			local main, mainRanks
			for n, column in _ipairs(tab.columns) do
				local frame = group.columns[n]
				local row = frame.bars[self.index]
				local actor = row[3][4]
				if actor then
					local skills = info.GetTargetSpells(actor, target, tab.combat, "spells", tab.targetKey, targetSkills[n])
					local ranks = spell_ranks(skills)
					if n == 1 then
						if #skills == 0 then return end
						main, mainRanks = skills, ranks
						row[2]:SetStatusBarColor(1, 1, 1, 1)
					else
						row[2]:SetStatusBarColor(_unpack(bar_color_on_enter))
					end
					local tip = frame.tooltip
					tip:Reset()
					local used = false
					for i, base in _ipairs(main) do
						local rank = n == 1 and i or matching_rank(ranks, mainRanks, base)
						if rank then
							local skill = skills[rank]
							local bar = tip.bars[i] or tip:CreateBar(i)
							local name, icon = spell_label(skill)
							bar[1]:SetTexture(icon)
							bar[1]:SetTexCoord(_unpack(IconTexCoord))
							bar[2].lefttext:SetText(rank .. ". " .. name)
							bar[2].bg:Show()
							show_amount(bar[2], skill[2] * column.factor, n > 1 and base[2] * tab.columns[1].factor, skills[1][2] * column.factor)
							used = true
						end
					end
					if used then place_tooltip(frame, row[2], #main * 15 + 2) end
				end
			end
		end

		local function on_leave_target(self)
			local group = DetailsPlayerComparisonTarget1
			if group.hovered == self then hide_comparison(group.columns) end
		end

		local function casts_and_uptime(tab, data)
			local actor = tab.combat(4, data[5])
			if not actor then return end
			local spells = actor[tab.player.tipo == 2 and "buff_uptime_spells" or "debuff_uptime_spells"]
			local spell = spells and spells._ActorTable and spells._ActorTable[data[4]]
			local casts = actor.spell_cast
			local count = casts and casts[data[4]]
			if casts and not count then
				local name = GetSpellInfo(data[4])
				if name then
					for id, amount in _pairs(casts) do
						if GetSpellInfo(id) == name then count = (count or 0) + amount end
					end
				end
			end
			return count, spell and spell.uptime
		end

		local function tooltip_stat(tooltip, key, value, base, isMain, formatted)
			local amount = tooltip[key .. "_label3"]
			local percent = tooltip[key .. "_label2"]
			amount:SetText(formatted or value or "-")
			percent:SetText(isMain and (value and "100%" or "-") or difference(base, value))
			gump:SetFontColor(amount, value and "white" or "gray")
			gump:SetFontColor(percent, not isMain and base and value and "white" or "gray")
		end

		local function on_enter(self)
			local group = DetailsPlayerComparisonBox1
			local tab = start_hover(self, group)
			if not tab then return end
			local base = group.bars[self.index][3]
			local mainCasts, mainUptime
			for n, frame in _ipairs(group.columns) do
				local row = frame.bars[self.index]
				local data = row[3]
				if data[4] then
					local main = n == 1
					local casts, uptime = casts_and_uptime(tab, data)
					if main then
						mainCasts, mainUptime = casts, uptime
						row[2]:SetStatusBarColor(1, 1, 1, 1)
					else
						row[2]:SetStatusBarColor(_unpack(bar_color_on_enter))
					end
					local tip = frame.tooltip
					tooltip_stat(tip, "hits", data[1], base[1], main)
					tooltip_stat(tip, "average", data[2], base[2], main, _detalhes:ToK2Min(data[2]))
					tooltip_stat(tip, "crit", data[3], base[3], main, data[3] .. "%")
					tooltip_stat(tip, "casts", casts, mainCasts, main)
					tooltip_stat(tip, "uptime", uptime, mainUptime, main, uptime and string.format("%d:%02d", uptime / 60, uptime % 60))
					place_tooltip(frame, row[2], 77)
				end
			end
		end

		local function on_leave(self)
			local group = DetailsPlayerComparisonBox1
			if group.hovered == self then hide_comparison(group.columns) end
		end

		local compare_create = function (tab, frame)

			local create_bar_text = function (bar, point, x)
				local text = bar:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")
				text:SetFont (SharedMedia:Fetch ("font", "Arial Narrow"), 11)
				text:SetPoint (point, bar, point, x, 0)
				text:SetJustifyH (point)
				text:SetTextColor (1, 1, 1, 1)
				return text
			end

			local create_bar = function (name, parent, index, main, is_target)
				local y = ((index-1) * -15) - 7

				local spellicon = parent:CreateTexture (nil, "overlay")
				spellicon:SetSize (14, 14)
				spellicon:SetPoint ("TOPLEFT", parent, "TOPLEFT", 4, y)
				spellicon:SetTexture ([[Interface\InventoryItems\WoWUnknownItem01]])

				local bar = CreateFrame ("StatusBar", name, parent)
				bar:EnableMouse(true)
				bar.index = index
				bar:SetPoint ("TOPLEFT", spellicon, "TOPRIGHT", 0, 0)
				bar:SetPoint ("TOPRIGHT", parent, "TOPRIGHT", -4, y)
				bar:SetStatusBarTexture ([[Interface\AddOns\Details\images\bar_serenity]])
				bar:SetStatusBarColor (.5, .5, .5, 1)
				bar:SetAlpha (ALPHA_BLEND_AMOUNT)

				bar:SetBackdrop ({bgFile = [[Interface\Tooltips\UI-Tooltip-Background]], tileSize = 64, tile = true})
				bar:SetBackdropColor (1, 1, 1, 0.1)

				bar:SetMinMaxValues (0, 100)
				bar:SetValue (0)
				bar:SetHeight (14)
				bar.icon = spellicon
				bar.icon:SetTexCoord(0, 1, 0, 1)
				if (is_target) then
					bar:SetScript ("OnEnter", on_enter_target)
					bar:SetScript ("OnLeave", on_leave_target)
				else
					bar:SetScript ("OnEnter", on_enter)
					bar:SetScript ("OnLeave", on_leave)
				end

				bar.lefttext = create_bar_text (bar, "LEFT", 4)
				bar.lefttext:SetNonSpaceWrap (true)
				bar.lefttext:SetWordWrap (false)
				bar.righttext = create_bar_text (bar, "RIGHT", -2)
				bar.righttext2 = create_bar_text (bar, "RIGHT", -42)
				bar.lefttext:SetPoint("RIGHT", main and bar.righttext or bar.righttext2, "LEFT", -4, 0)

				parent.bars[#parent.bars+1] = {spellicon, bar, {0, 0, 0}}
			end

			local create_tooltip = function (name)
				local tooltip = CreateFrame ("Frame", name, UIParent)

				_detalhes.gump:CreateBorder (tooltip)

				tooltip:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1, bgFile = [[Interface\AddOns\Details\images\background]], tileSize = 64, tile = true})
				tooltip:SetBackdropColor (0, 0, 0, 1)
				tooltip:SetBackdropBorderColor (0, 0, 0, 1)
				tooltip:SetSize (275, 77)
				tooltip:SetFrameStrata ("tooltip")
				tooltip:SetClampedToScreen(true)
				tooltip:Hide()

				local y = -3
				local x_start = 2

				local background = tooltip:CreateTexture (nil, "border")
				background:SetTexture ([[Interface\SPELLBOOK\Spellbook-Page-1]])
				background:SetTexCoord (.6, 0.1, 0, 0.64453125)
				background:SetVertexColor (0, 0, 0, 0.2)
				background:SetPoint ("TOPLEFT", tooltip, "TOPLEFT", 0, 0)
				background:SetPoint ("BOTTOMRIGHT", tooltip, "BOTTOMRIGHT", 0, 0)

				local label_rows = {{"casts", Loc["COMPARE_CASTS"]}, {"hits", Loc["COMPARE_HITS"]}, {"average", Loc["COMPARE_AVERAGE"]}, {"crit", Loc["COMPARE_CRIT"]}, {"uptime", Loc["COMPARE_UPTIME"]}}
				for i, row in _ipairs (label_rows) do
					local key, ypos = row [1], -2 - ((i-1) * 12) + (y * (i-1))

					local label = tooltip:CreateFontString (nil, "overlay", "GameFontHighlightSmall")
					label:SetPoint ("TOPLEFT", tooltip, "TOPLEFT", x_start, ypos)
					label:SetText (row [2])
					label:SetJustifyH ("LEFT")
					tooltip [key .. "_label"] = label

					local label2 = tooltip:CreateFontString (nil, "overlay", "GameFontHighlightSmall")
					label2:SetPoint ("TOPRIGHT", tooltip, "TOPRIGHT", -x_start, ypos)
					label2:SetText ("0")
					label2:SetJustifyH ("RIGHT")
					tooltip [key .. "_label2"] = label2

					local label3 = tooltip:CreateFontString (nil, "overlay", "GameFontHighlightSmall")
					label3:SetPoint ("TOPRIGHT", tooltip, "TOPRIGHT", -x_start - 46, ypos)
					label3:SetText ("0")
					label3:SetJustifyH ("RIGHT")
					tooltip [key .. "_label3"] = label3
				end

				local bg_texture = [[Interface\AddOns\Details\images\bar_background]]
				local bg_alpha = 1
				local bg_height = 12
				local colors = {{26/255, 26/255, 26/255}, {19/255, 19/255, 19/255}, {26/255, 26/255, 26/255}, {34/255, 39/255, 42/255}, {42/255, 51/255, 60/255}}

				for i = 1, 5 do
					local bg_line1 = tooltip:CreateTexture (nil, "artwork")
					bg_line1:SetTexture (bg_texture)
					bg_line1:SetPoint ("TOPLEFT", tooltip, "TOPLEFT", 0, -2 + (((i-1) * 12) * -1) + (y * (i-1)) + 2)
					bg_line1:SetPoint ("TOPRIGHT", tooltip, "TOPRIGHT", -0, -2 + (((i-1) * 12) * -1)  + (y * (i-1)) + 2)
					bg_line1:SetHeight (bg_height + 4)
					bg_line1:SetAlpha (bg_alpha)
					bg_line1:SetVertexColor (unpack (colors[i]))
				end

				return tooltip
			end

			local create_tooltip_target = function (name)
				local tooltip = CreateFrame ("Frame", name, UIParent)
				tooltip:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1, bgFile = [[Interface\AddOns\Details\images\background]], tileSize = 64, tile = true})
				tooltip:SetBackdropColor (0, 0, 0, 1)
				tooltip:SetBackdropBorderColor (0, 0, 0, 1)
				tooltip:SetSize (175, 67)
				tooltip:SetFrameStrata ("tooltip")
				tooltip:SetClampedToScreen(true)
				tooltip:Hide()
				tooltip.bars = {}

				_detalhes.gump:CreateBorder (tooltip)

				function tooltip:Reset()
					for index, bar in _ipairs (tooltip.bars) do
						bar [1]:SetTexture (nil)
						bar [2].lefttext:SetText ("")
						bar [2].righttext:SetText ("")
						bar [2].righttext2:SetText ("")
						bar [2]:SetValue (0)
						bar [2].bg:Hide()
					end
				end

				local bars_colors = {{19/255, 19/255, 19/255}, {26/255, 26/255, 26/255}}

				function tooltip:CreateBar (index)

					if (index) then
						if (index > #tooltip.bars+1) then
							for i = #tooltip.bars+1, index-1 do
								tooltip:CreateBar()
							end
						end
					end

					local index = #tooltip.bars + 1
					local y = ((index-1) * -15) - 2
					local parent = tooltip

					local spellicon = parent:CreateTexture (nil, "overlay")
					spellicon:SetSize (14, 14)
					spellicon:SetPoint ("TOPLEFT", parent, "TOPLEFT", 1, y)
					spellicon:SetTexture ([[Interface\InventoryItems\WoWUnknownItem01]])

					local bar = CreateFrame ("StatusBar", name .. "Bar" .. index, parent)
					bar.index = index
					bar:SetPoint ("TOPLEFT", spellicon, "TOPRIGHT", 0, 0)
					bar:SetPoint ("TOPRIGHT", parent, "TOPRIGHT", -1, y)
					bar:SetStatusBarTexture ([[Interface\AddOns\Details\images\bar_serenity]])
					bar:SetStatusBarColor (unpack (bar_color))
					bar:SetMinMaxValues (0, 100)
					bar:SetValue (0)
					bar:SetHeight (14)
					bar.icon = spellicon
					bar.icon:SetTexCoord(0, 1, 0, 1)

					bar.lefttext = create_bar_text (bar, "LEFT", 2)
					bar.lefttext:SetNonSpaceWrap (true)
					bar.lefttext:SetWordWrap (false)

					bar.righttext = create_bar_text (bar, "RIGHT", -2)
					bar.righttext2 = create_bar_text (bar, "RIGHT", -42)
					local main = parent == DetailsPlayerComparisonTarget1.tooltip
					bar.lefttext:SetPoint("RIGHT", main and bar.righttext or bar.righttext2, "LEFT", -4, 0)

					local bg_line1 = bar:CreateTexture (nil, "artwork")
					bg_line1:SetTexture ([[Interface\AddOns\Details\images\bar_background]])
					bg_line1:SetAllPoints()
					bg_line1:SetAlpha (0.7)
					bg_line1:SetVertexColor (_unpack (bars_colors [2]))
					bar.bg = bg_line1

					local object = {spellicon, bar}
					tooltip.bars[#tooltip.bars+1] = object
					return object
				end

				local background = tooltip:CreateTexture (nil, "artwork")
				background:SetTexture ([[Interface\SPELLBOOK\Spellbook-Page-1]])
				background:SetTexCoord (.6, 0.1, 0, 0.64453125)
				background:SetVertexColor (0, 0, 0, 0.6)
				background:SetPoint ("TOPLEFT", tooltip, "TOPLEFT", 2, -4)
				background:SetPoint ("BOTTOMRIGHT", tooltip, "BOTTOMRIGHT", -4, 2)

				return tooltip
			end

			local frame1 = CreateFrame ("scrollframe", "DetailsPlayerComparisonBox1", frame, "FauxScrollFrameTemplate")
			frame1:SetScript ("OnVerticalScroll", function (self, offset) FauxScrollFrame_OnVerticalScroll (self, offset, 15, scroll_rows) end)
			frame1:SetSize (spell_compare_frame_width[1], spell_compare_frame_height)
			frame1:SetPoint ("TOPLEFT", frame, "TOPLEFT", xLocation, yLocation)
			_detalhes.gump:ReskinSlider (frame1)

			frame1:SetBackdrop (frame_backdrop)
			frame1:SetBackdropColor (unpack (frame_backdrop_color))
			frame1:SetBackdropBorderColor (unpack (frame_backdrop_border_color))

			--override backdrop settings and use the framework defaults
			Details.gump:ApplyStandardBackdrop (frame1)

			frame1.bars = {}
			frame1.tab = tab
			frame1.tooltip = create_tooltip ("DetailsPlayerComparisonBox1Tooltip")
			frame1.tooltip:SetWidth (spell_compare_frame_width[1])

			local playername1 = frame1:CreateFontString (nil, "overlay", "GameFontNormal")
			playername1:SetPoint ("BOTTOMLEFT", frame1, "TOPLEFT", 2, 0)
			playername1:SetText ("Player 1")
			frame1.name_label = playername1
			frame1.name_label_percent = frame1:CreateFontString(nil, "overlay", "GameFontHighlightSmall")
			frame1.name_label_percent:SetPoint("BOTTOMRIGHT", frame1, "TOPRIGHT", -2, 0)
			frame1.name_label_percent:SetTextColor(.6, .6, .6)
			playername1:SetPoint("RIGHT", frame1.name_label_percent, "LEFT", -5, 0)
			playername1:SetJustifyH("LEFT")
			playername1:SetWordWrap(false)

			--criar as barras do frame1
			for i = 1, spellBars do
				create_bar ("DetailsPlayerComparisonBox1Bar"..i, frame1, i, true)
			end

			--cria o box dos targets
			local target1 = CreateFrame ("scrollframe", "DetailsPlayerComparisonTarget1", frame, "FauxScrollFrameTemplate")
			target1:SetScript ("OnVerticalScroll", function (self, offset) FauxScrollFrame_OnVerticalScroll (self, offset, 15, scroll_rows) end)
			target1:SetSize (spell_compare_frame_width[1], target_compare_frame_height)
			target1:SetPoint ("TOPLEFT", frame1, "BOTTOMLEFT", 0, -10)
			_detalhes.gump:ReskinSlider (target1)

			target1:SetBackdrop (frame_backdrop)
			target1:SetBackdropColor (unpack (frame_backdrop_color))
			target1:SetBackdropBorderColor (unpack (frame_backdrop_border_color))
			target1.bars = {}
			target1.tab = tab
			target1.tooltip = create_tooltip_target ("DetailsPlayerComparisonTarget1Tooltip")
			target1.tooltip:SetWidth (spell_compare_frame_width[1])

			--override backdrop settings and use the framework defaults
			Details.gump:ApplyStandardBackdrop (target1)

			--criar as barras do target1
			for i = 1, targetBars do
				create_bar ("DetailsPlayerComparisonTarget1Bar"..i, target1, i, true, true)
			end

--------------------------------------------

			local previous_box = frame1
			for n = 2, 3 do
				local box = CreateFrame ("Frame", "DetailsPlayerComparisonBox" .. n, frame)
				box:SetPoint ("TOPLEFT", previous_box, "TOPRIGHT", n == 2 and 27 or 5, 0)
				box:SetSize (spell_compare_frame_width[n], spell_compare_frame_height)
				box:SetBackdrop (frame_backdrop)
				box:SetBackdropColor (unpack (frame_backdrop_color))
				box:SetBackdropBorderColor (unpack (frame_backdrop_border_color))
				Details.gump:ApplyStandardBackdrop (box)

				box.bars = {}
				box.tooltip = create_tooltip ("DetailsPlayerComparisonBox" .. n .. "Tooltip")
				box.tooltip:SetWidth (spell_compare_frame_width[n])

				local playername = box:CreateFontString (nil, "overlay", "GameFontNormal")
				playername:SetPoint ("BOTTOMLEFT", box, "TOPLEFT", 2, 0)
				playername:SetText ("Player " .. n)
				box.name_label = playername

				local playername_percent = box:CreateFontString (nil, "overlay", "GameFontHighlightSmall")
				playername_percent:SetPoint ("BOTTOMRIGHT", box, "TOPRIGHT", -2, 0)
				playername_percent:SetText ("Player 1 %")
				playername_percent:SetTextColor (.6, .6, .6)
				box.name_label_percent = playername_percent
				playername_percent:SetWidth(108)
				playername_percent:SetJustifyH("RIGHT")
				playername_percent:SetWordWrap(false)
				playername:SetPoint("RIGHT", playername_percent, "LEFT", -4, 0)
				playername:SetJustifyH("LEFT")
				playername:SetWordWrap(false)

				local noPLayersToShow = box:CreateFontString (nil, "overlay", "GameFontHighlightSmall")
				noPLayersToShow:SetPoint ("CENTER")
				noPLayersToShow:SetText (Loc["There's no more players to compare (with the same class/spec)"])
				noPLayersToShow:SetSize (spell_compare_frame_width[2] - 10, spell_compare_frame_height)
				noPLayersToShow:SetJustifyH ("CENTER")
				noPLayersToShow:SetJustifyV ("CENTER")
				_detalhes.gump:SetFontSize (noPLayersToShow, 14)
				_detalhes.gump:SetFontColor (noPLayersToShow, "gray")
				box.NoPLayersToShow = noPLayersToShow

				for i = 1, spellBars do
					create_bar ("DetailsPlayerComparisonBox" .. n .. "Bar" .. i, box, i)
				end

				local target = CreateFrame ("Frame", "DetailsPlayerComparisonTarget" .. n, frame)
				target:SetSize (spell_compare_frame_width[n], target_compare_frame_height)
				target:SetPoint ("TOPLEFT", box, "BOTTOMLEFT", 0, -10)
				target:SetBackdrop (frame_backdrop)
				target:SetBackdropColor (unpack (frame_backdrop_color))
				target:SetBackdropBorderColor (unpack (frame_backdrop_border_color))
				Details.gump:ApplyStandardBackdrop (target)
				target.bars = {}
				target.tooltip = create_tooltip_target ("DetailsPlayerComparisonTarget" .. n .. "Tooltip")
				target.tooltip:SetWidth (spell_compare_frame_width[n])

				for i = 1, targetBars do
					create_bar ("DetailsPlayerComparisonTarget" .. n .. "Bar" .. i, target, i, nil, true)
				end

				previous_box = box
			end

			frame1.columns = {frame1, DetailsPlayerComparisonBox2, DetailsPlayerComparisonBox3}
			target1.columns = {target1, DetailsPlayerComparisonTarget2, DetailsPlayerComparisonTarget3}
			target1.isTarget = true
			local function scroll_column(self, delta)
				local root = self.scrollOwner
				if not root.tab.columns then return end
				local data = root.tab.columns[1][root.isTarget and "targets" or "spells"]
				if #data > #root.bars then
					local slider = _G[root:GetName() .. "ScrollBar"]
					slider:SetValue(slider:GetValue() - delta * 15)
				end
			end
			for _, root in _ipairs({frame1, target1}) do
				for _, column in _ipairs(root.columns) do
					column.scrollOwner = root
					column:EnableMouseWheel(true)
					column:SetScript("OnMouseWheel", scroll_column)
				end
			end
			frame:SetScript("OnHide", function()
				hide_comparison(frame1.columns)
				hide_comparison(target1.columns)
				tab.columns, tab.combat = nil, nil
			end)
		end


		-- ~compare
		local iconTableCompare = {
			texture = [[Interface\AddOns\Details\images\icons]],
			--coords = {363/512, 381/512, 0/512, 17/512},
			coords = {383/512, 403/512, 0/512, 15/512},
			width = 16,
			height = 14,
		}

		_detalhes:CreatePlayerDetailsTab ("Compare", Loc ["STRING_INFO_TAB_COMPARISON"], --[1] tab name [2] localized name
			function (tabOBject, playerObject)  --[2] condition

				local combat = info.instancia and info.instancia.showing
				local group = combat and combat[info.atributo]
				local spells = playerObject and playerObject.spells and playerObject.spells._ActorTable
				if not spells or not group or (info.atributo ~= 1 and info.atributo ~= 2) then
					tabOBject.player, tabOBject.players = nil, nil
					return false
				end

				local total = 0
				for _ in _pairs(spells) do total = total + 1 end
				tabOBject.player, tabOBject.spells_amt = playerObject, total
				local players, scores = {}, {}
				tabOBject.players = players
				local spec = playerObject.spec
				for _, actor in _ipairs(group._ActorTable) do
					local other = actor.spells and actor.spells._ActorTable
					if actor ~= playerObject and actor.classe == playerObject.classe and other and total > 0 then
						local matches = 0
						for id in _pairs(spells) do
							local alt = faction_spells[id]
							if other[id] or (alt and not spells[alt] and other[alt]) then matches = matches + 1 end
						end
						if matches * 10 > total * 3 then
							local score = matches
							if spec and spec ~= 0 and spec == actor.spec then score = score + total end
							local pos = 1
							while pos <= 2 and scores[pos] and scores[pos] >= score do pos = pos + 1 end
							if pos == 1 then
								players[2], scores[2] = players[1], scores[1]
							end
							if pos <= 2 then players[pos], scores[pos] = actor, score end
						end
					end
				end

				if #players > 0 and info.selectedTab ~= "Compare" then
					--tutorial flash
					local blink = _detalhes:GetTutorialCVar ("DETAILS_INFO_TUTORIAL2") or 0
					if (type (blink) == "number" and blink < 10) then

						if (not tabOBject.FlashAnimation) then
							local flashAnimation = tabOBject:CreateTexture (nil, "overlay")
							flashAnimation:SetPoint ("TOPLEFT", tabOBject.widget, "TOPLEFT", 1, -1)
							flashAnimation:SetPoint ("BOTTOMRIGHT", tabOBject.widget, "BOTTOMRIGHT", -1, 1)
							flashAnimation:SetTexture (1, 1, 1)

							local flashHub = DetailsFramework:CreateAnimationHub (flashAnimation, function() flashAnimation:Show() end, function() flashAnimation:Hide() end)
							DetailsFramework:CreateAnimation (flashHub, "alpha", 1, 1, 0, 0.3)
							DetailsFramework:CreateAnimation (flashHub, "alpha", 2, 1, 0.45, 0)
							flashHub:SetLooping ("REPEAT")

							tabOBject.FlashAnimation = flashHub
							tabOBject.flashTexture = flashAnimation
						end

						_detalhes:SetTutorialCVar ("DETAILS_INFO_TUTORIAL2", blink+1)

						tabOBject.FlashAnimation:Play()
					end

				end
				return true
			end,

			compare_fill, --[3] fill function

			nil, --[4] onclick

			compare_create, --[5] oncreate
			iconTableCompare --icon table
		)

		-- ~compare ~newcompare
		-- ~compare





	-- ~tab ~tabs
		function este_gump:ShowTabs()
			wipe(info.currentTabsInUse)
			local selected
			local tabsShown = 0
			local secondRowIndex = 1
			local breakLine = 6 --th tab it'll start the second line

			for index = 1, #_detalhes.player_details_tabs do

				local tab = _detalhes.player_details_tabs [index]

				if (tab:condition (info.jogador, info.atributo, info.sub_atributo)) then
					tab:Show()
					tabsShown = tabsShown + 1
					info.currentTabsInUse[tabsShown] = tab
					if tab.tabname == info.selectedTab then selected = tab end

					tab:ClearAllPoints()

					--get the button width
					local buttonTemplate = gump:GetTemplate ("button", "DETAILS_TAB_BUTTON_TEMPLATE")
					local buttonWidth = buttonTemplate.width + 1

					tab:SetSize (buttonTemplate.width, buttonTemplate.height)
					if (tabsShown >= breakLine) then --next row of icons
						tab:SetPoint ("BOTTOMRIGHT", info, "TOPRIGHT",  -514 + (buttonWidth * (secondRowIndex)), -50)
						secondRowIndex = secondRowIndex + 1
					else
						tab:SetPoint ("BOTTOMRIGHT", info, "TOPRIGHT", -514 + (buttonWidth * tabsShown), -72)
					end

					tab:SetAlpha (0.8)
				else
					tab.frame:Hide()
					tab:Hide()
				end
			end

			if (tabsShown < 2) then
				_detalhes.player_details_tabs[1]:SetPoint ("BOTTOMLEFT", info.container_barras, "TOPLEFT",  490 - (94 * (1-0)), 1)
			end

			--selected by default
			selected = selected or info.currentTabsInUse[1]
			if selected then selected:OnShowFunc() end
		end

		este_gump:SetScript ("OnHide", function (self)
			_detalhes:FechaJanelaInfo()
			for _, tab in _ipairs (_detalhes.player_details_tabs) do
				tab:Hide()
				tab.frame:Hide()
				if tab.tabname == "Compare" then
					tab.player, tab.players = nil, nil
					for _, frame in _ipairs(DetailsPlayerComparisonTarget1.columns) do
						for _, bar in _ipairs(frame.bars) do bar[3][4] = nil end
					end
					if tab.flashTexture then
						tab.FlashAnimation:Stop()
						tab.flashTexture:Hide()
					end
				end
			end
			wipe(info.currentTabsInUse)
		end)

	este_gump.tipo = 1 --> tipo da janela // 1 = janela normal

	return este_gump

end

info.selectedTab = "Summary"

_detalhes.player_details_tabs = {}

function _detalhes:CreatePlayerDetailsTab (tabname, localized_name, condition, fillfunction, onclick, oncreate, iconSettings)
	if (not tabname) then
		tabname = "unnamed"
	end

	--create a button for the tab
	local newTabButton = gump:CreateButton (info, onclick, 20, 20)
	newTabButton:SetTemplate ("DETAILS_TAB_BUTTON_TEMPLATE")
	if (tabname == "Summary") then
		newTabButton:SetTemplate ("DETAILS_TAB_BUTTONSELECTED_TEMPLATE")
	end
	newTabButton:SetText (localized_name)
	newTabButton:SetFrameStrata ("HIGH")
	newTabButton:SetFrameLevel (info:GetFrameLevel()+1)
	newTabButton:Hide()

	newTabButton.condition = condition
	newTabButton.tabname = tabname
	newTabButton.localized_name = localized_name
	newTabButton.onclick = onclick
	newTabButton.fillfunction = fillfunction

	newTabButton.frame = CreateFrame ("Frame", "DetailsPDWTabFrame" .. tabname, UIParent)
	newTabButton.frame:SetParent (info)
	newTabButton.frame:SetFrameStrata ("HIGH")
	newTabButton.frame:SetFrameLevel (info:GetFrameLevel()+5)
	newTabButton.frame:EnableMouse (true)

	if (iconSettings) then
		local texture = iconSettings.texture
		local coords = iconSettings.coords
		local width = iconSettings.width
		local height = iconSettings.height

		local overlay, textdistance, leftpadding, textheight, short_method --nil

		newTabButton:SetIcon (texture, width, height, "overlay", coords, overlay, textdistance, leftpadding, textheight, short_method)
		if (iconSettings.desaturated) then
			newTabButton.icon:SetDesaturated (true)
		end
	end

	if (newTabButton.fillfunction) then
		newTabButton.frame:SetScript ("OnShow", function()
			if (not info.jogador or not info.instancia) then
				return
			end
			newTabButton:fillfunction (info.jogador, info.instancia.showing)
		end)
	end

	if (oncreate) then
		oncreate (newTabButton, newTabButton.frame)
	end

	newTabButton.frame:SetBackdrop({
		edgeFile = [[Interface\Buttons\WHITE8X8]],
		edgeSize = 1,
		bgFile = [[Interface\AddOns\Details\images\background]],
		tileSize = 64,
		tile = true,
		insets = {left = 0, right = 0, top = 0, bottom = 0}}
	)

	newTabButton.frame:SetBackdropColor (0, 0, 0, 0.3)
	newTabButton.frame:SetBackdropBorderColor (.3, .3, .3, 0)

	newTabButton.frame:SetPoint ("TOPLEFT", info.container_barras, "TOPLEFT", 0, 2)
	newTabButton.frame:SetPoint ("BOTTOMRIGHT", info, "BOTTOMRIGHT", -3, 3)
	newTabButton.frame:SetSize (569, 274)

	newTabButton.frame:Hide()

	_detalhes.player_details_tabs [#_detalhes.player_details_tabs+1] = newTabButton

	newTabButton.OnShowFunc = function (self)
		self = self.MyObject or self
		for _, tab in _ipairs (_detalhes.player_details_tabs) do
			tab.frame:Hide()
			tab:SetTemplate ("DETAILS_TAB_BUTTON_TEMPLATE")
		end
		self:SetTemplate ("DETAILS_TAB_BUTTONSELECTED_TEMPLATE")
		info.selectedTab = self.tabname
		info.summary_actor = nil
		for _, widget in _ipairs(SummaryWidgets) do
			if self.tabname == "Summary" then widget:Show() else widget:Hide() end
		end
		if self.flashTexture then
			self.FlashAnimation:Stop()
			self.flashTexture:Hide()
		end
		if self.onclick then
			local result, errorText = pcall(self.onclick)
			if not result then print(errorText) end
		else
			self.frame:Show()
		end
	end
	newTabButton:SetScript ("OnClick", newTabButton.OnShowFunc)
	return newTabButton, newTabButton.frame

end

local box_report_line = function (caixa, isFirst)
	local linha = ""
	local nome2 = caixa.nome2:GetText()
	if (nome2 and nome2 ~= "") then
		if (isFirst) then
			linha = linha..nome2.." / "
		else
			linha = linha..caixa.nome:GetText().." "..nome2.." / "
		end
	end
	local dano = caixa.dano:GetText()
	if (dano and dano ~= "") then
		linha = linha..dano.." / "
	end
	local media = caixa.dano_media:GetText()
	if (media and media ~= "") then
		linha = linha..media.." / "
	end
	local dano_dps = caixa.dano_dps:GetText()
	if (dano_dps and dano_dps ~= "") then
		linha = linha..dano_dps.." / "
	end
	local dano_porcento = caixa.dano_porcento:GetText()
	if (dano_porcento and dano_porcento ~= "") then
		linha = linha..dano_porcento.." "
	end
	return linha
end

function _detalhes.janela_info:monta_relatorio (botao)

	local atributo = info.atributo
	local sub_atributo = info.sub_atributo
	local player = info.jogador
	local instancia = info.instancia

	local amt = _detalhes.report_lines

	if (not player) then
		_detalhes:Msg ("Player not found.")
		return
	end

	local report_lines

	if (botao == 1) then --> bot�o da esquerda


		if (atributo == 1 and sub_atributo == 4) then --> friendly fire
			report_lines = {"Details!: " .. player.nome .. " " .. Loc ["STRING_ATTRIBUTE_DAMAGE_FRIENDLYFIRE"] .. ":"}

		elseif (atributo == 1 and sub_atributo == 3) then --> damage taken
			report_lines = {"Details!: " .. player.nome .. " " .. Loc ["STRING_ATTRIBUTE_DAMAGE_TAKEN"] .. ":"}

		else
		--	report_lines = {"Details! " .. Loc ["STRING_ACTORFRAME_SPELLSOF"] .. " " .. player.nome .. " (" .. _detalhes.sub_atributos [atributo].lista [sub_atributo] .. ")"}
			report_lines = {"Details!: " .. player.nome .. " - " .. _detalhes.sub_atributos [atributo].lista [sub_atributo] .. ""}

		end

		for index, barra in _ipairs (info.barras1) do
			if (barra:IsShown()) then
				local spellid = barra.show
				if (atributo == 1 and sub_atributo == 4) then --> friendly fire
					report_lines [#report_lines+1] = barra.texto_esquerdo:GetText() .. ": " .. barra.texto_direita:GetText()

				elseif (type (spellid) == "number" and spellid > 10) then
					local link = GetSpellLink (spellid) or _GetSpellInfo (spellid)
					report_lines [#report_lines+1] = index .. ". " .. link .. ": " .. barra.texto_direita:GetText()
				else
					local spellname = barra.texto_esquerdo:GetText():gsub ((".*%."), "")
					spellname = spellname:gsub ("|c%x%x%x%x%x%x%x%x", "")
					spellname = spellname:gsub ("|r", "")
					report_lines [#report_lines+1] = index .. ". " .. spellname .. ": " .. barra.texto_direita:GetText()
				end
			end
			if (index == amt) then
				break
			end
		end

	elseif (botao == 3) then --> bot�o dos alvos

		if (atributo == 1 and sub_atributo == 3) then
			print (Loc ["STRING_ACTORFRAME_NOTHING"])
			return
		end

		report_lines = {"Details! " .. Loc ["STRING_ACTORFRAME_REPORTTARGETS"] .. " " .. _detalhes.sub_atributos [atributo].lista [sub_atributo] .. " " .. Loc ["STRING_ACTORFRAME_REPORTOF"] .. " " .. player.nome}

		for index, barra in _ipairs (info.barras2) do
			if (barra:IsShown()) then
				report_lines [#report_lines+1] = barra.texto_esquerdo:GetText().." -> ".. barra.texto_direita:GetText()
			end
			if (index == amt) then
				break
			end
		end

	elseif (botao == 2) then --> bot�o da direita

			--> diferentes tipos de amostragem na caixa da direita
		     --dano                       --damage done                 --dps                                 --heal
		if ((atributo == 1 and (sub_atributo == 1 or sub_atributo == 2)) or (atributo == 2 and sub_atributo ~= 4)) then
			if (not player.detalhes) then
				print (Loc ["STRING_ACTORFRAME_NOTHING"])
				return
			end
			local nome = _GetSpellInfo (player.detalhes)
			report_lines = {"Details! " .. Loc ["STRING_ACTORFRAME_REPORTTO"] .. " " .. _detalhes.sub_atributos [atributo].lista [sub_atributo] .. " " .. Loc ["STRING_ACTORFRAME_REPORTOF"] .. " " .. player.nome,
			Loc ["STRING_ACTORFRAME_SPELLDETAILS"] .. ": " .. nome}

			for i = 1, 5 do

				--> pega os dados dos quadrados --> Aqui mostra o resumo de todos os quadrados...
				local caixa = info.grupos_detalhes [i]
				if (caixa.bg:IsShown()) then

					report_lines [#report_lines+1] = box_report_line (caixa, i == 1)

				end

				if (#report_lines - 2 >= amt) then
					break
				end

			end

			--dano                       --damage tanken (mostra as magias que o alvo usou)
		elseif ( (atributo == 1 and (sub_atributo == 3 or sub_atributo == 4)) or atributo == 3 or atributo == 2 or atributo == 4) then
			if (player.detalhes) then
				report_lines = {"Details! " .. Loc ["STRING_ACTORFRAME_REPORTTO"] .. " " .. _detalhes.sub_atributos [atributo].lista [sub_atributo] .. " " .. Loc ["STRING_ACTORFRAME_REPORTOF"] .. " " .. player.detalhes.. " " .. Loc ["STRING_ACTORFRAME_REPORTAT"] .. " " .. player.nome}
				for index, barra in _ipairs (info.barras3) do
					if (barra:IsShown()) then
						report_lines [#report_lines+1] = barra.texto_esquerdo:GetText().." ....... ".. barra.texto_direita:GetText()
					end
					if (index == amt) then
						break
					end
				end
			else
				report_lines = {}
			end
		end

	elseif (botao >= 11) then --> primeira caixa dos detalhes

		botao =  botao - 10

		if (not player.detalhes) then
			return
		end
		local nome = _GetSpellInfo (player.detalhes)
		local spelllink = _type (player.detalhes) == "number" and GetSpellLink (player.detalhes)
		if (spelllink) then
			nome = spelllink
		end

		if (not nome) then
			nome = ""
		end
		report_lines = {"Details! " .. Loc ["STRING_ACTORFRAME_REPORTTO"] .. " " .. _detalhes.sub_atributos [atributo].lista [sub_atributo].. " " .. Loc ["STRING_ACTORFRAME_REPORTOF"] .. " " .. player.nome,
		Loc ["STRING_ACTORFRAME_SPELLDETAILS"] .. ": " .. nome}

		local caixa = info.grupos_detalhes [botao]

		local linha = box_report_line (caixa, botao == 1)

		--> remove a cor da school
		linha = linha:gsub ("|c%x?%x?%x?%x?%x?%x?%x?%x?", "")
		linha = linha:gsub ("|r", "")

		report_lines [#report_lines+1] = linha

	end

	--local report_lines = {"Details! Relatorio para ".._detalhes.sub_atributos [self.atributo].lista [self.sub_atributo]}


	--> pega o conte�do da janela da direita

	if (not report_lines or #report_lines == 0) then
		return
	end
	return instancia:envia_relatorio (report_lines)
end

local row_backdrop = {bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
		insets = {left = 0, right = 0, top = 0, bottom = 0}}
local row_backdrop_onleave = {bgFile = "", edgeFile = "", tile = true, tileSize = 16, edgeSize = 32,
		insets = {left = 1, right = 1, top = 0, bottom = 1}}

local row_on_enter = function (self)
	if (not info.jogador or not info.instancia or info.fading_in or info.faded) then
		return
	end

	self.mouse_over = true

	for index, block in _pairs (_detalhes.janela_info.grupos_detalhes) do
		detalhe_infobg_onleave (block.bg)
	end

	--> aumenta o tamanho da barra
	self:SetHeight (self.isDetalhe and 17 or CONST_BAR_HEIGHT + 1)
	--> poe a barra com alfa 1 ao inv�s de 0.9
	self:SetAlpha(1)

	--> troca a cor da barra enquanto o mouse estiver em cima dela
	self:SetBackdrop (row_backdrop)
	self:SetBackdropColor (0.8, 0.8, 0.8, 0.3)

	if (self.isAlvo) then --> monta o tooltip do alvo
		self:SetHeight (CONST_TARGET_HEIGHT + 1)
		ShowTargetTooltip (self)

	elseif (self.isMain) then

		if (IsShiftKeyDown()) then
			if (type (self.show) == "number") then
				GameTooltip:SetOwner (self, "ANCHOR_TOPRIGHT")
				GameTooltip:AddLine (Loc ["ABILITY_ID"] .. ": " .. self.show)
				GameTooltip:Show()
			end
		end

		if (self.show == 98021) then
			GameTooltip:SetOwner (self, "ANCHOR_TOPLEFT")
			GameTooltip:AddLine (Loc ["STRING_SPIRIT_LINK_TOTEM_DESC"])
			GameTooltip:Show()
		end

		--> da zoom no icone
		self.icone:SetWidth (CONST_BAR_HEIGHT + 2)
		self.icone:SetHeight (CONST_BAR_HEIGHT + 2)
		--> poe a alfa do icone em 1.0
		self.icone:SetAlpha (1)

		--> mostrar temporariamente o conteudo da barra nas caixas de detalhes
		if (not info.mostrando) then --> n�o esta mostrando nada na direita
			info.mostrando = self --> agora o mostrando � igual a esta barra
			info.mostrando_mouse_over = true --> o conteudo da direta esta sendo mostrado pq o mouse esta passando por cima do bagulho e n�o pq foi clicado
			info.showing = self._index --> diz  o index da barra que esta sendo mostrado na direita

			info.jogador.detalhes = self.show --> minha tabela = jogador = jogador.detales = spellid ou nome que esta sendo mostrado na direita
			info.jogador:MontaDetalhes (self.show, self, info.instancia) --> passa a spellid ou nome e a barra
		end
	end
end

local row_on_leave = function (self)
	if (self.fading_in or self.faded or not self:IsShown() or self.hidden) then
		return
	end

	self.mouse_over = false

	--> diminui o tamanho da barra
	self:SetHeight (self.isDetalhe and 16 or CONST_BAR_HEIGHT)
	--> volta com o alfa antigo da barra que era de 0.9
	self:SetAlpha (self.on_focus and 1 or .9)

	--> volto o background ao normal
	self:SetBackdrop (row_backdrop_onleave)
	self:SetBackdropBorderColor (0, 0, 0, 0)
	self:SetBackdropColor (0, 0, 0, 0)

	GameTooltip:Hide()

	GameCooltip:Hide()

	if (self.isMain) then
		--> retira o zoom no icone
		self.icone:SetWidth (CONST_BAR_HEIGHT)
		self.icone:SetHeight (CONST_BAR_HEIGHT)
		--> volta com a alfa antiga da barra
		self.icone:SetAlpha (1)

		--> remover o conte�do que estava sendo mostrado na direita
		if (info.mostrando_mouse_over and info.mostrando == self) then
			info.mostrando = nil
			info.mostrando_mouse_over = false
			info.showing = nil

			if (info.jogador) then info.jogador.detalhes = nil end
			gump:HidaAllDetalheInfo()
		end

	elseif (self.isAlvo) then
		self:SetHeight (CONST_TARGET_HEIGHT)
	end
end

local row_on_mousedown = function (self, button)
	if (self.fading_in) then
		return
	end

	local x, y = _GetCursorPosition()
	self.x = _math_floor (x)
	self.y = _math_floor (y)

	if (button == "RightButton" and not info.isMoving) then
		_detalhes:FechaJanelaInfo()

	elseif (not info.isMoving and button == "LeftButton" and not self.isDetalhe) then
		info:StartMoving()
		info.isMoving = true
	end
end

local row_on_mouseup = function (self, button)
	if (self.fading_in) then
		return
	end

	if (info.isMoving and button == "LeftButton" and not self.isDetalhe) then
		info:StopMovingOrSizing()
		info.isMoving = false
	end

	local x, y = _GetCursorPosition()
	x = _math_floor (x)
	y = _math_floor (y)
	if (button ~= "LeftButton" or not self.isMain or not info.jogador or x ~= self.x or y ~= self.y) then
		return
	end

	local previous = info.mostrando
	if (previous and not info.mostrando_mouse_over) then
		SetRowFocus (previous, false)
		if (previous == self) then
			info.selectedSource = nil
			info.mostrando_mouse_over = true
			return
		end
	end

	info.mostrando_mouse_over = false
	info.mostrando = self
	info.showing = self._index
	info.selectedSource = self.other_actor or info.jogador
	info.jogador.detalhes = self.show
	SetRowFocus (self, true)
	if (previous ~= self) then
		info.jogador:MontaDetalhes (self.show, self, info.instancia)
	end
end

local function SetBarraScripts (esta_barra, instancia, i)

	esta_barra._index = i

	esta_barra:SetScript ("OnEnter", row_on_enter)
	esta_barra:SetScript ("OnLeave", row_on_leave)

	esta_barra:SetScript ("OnMouseDown", row_on_mousedown)
	esta_barra:SetScript ("OnMouseUp", row_on_mouseup)

end

local function CriaTexturaBarra (instancia, barra)

	barra.textura = _CreateFrame ("StatusBar", nil, barra)

	-- barra.textura:SetFrameLevel (barra:GetFrameLevel()+1)

	barra.textura:SetAllPoints (barra)
	-- barra.textura:SetAlpha (0.5)

	local texture = SharedMedia:Fetch ("statusbar", _detalhes.player_details_window.bar_texture)
	barra.textura:SetStatusBarTexture (texture)

	barra.textura:GetStatusBarTexture():SetAlpha(0.5)

	barra.textura:SetStatusBarColor (.5, .5, .5, 0)
	barra.textura:SetMinMaxValues (0,100)

	barra.textura.bg = barra.textura:CreateTexture (nil, "BACKGROUND")
	barra.textura.bg:SetAllPoints()
	barra.textura.bg:SetTexture (1, 1, 1, 0.08)

	if (barra.targets) then
		barra.targets:SetParent (barra.textura)
		barra.targets:SetFrameLevel (barra.textura:GetFrameLevel()+2)
	end

	barra.texto_esquerdo = barra.textura:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")
	barra.texto_esquerdo:SetPoint ("LEFT", barra.textura, "LEFT", CONST_BAR_HEIGHT + 6, 0)
	barra.texto_esquerdo:SetJustifyH ("LEFT")
	barra.texto_esquerdo:SetTextColor (1,1,1,1)

	barra.texto_esquerdo:SetNonSpaceWrap (true)
	barra.texto_esquerdo:SetWordWrap (false)

	barra.texto_direita = barra.textura:CreateFontString (nil, "OVERLAY", "GameFontHighlightSmall")
	if (barra.targets) then
		barra.texto_direita:SetPoint ("RIGHT", barra.targets, "LEFT", -2, 0)
	else
		barra.texto_direita:SetPoint ("RIGHT", barra, "RIGHT", -2, 0)
	end
	barra.texto_direita:SetJustifyH ("RIGHT")
	barra.texto_direita:SetTextColor (1,1,1,1)

	barra.textura:Show()
end

local miniframe_func_on_enter = function (self)
	local barra = self:GetParent()
	if (barra.show and type (barra.show) == "number") then
		GameTooltip:SetOwner (self, "ANCHOR_TOPLEFT")
		if (barra.show == 1 or barra.show == 2 or GetSpellInfo (barra.show)) then
			_detalhes:GameTooltipSetSpellByID (barra.show)
		else
			local name = _GetSpellInfo (barra.show)
			GameTooltip:AddLine (name)
		end
		GameTooltip:Show()
	end
	-- print("DASD")
	barra:GetScript("OnEnter")(barra)
end

local miniframe_func_on_leave = function (self)
	GameTooltip:Hide()
	self:GetParent():GetScript("OnLeave")(self:GetParent())
end

local target_on_enter = function (self)
	if (not info.jogador or not info.instancia) then
		return
	end
	local barra = self:GetParent():GetParent()
	
	if (barra.show and type (barra.show) == "number") then
		local actor = barra.other_actor or info.jogador
		local attribute, sub_attribute = info.atributo, info.sub_atributo
		local container, sources
		if attribute == 3 then
			sources = actor:GetPowerSources (info.instancia, barra.show)
		elseif attribute == 4 then
			local key = _detalhes.sub_atributos[4].internal[sub_attribute]
			container = key and actor[key .. "_spells"]
		else
			container = actor.spells
		end
		local spell = container and container._ActorTable [barra.show]
		if (sources or spell) then
		
			local ActorTargetsSortTable = sources or {}
			local ActorTargetsContainer
			
			if attribute == 2 and sub_attribute == 3 then
				ActorTargetsContainer = spell.targets_overheal
			elseif attribute == 2 and sub_attribute == 6 then
				ActorTargetsContainer = spell.targets_absorbs
			elseif spell then
				ActorTargetsContainer = spell.targets
			end
			
			--add and sort
			if (ActorTargetsContainer) then
				for target_name, amount in _pairs (ActorTargetsContainer) do
					if (amount > 0) then
						ActorTargetsSortTable [#ActorTargetsSortTable+1] = {target_name, amount}
					end
				end
				_table_sort (ActorTargetsSortTable, _detalhes.Sort2)
			end
			
			local spellname = _GetSpellInfo (barra.show) or tostring (barra.show)
			
			GameTooltip:SetOwner (self, "ANCHOR_TOPRIGHT")
			GameTooltip:AddLine (barra.index .. ". " .. spellname)
			GameTooltip:AddLine (info.target_text)
			GameTooltip:AddLine (" ")
			
			if (#ActorTargetsSortTable == 0) then
				GameTooltip:AddLine (Loc ["STRING_NO_TARGET"], 1, 1, 1)
			end
			local meu_tempo = info.target_persecond and info.GetActorTime (info.jogador, info.instancia)
			
			local SelectedToKFunction = _detalhes.ToKFunctions [_detalhes.ps_abbreviation]
			
			for index, target in _ipairs (ActorTargetsSortTable) do
				local class = target [3] or _detalhes:GetClass (target [1])
				local coords = class and _detalhes.class_coords [class]
				local label = index .. ". "
				if (coords) then
					label = label .. "|TInterface\\AddOns\\Details\\images\\classes_small_alpha:14:14:0:0:128:128:" .. coords[1]*128 .. ":" .. coords[2]*128 .. ":" .. coords[3]*128 .. ":" .. coords[4]*128 .. "|t "
				end
				local value
				if (meu_tempo) then
					value = _detalhes:comma_value (meu_tempo > 0 and _math_floor (target[2] / meu_tempo) or 0)
				else
					value = SelectedToKFunction (_, target[2])
				end
				GameTooltip:AddDoubleLine (label .. target[1], value, 1, 1, 1, 1, 1, 1)
			end
			
			GameTooltip:Show()
		else
			GameTooltip:SetOwner (self, "ANCHOR_TOPRIGHT")
			GameTooltip:AddLine (barra.index .. ". " .. barra.show)
			GameTooltip:AddLine (info.target_text)
			GameTooltip:AddLine (Loc ["STRING_NO_TARGET"], 1, 1, 1)
			GameTooltip:AddLine (Loc ["STRING_MORE_INFO"], 1, 1, 1)
			GameTooltip:Show()
		end
	else
		GameTooltip:SetOwner (self, "ANCHOR_TOPRIGHT")
		GameTooltip:AddLine (barra.index .. ". " .. barra.show)
		GameTooltip:AddLine (info.target_text)
		GameTooltip:AddLine (Loc ["STRING_NO_TARGET"], 1, 1, 1)
		GameTooltip:AddLine (Loc ["STRING_MORE_INFO"], 1, 1, 1)
		GameTooltip:Show()
	end
	
	self.texture:SetAlpha (1)
	self:SetAlpha (1)
	barra:GetScript("OnEnter")(barra)
end

local target_on_leave = function (self)
	GameTooltip:Hide()
	GameCooltip:Hide()
	self:GetParent():GetParent():GetScript("OnLeave")(self:GetParent():GetParent())
	self.texture:SetAlpha (.7)
	self:SetAlpha (.7)
end



function gump:CriaNovaBarraInfo1 (instancia, index)

	if (_detalhes.janela_info.barras1 [index]) then
		print ("erro a barra "..index.." ja existe na janela de detalhes...")
		return
	end

	local janela = info.container_barras.gump

	local esta_barra = _CreateFrame ("Button", "Details_infobox1_bar_"..index, info.container_barras.gump)
	esta_barra:SetHeight (CONST_BAR_HEIGHT)
	esta_barra.index = index

	local y = (index-1) * (CONST_BAR_HEIGHT + 1)
	y = y*-1 --> baixo

	esta_barra:SetPoint ("LEFT", janela, "LEFT", CONST_BAR_HEIGHT, 0)
	esta_barra:SetPoint ("RIGHT", janela, "RIGHT")
	esta_barra:SetPoint ("TOP", janela, "TOP", 0, y)
	esta_barra:SetFrameLevel (janela:GetFrameLevel() + 1)

	esta_barra:EnableMouse (true)
	esta_barra:RegisterForClicks ("LeftButtonDown","RightButtonUp")

	esta_barra.targets = CreateFrame ("Button", "Details_infobox1_bar_"..index.."Targets", esta_barra)
	esta_barra.targets:SetPoint ("RIGHT", esta_barra, "RIGHT")
	esta_barra.targets:SetSize (CONST_BAR_HEIGHT-1, CONST_BAR_HEIGHT-1)
	esta_barra.targets.texture = esta_barra.targets:CreateTexture (nil, "OVERLAY")
	esta_barra.targets.texture:SetTexture ([[Interface\AddOns\Details\textures\Minimap\Tracking\Target]])
	esta_barra.targets.texture:SetAllPoints()
	esta_barra.targets.texture:SetDesaturated (true)
	esta_barra.targets:SetAlpha (.7)
	esta_barra.targets.texture:SetAlpha (.7)
	esta_barra.targets:SetScript ("OnEnter", target_on_enter)
	esta_barra.targets:SetScript ("OnLeave", target_on_leave)

	CriaTexturaBarra (instancia, esta_barra)

	--> icone
	esta_barra.miniframe = CreateFrame ("Button", nil, esta_barra)
	esta_barra.miniframe:SetSize (CONST_BAR_HEIGHT-2, CONST_BAR_HEIGHT-2)
	esta_barra.miniframe:SetPoint ("RIGHT", esta_barra.textura, "LEFT", CONST_BAR_HEIGHT + 2, 0)

	esta_barra.miniframe:SetScript ("OnEnter", miniframe_func_on_enter)
	esta_barra.miniframe:SetScript ("OnLeave", miniframe_func_on_leave)

	esta_barra.icone = esta_barra.textura:CreateTexture (nil, "OVERLAY")
	esta_barra.icone:SetWidth (CONST_BAR_HEIGHT)
	esta_barra.icone:SetHeight (CONST_BAR_HEIGHT)
	esta_barra.icone:SetPoint ("RIGHT", esta_barra.textura, "LEFT", CONST_BAR_HEIGHT + 2, 0)

	esta_barra:SetAlpha(0.9)
	esta_barra.icone:SetAlpha (1)

	esta_barra.isMain = true

	SetBarraScripts (esta_barra, instancia, index)

	info.barras1 [index] = esta_barra --> barra adicionada

	esta_barra.textura:SetStatusBarColor (1, 1, 1, 1) --> isso aqui � a parte da sele��o e descele��o
	esta_barra.on_focus = false --> isso aqui � a parte da sele��o e descele��o

	return esta_barra
end

function gump:CriaNovaBarraInfo2 (instancia, index)

	if (_detalhes.janela_info.barras2 [index]) then
		print ("erro a barra "..index.." ja existe na janela de detalhes...")
		return
	end

	local janela = info.container_alvos.gump

	local esta_barra = _CreateFrame ("Button", "Details_infobox2_bar_"..index, info.container_alvos.gump)
	esta_barra:SetHeight (CONST_TARGET_HEIGHT)

	local y = (index-1) * (CONST_TARGET_HEIGHT + 1)
	y = y*-1 --> baixo

	esta_barra:SetPoint ("LEFT", janela, "LEFT")
	esta_barra:SetPoint ("RIGHT", janela, "RIGHT")
	esta_barra:SetPoint ("TOP", janela, "TOP", 0, y)
	esta_barra:SetFrameLevel (janela:GetFrameLevel() + 1)

	esta_barra:EnableMouse (true)
	esta_barra:RegisterForClicks ("LeftButtonDown","RightButtonUp")

	CriaTexturaBarra (instancia, esta_barra)

	--> icone
	esta_barra.icone = esta_barra.textura:CreateTexture (nil, "OVERLAY")
	esta_barra.icone:SetWidth (CONST_TARGET_HEIGHT)
	esta_barra.icone:SetHeight (CONST_TARGET_HEIGHT)
	esta_barra.icone:SetPoint ("RIGHT", esta_barra.textura, "LEFT", CONST_TARGET_HEIGHT + 2, 0)

	esta_barra:SetAlpha (ALPHA_BLEND_AMOUNT)
	esta_barra.icone:SetAlpha (1)

	esta_barra.isAlvo = true

	SetBarraScripts (esta_barra, instancia, index)

	info.barras2 [index] = esta_barra --> barra adicionada

	return esta_barra
end


function gump:CriaNovaBarraInfo3 (instancia, index)

	if (_detalhes.janela_info.barras3 [index]) then
		print ("erro a barra "..index.." ja existe na janela de detalhes...")
		return
	end

	local janela = info.container_detalhes

	local esta_barra = CreateFrame ("Button", "Details_infobox3_bar_"..index, janela)
	esta_barra:SetHeight (16)

	local y = (index-1) * 17
	y = y*-1

	container3_bars_pointFunc (esta_barra, index)

	esta_barra:EnableMouse (true)

	CriaTexturaBarra (instancia, esta_barra)

	--> icone
	esta_barra.icone = esta_barra.textura:CreateTexture (nil, "OVERLAY")
	esta_barra.icone:SetWidth (14)
	esta_barra.icone:SetHeight (14)
	esta_barra.icone:SetPoint ("RIGHT", esta_barra.textura, "LEFT", 18, 0)

	esta_barra:SetAlpha (0.9)
	esta_barra.icone:SetAlpha (1)

	esta_barra.isDetalhe = true

	SetBarraScripts (esta_barra, instancia, index)

	info.barras3 [index] = esta_barra --> barra adicionada

	return esta_barra
end

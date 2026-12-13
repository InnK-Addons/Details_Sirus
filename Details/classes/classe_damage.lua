-- damage object

	local _detalhes = 		_G._detalhes
	local Loc = LibStub ("AceLocale-3.0"):GetLocale ( "Details" )
	local Translit = LibStub ("LibTranslit-1.0")
	local gump = 			_detalhes.gump
	local _

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> local pointers

	local _cstr = string.format --lua local
	local _math_floor = math.floor --lua local
	local _table_sort = table.sort --lua local
	local _table_insert = table.insert --lua local
	local _setmetatable = setmetatable --lua local
	local _getmetatable = getmetatable --lua local
	local _ipairs = ipairs --lua local
	local _pairs = pairs --lua local
	local _math_min = math.min --lua local
	local _math_abs = math.abs --lua local
	local _bit_band = bit.band --lua local
	local _unpack = unpack --lua local
	local _type = type --lua local
	local GameTooltip = GameTooltip --api local
	local _IsInRaid = IsInRaid --api local
	local _IsInGroup = IsInGroup --api local

	local GetSpellInfo = GetSpellInfo --api local
	local _GetSpellInfo = _detalhes.getspellinfo --details api
	local _string_replace = _detalhes.string.replace --details api


-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> constants

	local container_habilidades	= 	_detalhes.container_habilidades
	local atributo_damage	=	_detalhes.atributo_damage
	local atributo_misc		=	_detalhes.atributo_misc
	local container_damage	=	_detalhes.container_type.CONTAINER_DAMAGE_CLASS

	local modo_GROUP = _detalhes.modos.group
	local modo_ALL = _detalhes.modos.all

	local class_type = _detalhes.atributos.dano

	local ToKFunctions = _detalhes.ToKFunctions
	local SelectedToKFunction = ToKFunctions [1]

	local UsingCustomLeftText = false
	local UsingCustomRightText = false

	local FormatTooltipNumber = ToKFunctions [8]
	local TooltipMaximizedMethod = 1

	--local CLASS_ICON_TCOORDS = _G.CLASS_ICON_TCOORDS
	local is_player_class = _detalhes.player_class

	_detalhes.tooltip_key_overlay1 = {1, 1, 1, .2}
	_detalhes.tooltip_key_overlay2 = {1, 1, 1, .5}

	_detalhes.tooltip_key_size_width = 24
	_detalhes.tooltip_key_size_height = 10

	local enemies_background = {value = 100, color = {0.1960, 0.1960, 0.1960, 0.8697}, texture = "Interface\\AddOns\\Details\\images\\bar_background2"}

	local headerColor = {1, 0.9, 0.0, 1}

	local info = _detalhes.janela_info
	local keyName
	local sub_attribute_keys = _detalhes.sub_atributos [class_type].internal

	local OBJECT_TYPE_PLAYER =	0x00000400

	local ntable = {} --temp
	local vtable = {} --temp
	local tooltip_void_zone_temp = {} --temp
	local bs_table = {} --temp
	local bs_index_table = {} --temp
	local bs_tooltip_table
	local frags_tooltip_table

	local tooltip_temp_table = {}

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> exported functions

			function atributo_damage:CreateFFTable (target_name)
				local new_table = {total = 0, spells = {}}
				self.friendlyfire [target_name] = new_table
				return new_table
			end

--[[exported]]	function _detalhes.SortKeyGroup (table1, table2)
				if (table1.grupo and table2.grupo) then
					return table1 [keyName] > table2 [keyName]
				elseif (table1.grupo and not table2.grupo) then
					return true
				elseif (not table1.grupo and table2.grupo) then
					return false
				else
					return table1 [keyName] > table2 [keyName]
				end
			end

--[[exported]] 	function _detalhes.SortKeySimple (table1, table2)
				return table1 [keyName] > table2 [keyName]
			end

--[[exported]] 	function _detalhes:ContainerSort (container, amount, keyName2)
				keyName = keyName2
				_table_sort (container,  _detalhes.SortKeySimple)

				if (amount) then
					for i = amount, 1, -1 do --> de tr�s pra frente
						if (container[i][keyName] < 1) then
							amount = amount-1
						else
							break
						end
					end

					return amount
				end
			end

--[[ exported]]	function _detalhes:IsGroupPlayer()
				return self.grupo
			end

--[[ exported]] 	function _detalhes:IsPetOrGuardian()
				return self.owner and true or false
			end

--[[ exported]] 	function _detalhes:IsPlayer()
				if (self.flag_original) then
					if (_bit_band (self.flag_original, OBJECT_TYPE_PLAYER) ~= 0) then
						return true
					end
				end
				return false
			end

			local ignored_enemy_npcs = {
				[31216] = true, --mirror image
			}

			-- Night-Twisted Brute - Creature-0-3024-1228-19402-85241-00001E2097

--[[ exported]]	function _detalhes:IsNeutralOrEnemy()
				if (self.flag_original) then
					if (_bit_band (self.flag_original, 0x00000060) ~= 0) then
						local npcid1 = _detalhes:GetNpcIdFromGuid (self.serial)
						if (ignored_enemy_npcs [npcid1]) then
							return false
						end
						return true
					end
				end
				return false
			end

--[[ exported]]	function _detalhes:IsEnemy()
				if (self.flag_original) then
					if (_bit_band (self.flag_original, 0x00000060) ~= 0) then
						local npcid1 = _detalhes:GetNpcIdFromGuid (self.serial)
						if (ignored_enemy_npcs [npcid1]) then
							return false
						end
						return true
					end
				end
				return false
			end

--[[ exported]]	function _detalhes:GetSpellList()
				return self.spells._ActorTable
			end

			-- enemies (sort function)
			local sortEnemies = function (t1, t2)
				local a = _bit_band (t1.flag_original, 0x00000060)
				local b = _bit_band (t2.flag_original, 0x00000060)

				if (a ~= 0 and b ~= 0) then
					local npcid1 = _detalhes:GetNpcIdFromGuid (t1.serial)
					local npcid2 = _detalhes:GetNpcIdFromGuid (t2.serial)

					if (not ignored_enemy_npcs [npcid1] and not ignored_enemy_npcs [npcid2]) then
						return t1.damage_taken > t2.damage_taken
					elseif (ignored_enemy_npcs [npcid1] and not ignored_enemy_npcs [npcid2]) then
						return false
					elseif (not ignored_enemy_npcs [npcid1] and ignored_enemy_npcs [npcid2]) then
						return true
					else
						return t1.damage_taken > t2.damage_taken
					end

				elseif (a ~= 0 and b == 0) then
					return true
				elseif (a == 0 and b ~= 0) then
					return false
				end

				return false
			end

--[[exported]] 	function _detalhes:ContainerSortEnemies (container, amount, keyName2)

				keyName = keyName2

				_table_sort (container, sortEnemies)

				local total = 0

				for index, player in _ipairs (container) do
					local npcid1 = _detalhes:GetNpcIdFromGuid (player.serial)
					--p rint (player.nome, npcid1, ignored_enemy_npcs [npcid1])
					if (_bit_band (player.flag_original, 0x00000060) ~= 0 and not ignored_enemy_npcs [npcid1]) then --> � um inimigo
						total = total + player [keyName]
					else
						amount = index-1
						break
					end
				end

				return amount, total
			end

--[[ Void Zone Sort]]
			local void_zone_sort = function (t1, t2)
				if (t1.damage == t2.damage) then
					return t1.nome <= t2.nome
				else
					return t1.damage > t2.damage
				end
			end


--[[exported]]	function _detalhes.Sort1 (table1, table2)
				return table1 [1] > table2 [1]
			end

--[[exported]]	function _detalhes.Sort2 (table1, table2)
				return table1 [2] > table2 [2]
			end

--[[exported]]	function _detalhes.Sort3 (table1, table2)
				return table1 [3] > table2 [3]
			end

--[[exported]]	function _detalhes:GetBarColor (actor)
				actor = actor or self
				if (actor.monster) then
					return _unpack (_detalhes.class_colors.ENEMY)

				elseif (actor.owner) then
					return _unpack (_detalhes.class_colors [actor.owner.classe or "UNKNOW"])

				elseif (actor.arena_team and _detalhes.color_by_arena_team) then
					if (actor.arena_team == 0) then
						return _unpack (_detalhes.class_colors.ARENA_GREEN)
					else
						return _unpack (_detalhes.class_colors.ARENA_YELLOW)
					end
				--elseif (actor.enemy and not actor.arena_enemy) then
				--	return 0.94117, 0.1, 0.1, 1
				else
					if (not is_player_class [actor.classe] and actor.flag_original and _bit_band (actor.flag_original, 0x00000020) ~= 0) then --> neutral
						return _unpack (_detalhes.class_colors.NEUTRAL)
					else
						return _unpack (_detalhes.class_colors [actor.classe or "UNKNOW"])
					end

				end
			end

--[[exported]]	function _detalhes:GetSpellLink (spellid)
				if (_type (spellid) ~= "number") then
					return spellid
				end
				if (spellid == 1) then --melee
					return GetSpellLink (6603)
				elseif (spellid == 2) then --autoshot
					return GetSpellLink (75)
				elseif (spellid > 10) then
					return GetSpellLink (spellid)
				else
					local spellname = _GetSpellInfo (spellid)
					return spellname
				end
			end

--[[exported]]	function _detalhes:GameTooltipSetSpellByID (spellid)
				if (spellid == 1) then
					GameTooltip:SetSpellByID (6603)
				elseif (spellid == 2) then
					GameTooltip:SetSpellByID (75)
				elseif (spellid > 10) then
					GameTooltip:SetSpellByID (spellid)
				else
					GameTooltip:SetSpellByID (spellid)
				end
			end
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> class constructor

	function atributo_damage:NovaTabela (serial, nome, link)

		local alphabetical = _detalhes:GetOrderNumber (nome)

		--> constructor
		local _new_damageActor = {

			tipo = class_type,

			total = alphabetical,
			totalabsorbed = alphabetical,
			total_without_pet = alphabetical,
			custom = 0,

			damage_taken = alphabetical,
			damage_from = {},

			dps_started = false,
			last_event = 0,
			on_hold = false,
			delay = 0,
			last_value = nil,
			last_dps = 0,

			end_time = nil,
			start_time = 0,

			pets = {},

			raid_targets = {},

			friendlyfire_total = 0,
			friendlyfire = {},

			targets = {},
			spells = container_habilidades:NovoContainer (container_damage)
		}

		_setmetatable (_new_damageActor, atributo_damage)

		return _new_damageActor
	end


-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> special cases

	-- dps (calculate dps for actors)
	function atributo_damage:ContainerRefreshDps (container, combat_time)
		local total = 0
		local use_combat_time = _detalhes.time_type == 2 or not _detalhes:CaptureGet ("damage")
		for _, actor in _ipairs (container) do
			local elapsed = use_combat_time and actor.grupo and combat_time or actor:Tempo()
			actor.last_dps = elapsed > 0 and actor.total / elapsed or 0
			total = total + actor.last_dps
		end
		return total
	end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> damage taken by spell

	local byspell_tooltip_background = {value = 100, color = {0.1960, 0.1960, 0.1960, 0.9097}, texture = [[Interface\AddOns\Details\images\bar_background2]]}

	local add_dtbs_target = function (Targets, index, name, amount, actor)
		local t = index [name]
		if (t) then
			t[2] = t[2] + amount
		else
			t = {name, amount, actor}
			index [name] = t
			Targets [#Targets+1] = t
		end
	end

	function _detalhes:GetDamageTakenBySpellTargets (combat, from_spell)
		local from_spellname = from_spell and GetSpellInfo (from_spell)
		local Targets, index, spell_name_cache = {}, {}, {}

		local is_custom_spell = false
		for _, spellcustom in _ipairs (_detalhes.savedCustomSpells) do
			if (spellcustom[1] == from_spell) then
				is_custom_spell = true
			end
		end

		local spell_name = function (spellid)
			local spellname = spell_name_cache [spellid]
			if (spellname == nil) then
				spellname = GetSpellInfo (spellid) or false
				spell_name_cache [spellid] = spellname
			end
			return spellname
		end

		local player_actor = function (name)
			local damage_actor, heal_actor = combat (1, name), combat (2, name)
			if ((damage_actor and damage_actor:IsPlayer()) or (heal_actor and heal_actor:IsPlayer())) then
				return damage_actor or heal_actor
			end
		end

		local add_targets = function (targets)
			for targetname, amount in _pairs (targets) do
				local actor = player_actor (targetname)
				if (actor) then
					add_dtbs_target (Targets, index, targetname, amount, actor)
				end
			end
		end

		for _, character in _ipairs (combat:GetActorList (DETAILS_ATTRIBUTE_DAMAGE)) do
			for playername, ff_table in _pairs (character.friendlyfire) do
				for spellid, amount in _pairs (ff_table.spells) do
					if ((is_custom_spell and spellid == from_spell) or (not is_custom_spell and spell_name (spellid) == from_spellname)) then
						local actor = player_actor (playername)
						if (actor) then
							add_dtbs_target (Targets, index, playername, amount, actor)
						end
					end
				end
			end

			local spell = character.spells._ActorTable [from_spell]
			if (spell) then
				add_targets (spell.targets)
			end

			if (not is_custom_spell) then
				for spellid, other_spell in _pairs (character.spells._ActorTable) do
					if (spellid ~= from_spell and spell_name (spellid) == from_spellname) then
						add_targets (other_spell.targets)
					end
				end
			end
		end

		_table_sort (Targets, _detalhes.Sort2)
		local total = 0
		for i = 1, #Targets do
			total = total + Targets[i][2]
		end
		return Targets, total, Targets[1] and Targets[1][2] or 0
	end

	function _detalhes:ToolTipBySpell (instance, tabela, esta_barra, keydown)

		local GameCooltip = GameCooltip
		local combat = instance.showing
		local from_spell = tabela [1] --spellid
		local Targets, total = _detalhes:GetDamageTakenBySpellTargets (combat, from_spell)
		bs_tooltip_table = Targets
		bs_tooltip_table.damage_total = total

		GameCooltip:SetOption ("StatusBarTexture", "Interface\\AddOns\\Details\\images\\bar_serenity")

		local spellname, _, spellicon = _GetSpellInfo (from_spell)
		GameCooltip:AddLine (spellname .. " " .. Loc ["STRING_CUSTOM_ATTRIBUTE_DAMAGE"], nil, nil, headerColor, nil, 10)
		GameCooltip:AddIcon (spellicon, 1, 1, 14, 14, 0.078125, 0.921875, 0.078125, 0.921875)
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)
		_detalhes:AddTooltipHeaderStatusbar (1, 1, 1, 0.5)

		local top = Targets[1] and Targets[1][2]

		local lineHeight = _detalhes.tooltip.line_height

		for index, t in _ipairs (Targets) do
			GameCooltip:AddLine (_detalhes:GetOnlyName(t[1]), _cstr ("%s (%.1f%%)", _detalhes:ToK (t[2]), t[2]/total*100))
			local class, _, _, _, _, r, g, b = _detalhes:GetClass (t[1])

			GameCooltip:AddStatusBar (t[2]/top*100, 1, r, g, b, 0.8, false,  byspell_tooltip_background)

			if (class) then
				local specID = _detalhes:GetSpec (t[1])
				if (specID) then
					local texture, l, r, t, b = _detalhes:GetSpecIcon (specID, false)
					GameCooltip:AddIcon (texture, 1, 1, lineHeight, lineHeight, l, r, t, b)
				else
					local texture, l, r, t, b = _detalhes:GetClassIcon (class)
					GameCooltip:AddIcon ("Interface\\AddOns\\Details\\images\\classes_small_alpha", 1, 1, lineHeight, lineHeight, l, r, t, b)
				end

			elseif (t[1] == Loc ["STRING_TARGETS_OTHER1"]) then
				GameCooltip:AddIcon ("Interface\\AddOns\\Details\\images\\classes_small_alpha", 1, 1, lineHeight, lineHeight, 0.25, 0.49609375, 0.75, 1)
			end
		end

		GameCooltip:AddLine (" ")
		_detalhes:AddTooltipReportLineText()

		GameCooltip:SetOption ("YSpacingMod", 0)
		-- GameCooltip:SetOwner (esta_barra)
		GameCooltip:Show()

	end

	local function RefreshBarraBySpell (tabela, barra, instancia)
		atributo_damage:AtualizarBySpell (tabela, tabela.minha_barra, barra.colocacao, instancia)
	end

	local on_switch_DTBS_show = function (instance)
		instance:TrocaTabela (instance, true, 1, 8)
		return true
	end

	local DTBS_search_code = [[
		local combat, instance_container, instance = ...
		local Targets, total, top = _detalhes:GetDamageTakenBySpellTargets (combat, @SPELLID@)
		for index, t in _ipairs (Targets) do
			instance_container:AddValue (t[3], t[2])
		end
		return total, top, #Targets
	]]

	local function ShowDTBSInWindow (spell, instance)

		local spellname, _, icon = _GetSpellInfo (spell [1])
		local custom_name = spellname .. " - " .. Loc ["STRING_CUSTOM_DTBS"] .. ""

		--check if already exists
		for index, CustomObject in _ipairs (_detalhes.custom) do
			if (CustomObject:GetName() == custom_name) then
				--> fix for not saving funcs on logout
				if (not CustomObject.OnSwitchShow) then
					CustomObject.OnSwitchShow = on_switch_DTBS_show
				end
				return instance:TrocaTabela (instance.segmento, 5, index)
			end
		end

		--create a custom for this spell
		local new_custom_object = {
			name = custom_name,
			icon = icon,
			attribute = false,
			author = _detalhes.playername,
			desc = spellname .. " " .. Loc ["STRING_CUSTOM_DTBS"],
			source = false,
			target = false,
			script = false,
			tooltip = false,
			temp = true,
			notooltip = true,
			OnSwitchShow = on_switch_DTBS_show,
		}

		local new_code = DTBS_search_code
		new_code = new_code:gsub ("@SPELLID@", spell [1])
		new_custom_object.script = new_code

		_detalhes.custom[#_detalhes.custom+1] = new_custom_object
		setmetatable (new_custom_object, _detalhes.atributo_custom)
		new_custom_object.__index = _detalhes.atributo_custom

		return instance:TrocaTabela (instance.segmento, 5, #_detalhes.custom)

	end

	local DTBS_format_name = function (player_name) return _detalhes:GetOnlyName (player_name) end
	local DTBS_format_amount = function (amount) return _cstr ("%s (%.1f%%)", _detalhes:ToK (amount), amount / bs_tooltip_table.damage_total * 100) end

	function atributo_damage:ReportSingleDTBSLine (spell, instance, ShiftKeyDown, ControlKeyDown)
		if (ControlKeyDown) then
			local spellname, _, spellicon = _GetSpellInfo (spell[1])
			return _detalhes:OpenAuraPanel (spell[1], spellname, spellicon)
		elseif (ShiftKeyDown) then
			return ShowDTBSInWindow (spell, instance)
		end

		local spelllink = _detalhes:GetSpellLink (spell [1])
		local report_table = {"Details!: " .. Loc ["STRING_CUSTOM_DTBS"] .. " " .. spelllink}

		_detalhes:FormatReportLines (report_table, bs_tooltip_table, DTBS_format_name, DTBS_format_amount)

		return _detalhes:Reportar (report_table, {_no_current = true, _no_inverse = true, _custom = true})
	end

	function atributo_damage:AtualizarBySpell (tabela, qual_barra, colocacao, instancia)
		tabela ["byspell"] = true --> marca que esta tabela � uma tabela de frags, usado no controla na hora de montar o tooltip
		local esta_barra = instancia.barras [qual_barra] --> pega a refer�ncia da barra na janela

		if (not esta_barra) then
			print ("DEBUG: problema com <instancia.esta_barra> "..qual_barra .. " " .. colocacao)
			return
		end

		esta_barra.minha_tabela = tabela

		local spellname, _, spellicon = _GetSpellInfo (tabela [1])

		tabela.nome = spellname --> evita dar erro ao redimencionar a janela
		tabela.minha_barra = qual_barra
		esta_barra.colocacao = colocacao

		if (not _getmetatable (tabela)) then
			_setmetatable (tabela, {__call = RefreshBarraBySpell})
			tabela._custom = true
		end

		local total = instancia.showing.totals.by_spell
		local porcentagem

		if (instancia.row_info.percent_type == 1) then
			porcentagem = _cstr ("%.1f", tabela [2] / total * 100)
		elseif (instancia.row_info.percent_type == 2) then
			porcentagem = _cstr ("%.1f", tabela [2] / instancia.top * 100)
		end

		esta_barra.texto_esquerdo:SetText (colocacao .. ". " .. spellname)

		local bars_show_data = instancia.row_info.textR_show_data
		local bars_brackets = instancia:GetBarBracket()

		local spell_damage = tabela [2] -- spell_damage passar por uma ToK function, precisa ser number
		if (not bars_show_data [1]) then
			spell_damage = tabela [2] --damage taken by spell n�o tem PS, ent�o � obrigado a passar o dano total
		end
		if (not bars_show_data [3]) then
			porcentagem = ""
		else
			porcentagem = porcentagem .. "%"
		end

		esta_barra.texto_direita:SetText ((spell_damage and SelectedToKFunction (_, spell_damage) or "") .. bars_brackets[1] .. porcentagem .. bars_brackets[2])

		esta_barra.texto_esquerdo:SetTextColor (1, 1, 1, 1)
		esta_barra.texto_direita:SetTextColor (1, 1, 1, 1)

		esta_barra.texto_esquerdo:SetSize (esta_barra:GetWidth() - esta_barra.texto_direita:GetStringWidth() - 20, 15)

		if (colocacao == 1) then
			esta_barra:SetValue (100)
		else
			esta_barra:SetValue (tabela [2] / instancia.top * 100)
		end

		if (esta_barra.hidden or esta_barra.fading_in or esta_barra.faded) then
			gump:Fade (esta_barra, "out")
		end

		if (instancia.row_info.texture_class_colors) then
			if (tabela [3] > 1) then
				local r, g, b = _detalhes:GetSpellSchoolColor (tabela [3])
				esta_barra.textura:SetVertexColor (r, g, b)
			else
				local r, g, b = _detalhes:GetSpellSchoolColor (0)
				esta_barra.textura:SetVertexColor (r, g, b)
			end

		end

		esta_barra.icone_classe:SetTexture (spellicon)
		esta_barra.icone_classe:SetTexCoord (0.078125, 0.921875, 0.078125, 0.921875)
		esta_barra.icone_classe:SetVertexColor (1, 1, 1)

		if (esta_barra.mouse_over and not instancia.baseframe.isMoving) then --> precisa atualizar o tooltip
			--gump:UpdateTooltip (qual_barra, esta_barra, instancia)
		end
	end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> frags

	function _detalhes:ToolTipFrags (instancia, frag, esta_barra, keydown)

		local name = frag [1]
		local GameCooltip = GameCooltip

		--> mantendo a fun��o o mais low level poss�vel
		local damage_container = instancia.showing [1]

		local frag_actor = damage_container._ActorTable [damage_container._NameIndexTable [ name ]]

		if (frag_actor) then

			local damage_taken_table = {}

			local took_damage_from = frag_actor.damage_from
			local total = 0

			for aggressor, _ in _pairs (took_damage_from) do

				local damager_actor = damage_container._ActorTable [damage_container._NameIndexTable [ aggressor ]]

				if (damager_actor and not damager_actor.owner) then --> checagem por causa do total e do garbage collector que n�o limpa os names que deram dano
					local target_amount = damager_actor.targets [name]
					if (target_amount) then
						damage_taken_table [#damage_taken_table+1] = {aggressor, target_amount, damager_actor.classe}
						total = total + target_amount
					end
				end
			end

			_table_sort (damage_taken_table, _detalhes.Sort2)

			_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_DAMAGE_FROM"], headerColor, #damage_taken_table, [[Interface\Addons\Details\images\icons]], 0.126953125, 0.1796875, 0, 0.0546875)
			_detalhes:AddTooltipHeaderStatusbar (1, 1, 1, 0.5)
			GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)

			local min = 99

			local top = damage_taken_table[1] and damage_taken_table[1][2]
			frags_tooltip_table = damage_taken_table
			frags_tooltip_table.damage_total = total

			local lineHeight = _detalhes.tooltip.line_height

			if (#damage_taken_table > 0) then
				for i = 1, math.min (min, #damage_taken_table) do
					local t = damage_taken_table [i]

					GameCooltip:AddLine (_detalhes:GetOnlyName (t[1]), FormatTooltipNumber (_, t[2]) .. " (" .. _cstr ("%.1f", t[2] / total * 100) .. "%)")
					local classe = t[3]
					if (not classe) then
						classe = "UNKNOW"
					end

					if (classe == "UNKNOW") then
						GameCooltip:AddIcon ("Interface\\LFGFRAME\\LFGROLE_BW", nil, nil, lineHeight, lineHeight, .25, .5, 0, 1)
					else

						local specID = _detalhes:GetSpec (t[1])
						if (specID) then
							local texture, l, r, t, b = _detalhes:GetSpecIcon (specID, false)
							GameCooltip:AddIcon (texture, 1, 1, lineHeight, lineHeight, l, r, t, b)
						else
							GameCooltip:AddIcon ([[Interface\AddOns\Details\images\classes_small_alpha]], nil, nil, lineHeight, lineHeight, _unpack (_detalhes.class_coords [classe]))
						end
					end

					local _, _, _, _, _, r, g, b = _detalhes:GetClass (t[1])
					GameCooltip:AddStatusBar (t[2] / top * 100, 1, r, g, b, 1, false, enemies_background)
				end
			else
				GameCooltip:AddLine (Loc ["STRING_NO_DATA"], nil, 1, "white")
				GameCooltip:AddIcon (instancia.row_info.icon_file, nil, nil, 14, 14, _unpack (_detalhes.class_coords ["UNKNOW"]))
			end

			GameCooltip:AddLine (" ")
			_detalhes:AddTooltipReportLineText()

			GameCooltip:SetOption ("StatusBarTexture", "Interface\\AddOns\\Details\\images\\bar_serenity")
			GameCooltip:ShowCooltip()
		end
	end

	local function RefreshBarraFrags (tabela, barra, instancia)
		atributo_damage:AtualizarFrags (tabela, tabela.minha_barra, barra.colocacao, instancia)
	end

	function atributo_damage:AtualizarFrags (tabela, qual_barra, colocacao, instancia)

		tabela ["frags"] = true --> marca que esta tabela � uma tabela de frags, usado no controla na hora de montar o tooltip
		local esta_barra = instancia.barras [qual_barra] --> pega a refer�ncia da barra na janela

		if (not esta_barra) then
			print ("DEBUG: problema com <instancia.esta_barra> "..qual_barra.." "..lugar)
			return
		end


		esta_barra.minha_tabela = tabela

		tabela.nome = tabela [1] --> evita dar erro ao redimencionar a janela
		tabela.minha_barra = qual_barra
		esta_barra.colocacao = colocacao

		if (not _getmetatable (tabela)) then
			_setmetatable (tabela, {__call = RefreshBarraFrags})
			tabela._custom = true
		end

		local total = instancia.showing.totals.frags_total
		local porcentagem

		if (instancia.row_info.percent_type == 1) then
			porcentagem = _cstr ("%.1f", tabela [2] / total * 100)
		elseif (instancia.row_info.percent_type == 2) then
			porcentagem = _cstr ("%.1f", tabela [2] / instancia.top * 100)
		end

		esta_barra.texto_esquerdo:SetText (colocacao .. ". " .. tabela [1])

		local bars_show_data = instancia.row_info.textR_show_data
		local bars_brackets = instancia:GetBarBracket()

		local total_frags = tabela [2]
		if (not bars_show_data [1]) then
			total_frags = ""
		end
		if (not bars_show_data [3]) then
			porcentagem = ""
		else
			porcentagem = porcentagem .. "%"
		end

		esta_barra.texto_direita:SetText (total_frags .. bars_brackets[1] .. porcentagem .. bars_brackets[2])
		esta_barra.texto_esquerdo:SetSize (esta_barra:GetWidth() - esta_barra.texto_direita:GetStringWidth() - 20, 15)

		if (colocacao == 1) then
			esta_barra:SetValue (100)
		else
			esta_barra:SetValue (tabela [2] / instancia.top * 100)
		end

		esta_barra.texto_esquerdo:SetTextColor (1, 1, 1, 1)
		esta_barra.texto_direita:SetTextColor (1, 1, 1, 1)

		if (esta_barra.hidden or esta_barra.fading_in or esta_barra.faded) then
			gump:Fade (esta_barra, "out")
		end

		_detalhes:SetBarColors (esta_barra, instancia, _unpack (_detalhes.class_colors [tabela [3]]))

		if (tabela [3] == "UNKNOW" or tabela [3] == "UNGROUPPLAYER" or tabela [3] == "ENEMY") then
			esta_barra.icone_classe:SetTexture ([[Interface\AddOns\Details\images\classes_plus]])
			esta_barra.icone_classe:SetTexCoord (0.50390625, 0.62890625, 0, 0.125)
			esta_barra.icone_classe:SetVertexColor (1, 1, 1)
		else
			esta_barra.icone_classe:SetTexture (instancia.row_info.icon_file)
			esta_barra.icone_classe:SetTexCoord (_unpack (_detalhes.class_coords [tabela [3]]))
			esta_barra.icone_classe:SetVertexColor (1, 1, 1)
		end

		if (esta_barra.mouse_over and not instancia.baseframe.isMoving) then --> precisa atualizar o tooltip
			--gump:UpdateTooltip (qual_barra, esta_barra, instancia)
		end

	end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> void zones
	local on_switch_AVZ_show = function (instance)
		instance:TrocaTabela (instance, true, 1, 7)
		return true
	end

	local AVZ_search_code = [[
		--> get the parameters passed
		local combat, instance_container, instance = ...
		--> declade the values to return
		local total, top, amount = 0, 0, 0

		local actor_name = "@ACTORNAME@"
		local actor = combat (4, actor_name)

		if (not actor) then
			return 0, 0, 0
		end

		local damage_actor = combat (1, actor.damage_twin)

		local habilidade
		local alvos

		if (damage_actor) then
			habilidade = damage_actor.spells._ActorTable [actor.damage_spellid]
		end
		if (habilidade) then
			alvos = habilidade.targets
		end

		local container = actor.debuff_uptime_targets
		local tooltip_void_zone_temp = {}

		for target_name, debuff_table in _pairs (container) do
			if (alvos) then
				local damage_alvo = alvos [target_name]
				if (damage_alvo) then
					debuff_table.damage = damage_alvo
				else
					debuff_table.damage = 0
				end
			else
				debuff_table.damage = 0
			end
		end

		local i = 1
		for target_name, debuff_table in _pairs (container) do
			local t = tooltip_void_zone_temp [i]
			if (not t) then
				t = {}
				tooltip_void_zone_temp[#tooltip_void_zone_temp+1] = t
			end

			local target_actor = combat (1, target_name) or combat (2, target_name) or combat (4, target_name)
			t[1] = target_name
			t[2] = debuff_table.damage
			t[3] = debuff_table
			t[4] = target_actor

			i = i + 1
		end

		--> sort no container:
		_table_sort (tooltip_void_zone_temp, _detalhes.sort_tooltip_void_zones)

		for index, t in _ipairs (tooltip_void_zone_temp) do
			instance_container:AddValue (t[4], t[2])

			local custom_actor = instance_container:GetActorTable (t[4])
			custom_actor.uptime = t[3].uptime

			total = total + t[2]
			amount = amount + 1
			if (t[2] > top) then
				top = t[2]
			end
		end

		return total, top, amount
	]]

	local AVZ_total_code = [[
		local value, top, total, combat, instance, custom_actor = ...
		local uptime = custom_actor.uptime or 0

		local minutos, segundos = floor (uptime / 60), floor (uptime % 60)
		if (minutos > 0) then
			uptime = _cstr ("%dm %ds", minutos, segundos)
		else
			uptime = "" .. segundos .. "s" .. ""
		end

		return _detalhes:ToK2 (value) .. " - " .. uptime .. " "
	]]

	local function ShowVoidZonesInWindow (actor, instance)

		local spellid = tooltip_void_zone_temp.spellid

		local spellname, _, icon = _GetSpellInfo (spellid)
		local custom_name = spellname .. " - " .. Loc ["STRING_ATTRIBUTE_DAMAGE_DEBUFFS_REPORT"] .. ""

		--check if already exists
		for index, CustomObject in _ipairs (_detalhes.custom) do
			if (CustomObject:GetName() == custom_name) then
				--> fix for not saving funcs on logout
				if (not CustomObject.OnSwitchShow) then
					CustomObject.OnSwitchShow = on_switch_AVZ_show
				end
				return instance:TrocaTabela (instance.segmento, 5, index)
			end
		end

		--create a custom for this spell
		local new_custom_object = {
			name = custom_name,
			icon = icon,
			attribute = false,
			author = _detalhes.playername,
			desc = spellname .. " " .. Loc ["STRING_ATTRIBUTE_DAMAGE_DEBUFFS_REPORT"],
			source = false,
			target = false,
			script = false,
			tooltip = false,
			temp = true,
			notooltip = true,
			OnSwitchShow = on_switch_AVZ_show,
		}

		local new_code = AVZ_search_code
		new_code = new_code:gsub ("@ACTORNAME@", actor.nome)
		new_custom_object.script = new_code

		local new_total_code = AVZ_total_code
		new_total_code = new_total_code:gsub ("@ACTORNAME@", actor.nome)
		new_total_code = new_total_code:gsub ("@SPELLID@", spellid)
		new_custom_object.total_script = new_total_code

		_detalhes.custom[#_detalhes.custom+1] = new_custom_object
		setmetatable (new_custom_object, _detalhes.atributo_custom)
		new_custom_object.__index = _detalhes.atributo_custom

		return instance:TrocaTabela (instance.segmento, 5, #_detalhes.custom)
	end

	function atributo_damage:ReportSingleVoidZoneLine (actor, instance, ShiftKeyDown, ControlKeyDown)

		local spellid = tooltip_void_zone_temp.spellid

		if (ControlKeyDown) then
			local spellname, _, spellicon = _GetSpellInfo (spellid)
			return _detalhes:OpenAuraPanel (spellid, spellname, spellicon)
		elseif (ShiftKeyDown) then
			return ShowVoidZonesInWindow (actor, instance)
		end

		local spelllink = _detalhes:GetSpellLink (spellid)
		local report_table = {"Details!: " .. spelllink .. " " .. Loc ["STRING_ATTRIBUTE_DAMAGE_DEBUFFS_REPORT"]}

		local t = {}
		for index, void_table in _ipairs (tooltip_void_zone_temp) do
			--ir� reportar dano zero tamb�m
			if (void_table[1] and type (void_table[1]) == "string" and void_table[2] and void_table[3] and type (void_table[3]) == "table") then
				local actor_table = {_detalhes:GetOnlyName (void_table[1])}
				local m, s = _math_floor (void_table[3].uptime / 60), _math_floor (void_table[3].uptime % 60)
				if (m > 0) then
					actor_table [2] = _cstr ("%s (%dm %ds)", FormatTooltipNumber (_, void_table[3].damage), m, s)
				else
					actor_table [2] = _cstr ("%s (%ds)", FormatTooltipNumber (_, void_table[3].damage), s)
				end
				t [#t+1] = actor_table
			end
		end

		_detalhes:FormatReportLines (report_table, t)

		return _detalhes:Reportar (report_table, {_no_current = true, _no_inverse = true, _custom = true})
	end

	local sort_tooltip_void_zones = function (tabela1, tabela2)
		if (tabela1 [2] > tabela2 [2]) then
			return true
		elseif (tabela1 [2] == tabela2 [2]) then
			if (tabela1[1] ~= "" and tabela2[1] ~= "") then
				return tabela1 [3].uptime > tabela2 [3].uptime
			elseif (tabela1[1] ~= "") then
				return true
			elseif (tabela2[1] ~= "") then
				return false
			end
		else
			return false
		end
	end
	_detalhes.sort_tooltip_void_zones = sort_tooltip_void_zones


	function _detalhes:ToolTipVoidZones (instancia, actor, barra, keydown)

		local damage_actor = instancia.showing[1]:PegarCombatente (_, actor.damage_twin)
		local habilidade
		local alvos

		if (damage_actor) then
			habilidade = damage_actor.spells._ActorTable [actor.damage_spellid]
		end

		if (habilidade) then
			alvos = habilidade.targets
		end

		local container = actor.debuff_uptime_targets

		for target_name, debuff_table in _pairs (container) do
			if (alvos) then
				local damage_alvo = alvos [target_name]
				if (damage_alvo) then
					debuff_table.damage = damage_alvo
				else
					debuff_table.damage = 0
				end
			else
				debuff_table.damage = 0
			end
		end

		for i = 1, #tooltip_void_zone_temp do
			local t = tooltip_void_zone_temp [i]
			t[1] = ""
			t[2] = 0
			t[3] = 0
		end

		local i = 1
		for target_name, debuff_table in _pairs (container) do
			local t = tooltip_void_zone_temp [i]
			if (not t) then
				t = {}
				tooltip_void_zone_temp[#tooltip_void_zone_temp+1] = t
			end

			t[1] = target_name
			t[2] = debuff_table.damage
			t[3] = debuff_table

			i = i + 1
		end

		--> sort no container:
		_table_sort (tooltip_void_zone_temp, sort_tooltip_void_zones)

		--> monta o cooltip
		local GameCooltip = GameCooltip

		local spellname, _, spellicon = _GetSpellInfo (actor.damage_spellid)
		_detalhes:AddTooltipSpellHeaderText (spellname .. " " .. Loc ["STRING_VOIDZONE_TOOLTIP"], headerColor, #tooltip_void_zone_temp, spellicon, 0.078125, 0.921875, 0.078125, 0.921875)
		_detalhes:AddTooltipHeaderStatusbar (1, 1, 1, 0.5)
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)

		--for target_name, debuff_table in _pairs (container) do
		local first = tooltip_void_zone_temp [1] and tooltip_void_zone_temp [1][3]
		if (type (first) == "table") then
			first = first.damage
		end

		tooltip_void_zone_temp.spellid = actor.damage_spellid

		local lineHeight = _detalhes.tooltip.line_height

		for index, t in _ipairs (tooltip_void_zone_temp) do

			if (t[3] == 0) then
				break
			end

			local debuff_table = t[3]

			local minutos, segundos = _math_floor (debuff_table.uptime / 60), _math_floor (debuff_table.uptime % 60)
			if (minutos > 0) then
				GameCooltip:AddLine (_detalhes:GetOnlyName (t[1]), _cstr ("%s (%dm %ds)", FormatTooltipNumber (_, debuff_table.damage), minutos, segundos))
			else
				GameCooltip:AddLine (_detalhes:GetOnlyName (t[1]), _cstr ("%s (%ds)", FormatTooltipNumber (_, debuff_table.damage), segundos))
			end

			local classe = _detalhes:GetClass (t[1])
			if (classe) then
				local specID = _detalhes:GetSpec (t[1])
				if (specID) then
					local texture, l, r, t, b = _detalhes:GetSpecIcon (specID, false)
					GameCooltip:AddIcon (texture, 1, 1, lineHeight, lineHeight, l, r, t, b)
				else
					GameCooltip:AddIcon ([[Interface\AddOns\Details\images\classes_small_alpha]], nil, nil, lineHeight, lineHeight, unpack (_detalhes.class_coords [classe]))
				end
			else
				GameCooltip:AddIcon ("Interface\\LFGFRAME\\LFGROLE_BW", nil, nil, lineHeight, lineHeight, .25, .5, 0, 1)
			end

			local _, _, _, _, _, r, g, b = _detalhes:GetClass (t[1])
			if (first == 0) then
				first = 0.0000000001
			end
			GameCooltip:AddStatusBar (debuff_table.damage / first * 100, 1, r, g, b, 1, false, enemies_background)
			--_detalhes:AddTooltipBackgroundStatusbar()

		end

		GameCooltip:AddLine (" ")
		_detalhes:AddTooltipReportLineText()

		GameCooltip:SetOption ("StatusBarTexture", "Interface\\AddOns\\Details\\images\\bar_serenity")

		GameCooltip:ShowCooltip()

	end

	local function RefreshBarraVoidZone (tabela, barra, instancia)
		tabela:AtualizarVoidZone (tabela.minha_barra, barra.colocacao, instancia)
	end

	function atributo_misc:AtualizarVoidZone (qual_barra, colocacao, instancia)

		--> pega a refer�ncia da barra na janela
		local esta_barra = instancia.barras [qual_barra]

		if (not esta_barra) then
			print ("DEBUG: problema com <instancia.esta_barra> "..qual_barra.." "..lugar)
			return
		end

		self._refresh_window = RefreshBarraVoidZone


		esta_barra.minha_tabela = self

		self.minha_barra = qual_barra
		esta_barra.colocacao = colocacao

		local total = instancia.showing.totals.voidzone_damage

		local combat_time = instancia.showing:GetCombatTime()
		local dps = _math_floor (self.damage / combat_time)

		local formated_damage = SelectedToKFunction (_, self.damage)
		local formated_dps = SelectedToKFunction (_, dps)

		local porcentagem

		if (instancia.row_info.percent_type == 1) then
			total = max (total, 0.0001)
			porcentagem = _cstr ("%.1f", self.damage / total * 100)
		elseif (instancia.row_info.percent_type == 2) then
			local top = max (instancia.top, 0.0001)
			porcentagem = _cstr ("%.1f", self.damage / top * 100)
		end

		local bars_show_data = instancia.row_info.textR_show_data
		local bars_brackets = instancia:GetBarBracket()
		local bars_separator = instancia:GetBarSeparator()

		if (not bars_show_data [1]) then
			formated_damage = ""
		end
		if (not bars_show_data [2]) then
			formated_dps = ""
		end
		if (not bars_show_data [3]) then
			porcentagem = ""
		else
			porcentagem = porcentagem .. "%"
		end

		local rightText = formated_damage .. bars_brackets[1] .. formated_dps .. bars_separator .. porcentagem .. bars_brackets[2]
		if (UsingCustomRightText) then
			esta_barra.texto_direita:SetText (_string_replace (instancia.row_info.textR_custom_text, formated_damage, formated_dps, porcentagem, self, instancia.showing, instancia, rightText))
		else
			esta_barra.texto_direita:SetText (rightText)
		end

		esta_barra.texto_esquerdo:SetText (colocacao .. ". " .. self.nome)
		esta_barra.texto_esquerdo:SetSize (esta_barra:GetWidth() - esta_barra.texto_direita:GetStringWidth() - 20, 15)

		esta_barra.texto_esquerdo:SetTextColor (1, 1, 1, 1)
		esta_barra.texto_direita:SetTextColor (1, 1, 1, 1)

		esta_barra:SetValue (100)

		if (esta_barra.hidden or esta_barra.fading_in or esta_barra.faded) then
			gump:Fade (esta_barra, "out")
		end

		local _, _, icon = GetSpellInfo (self.damage_spellid)
		local school_color = _detalhes.school_colors [self.spellschool]
		if (not school_color) then
			school_color = _detalhes.school_colors ["unknown"]
		end

		_detalhes:SetBarColors (esta_barra, instancia, _unpack (school_color))

		esta_barra.icone_classe:SetTexture (icon)
		esta_barra.icone_classe:SetTexCoord (0.078125, 0.921875, 0.078125, 0.921875)
		esta_barra.icone_classe:SetVertexColor (1, 1, 1)

		if (esta_barra.mouse_over and not instancia.baseframe.isMoving) then
			--need call a refresh function
		end

	end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> main refresh function


function atributo_damage:RefreshWindow (instancia, tabela_do_combate, forcar, exportar, refresh_needed)

	local showing = tabela_do_combate [class_type] --> o que esta sendo mostrado -> [1] - dano [2] - cura --> pega o container com ._NameIndexTable ._ActorTable

	--> n�o h� barras para mostrar -- not have something to show
	if (#showing._ActorTable < 1) then

		--> colocado isso recentemente para fazer as barras de dano sumirem na troca de atributo
		return _detalhes:EsconderBarrasNaoUsadas (instancia, showing), "", 0, 0
	end

	--> total
	local total = 0
	--> top actor #1
	instancia.top = 0

	local using_cache = false

	local sub_atributo = instancia.sub_atributo --> o que esta sendo mostrado nesta inst�ncia
	local conteudo = showing._ActorTable --> pega a lista de jogadores -- get actors table from container
	local amount = #conteudo
	local modo = instancia.modo

	if (exportar and _type (exportar) ~= "boolean") then
		keyName = exportar.key
		modo = exportar.modo
	else
		keyName = sub_attribute_keys [sub_atributo]
		if (sub_atributo == 3 and _detalhes.damage_taken_everything) then
			modo = modo_ALL
		end
	end

	if (keyName == "frags") then

		local frags = instancia.showing.frags
		local frags_total_kills = 0
		local index = 0

		for fragName, fragAmount in _pairs (frags) do

			index = index + 1

			local fragged_actor = showing._NameIndexTable [fragName] --> get index
			local actor_classe
			if (fragged_actor) then
				fragged_actor = showing._ActorTable [fragged_actor] --> get object
				actor_classe = fragged_actor.classe
			end

			if (fragged_actor and fragged_actor.monster) then
				actor_classe = "ENEMY"
			elseif (not actor_classe) then
				actor_classe = "UNGROUPPLAYER"
			end

			if (ntable [index]) then
				ntable [index] [1] = fragName
				ntable [index] [2] = fragAmount
				ntable [index] [3] = actor_classe
			else
				ntable [index] = {fragName, fragAmount, actor_classe}
			end

			frags_total_kills = frags_total_kills + fragAmount

		end

		local tsize = #ntable
		if (index < tsize) then
			for i = index+1, tsize do
				ntable [i][2] = 0
			end
		end

		instancia.top = 0
		if (tsize > 0) then
			_table_sort (ntable, _detalhes.Sort2)
			instancia.top = ntable [1][2]
		end

		total = index

		if (exportar) then
			local export = {}
			for i = 1, index do
				export [i] = {ntable[i][1], ntable[i][2], ntable[i][3]}
			end
			return export
		end

		if (total < 1) then
			instancia:EsconderScrollBar()
			return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh
		end

		tabela_do_combate.totals.frags_total = frags_total_kills

		instancia:AtualizarScrollBar (total)

		local qual_barra = 1


		for i = instancia.barraS[1], instancia.barraS[2], 1 do
			atributo_damage:AtualizarFrags (ntable[i], qual_barra, i, instancia)
			qual_barra = qual_barra+1
		end

		return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh

	elseif (keyName == "damage_taken_by_spells") then

		local bs_index, total = 0, 0
		wipe (bs_index_table)

		local combat = tabela_do_combate
		local AllDamageCharacters = combat:GetActorList (DETAILS_ATTRIBUTE_DAMAGE)
		local spell_name_cache = {}

		--> do a loop amoung the actors
		for index, character in _ipairs (AllDamageCharacters) do

			--> is the actor a player?
			if (character:IsPlayer()) then

				for source_name, _ in _pairs (character.damage_from) do

					local source = combat (1, source_name)

					if (source) then
						--> came from an enemy
						if (not source:IsPlayer()) then

							local AllSpells = source:GetSpellList()
							for spellid, spell in _pairs (AllSpells) do
								local on_player = spell.targets [character.nome]

								if (on_player and on_player >= 1) then

									local spellname = spell_name_cache[spellid]
									if spellname == nil then
										spellname = _GetSpellInfo (spellid)
										spell_name_cache[spellid] = spellname or false
									end
									if (spellname) then
										local has_index = bs_index_table [spellname]
										local this_spell
										if (has_index) then
											this_spell = bs_table [has_index]
										else
											bs_index = bs_index + 1
											this_spell = bs_table [bs_index]
											if (this_spell) then
												this_spell [1] = spellid
												this_spell [2] = 0
												this_spell [3] = spell.spellschool or _detalhes.spell_school_cache [spellname] or 1
												bs_index_table [spellname] = bs_index
											else
												this_spell = {spellid, 0, spell.spellschool or _detalhes.spell_school_cache [spellname] or 1}
												bs_table [bs_index] = this_spell
												bs_index_table [spellname] = bs_index
											end
										end
										this_spell [2] = this_spell [2] + on_player
										total = total + on_player
									else
										error ("error - no spell id for DTBS " .. spellid)
									end
								end
							end

						elseif (source:IsGroupPlayer()) then -- friendly fire

							local AllSpells = source.friendlyfire [character.nome] and source.friendlyfire [character.nome].spells
							if (AllSpells) then -- se n�o existir pode ter vindo de um pet, talvez
								for spellid, on_player in _pairs (AllSpells) do
									if (on_player and on_player >= 1) then

										local spellname = spell_name_cache[spellid]
										if spellname == nil then
											spellname = _GetSpellInfo (spellid)
											spell_name_cache[spellid] = spellname or false
										end
										if (spellname) then
											local has_index = bs_index_table [spellname]
											local this_spell
											if (has_index) then
												this_spell = bs_table [has_index]
											else
												bs_index = bs_index + 1
												this_spell = bs_table [bs_index]
												if (this_spell) then
													this_spell [1] = spellid
													this_spell [2] = 0
													this_spell [3] = _detalhes.spell_school_cache [spellname] or 1
													bs_index_table [spellname] = bs_index
												else
													this_spell = {spellid, 0, _detalhes.spell_school_cache [spellname] or 1}
													bs_table [bs_index] = this_spell
													bs_index_table [spellname] = bs_index
												end
											end
											this_spell [2] = this_spell [2] + on_player
											total = total + on_player
										else
											error ("error - no spell id for DTBS friendly fire " .. spellid)
										end
									end
								end
							end
						end
					end
				end
			end
		end

		local tsize = #bs_table
		if (bs_index < tsize) then
			for i = bs_index+1, tsize do
				bs_table [i][2] = 0
			end
		end

		instancia.top = 0
		if (tsize > 0) then
			_table_sort (bs_table, _detalhes.Sort2)
			instancia.top = bs_table [1][2]
		end


		if (exportar) then
			local export = {}
			for i = 1, bs_index do
				-- spellid, total, spellschool
				export [i] = {spellid = bs_table[i][1], damage = bs_table[i][2], spellschool = bs_table[i][3]}
			end
			return total, "damage", instancia.top, bs_index, export
		end

		if (bs_index < 1) then
			instancia:EsconderScrollBar()
			return _detalhes:EndRefresh (instancia, bs_index, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh
		end

		tabela_do_combate.totals.by_spell = total

		instancia:AtualizarScrollBar (bs_index)

		local qual_barra = 1

		--print (bs_index, #bs_table, instancia.barraS[1], instancia.barraS[2])

		for i = instancia.barraS[1], instancia.barraS[2], 1 do
			atributo_damage:AtualizarBySpell (bs_table[i], qual_barra, i, instancia)
			qual_barra = qual_barra+1
		end

		return _detalhes:EndRefresh (instancia, bs_index, tabela_do_combate, showing)

	elseif (keyName == "voidzones") then

		local index = 0
		local misc_container = tabela_do_combate [4]
		local voidzone_damage_total = 0

		for _, actor in _ipairs (misc_container._ActorTable) do
			if (actor.boss_debuff) then
				index = index + 1

				--pega no container de dano o actor respons�vel por aplicar o debuff
				local twin_damage_actor = showing._NameIndexTable [actor.damage_twin] or showing._NameIndexTable ["[*] " .. actor.damage_twin]

				if (twin_damage_actor) then
					twin_damage_actor = showing._ActorTable [twin_damage_actor]

					local twin_spells = twin_damage_actor.spells._ActorTable
					local spell = twin_spells [actor.damage_spellid]

					if (spell) then

						--> fix spell, sometimes there is two spells with the same name, one is the cast and other is the debuff
						if (spell.total == 0 and not actor.damage_spellid_fixed) then
							local curname = _GetSpellInfo (actor.damage_spellid)
							for spellid, spelltable in _pairs (twin_spells) do
								if (spelltable.total > spell.total) then
									local name = _GetSpellInfo (spellid)
									if (name == curname) then
										actor.damage_spellid = spellid
										spell = spelltable
									end
								end
							end
							actor.damage_spellid_fixed = true
						end

						actor.damage = spell.total
						voidzone_damage_total = voidzone_damage_total + spell.total

					elseif (not actor.damage_spellid_fixed) then --not
						--> fix spell, if the spellid passed for debuff uptime is actully the spell id of a ability and not if the aura it self
						actor.damage_spellid_fixed = true
						local found = false
						for spellid, spelltable in _pairs (twin_spells) do
							local name = _GetSpellInfo (spellid)
							if (actor.damage_twin:find (name)) then
								actor.damage = spelltable.total
								voidzone_damage_total = voidzone_damage_total + spelltable.total
								actor.damage_spellid = spellid
								found = true
								break
							end
						end

						if (not found) then
							actor.damage = 0
						end
					else
						actor.damage = 0
					end
				else
					actor.damage = 0
				end

				vtable [index] = actor
			end
		end

		local tsize = #vtable
		if (index < tsize) then
			for i = index+1, tsize do
				vtable [i] = nil
			end
		end

		if (tsize > 0 and vtable[1]) then
			_table_sort (vtable, void_zone_sort)
			instancia.top = vtable [1].damage
		end
		total = index

		if (exportar) then
			for _, t in _ipairs (vtable) do
				t.report_name = _detalhes:GetSpellLink (t.damage_spellid)
			end
			return voidzone_damage_total, "damage", instancia.top, total, vtable, "report_name"
		end

		if (total < 1) then
			instancia:EsconderScrollBar()
			return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh
		end

		tabela_do_combate.totals.voidzone_damage = voidzone_damage_total

		instancia:AtualizarScrollBar (total)

		local qual_barra = 1

		for i = instancia.barraS[1], instancia.barraS[2], 1 do
			vtable[i]:AtualizarVoidZone (qual_barra, i, instancia)
			qual_barra = qual_barra+1
		end

		return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh

	else

		if (keyName == "enemies") then

			--amount, total = _detalhes:ContainerSortEnemies (conteudo, amount, "total")
			amount, total = _detalhes:ContainerSortEnemies (conteudo, amount, "damage_taken")
			--keyName = "enemies"
			--> grava o total
			instancia.top = conteudo[1][keyName]

		elseif (modo == modo_ALL) then --> mostrando ALL

			--> faz o sort da categoria e retorna o amount corrigido
			--print (keyName)
			if (keyName == "last_dps") then
				local combat_time = tabela_do_combate:GetCombatTime()
				total = atributo_damage:ContainerRefreshDps (conteudo, combat_time)
			elseif (keyName == "friendlyfire_total" or keyName == "damage_taken") then
				for i = 1, amount do
					total = total + conteudo[i][keyName]
				end
			else
				--> pega o total ja aplicado na tabela do combate
				total = tabela_do_combate.totals [class_type]
			end

			amount = _detalhes:ContainerSort (conteudo, amount, keyName)

			--> grava o total
			instancia.top = conteudo[1][keyName]

		elseif (modo == modo_GROUP) then --> mostrando GROUP

			--> organiza as tabelas

			if (_detalhes.in_combat and instancia.segmento == 0 and not exportar) then
				using_cache = true
			end

			if (using_cache) then

				conteudo = _detalhes.cache_damage_group

				if (keyName == "last_dps") then --> dps
					local combat_time = tabela_do_combate:GetCombatTime()
					atributo_damage:ContainerRefreshDps (conteudo, combat_time)
				end

				if (#conteudo < 1) then
					return _detalhes:EsconderBarrasNaoUsadas (instancia, showing), "", 0, 0
				end

				_table_sort (conteudo, _detalhes.SortKeySimple)

				if (conteudo[1][keyName] < 1) then
					amount = 0
				else
					instancia.top = conteudo[1][keyName]
					amount = #conteudo
				end

				for i = 1, amount do
					total = total + conteudo[i][keyName]
				end
			else
				if (keyName == "last_dps") then --> dps
					local combat_time = tabela_do_combate:GetCombatTime()
					atributo_damage:ContainerRefreshDps (conteudo, combat_time)
				end

				_table_sort (conteudo, _detalhes.SortKeyGroup)
			end
			--
			if (not using_cache) then
				for index, player in _ipairs (conteudo) do
					if (player.grupo) then --> � um player e esta em grupo
						if (player[keyName] < 1) then --> dano menor que 1, interromper o loop
							amount = index - 1
							break
						end

						total = total + player[keyName]
					else
						amount = index-1
						break
					end
				end

				instancia.top = conteudo[1] and conteudo[1][keyName]
			end

		end
	end

	--> refaz o mapa do container
	if (not using_cache) then
		showing:remapear()
	end

	if (exportar) then
		return total, keyName, instancia.top, amount
	end

	if (amount < 1) then --> n�o h� barras para mostrar
		if (forcar) then
			if (instancia.modo == 2) then --> group
				for i = 1, instancia.rows_fit_in_window  do
					gump:Fade (instancia.barras [i], "in", 0.3)
				end
			end
		end
		instancia:EsconderScrollBar() --> precisaria esconder a scroll bar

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
	local following = instancia.following.enabled and sub_atributo ~= 6

	if (following) then
		if (using_cache) then
			local pname = _detalhes.playername
			for i, actor in _ipairs (conteudo) do
				if (actor.nome == pname) then
					myPos = i
					break
				end
			end
		else
			myPos = showing._NameIndexTable [_detalhes.playername]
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

		if (sub_atributo > 4) then --enemies, frags, void zones
			use_total_bar = false
		end

	end

	if (sub_atributo == 2) then --> dps
		instancia.player_top_dps = conteudo [1].last_dps
		instancia.player_top_dps_threshold = instancia.player_top_dps - (instancia.player_top_dps * 0.65)
	end

	local totalBarIsShown

	if (instancia.bars_sort_direction == 1) then --top to bottom

		if (use_total_bar and instancia.barraS[1] == 1) then

			qual_barra = 2
			local iter_last = _detalhes:ShowTotalBar (instancia, total, combat_time)
			totalBarIsShown = true

			if (following and myPos and myPos > instancia.rows_fit_in_window and instancia.barraS[2] < myPos) then
				for i = instancia.barraS[1], iter_last-1, 1 do
					if (conteudo[i]) then
						conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
						qual_barra = qual_barra+1
					end
				end
				conteudo[myPos]:AtualizaBarra (instancia, barras_container, qual_barra, myPos, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
				qual_barra = qual_barra+1
			else
				for i = instancia.barraS[1], iter_last, 1 do
					if (conteudo[i]) then
						conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
						qual_barra = qual_barra+1
					end
				end
			end

		else
			if (following and myPos and myPos > instancia.rows_fit_in_window and instancia.barraS[2] < myPos) then
				for i = instancia.barraS[1], instancia.barraS[2]-1, 1 do
					if (conteudo[i]) then
						conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
						qual_barra = qual_barra+1
					end
				end

				conteudo[myPos]:AtualizaBarra (instancia, barras_container, qual_barra, myPos, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
				qual_barra = qual_barra+1
			else
				for i = instancia.barraS[1], instancia.barraS[2], 1 do
					if (conteudo[i]) then

						conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
						qual_barra = qual_barra+1
					end
				end
			end
		end

	elseif (instancia.bars_sort_direction == 2) then --bottom to top

		if (use_total_bar and instancia.barraS[1] == 1) then

			qual_barra = 2
			local iter_last = _detalhes:ShowTotalBar (instancia, total, combat_time)
			totalBarIsShown = true

			if (following and myPos and myPos > instancia.rows_fit_in_window and instancia.barraS[2] < myPos) then
				for i = iter_last-1, instancia.barraS[1], -1 do
					if (conteudo[i]) then
						conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
						qual_barra = qual_barra+1
					end
				end

				conteudo[myPos]:AtualizaBarra (instancia, barras_container, qual_barra, myPos, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
				qual_barra = qual_barra+1
			else
				for i = iter_last, instancia.barraS[1], -1 do
					if (conteudo[i]) then
						conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
						qual_barra = qual_barra+1
					end
				end
			end
		else
			if (following and myPos and myPos > instancia.rows_fit_in_window and instancia.barraS[2] < myPos) then
				for i = instancia.barraS[2]-1, instancia.barraS[1], -1 do
					if (conteudo[i]) then
						conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
						qual_barra = qual_barra+1
					end
				end

				conteudo[myPos]:AtualizaBarra (instancia, barras_container, qual_barra, myPos, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
				qual_barra = qual_barra+1
			else
				-- /run print (_detalhes:GetInstance(1).barraS[2]) -- vai do 5 ao 1 -- qual barra come�a no 1 -- i = 5 at� 1 -- player 5 atualiza na barra 1 / player 1 atualiza na barra 5
				for i = instancia.barraS[2], instancia.barraS[1], -1 do
					if (conteudo[i]) then
						conteudo[i]:AtualizaBarra (instancia, barras_container, qual_barra, i, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
						qual_barra = qual_barra+1
					end
				end
			end
		end

	end

	if (totalBarIsShown) then
		instancia:AtualizarScrollBar (amount + 1)
	else
		instancia:AtualizarScrollBar (amount)
	end

	if (use_animations) then
		instancia:fazer_animacoes (qual_barra - 1)
	end

	--> beta, hidar barras n�o usadas durante um refresh for�ado
	if (forcar) then
		if (instancia.modo == 2) then --> group
			for i = qual_barra, instancia.rows_fit_in_window  do
				gump:Fade (instancia.barras [i], "in", 0.3)
			end
		end
	end

	_detalhes.LastFullDamageUpdate = _detalhes._tempo

	return _detalhes:EndRefresh (instancia, total, tabela_do_combate, showing) --> retorna a tabela que precisa ganhar o refresh

end

local actor_class_color_r, actor_class_color_g, actor_class_color_b

-- ~atualizar ~barra ~update
function atributo_damage:AtualizaBarra (instancia, barras_container, qual_barra, lugar, total, sub_atributo, forcar, keyName, combat_time, percentage_type, use_animations, bars_show_data, bars_brackets, bars_separator)
							-- inst�ncia, container das barras, qual barra, coloca��o, total?, sub atributo, for�ar refresh, key

	local esta_barra = barras_container [qual_barra] --> pega a refer�ncia da barra na janela

	if (not esta_barra) then
		print ("DEBUG: problema com <instancia.esta_barra> "..qual_barra.." "..lugar)
		return
	end

	local tabela_anterior = esta_barra.minha_tabela

	esta_barra.minha_tabela = self --> grava uma refer�ncia desse objeto na barra
	self.minha_barra = esta_barra --> grava uma refer�ncia da barra no objeto

	esta_barra.colocacao = lugar --> salva na barra qual a coloca��o mostrada.
	self.colocacao = lugar --> salva no objeto qual a coloca��o mostrada

	local damage_total = self.total --> total de dano que este jogador deu
	local dps
	local instancia_top = instancia.top

	local porcentagem
	local esta_porcentagem

	if (percentage_type == 1) then
		porcentagem = _cstr ("%.1f", self [keyName] / total * 100)
	elseif (percentage_type == 2) then
		porcentagem = _cstr ("%.1f", self [keyName] / instancia_top * 100)
	end

	--> tempo da shadow n�o � calculado pela timemachine
	if ( (_detalhes.time_type == 2 and self.grupo) or not _detalhes.capture_real.damage or instancia.segmento == -1) then
		local elapsed = combat_time
		if (instancia.segmento == -1 and elapsed == 0) then
			local p = _detalhes.tabela_vigente (1, self.nome)
			if (p) then elapsed = p:Tempo() end
		end
		dps = elapsed > 0 and damage_total / elapsed or 0
		self.last_dps = dps
	else
		if (not self.on_hold) then
			local elapsed = self:Tempo()
			dps = elapsed > 0 and damage_total / elapsed or 0 --calcula o dps deste objeto
			self.last_dps = dps --salva o dps dele
		else
			if (self.last_dps == 0) then --> n�o calculou o dps dele ainda mas entrou em standby
				local elapsed = self:Tempo()
				dps = elapsed > 0 and damage_total / elapsed or 0
				self.last_dps = dps
			else
				dps = self.last_dps
			end
		end
	end

	-- >>>>>>>>>>>>>>> texto da direita

	if (sub_atributo == 1) then --> mostrando damage done
		dps = _math_floor (dps)
		local formated_damage = SelectedToKFunction (_, damage_total)
		local formated_dps = SelectedToKFunction (_, dps)
		esta_barra.ps_text = formated_dps

		if (not bars_show_data [1]) then
			formated_damage = ""
		end
		if (not bars_show_data [2]) then
			formated_dps = ""
		end
		if (not bars_show_data [3]) then
			porcentagem = ""
		else
			porcentagem = porcentagem .. "%"
		end

		local rightText = formated_damage .. bars_brackets[1] .. formated_dps .. bars_separator .. porcentagem .. bars_brackets[2]
		if (UsingCustomRightText) then
			esta_barra.texto_direita:SetText (_string_replace (instancia.row_info.textR_custom_text, formated_damage, formated_dps, porcentagem, self, instancia.showing, instancia, rightText))
		else
			esta_barra.texto_direita:SetText (rightText)
		end

		esta_porcentagem = _math_floor ((damage_total/instancia_top) * 100)

	elseif (sub_atributo == 2) then --> mostrando dps

		local raw_dps = dps
		dps = _math_floor (dps)

		local formated_damage = SelectedToKFunction (_, damage_total)
		local formated_dps = SelectedToKFunction (_, dps)
		esta_barra.ps_text = formated_dps

		local diff_from_topdps

		if (lugar > 1) then
			diff_from_topdps = instancia.player_top_dps - raw_dps
		end

		local rightText
		if (diff_from_topdps) then
			local threshold = diff_from_topdps / instancia.player_top_dps_threshold * 100
			if (threshold < 100) then
				threshold = _math_abs (threshold - 100)
			else
				threshold = 5
			end

			local rr, gg, bb = _detalhes:percent_color ( threshold )

			rr, gg, bb = _detalhes:hex (_math_floor (rr*255)), _detalhes:hex (_math_floor (gg*255)), "28"
			local color_percent = rr .. gg .. bb

			if (not bars_show_data [1]) then
				formated_dps = ""
			end
			if (not bars_show_data [2]) then
				color_percent = ""
			else
				color_percent = _cstr ("%s|cFFFF4444-|r|cFF%s%s|r%s", bars_brackets[1], color_percent, SelectedToKFunction (_, _math_floor (diff_from_topdps)), bars_brackets[2])
			end

			rightText = formated_dps .. color_percent
		else

			local icon = "  |TInterface\\GROUPFRAME\\UI-Group-LeaderIcon:14:14:0:0:16:16:0:16:0:16|t "
			if (not bars_show_data [1]) then
				formated_dps = ""
			end
			if (not bars_show_data [2]) then
				icon = ""
			end

			rightText = formated_dps .. icon
		end

		if (UsingCustomRightText) then
			esta_barra.texto_direita:SetText (_string_replace (instancia.row_info.textR_custom_text, formated_dps, formated_damage, porcentagem, self, instancia.showing, instancia, rightText))
		else
			esta_barra.texto_direita:SetText (rightText)
		end

		esta_porcentagem = _math_floor ((dps/instancia_top) * 100)

	elseif (sub_atributo == 3 or sub_atributo == 6) then

		local dtps = combat_time > 0 and self.damage_taken / combat_time or 0

		local formated_damage_taken = SelectedToKFunction (_, self.damage_taken)
		local formated_dtps = SelectedToKFunction (_, dtps)
		esta_barra.ps_text = formated_dtps

		if (not bars_show_data [1]) then
			formated_damage_taken = ""
		end
		if (not bars_show_data [2]) then
			formated_dtps = ""
		end
		if (not bars_show_data [3]) then
			porcentagem = ""
		else
			porcentagem = porcentagem .. "%"
		end

		local rightText = formated_damage_taken .. bars_brackets[1] .. formated_dtps .. bars_separator .. porcentagem .. bars_brackets[2]
		if (UsingCustomRightText) then
			esta_barra.texto_direita:SetText (_string_replace (instancia.row_info.textR_custom_text, formated_damage_taken, formated_dtps, porcentagem, self, instancia.showing, instancia, rightText))
		else
			esta_barra.texto_direita:SetText (rightText)
		end

		esta_porcentagem = _math_floor ((self.damage_taken/instancia_top) * 100)

	elseif (sub_atributo == 4) then --> mostrando friendly fire

		local formated_friendly_fire = SelectedToKFunction (_, self.friendlyfire_total)

		if (not bars_show_data [1]) then
			formated_friendly_fire = ""
		end
		if (not bars_show_data [3]) then
			porcentagem = ""
		else
			porcentagem = porcentagem .. "%"
		end

		local rightText = formated_friendly_fire .. bars_brackets[1] .. porcentagem ..  bars_brackets[2]
		if (UsingCustomRightText) then
			esta_barra.texto_direita:SetText (_string_replace (instancia.row_info.textR_custom_text, formated_friendly_fire, "", porcentagem, self, instancia.showing, instancia, rightText))
		else
			esta_barra.texto_direita:SetText (rightText)
		end
		esta_porcentagem = _math_floor ((self.friendlyfire_total/instancia_top) * 100)
	end

	if (esta_barra.mouse_over and not instancia.baseframe.isMoving) then --> precisa atualizar o tooltip
		gump:UpdateTooltip (qual_barra, esta_barra, instancia)
	end

	if (self.need_refresh) then
		self.need_refresh = false
		forcar = true
	end

	actor_class_color_r, actor_class_color_g, actor_class_color_b = self:GetBarColor()

	return self:RefreshBarra2 (esta_barra, instancia, tabela_anterior, forcar, esta_porcentagem, qual_barra, barras_container, use_animations)

end

--[[ exported]] function _detalhes:RefreshBarra2 (esta_barra, instancia, tabela_anterior, forcar, esta_porcentagem, qual_barra, barras_container, use_animations)

	--> primeiro colocado
	if (esta_barra.colocacao == 1) then
		--aqui
		esta_barra.animacao_ignorar = true

		if (not tabela_anterior or tabela_anterior ~= esta_barra.minha_tabela or forcar) then
			esta_barra:SetValue (100)

			if (esta_barra.hidden or esta_barra.fading_in or esta_barra.faded) then
				gump:Fade (esta_barra, "out")
			end

			return self:RefreshBarra (esta_barra, instancia)
		else
			return
		end
	else
		if (esta_barra.hidden or esta_barra.fading_in or esta_barra.faded) then
			--> setando o valor  mesmo com anima��es pq o barra esta hidada com o value do �ltimo actor que ela mostrou
			if (use_animations) then
				esta_barra.animacao_fim = esta_porcentagem
				esta_barra:SetValue (esta_porcentagem)
			else
				esta_barra:SetValue (esta_porcentagem)
				esta_barra.animacao_ignorar = true
			end

			gump:Fade (esta_barra, "out")

			return self:RefreshBarra (esta_barra, instancia)
		else
			--> agora esta comparando se a tabela da barra � diferente da tabela na atualiza��o anterior
			if (not tabela_anterior or tabela_anterior ~= esta_barra.minha_tabela or forcar) then --> aqui diz se a barra do jogador mudou de posi��o ou se ela apenas ser� atualizada
				if (use_animations) then
					esta_barra.animacao_fim = esta_porcentagem
				else
					esta_barra:SetValue (esta_porcentagem)
					esta_barra.animacao_ignorar = true
				end

				esta_barra.last_value = esta_porcentagem --> reseta o ultimo valor da barra

				return self:RefreshBarra (esta_barra, instancia)

			elseif (esta_porcentagem ~= esta_barra.last_value) then --> continua mostrando a mesma tabela ent�o compara a porcentagem
				--> apenas atualizar
				if (use_animations) then
					esta_barra.animacao_fim = esta_porcentagem
				else
					esta_barra:SetValue (esta_porcentagem)
				end
				esta_barra.last_value = esta_porcentagem

				return self:RefreshBarra (esta_barra, instancia)
			end
		end

	end

end

local set_text_size = function (bar, instance)
	if (instance.bars_inverted) then
		bar.texto_direita:SetSize (instance.cached_bar_width - bar.texto_esquerdo:GetStringWidth() - 20, 15)
	else
		bar.texto_esquerdo:SetSize (instance.cached_bar_width - bar.texto_direita:GetStringWidth() - 20, 15)
	end
end

--> this is the in bar icon (icon inside the player bar, like faction or role icon) padding, icon has the row height as is width and height - padding
local InBarIconPadding = 6

--[[ exported]] function _detalhes:SetBarLeftText (bar, instance, enemy, arena_enemy, arena_ally, UsingCustomLeftText)

	local bar_number = ""
	if (instance.row_info.textL_show_number) then
		bar_number = bar.colocacao .. ". "
	end

	--translate cyrillic alphabet to western alphabet by Vardex (https://github.com/Vardex May 22, 2019)
	if (instance.row_info.textL_translit_text) then
		self.displayName = Translit:Transliterate(self.displayName, "!")
	end

	if (enemy) then
		if (arena_enemy) then
			if (_detalhes.show_arena_role_icon) then
				--> show arena role icon
				local iconSize = instance.row_info.height - InBarIconPadding
				local roleIcon = _cstr ("|TInterface\\LFGFRAME\\UI-LFG-ICON-ROLES:%d:%d:0:0:256:256:%s|t ", iconSize, iconSize, _detalhes.role_texcoord [self.role or "NONE"])
				local leftText = bar_number .. roleIcon .. self.displayName
				if (UsingCustomLeftText) then
					bar.texto_esquerdo:SetText (_string_replace (instance.row_info.textL_custom_text, bar.colocacao, self.displayName, roleIcon, self, instance.showing, instance, leftText))
				else
					bar.texto_esquerdo:SetText (leftText)
				end
			else
				--don't show arena role icon
				local leftText = bar_number .. self.displayName
				if (UsingCustomLeftText) then
					bar.texto_esquerdo:SetText (_string_replace (instance.row_info.textL_custom_text, bar.colocacao, self.displayName, " ", self, instance.showing, instance, leftText))
				else
					bar.texto_esquerdo:SetText (leftText)
				end
			end
		else
			local iconSize = instance.row_info.height - InBarIconPadding
			if (_detalhes.faction_against == "Horde") then
				local factionIcon = _cstr ("|TInterface\\AddOns\\Details\\images\\icones_barra:%d:%d:0:0:256:32:0:32:0:32|t", iconSize, iconSize)
				local leftText = bar_number .. factionIcon .. self.displayName
				if (UsingCustomLeftText) then
					bar.texto_esquerdo:SetText (_string_replace (instance.row_info.textL_custom_text, bar.colocacao, self.displayName, factionIcon, self, instance.showing, instance, leftText))
				else
					bar.texto_esquerdo:SetText (leftText) --seta o texto da esqueda -- HORDA
				end
			else --alliance
				local factionIcon = _cstr ("|TInterface\\AddOns\\Details\\images\\icones_barra:%d:%d:0:0:256:32:32:64:0:32|t", iconSize, iconSize)
				local leftText = bar_number .. factionIcon .. self.displayName
				if (UsingCustomLeftText) then
					bar.texto_esquerdo:SetText (_string_replace (instance.row_info.textL_custom_text, bar.colocacao, self.displayName, factionIcon, self, instance.showing, instance, leftText))
				else
					bar.texto_esquerdo:SetText (leftText) --seta o texto da esqueda -- ALLY
				end
			end
		end
	else
		if (arena_ally and _detalhes.show_arena_role_icon) then
			local iconSize = instance.row_info.height - InBarIconPadding
			local roleIcon = _cstr ("|TInterface\\LFGFRAME\\UI-LFG-ICON-ROLES:%d:%d:0:0:256:256:%s|t ", iconSize, iconSize, _detalhes.role_texcoord [self.role or "NONE"])
			local leftText = bar_number .. roleIcon .. self.displayName
			if (UsingCustomLeftText) then
				bar.texto_esquerdo:SetText (_string_replace (instance.row_info.textL_custom_text, bar.colocacao, self.displayName, roleIcon, self, instance.showing, instance, leftText))
			else
				bar.texto_esquerdo:SetText (leftText)
			end
		else
			local leftText = bar_number .. self.displayName
			if (UsingCustomLeftText) then
				bar.texto_esquerdo:SetText (_string_replace (instance.row_info.textL_custom_text, bar.colocacao, self.displayName, "", self, instance.showing, instance, leftText))
			else
				bar.texto_esquerdo:SetText (leftText) --seta o texto da esqueda
			end
		end
	end

	set_text_size (bar, instance)
end

--[[ exported]] function _detalhes:SetBarColors (bar, instance, r, g, b, a)

	a = a or 1

	if (instance.row_info.texture_class_colors) then
		if (instance.bars_inverted) then
			bar.right_to_left_texture:SetVertexColor (r, g, b, a)
		else
			bar.textura:SetVertexColor (r, g, b, a)
		end
	end

	if (instance.row_info.texture_background_class_color) then
		bar.background:SetVertexColor (r, g, b, a)
	end

	if (instance.row_info.textL_class_colors) then
		bar.texto_esquerdo:SetTextColor (r, g, b, a)
	end
	if (instance.row_info.textR_class_colors) then
		bar.texto_direita:SetTextColor (r, g, b, a)
	end

end

--[[ exported]] function _detalhes:SetClassIcon (texture, instance, classe)

	if (self.spellicon) then
		texture:SetTexture (self.spellicon)
		texture:SetTexCoord (0.078125, 0.921875, 0.078125, 0.921875)
		texture:SetVertexColor (1, 1, 1)

	elseif (classe == "UNKNOW") then
		texture:SetTexture ([[Interface\AddOns\Details\images\classes_plus]])
		texture:SetTexCoord (0.50390625, 0.62890625, 0, 0.125)

		texture:SetVertexColor (1, 1, 1)

	elseif (classe == "UNGROUPPLAYER") then
		if (self.enemy) then
			if (_detalhes.faction_against == "Horde") then
				texture:SetTexture ("Interface\\ICONS\\Achievement_Character_Troll_Male")
				--texture:SetTexture ("Interface\\ICONS\\PVPCurrency-Honor-Horde.blp")
				texture:SetTexCoord (0.05, 0.95, 0.05, 0.95)
			else
				texture:SetTexture ("Interface\\ICONS\\Achievement_Character_Nightelf_Female")
				--texture:SetTexture ("Interface\\ICONS\\PVPCurrency-Honor-Alliance.blp")
				texture:SetTexCoord (0.05, 0.95, 0.05, 0.95)
			end
		else
			if (_detalhes.faction_against == "Horde") then
				texture:SetTexture ("Interface\\ICONS\\Achievement_Character_Nightelf_Female")
				--texture:SetTexture ("Interface\\ICONS\\PVPCurrency-Honor-Alliance.blp")
				texture:SetTexCoord (0.05, 0.95, 0.05, 0.95)
			else
				texture:SetTexture ("Interface\\ICONS\\Achievement_Character_Troll_Male")
				--texture:SetTexture ("Interface\\ICONS\\PVPCurrency-Honor-Horde.blp")
				texture:SetTexCoord (0.05, 0.95, 0.05, 0.95)
			end
		end
		texture:SetVertexColor (1, 1, 1)

	elseif (classe == "PET") then
		texture:SetTexture (instance and instance.row_info.icon_file ~= "" and instance.row_info.icon_file or [[Interface\AddOns\Details\images\classes_small]])
		texture:SetTexCoord (0.25, 0.49609375, 0.75, 1)
		texture:SetVertexColor (actor_class_color_r, actor_class_color_g, actor_class_color_b)
	else
		if (instance and instance.row_info.use_spec_icons) then
			if (self.spec and self.spec > 0) then
				texture:SetTexture (instance.row_info.spec_file)
				texture:SetTexCoord (_unpack (_detalhes.class_specs_coords [self.spec]))
				texture:SetVertexColor (1, 1, 1)
			else
				texture:SetTexture (instance.row_info.icon_file ~= "" and instance.row_info.icon_file or [[Interface\AddOns\Details\images\classes_small]])
				texture:SetTexCoord (_unpack (_detalhes.class_coords [classe]))
				texture:SetVertexColor (1, 1, 1)
			end
		else
			texture:SetTexture (instance and instance.row_info.icon_file ~= "" and instance.row_info.icon_file or [[Interface\AddOns\Details\images\classes_small]])
			texture:SetTexCoord (_unpack (_detalhes.class_coords [classe]))
			texture:SetVertexColor (1, 1, 1)
		end
	end
end
--endd elsefi

--[[ exported]] function _detalhes:RefreshBarra (esta_barra, instancia, from_resize)

	local class, enemy, arena_enemy, arena_ally = self.classe, self.enemy, self.arena_enemy, self.arena_ally

	if (not class) then
		_detalhes:Msg ("Warning, actor without a class:", self.nome, self.flag_original, self.serial)
		self.classe = "UNKNOW"
		class = "UNKNOW"
	end

	if (from_resize) then
		actor_class_color_r, actor_class_color_g, actor_class_color_b = self:GetBarColor()
	end

	--> icon
	self:SetClassIcon (esta_barra.icone_classe, instancia, class)
	--> texture color
	self:SetBarColors (esta_barra, instancia, actor_class_color_r, actor_class_color_g, actor_class_color_b)
	--> left text
	self:SetBarLeftText (esta_barra, instancia, enemy, arena_enemy, arena_ally, UsingCustomLeftText)

end

--------------------------------------------- // TOOLTIPS // ---------------------------------------------



---------> TOOLTIPS BIFURCA��O
-- ~tooltip
function atributo_damage:ToolTip (instancia, numero, barra, keydown)
	--> seria possivel aqui colocar o icone da classe dele?

	if (instancia.sub_atributo == 1 or instancia.sub_atributo == 2) then --> damage done or Dps or enemy
		return self:ToolTip_DamageDone (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 3) then --> damage taken
		return self:ToolTip_DamageTaken (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 6) then --> enemies
		return self:ToolTip_Enemies (instancia, numero, barra, keydown)
	elseif (instancia.sub_atributo == 4) then --> friendly fire
		return self:ToolTip_FriendlyFire (instancia, numero, barra, keydown)
	end
end
--> tooltip locals
local r, g, b
local barAlha = .6



---------> DAMAGE DONE & DPS


function atributo_damage:ToolTip_DamageDone (instancia, numero, barra, keydown)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		if (not _detalhes.class_colors [self.classe]) then
			return print ("Details!: error class not found:", self.classe, "for", self.nome)
		end
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	--> habilidades
	local icon_size = _detalhes.tooltip.icon_size
	local icon_border = _detalhes.tooltip.icon_border_texcoord

	do
		--> TOP HABILIDADES

			--get variables
			local ActorDamage = self.total
			local ActorDamageWithPet = self.total
			if (ActorDamage == 0) then
				ActorDamage = 0.00000001
			end
			local ActorSkillsContainer = self.spells._ActorTable
			local ActorSkillsSortTable = {}

			--get time type
			local meu_tempo
			if (_detalhes.time_type == 1 or not self.grupo) then
				meu_tempo = self:Tempo()
			elseif (_detalhes.time_type == 2) then
				meu_tempo = instancia.showing:GetCombatTime()
			end

			--add actor spells
			for _spellid, _skill in _pairs (ActorSkillsContainer) do
				ActorSkillsSortTable [#ActorSkillsSortTable+1] = {_spellid, _skill.total, _skill.total/meu_tempo}
			end
			--add actor pets
			for petIndex, petName in _ipairs (self:Pets()) do
				local petActor = instancia.showing[class_type]:PegarCombatente (nil, petName)
				if (petActor) then
					for _spellid, _skill in _pairs (petActor:GetActorSpells()) do
						ActorSkillsSortTable [#ActorSkillsSortTable+1] = {_spellid, _skill.total, _skill.total/meu_tempo, petName:gsub ((" <.*"), "")}
					end
				end
			end
			--sort
			_table_sort (ActorSkillsSortTable, _detalhes.Sort2)

		--> TOP INIMIGOS
			--get variables
			local ActorTargetsSortTable = {}

			--add
			for target_name, amount in _pairs (self.targets) do
				ActorTargetsSortTable [#ActorTargetsSortTable+1] = {target_name, amount}
			end
			--sort
			_table_sort (ActorTargetsSortTable, _detalhes.Sort2)

			--tooltip stuff
			local tooltip_max_abilities = _detalhes.tooltip.tooltip_max_abilities
			if (instancia.sub_atributo == 2) then
				tooltip_max_abilities = 6
			end

			local is_maximized = false
			if (keydown == "shift" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 3) then
				tooltip_max_abilities = 99
				is_maximized = true
			end

		--> MOSTRA HABILIDADES
			_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELLS"], headerColor, #ActorSkillsSortTable, _detalhes.tooltip_spell_icon.file, unpack (_detalhes.tooltip_spell_icon.coords))

			if (is_maximized) then
				--highlight shift key
				GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)
				_detalhes:AddTooltipHeaderStatusbar (r, g, b, 1)
			else
				GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay1)
				_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
			end

			local topAbility = ActorSkillsSortTable [1] and ActorSkillsSortTable [1][2] or 0

			if (#ActorSkillsSortTable > 0) then
				local spell_cache_tt = {}
				for i = 1, _math_min (tooltip_max_abilities, #ActorSkillsSortTable) do

					local SkillTable = ActorSkillsSortTable [i]

					local spellID = SkillTable [1]
					local totalDamage = SkillTable [2]
					local totalDPS = SkillTable [3]
					local petName = SkillTable [4]

					local cached_tt = spell_cache_tt[spellID]
					if not cached_tt then
						local _nome, _, _icone = _GetSpellInfo (spellID)
						cached_tt = {name = _nome, icon = _icone}
						spell_cache_tt[spellID] = cached_tt
					end
					local nome_magia, icone_magia = cached_tt.name, cached_tt.icon
					if (petName) then
						if (not nome_magia) then
							spellID = spellID or "spellId?"
							nome_magia = _cstr ("|cffffaa00%s  (|cFFCCBBBB%s|r)", spellID, petName)
						else
							nome_magia = nome_magia .. " (|cFFCCBBBB" .. petName .. "|r)"
						end
					end

					if (instancia.sub_atributo == 1 or instancia.sub_atributo == 6) then
						GameCooltip:AddLine (nome_magia, FormatTooltipNumber (_, totalDamage) .." (".._cstr("%.1f", totalDamage/ActorDamage*100).."%)")
					else
						GameCooltip:AddLine (nome_magia, FormatTooltipNumber (_, _math_floor (totalDPS)) .." (".._cstr("%.1f", totalDamage/ActorDamage*100).."%)")
					end

					GameCooltip:AddIcon (icone_magia, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
					_detalhes:AddTooltipBackgroundStatusbar (false, totalDamage/topAbility*100)
				end
			else
				GameCooltip:AddLine (Loc ["STRING_NO_SPELL"])
			end

		--> MOSTRA INIMIGOS
			local topEnemy = ActorTargetsSortTable [1] and ActorTargetsSortTable [1][2] or 0
			if (instancia.sub_atributo == 1 or instancia.sub_atributo == 6) then

				_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_TARGETS"], headerColor, #ActorTargetsSortTable, [[Interface\Addons\Details\images\icons]], 0, 0.03125, 0.126953125, 0.15625)

				local max_targets = _detalhes.tooltip.tooltip_max_targets
				local is_maximized = false
				if (keydown == "ctrl" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 4) then
					max_targets = 99
					is_maximized = true
				end

				if (is_maximized) then
					--highlight
					GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_ctrl]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)
					_detalhes:AddTooltipHeaderStatusbar (r, g, b, 1)
				else
					GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_ctrl]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay1)
					_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
				end

				for i = 1, _math_min (max_targets, #ActorTargetsSortTable) do
					local este_inimigo = ActorTargetsSortTable [i]
					GameCooltip:AddLine (este_inimigo[1], FormatTooltipNumber (_, este_inimigo[2]) .." (".._cstr("%.1f", este_inimigo[2]/ActorDamageWithPet*100).."%)")
					GameCooltip:AddIcon ([[Interface\PetBattles\PetBattle-StatIcons]], nil, nil, icon_size.W, icon_size.H, 0, 0.5, 0, 0.5, {.7, .7, .7, 1}, nil, true)
					_detalhes:AddTooltipBackgroundStatusbar (false, este_inimigo[2] / topEnemy * 100)
				end
			end
	end

	--> PETS
	local meus_pets = self.pets
	if (#meus_pets > 0) then --> teve ajudantes

		local quantidade = {} --> armazena a quantidade de pets iguais
		local danos = {} --> armazena as habilidades
		local alvos = {} --> armazena os alvos
		local totais = {} --> armazena o dano total de cada objeto
		local spell_cache_pets = {}

		for index, nome in _ipairs (meus_pets) do
			if (not quantidade [nome]) then
				quantidade [nome] = 1

				local my_self = instancia.showing[class_type]:PegarCombatente (nil, nome)
				if (my_self) then
					local meu_total = my_self.total_without_pet
					local tabela = my_self.spells._ActorTable
					local meus_danos = {}

					--totais [nome] = my_self.total_without_pet
					local meu_tempo
					if (_detalhes.time_type == 1 or not self.grupo) then
						meu_tempo = my_self:Tempo()
					elseif (_detalhes.time_type == 2) then
						meu_tempo = my_self:GetCombatTime()
					end
					totais [#totais+1] = {nome, my_self.total_without_pet, my_self.total_without_pet/meu_tempo}

					for spellid, tabela in _pairs (tabela) do
						local cached = spell_cache_pets[spellid]
						if not cached then
							local _nome, _rank, _icone = _GetSpellInfo (spellid)
							cached = {name = _nome, rank = _rank, icon = _icone}
							spell_cache_pets[spellid] = cached
						end
						_table_insert (meus_danos, {spellid, tabela.total, tabela.total/meu_total*100, {cached.name, cached.rank, cached.icon}})
					end
					_table_sort (meus_danos, _detalhes.Sort2)
					danos [nome] = meus_danos

					local meus_inimigos = {}
					tabela = my_self.targets
					for target_name, amount in _pairs (tabela) do
						_table_insert (meus_inimigos, {target_name, amount, amount/meu_total*100})
					end
					_table_sort (meus_inimigos,_detalhes.Sort2)
					alvos [nome] = meus_inimigos
				end

			else
				quantidade [nome] = quantidade [nome]+1
			end
		end

		--GameTooltip:AddLine (" ")
		--GameCooltip:AddLine (" ")

		local added_logo = false

		_table_sort (totais, _detalhes.Sort2)

		local ismaximized = false
		if (keydown == "alt" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 5) then
			ismaximized = true
		end

		local topPet = totais [1] and totais [1][2] or 0
		for index, _table in _ipairs (totais) do

			if (_table [2] > 0 and (index <= _detalhes.tooltip.tooltip_max_pets or ismaximized)) then

				if (not added_logo) then
					added_logo = true

					_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_PETS"], headerColor, #totais, [[Interface\COMMON\friendship-heart]], 0.21875, 0.78125, 0.09375, 0.6875)

					if (ismaximized) then
						GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_alt]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)
						_detalhes:AddTooltipHeaderStatusbar (r, g, b, 1)
					else
						GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_alt]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay1)
						_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
					end

				end

				local n = _table [1]:gsub (("%s%<.*"), "")
				if (instancia.sub_atributo == 1) then
					GameCooltip:AddLine (n, FormatTooltipNumber (_, _table [2]) .. " (" .. _math_floor (_table [2]/self.total*100) .. "%)")
				else
					GameCooltip:AddLine (n, FormatTooltipNumber (_,  _math_floor (_table [3])) .. " (" .. _math_floor (_table [2]/self.total*100) .. "%)")
				end

				_detalhes:AddTooltipBackgroundStatusbar (false, _table [2] / topPet * 100)

				GameCooltip:AddIcon ([[Interface\AddOns\Details\images\classes_small]], 1, 1, icon_size.W, icon_size.H, 0.25, 0.49609375, 0.75, 1)
			end
		end

	end

	--> ~Phases
	local segment = instancia:GetShowingCombat()
	if (segment and self.grupo) then
		local bossInfo = segment:GetBossInfo()
		local phasesInfo = segment:GetPhases()
		if (bossInfo and phasesInfo) then
			if (#phasesInfo > 1) then

				_detalhes:AddTooltipSpellHeaderText (Loc["Damage by Encounter Phase"], headerColor, 1, [[Interface\Icons\INV_Misc_PocketWatch_01]], 0.08, 0.92, 0.08, 0.92) --localize-me
				--GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay1)
				_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)

				local playerPhases = {}
				local totalDamage = 0

				for phase, playersTable in _pairs (phasesInfo.damage) do --each phase

					local allPlayers = {} --all players for this phase
					for playerName, amount in _pairs (playersTable) do
						allPlayers[#allPlayers+1] = {playerName, amount}
						totalDamage = totalDamage + amount
					end
					_table_sort (allPlayers, function(a, b) return a[2] > b[2] end)

					local myRank = 0
					for i = 1, #allPlayers do
						if (allPlayers [i] [1] == self.nome) then
							myRank = i
							break
						end
					end

					playerPhases[#playerPhases+1] = {phase, playersTable [self.nome] or 0, myRank, (playersTable [self.nome] or 0) / totalDamage * 100}
				end

				_table_sort (playerPhases, function(a, b) return a[1] < b[1] end)

				for i = 1, #playerPhases do
					--[1] Phase Number [2] Amount Done [3] Rank [4] Percent
					GameCooltip:AddLine ("|cFFF0F0F0Фаза|r " .. playerPhases [i][1], _cstr ("%s (|cFFFFFF00#%s|r, %.1f%%)", FormatTooltipNumber (_, playerPhases [i][2]), playerPhases [i][3], playerPhases [i][4]))
					GameCooltip:AddIcon ([[Interface\Icons\INV_Misc_PocketWatch_01]], 1, 1, 14, 14, 0.08, 0.92, 0.08, 0.92)
					_detalhes:AddTooltipBackgroundStatusbar()
				end
			end
		end
	end

	return true
end

local on_switch_show_enemies = function (instance)
	instance:TrocaTabela (instance, true, 1, 6)
	return true
end

local on_switch_show_frags = function (instance)
	instance:TrocaTabela (instance, true, 1, 5)
	return true
end

local ENEMIES_format_name = function (player) if (player == 0) then return false end return _detalhes:GetOnlyName (player.nome) end
local ENEMIES_format_amount = function (amount) if (amount <= 0) then return false end return _cstr ("%s (%.1f%%)", _detalhes:ToK (amount), amount / tooltip_temp_table.damage_total * 100) end

function atributo_damage:ReportEnemyDamageTaken (actor, instance, ShiftKeyDown, ControlKeyDown, fromFrags)
	if (ShiftKeyDown) then
		local inimigo = actor.nome
		local custom_name = inimigo .. " -" .. Loc ["STRING_CUSTOM_ENEMY_DT"]

		--> procura se j� tem um custom:
		for index, CustomObject in _ipairs (_detalhes.custom) do
			if (CustomObject:GetName() == custom_name) then
				--> fix for not saving funcs on logout
				if (not CustomObject.OnSwitchShow) then
					CustomObject.OnSwitchShow = fromFrags and on_switch_show_frags or on_switch_show_enemies
				end
				return instance:TrocaTabela (instance.segmento, 5, index)
			end
		end

		--> criar um custom para este actor.
		local new_custom_object = {
			name = custom_name,
			icon = [[Interface\ICONS\Pet_Type_Undead]],
			attribute = "damagedone",
			author = _detalhes.playername,
			desc = inimigo .. " Damage Taken",
			source = "[raid]",
			target = inimigo,
			script = false,
			tooltip = false,
			temp = true,
			OnSwitchShow = fromFrags and on_switch_show_frags or on_switch_show_enemies,
		}

		_detalhes.custom[#_detalhes.custom+1] = new_custom_object
		setmetatable (new_custom_object, _detalhes.atributo_custom)
		new_custom_object.__index = _detalhes.atributo_custom

		return instance:TrocaTabela (instance.segmento, 5, #_detalhes.custom)
	end

	local report_table = {"Details!: " .. actor.nome .. " - " .. Loc ["STRING_ATTRIBUTE_DAMAGE_TAKEN"]}

	_detalhes:FormatReportLines (report_table, tooltip_temp_table, ENEMIES_format_name, ENEMIES_format_amount)

	return _detalhes:Reportar (report_table, {_no_current = true, _no_inverse = true, _custom = true})
end

local FRAGS_format_name = function (player_name) return _detalhes:GetOnlyName (player_name) end
local FRAGS_format_amount = function (amount) return _cstr ("%s (%.1f%%)", _detalhes:ToK (amount), amount / frags_tooltip_table.damage_total * 100) end

function atributo_damage:ReportSingleFragsLine (frag, instance, ShiftKeyDown, ControlKeyDown)

	if (ShiftKeyDown) then
		return atributo_damage:ReportEnemyDamageTaken (frag, instance, ShiftKeyDown, ControlKeyDown, true)
	end

	local report_table = {"Details!: " .. frag [1] .. " - " .. Loc ["STRING_ATTRIBUTE_DAMAGE_TAKEN"]}

	_detalhes:FormatReportLines (report_table, frags_tooltip_table, FRAGS_format_name, FRAGS_format_amount)

	return _detalhes:Reportar (report_table, {_no_current = true, _no_inverse = true, _custom = true})
end

function atributo_damage:ToolTip_Enemies (instancia, numero, barra, keydown)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local combat = instancia:GetShowingCombat()
	local enemy_name = self:name()

	--> enemy damage taken
	local i = 1
	local damage_taken = 0
	for _, actor in _ipairs (combat[1]._ActorTable) do
		if (actor.grupo and actor.targets [self.nome]) then
			local t = tooltip_temp_table [i]
			if (not t) then
				tooltip_temp_table [i] = {}
				t = tooltip_temp_table [i]
			end
			t [1] = actor
			t [2] = actor.targets [enemy_name] or 0
			damage_taken = damage_taken + t [2]
			i = i + 1
		end
	end

	for o = i, #tooltip_temp_table do
		local t = tooltip_temp_table [o]
		t[2] = 0
		t[1] = 0
	end

	_table_sort (tooltip_temp_table, _detalhes.Sort2)

	-- enemy damage taken
	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_DAMAGE_TAKEN_FROM"], headerColor, i-1, [[Interface\Buttons\UI-MicroStream-Red]], 0.1875, 0.8125, 0.15625, 0.78125)
	GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)

	_detalhes:AddTooltipHeaderStatusbar (1, 1, 1, 0.5)

	--> build the tooltip
	local top = (tooltip_temp_table [1] and tooltip_temp_table [1][2]) or 0
	tooltip_temp_table.damage_total = damage_taken

	local lineHeight = _detalhes.tooltip.line_height

	for o = 1, i-1 do

		local player = tooltip_temp_table [o][1]
		local total = tooltip_temp_table [o][2]
		local player_name = _detalhes:GetOnlyName (player:name())

		GameCooltip:AddLine (player_name .. " ", _cstr ("%s (%.1f%%)", FormatTooltipNumber (_, total), (total / damage_taken) * 100))

		local classe = player:class()
		if (not classe) then
			classe = "UNKNOW"
		end
		if (classe == "UNKNOW") then
			GameCooltip:AddIcon ("Interface\\LFGFRAME\\LFGROLE_BW", nil, nil, lineHeight, lineHeight, .25, .5, 0, 1)
		else
			local specID = player.spec
			if (specID) then
				local texture, l, r, t, b = _detalhes:GetSpecIcon (specID, false)
				GameCooltip:AddIcon (texture, 1, 1, lineHeight, lineHeight, l, r, t, b)
			else
				GameCooltip:AddIcon (instancia.row_info.icon_file, nil, nil, lineHeight, lineHeight, _unpack (_detalhes.class_coords [classe]))
			end
		end

		local r, g, b = unpack (_detalhes.class_colors [classe])
		GameCooltip:AddStatusBar (total/top*100, 1, r, g, b, 1, false, enemies_background)

	end

	GameCooltip:SetOption ("StatusBarTexture", "Interface\\AddOns\\Details\\images\\bar_serenity")

	--> damage done and heal
	GameCooltip:AddLine (" ")
	GameCooltip:AddLine (Loc ["STRING_ATTRIBUTE_DAMAGE_ENEMIES_DONE"], FormatTooltipNumber (_, _math_floor (self.total)))
	local half = 0.00048828125
	GameCooltip:AddIcon (instancia:GetSkinTexture(), 1, 1, 14, 14, 0.005859375 + half, 0.025390625 - half, 0.3623046875, 0.3818359375)
	GameCooltip:AddStatusBar (0, 1, r, g, b, 1, false, enemies_background)

	local heal_actor = instancia.showing (2, self.nome)
	if (heal_actor) then
		GameCooltip:AddLine (Loc ["STRING_ATTRIBUTE_HEAL_ENEMY"], FormatTooltipNumber (_, _math_floor (heal_actor.heal_enemy_amt)))
	else
		GameCooltip:AddLine (Loc ["STRING_ATTRIBUTE_HEAL_ENEMY"], 0)
	end
	GameCooltip:AddIcon (instancia:GetSkinTexture(), 1, 1, 14, 14, 0.037109375 + half, 0.056640625 - half, 0.3623046875, 0.3818359375)
	GameCooltip:AddStatusBar (0, 1, r, g, b, 1, false, enemies_background)

	GameCooltip:AddLine (" ")
	_detalhes:AddTooltipReportLineText()

	GameCooltip:SetOption ("YSpacingMod", 0)

	return true
end

---------> DAMAGE TAKEN
function atributo_damage:ToolTip_DamageTaken (instancia, numero, barra, keydown)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local agressores = self.damage_from
	local damage_taken = self.damage_taken

	local tabela_do_combate = instancia.showing
	local showing = tabela_do_combate [class_type] --> o que esta sendo mostrado -> [1] - dano [2] - cura --> pega o container com ._NameIndexTable ._ActorTable

	local meus_agressores = {}

	if (instancia.sub_atributo == 6) then
		for _, actor in _ipairs (showing._ActorTable) do
			if (actor.grupo and actor.targets [self.nome]) then
				meus_agressores [#meus_agressores+1] = {actor.nome, actor.targets [self.nome], actor.classe, actor}
			end
		end
	else

		--> aggressors
		for nome, _ in _pairs (agressores) do --who damaged the player
			--get the aggressor
			local este_agressor = showing._ActorTable [showing._NameIndexTable [nome]]
			if (este_agressor) then --> checagem por causa do total e do garbage collector que n�o limpa os nomes que deram dano
				local name = nome
				local table_added
				local damage_amount = este_agressor.targets [self.nome]

				if (damage_amount) then
					if (este_agressor:IsPlayer() or este_agressor:IsNeutralOrEnemy()) then
						table_added = {name, damage_amount, este_agressor.classe, este_agressor}
						meus_agressores [#meus_agressores+1] = table_added
					end
				end
			end
		end

	end

	_table_sort (meus_agressores, _detalhes.Sort2)

	local max = #meus_agressores
	if (max > 10) then
		max = 10
	end

	local ismaximized = false
	if (keydown == "shift" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 3 or instancia.sub_atributo == 6 or _detalhes.damage_taken_everything) then
		max = #meus_agressores
		ismaximized = true
	end

	if (instancia.sub_atributo == 6) then
		_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_DAMAGE_TAKEN_FROM"], headerColor, #meus_agressores, [[Interface\Buttons\UI-MicroStream-Red]], 0.1875, 0.8125, 0.15625, 0.78125)
	else
		_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_FROM"], headerColor, #meus_agressores, [[Interface\Addons\Details\images\icons]], 0.126953125, 0.1796875, 0, 0.0546875)
	end

	if (ismaximized) then
		--highlight
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)
		if (instancia.sub_atributo == 6) then
			GameCooltip:AddStatusBar (100, 1, 0.7, g, b, 1)
		else
			_detalhes:AddTooltipHeaderStatusbar (r, g, b, 1)
		end
	else
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay1)
		if (instancia.sub_atributo == 6) then
			GameCooltip:AddStatusBar (100, 1, 0.7, 0, 0, barAlha)
		else
			_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
		end
	end

	local icon_size = _detalhes.tooltip.icon_size
	local icon_border = _detalhes.tooltip.icon_border_texcoord

	for i = 1, max do

		local aggressor = meus_agressores[i][4]

		--only shows damage from enemies or from the player it self
		--the player it self can only be placed on the list by the iteration above
		--the iteration doesnt check friendly fire for all actors, only a few cases like Monk Stagger

		if (aggressor:IsNeutralOrEnemy() or aggressor.nome == self.nome) then

			local all_spells = {}

			for spellid, spell in _pairs (aggressor.spells._ActorTable) do
				local on_target = spell.targets [self.nome]
				if (on_target) then
					all_spells[#all_spells+1] = {spellid, on_target, aggressor.nome}
				end
			end

			--friendly fire
			local friendlyFire = aggressor.friendlyfire [self.nome]
			if (friendlyFire) then
				for spellid, amount in _pairs (friendlyFire.spells) do
					all_spells[#all_spells+1] = {spellid, amount, aggressor.nome}
				end
			end

			for _, spell in _ipairs (all_spells) do
				local spellname, _, spellicon = _GetSpellInfo (spell [1])
				GameCooltip:AddLine (_cstr ("%s (|cFFFFFF00%s|r)", spellname, spell [3]), _cstr ("%s (%.1f%%)", FormatTooltipNumber (_, spell [2]), (spell [2] / damage_taken) * 100))
				GameCooltip:AddIcon (spellicon, 1, 1, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
				_detalhes:AddTooltipBackgroundStatusbar()
			end

		else
			local aggressorName = _detalhes:GetOnlyName (meus_agressores[i][1])
			if (ismaximized and meus_agressores[i][1]:find (_detalhes.playername)) then
				GameCooltip:AddLine (aggressorName, FormatTooltipNumber (_, meus_agressores[i][2]).." (".._cstr("%.1f", (meus_agressores[i][2]/damage_taken) * 100).."%)", nil, "yellow")
			else
				GameCooltip:AddLine (aggressorName, FormatTooltipNumber (_, meus_agressores[i][2]).." (".._cstr("%.1f", (meus_agressores[i][2]/damage_taken) * 100).."%)")
			end
			local classe = meus_agressores[i][3]

			if (not classe) then
				classe = "UNKNOW"
			end

			if (classe == "UNKNOW") then
				GameCooltip:AddIcon ("Interface\\LFGFRAME\\LFGROLE_BW", nil, nil, icon_size.W, icon_size.H, .25, .5, 0, 1)
			else
				GameCooltip:AddIcon (instancia.row_info.icon_file, nil, nil, icon_size.W, icon_size.H, _unpack (_detalhes.class_coords [classe]))
			end
			_detalhes:AddTooltipBackgroundStatusbar()
		end
	end

	if (instancia.sub_atributo == 6) then

		GameCooltip:AddLine (" ")
		GameCooltip:AddLine (Loc ["STRING_ATTRIBUTE_DAMAGE_DONE"], FormatTooltipNumber (_, _math_floor (self.total)))
		local half = 0.00048828125
		GameCooltip:AddIcon (instancia:GetSkinTexture(), 1, 1, icon_size.W, icon_size.H, 0.005859375 + half, 0.025390625 - half, 0.3623046875, 0.3818359375)
		_detalhes:AddTooltipBackgroundStatusbar()

		local heal_actor = instancia.showing (2, self.nome)
		if (heal_actor) then
			GameCooltip:AddLine (Loc ["STRING_ATTRIBUTE_HEAL_DONE"], FormatTooltipNumber (_, _math_floor (heal_actor.heal_enemy_amt)))
		else
			GameCooltip:AddLine (Loc ["STRING_ATTRIBUTE_HEAL_DONE"], 0)
		end
		GameCooltip:AddIcon (instancia:GetSkinTexture(), 1, 1, icon_size.W, icon_size.H, 0.037109375 + half, 0.056640625 - half, 0.3623046875, 0.3818359375)
		_detalhes:AddTooltipBackgroundStatusbar()

	end

	return true
end

---------> FRIENDLY FIRE
function atributo_damage:ToolTip_FriendlyFire (instancia, numero, barra, keydown)

	local owner = self.owner
	if (owner and owner.classe) then
		r, g, b = unpack (_detalhes.class_colors [owner.classe])
	else
		r, g, b = unpack (_detalhes.class_colors [self.classe])
	end

	local FriendlyFire = self.friendlyfire
	local FriendlyFireTotal = self.friendlyfire_total
	local combat = instancia:GetShowingCombat()


	local icon_size = _detalhes.tooltip.icon_size
	local icon_border = _detalhes.tooltip.icon_border_texcoord
	local lineHeight = _detalhes.tooltip.line_height

	local DamagedPlayers = {}
	local Skills = {}

	for target_name, ff_table in _pairs (FriendlyFire) do
		local actor = combat (1, target_name)
		if (actor) then
			DamagedPlayers [#DamagedPlayers+1] = {target_name, ff_table.total, actor.classe}
			for spellid, amount in _pairs (ff_table.spells) do
				Skills [spellid] = (Skills [spellid] or 0) + amount
			end
		end
	end

	_table_sort (DamagedPlayers, _detalhes.Sort2)

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_TARGETS"], headerColor, #DamagedPlayers, _detalhes.tooltip_target_icon.file, unpack (_detalhes.tooltip_target_icon.coords))

	local ismaximized = false
	if (keydown == "shift" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 3) then
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)
		_detalhes:AddTooltipHeaderStatusbar (r, g, b, 1)
		ismaximized = true
	else
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_shift]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay1)
		_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
	end

	local max_abilities = _detalhes.tooltip.tooltip_max_abilities
	if (ismaximized) then
		max_abilities = 99
	end

	for i = 1, _math_min (max_abilities, #DamagedPlayers) do
		local classe = DamagedPlayers[i][3]
		if (not classe) then
			classe = "UNKNOW"
		end

		GameCooltip:AddLine (_detalhes:GetOnlyName (DamagedPlayers[i][1]), FormatTooltipNumber (_, DamagedPlayers[i][2]).." (".._cstr("%.1f", DamagedPlayers[i][2]/FriendlyFireTotal*100).."%)")
		GameCooltip:AddIcon ("Interface\\AddOns\\Details\\images\\espadas", nil, nil, lineHeight, lineHeight)
		_detalhes:AddTooltipBackgroundStatusbar()

		if (classe == "UNKNOW") then
			GameCooltip:AddIcon ("Interface\\AddOns\\Details\\images\\classes_small", nil, nil, lineHeight, lineHeight, _unpack (_detalhes.class_coords ["UNKNOW"]))
		else
			local specID = _detalhes:GetSpec (DamagedPlayers[i][1])
			if (specID) then
				local texture, l, r, t, b = _detalhes:GetSpecIcon (specID, false)
				GameCooltip:AddIcon (texture, 1, 1, lineHeight, lineHeight, l, r, t, b)
			else
				GameCooltip:AddIcon ("Interface\\AddOns\\Details\\images\\classes_small", nil, nil, lineHeight, lineHeight, _unpack (_detalhes.class_coords [classe]))
			end
		end

	end

	_detalhes:AddTooltipSpellHeaderText (Loc ["STRING_SPELLS"], headerColor, 1, _detalhes.tooltip_spell_icon.file, unpack (_detalhes.tooltip_spell_icon.coords))

	local ismaximized = false
	if (keydown == "ctrl" or TooltipMaximizedMethod == 2 or TooltipMaximizedMethod == 4) then
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_ctrl]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay2)
		_detalhes:AddTooltipHeaderStatusbar (r, g, b, 1)
		ismaximized = true
	else
		GameCooltip:AddIcon ([[Interface\AddOns\Details\images\key_ctrl]], 1, 2, _detalhes.tooltip_key_size_width, _detalhes.tooltip_key_size_height, 0, 1, 0, 0.640625, _detalhes.tooltip_key_overlay1)
		_detalhes:AddTooltipHeaderStatusbar (r, g, b, barAlha)
	end

	local max_abilities2 = _detalhes.tooltip.tooltip_max_abilities
	if (ismaximized) then
		max_abilities2 = 99
	end

	--spells usadas no friendly fire
	local SpellsInOrder = {}
	for spellID, amount in _pairs (Skills) do
		SpellsInOrder [#SpellsInOrder+1] = {spellID, amount}
	end
	_table_sort (SpellsInOrder, _detalhes.Sort2)

	local spell_cache_tt = {}
	for i = 1, _math_min (max_abilities2, #SpellsInOrder) do
		local sid = SpellsInOrder[i][1]
		local cached = spell_cache_tt[sid]
		if not cached then
			local _nome, _, _icone = _GetSpellInfo (sid)
			cached = {name = _nome, icon = _icone}
			spell_cache_tt[sid] = cached
		end
		GameCooltip:AddLine (cached.name, FormatTooltipNumber (_, SpellsInOrder[i][2]).." (".._cstr("%.1f", SpellsInOrder[i][2]/FriendlyFireTotal*100).."%)")
		GameCooltip:AddIcon (cached.icon, nil, nil, icon_size.W, icon_size.H, icon_border.L, icon_border.R, icon_border.T, icon_border.B)
		_detalhes:AddTooltipBackgroundStatusbar()
	end

	return true
end


--------------------------------------------- // JANELA DETALHES // ---------------------------------------------


---------> DETALHES BIFURCA��O
function atributo_damage:MontaInfo()
	if (info.sub_atributo == 1 or info.sub_atributo == 2 or info.sub_atributo == 6) then --> damage done & dps
		return self:MontaInfoDamageDone()
	elseif (info.sub_atributo == 3) then --> damage taken
		return self:MontaInfoDamageTaken()
	elseif (info.sub_atributo == 4) then --> friendly fire
		return self:MontaInfoFriendlyFire()
	end
end

---------> DETALHES bloco da direita BIFURCA��O
function atributo_damage:MontaDetalhes (spellid, barra, instancia)
	if (info.sub_atributo == 1 or info.sub_atributo == 2) then
		return self:MontaDetalhesDamageDone (spellid, barra, instancia)
	elseif (info.sub_atributo == 3) then
		return self:MontaDetalhesDamageTaken (spellid, barra, instancia)
	elseif (info.sub_atributo == 4) then
		return self:MontaDetalhesFriendlyFire (spellid, barra, instancia)
	elseif (info.sub_atributo == 6) then
		if (_bit_band (self.flag_original, 0x00000400) ~= 0) then --� um jogador
			return self:MontaDetalhesDamageDone (spellid, barra, instancia)
		end
		return self:MontaDetalhesEnemy (spellid, barra, instancia)
		--return self:MontaDetalhesDamageDone (spellid, barra)
	end
end


------ Friendly Fire
function atributo_damage:MontaInfoFriendlyFire()

	local instancia = info.instancia
	local combat = instancia:GetShowingCombat()
	local barras = info.barras1
	local barras2 = info.barras2

	local FriendlyFireTotal = self.friendlyfire_total

	local DamagedPlayers = {}
	local Skills = {}

	for target_name, ff_table in _pairs (self.friendlyfire) do

		local actor = combat (1, target_name)
		if (actor) then
			_table_insert (DamagedPlayers, {target_name, ff_table.total, ff_table.total / FriendlyFireTotal * 100, actor.classe})

			for spellid, amount in _pairs (ff_table.spells) do
				Skills [spellid] = (Skills [spellid] or 0) + amount
			end
		end
	end

	_table_sort (DamagedPlayers, _detalhes.Sort2)

	local amt = #DamagedPlayers
	gump:JI_AtualizaContainerBarras (amt)

	local FirstPlaceDamage = DamagedPlayers [1] and DamagedPlayers [1][2] or 0

	for index, tabela in _ipairs (DamagedPlayers) do
		local barra = barras [index]

		if (not barra) then
			barra = gump:CriaNovaBarraInfo1 (instancia, index)
			barra.textura:SetStatusBarColor (1, 1, 1, 1)
			barra.on_focus = false
		end

		self:FocusLock (barra, tabela[1])

		if (index == 1) then
			barra.textura:SetValue (100)
		else
			barra.textura:SetValue (tabela[2]/FirstPlaceDamage*100)
		end

		barra.texto_esquerdo:SetText (index .. instancia.divisores.colocacao .. _detalhes:GetOnlyName (tabela[1])) --seta o texto da esqueda
		barra.texto_direita:SetText (_detalhes:comma_value (tabela[2]) .. " (" .. _cstr ("%.1f", tabela[3]) .."%)") --seta o texto da direita

		local classe = tabela[4]
		if (not classe) then
			classe = "MONSTER"
		end

		barra.icone:SetTexture (info.instancia.row_info.icon_file)

		if (_detalhes.class_coords [classe]) then
			barra.icone:SetTexCoord (_unpack (_detalhes.class_coords [classe]))
		else
			barra.icone:SetTexture (nil)
		end

		local color = _detalhes.class_colors [classe]
		if (color) then
			barra.textura:SetStatusBarColor (_unpack (color))
		else
			barra.textura:SetStatusBarColor (1, 1, 1)
		end

		barra.minha_tabela = self
		barra.show = tabela[1]
		barra:Show()

		if (self.detalhes and self.detalhes == barra.show) then
			self:MontaDetalhes (self.detalhes, barra, instancia)
		end
	end

	local SkillTable = {}
	local spell_cache_ff = {}
	for spellid, amt in _pairs (Skills) do
		local cached = spell_cache_ff[spellid]
		if not cached then
			local _nome, _, _icone = _GetSpellInfo (spellid)
			cached = {name = _nome, icon = _icone}
			spell_cache_ff[spellid] = cached
		end
		local nome, icone = cached.name, cached.icon
		SkillTable [#SkillTable+1] = {nome, amt, amt/FriendlyFireTotal*100, icone}
	end

	_table_sort (SkillTable, _detalhes.Sort2)

	amt = #SkillTable
	if (amt < 1) then
		return
	end

	gump:JI_AtualizaContainerAlvos (amt)

	FirstPlaceDamage = SkillTable [1] and SkillTable [1][2] or 0

	for index, tabela in _ipairs (SkillTable) do
		local barra = barras2 [index]

		if (not barra) then
			barra = gump:CriaNovaBarraInfo2 (instancia, index)
			barra.textura:SetStatusBarColor (1, 1, 1, 1)
		end

		if (index == 1) then
			barra.textura:SetValue (100)
		else
			barra.textura:SetValue (tabela[2]/FirstPlaceDamage*100)
		end

		barra.texto_esquerdo:SetText (index..instancia.divisores.colocacao..tabela[1]) --seta o texto da esqueda
		barra.texto_direita:SetText (_detalhes:comma_value (tabela[2]) .." (" .._cstr("%.1f", tabela[3]) .. ")") --seta o texto da direita
		barra.icone:SetTexture (tabela[4])

		barra.minha_tabela = nil --> desativa o tooltip

		barra:Show()
	end

end

------ Damage Taken
function atributo_damage:MontaInfoDamageTaken()

	local damage_taken = self.damage_taken
	local agressores = self.damage_from
	local instancia = info.instancia
	local tabela_do_combate = instancia.showing
	local showing = tabela_do_combate [class_type] --> o que esta sendo mostrado -> [1] - dano [2] - cura --> pega o container com ._NameIndexTable ._ActorTable
	local barras = info.barras1
	local meus_agressores = {}

	local este_agressor
	for nome, _ in _pairs (agressores) do
		este_agressor = showing._ActorTable[showing._NameIndexTable[nome]]
		if (este_agressor) then
			local alvos = este_agressor.targets
			local este_alvo = alvos [self.nome]
			if (este_alvo) then
				meus_agressores [#meus_agressores+1] = {nome, este_alvo, este_alvo/damage_taken*100, este_agressor.classe}
			end
		end
	end

	local amt = #meus_agressores

	if (amt < 1) then --> caso houve apenas friendly fire
		return true
	end

	--_table_sort (meus_agressores, function (a, b) return a[2] > b[2] end)
	_table_sort (meus_agressores, _detalhes.Sort2)

	gump:JI_AtualizaContainerBarras (amt)

	local max_ = meus_agressores [1] and meus_agressores [1][2] or 0

	local barra
	for index, tabela in _ipairs (meus_agressores) do
		barra = barras [index]
		if (not barra) then
			barra = gump:CriaNovaBarraInfo1 (instancia, index)
		end

		self:FocusLock (barra, tabela[1])

		local texCoords = _detalhes.class_coords [tabela[4]]
		if (not texCoords) then
			texCoords = _detalhes.class_coords ["UNKNOW"]
		end

		local formated_value = SelectedToKFunction (_, _math_floor (tabela[2]))
		self:UpdadeInfoBar (barra, index, tabela[1], tabela[1], tabela[2], formated_value, max_, tabela[3], "Interface\\AddOns\\Details\\images\\classes_small_alpha", true, texCoords, nil, tabela[4])
	end

end

--[[exported]] function _detalhes:UpdadeInfoBar (row, index, spellid, name, value, value_formated, max, percent, icon, detalhes, texCoords, spellschool, class)
	--> seta o tamanho da barra
	if (index == 1) then
		row.textura:SetValue (100)
	else
		row.textura:SetValue (value/max*100)
	end

	if (type (index) == "number") then
		row.texto_esquerdo:SetText (index .. ". " .. name)
	else
		row.texto_esquerdo:SetText (name)
	end

	row.texto_esquerdo.text = row.texto_esquerdo:GetText()

	if (value_formated) then
		row.texto_direita:SetText (value_formated .. " (" .. _cstr ("%.1f", percent) .."%)")
	end

	row.texto_esquerdo:SetSize (row:GetWidth() - row.texto_direita:GetStringWidth() - 40, 15)

	--> seta o icone
	if (icon) then
		row.icone:SetTexture (icon)
		if (icon == "Interface\\AddOns\\Details\\images\\classes_small") then
			row.icone:SetTexCoord (0.25, 0.49609375, 0.75, 1)
		else
			row.icone:SetTexCoord (0, 1, 0, 1)
		end
	else
		row.icone:SetTexture ("")
	end

	if (not row.IconUpBorder) then
		row.IconUpBorder = CreateFrame ("Frame", nil, row)
		row.IconUpBorder:SetAllPoints (row.icone)
		row.IconUpBorder:SetBackdrop ({edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1})
		row.IconUpBorder:SetBackdropBorderColor (0, 0, 0, 0.75)
	end

	if (texCoords) then
		row.icone:SetTexCoord (unpack (texCoords))
	else
		local icon_border = _detalhes.tooltip.icon_border_texcoord
		row.icone:SetTexCoord (icon_border.L, icon_border.R, icon_border.T, icon_border.B)
	end

	row.minha_tabela = self
	row.show = spellid
	row:Show() --> mostra a barra

	if (spellschool) then
		local t = _detalhes.spells_school [spellschool]
		if (t and t.decimals) then
			row.textura:SetStatusBarColor (t.decimals[1], t.decimals[2], t.decimals[3])
		else
			row.textura:SetStatusBarColor (1, 1, 1)
		end

	elseif (class) then
		local color = _detalhes.class_colors [class]
		if (color) then
			row.textura:SetStatusBarColor (_unpack (color))
		else
			row.textura:SetStatusBarColor (1, 1, 1)
		end
	else
		row.textura:SetStatusBarColor (1, 1, 1)
	end

	if (detalhes and self.detalhes and self.detalhes == spellid and info.showing == index) then
		--self:MontaDetalhes (spellid, row) --> poderia deixar isso pro final e montar uma tail call??
		self:MontaDetalhes (row.show, row, info.instancia) --> poderia deixar isso pro final e montar uma tail call??
	end
end

--[[exported]] function _detalhes:FocusLock (row, spellid)
	if (not info.mostrando_mouse_over) then
		if (spellid == self.detalhes) then --> tabela [1] = spellid = spellid que esta na caixa da direita
			if (not row.on_focus) then --> se a barra n�o tiver no foco
				row.textura:SetStatusBarColor (129/255, 125/255, 69/255, 1)
				row.on_focus = true
				if (not info.mostrando) then
					info.mostrando = row
				end
			end
		else
			if (row.on_focus) then
				row.textura:SetStatusBarColor (1, 1, 1, 1) --> volta a cor antiga
				row:SetAlpha (.9) --> volta a alfa antiga
				row.on_focus = false
			end
		end
	end
end

------ Damage Done & Dps
function atributo_damage:MontaInfoDamageDone()

	local barras = info.barras1
	local instancia = info.instancia
	local total = self.total_without_pet --> total de dano aplicado por este jogador

	local ActorTotalDamage = self.total
	local ActorSkillsSortTable = {}
	local ActorSkillsContainer = self.spells._ActorTable

	--get time type
	local meu_tempo
	if (_detalhes.time_type == 1 or not self.grupo) then
		meu_tempo = self:Tempo()
	elseif (_detalhes.time_type == 2) then
		meu_tempo = info.instancia.showing:GetCombatTime()
	end

	local spell_cache = {}
	for _spellid, _skill in _pairs (ActorSkillsContainer) do --> da foreach em cada spellid do container
		local cached = spell_cache[_spellid]
		if not cached then
			local _nome, _, _icone = _GetSpellInfo (_spellid)
			cached = {name = _nome, icon = _icone}
			spell_cache[_spellid] = cached
		end
		if (cached.name) then
			_table_insert (ActorSkillsSortTable, {_spellid, _skill.total, _skill.total/ActorTotalDamage*100, cached.name, cached.icon, nil, _skill.spellschool})
		end
	end

	--damage rank
	local combat = instancia:GetShowingCombat()
	local diff = combat:GetDifficulty()

	--> check if is a raid encounter 
	if (diff and (diff == 1 or diff == 2 or diff == 3 or diff == 4)) then
		local db = _detalhes.OpenStorage()
		if (db) then
			local bossInfo = combat:GetBossInfo()
			local encounters = db [diff] and db [diff] [bossInfo.id]
			local stamp = encounters and #encounters or 0
			if (info.rank_actor ~= self or info.rank_combat ~= combat or info.rank_stamp ~= stamp) then
				info.rank_actor, info.rank_combat, info.rank_stamp, info.rank_text = self, combat, stamp, nil
				local bestRank, encounterTable = _detalhes.storage:GetBestFromPlayer (diff, bossInfo.id, "damage", self.nome, true)
				if (bestRank) then
					local playerTable, onEncounter, rankPosition = _detalhes.storage:GetPlayerGuildRank (diff, bossInfo.id, "damage", self.nome, true)
					info.rank_text = _cstr ("%s Guild Rank on %s: |cFFFFFF00%s|r Best Dps: |cFFFFFF00%s|r (%s)", self.nome, bossInfo.name or "", rankPosition or "x", _detalhes:ToK2 ((bestRank[1] or 0) / encounterTable.elapsed), encounterTable.date:gsub (".*%s", ""))
				end
			end
			if (info.rank_text) then
				info:SetStatusbarText (info.rank_text, 10, "gray")
			else
				info:SetStatusbarText()
			end
		else
			info:SetStatusbarText()
		end
	else
		info:SetStatusbarText()
	end

	--> add pets
	local ActorPets = self.pets
	--local class_color = RAID_CLASS_COLORS [self.classe] and RAID_CLASS_COLORS [self.classe].colorStr
	local class_color = "FFCCBBBB"
	--local class_color = "FFDDDD44"
	for _, PetName in _ipairs (ActorPets) do
		local PetActor = instancia.showing (class_type, PetName)
		if (PetActor) then
			local PetSkillsContainer = PetActor.spells._ActorTable
			for _spellid, _skill in _pairs (PetSkillsContainer) do --> da foreach em cada spellid do container
				local cached = spell_cache[_spellid]
				if not cached then
					local _nome, _, _icone = _GetSpellInfo (_spellid)
					cached = {name = _nome, icon = _icone}
					spell_cache[_spellid] = cached
				end
				--_table_insert (ActorSkillsSortTable, {_spellid, _skill.total, _skill.total/ActorTotalDamage*100, nome .. " |TInterface\\AddOns\\Details\\images\\classes_small_alpha:12:12:0:0:128:128:33:64:96:128|t|c" .. class_color .. PetName:gsub ((" <.*"), "") .. "|r", icone, PetActor, _skill.spellschool})
				if (cached.name) then
					_table_insert (ActorSkillsSortTable, {_spellid, _skill.total, _skill.total/ActorTotalDamage*100, cached.name .. " (|c" .. class_color .. PetName:gsub ((" <.*"), "") .. "|r)", cached.icon, PetActor, _skill.spellschool})
				end
			end
		end
	end

	_table_sort (ActorSkillsSortTable, _detalhes.Sort2)

	gump:JI_AtualizaContainerBarras (#ActorSkillsSortTable + 1)

	local max_ = ActorSkillsSortTable[1] and ActorSkillsSortTable[1][2] or 0 --> dano que a primeiro magia vez

	local barra

	--spell bars
	for index, tabela in _ipairs (ActorSkillsSortTable) do

		barra = barras [index]
		if (not barra) then
			barra = gump:CriaNovaBarraInfo1 (instancia, index)
		end

		barra.other_actor = tabela [6]

		local name = tabela[4]

		if (info.sub_atributo == 2) then
			local formated_value = SelectedToKFunction (_, _math_floor (tabela[2]/meu_tempo))
			self:UpdadeInfoBar (barra, index, tabela[1], name, tabela[2], formated_value, max_, tabela[3], tabela[5], true, nil, tabela [7])
		else
			local formated_value = SelectedToKFunction (_, _math_floor (tabela[2]))
			self:UpdadeInfoBar (barra, index, tabela[1], name, tabela[2], formated_value, max_, tabela[3], tabela[5], true, nil, tabela [7])
		end

		self:FocusLock (barra, tabela[1])
	end

	--> TOP INIMIGOS
	if (instancia.sub_atributo == 6) then

		local damage_taken = self.damage_taken
		local agressores = self.damage_from
		local tabela_do_combate = instancia.showing
		local showing = tabela_do_combate [class_type] --> o que esta sendo mostrado -> [1] - dano [2] - cura --> pega o container com ._NameIndexTable ._ActorTable
		local barras = info.barras2
		local meus_agressores = {}

		local este_agressor
		for nome, _ in _pairs (agressores) do
			este_agressor = showing._ActorTable[showing._NameIndexTable[nome]]
			if (este_agressor) then
				local este_alvo = este_agressor.targets [self.nome]
				if (este_alvo) then
					meus_agressores [#meus_agressores+1] = {nome, este_alvo, este_alvo/damage_taken*100, este_agressor.classe}
				end
			end
		end

		local amt = #meus_agressores

		if (amt < 1) then --> caso houve apenas friendly fire
			return true
		end

		gump:JI_AtualizaContainerAlvos (amt)

		--_table_sort (meus_agressores, function (a, b) return a[2] > b[2] end)
		_table_sort (meus_agressores, _detalhes.Sort2)

		local max_ = meus_agressores[1] and meus_agressores[1][2] or 0 --> dano que a primeiro magia vez

		local barra
		for index, tabela in _ipairs (meus_agressores) do
			barra = barras [index]

			if (not barra) then --> se a barra n�o existir, criar ela ent�o
				barra = gump:CriaNovaBarraInfo2 (instancia, index)
				barra.textura:SetStatusBarColor (1, 1, 1, 1) --> isso aqui � a parte da sele��o e descele��o
			end

			if (index == 1) then
				barra.textura:SetValue (100)
			else
				barra.textura:SetValue (tabela[2]/max_*100)
			end

			barra.texto_esquerdo:SetText (index .. ". " .. _detalhes:GetOnlyName (tabela[1])) --seta o texto da esqueda
			barra.texto_direita:SetText (_detalhes:comma_value (tabela[2]) .. " (" .. _cstr ("%.1f", tabela[3]) .. "%)") --seta o texto da direita

			barra.icone:SetTexture ([[Interface\AddOns\Details\images\classes_small_alpha]]) --CLASSE

			local texCoords = _detalhes.class_coords [tabela[4]]
			if (not texCoords) then
				texCoords = _detalhes.class_coords ["UNKNOW"]
			end
			barra.icone:SetTexCoord (_unpack (texCoords))

			local color = _detalhes.class_colors [tabela[4]]
			if (color) then
				barra.textura:SetStatusBarColor (_unpack (color))
			else
				barra.textura:SetStatusBarColor (1, 1, 1)
			end

			_detalhes:name_space_info (barra)

			if (barra.mouse_over) then --> atualizar o tooltip
				if (barra.isAlvo) then
					GameTooltip:Hide()
					GameTooltip:SetOwner (barra, "ANCHOR_TOPRIGHT")
					if (not barra.minha_tabela:MontaTooltipDamageTaken (barra, index)) then
						return
					end
					GameTooltip:Show()
				end
			end

			barra.minha_tabela = self --> grava o jogador na tabela
			barra.nome_inimigo = tabela [1] --> salva o nome do inimigo na barra --> isso � necess�rio?

			-- no lugar do spell id colocar o que?
			barra.spellid = "enemies"

			barra:Show() --> mostra a barra
		end
	else
		local meus_inimigos = {}

		--> my target container
		local conteudo = self.targets
		for target_name, amount in _pairs (conteudo) do
			_table_insert (meus_inimigos, {target_name, amount, amount/total*100})
		end

		--> sort
		_table_sort (meus_inimigos, _detalhes.Sort2)

		local amt_alvos = #meus_inimigos
		if (amt_alvos < 1) then
			return
		end

		gump:JI_AtualizaContainerAlvos (amt_alvos)

		local max_inimigos = meus_inimigos[1] and meus_inimigos[1][2] or 0

		local barra
		for index, tabela in _ipairs (meus_inimigos) do

			barra = info.barras2 [index]

			if (not barra) then
				barra = gump:CriaNovaBarraInfo2 (instancia, index)
				barra.textura:SetStatusBarColor (1, 1, 1, 1)
			end

			if (index == 1) then
				barra.textura:SetValue (100)
			else
				barra.textura:SetValue (tabela[2]/max_inimigos*100)
			end

			local target_actor = instancia.showing (1, tabela[1])
			if (target_actor) then
				target_actor:SetClassIcon (barra.icone, instancia, target_actor.classe)
			else
				barra.icone:SetTexture ([[Interface\AddOns\Details\images\classes_small_alpha]]) --CLASSE
				local texCoords = _detalhes.class_coords ["ENEMY"]
				barra.icone:SetTexCoord (_unpack (texCoords))
			end

			barra.textura:SetStatusBarColor (1, 0.8, 0.8)
			barra.textura:SetStatusBarColor (1, 1, 1, 1)

			barra.texto_esquerdo:SetText (index .. ". " .. _detalhes:GetOnlyName (tabela[1]))

			if (info.sub_atributo == 2) then
				barra.texto_direita:SetText (_detalhes:comma_value ( _math_floor (tabela[2]/meu_tempo)) .. " (" .. _cstr ("%.1f", tabela[3]) .. "%)")
			else
				barra.texto_direita:SetText (SelectedToKFunction (_, tabela[2]) .." (" .. _cstr ("%.1f", tabela[3]) .. "%)")
			end

			if (barra.mouse_over) then --> atualizar o tooltip
				if (barra.isAlvo) then
					GameTooltip:Hide()
					GameTooltip:SetOwner (barra, "ANCHOR_TOPRIGHT")
					if (not barra.minha_tabela:MontaTooltipAlvos (barra, index, instancia)) then
						return
					end
					GameTooltip:Show()
				end
			end

			barra.minha_tabela = self --> grava o jogador na tabela
			barra.nome_inimigo = tabela [1] --> salva o nome do inimigo na barra --> isso � necess�rio?

			-- no lugar do spell id colocar o que?
			barra.spellid = tabela[5]
			barra:Show()
		end
	end
end


------ Detalhe Info Friendly Fire
function atributo_damage:MontaDetalhesFriendlyFire (nome, barra)

	for _, barra in _ipairs (info.barras3) do
		barra:Hide()
	end

	local barras = info.barras3
	local instancia = info.instancia



	local ff_table = self.friendlyfire [nome] --> assumindo que nome � o nome do Alvo que tomou dano // bastaria pegar a tabela de habilidades dele
	if (not ff_table) then
		return
	end
	local total = ff_table.total
	if (total <= 0) then return end

	local minhas_magias = {}

	for spellid, amount in _pairs (ff_table.spells) do --> da foreach em cada spellid do container
		local _nome, _, _icone = _GetSpellInfo (spellid)
		_table_insert (minhas_magias, {spellid, amount, amount / total * 100, _nome, _icone})
	end

	_table_sort (minhas_magias, _detalhes.Sort2)

	local max_ = minhas_magias[1] and minhas_magias[1][2] or 0 --> dano que a primeiro magia vez

	local barra
	for index, tabela in _ipairs (minhas_magias) do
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

		barra.texto_esquerdo:SetText (index..instancia.divisores.colocacao..tabela[4]) --seta o texto da esqueda
		barra.texto_direita:SetText (_cstr ("%s %s%.1f%%%s", _detalhes:comma_value (tabela[2]), instancia.divisores.abre, tabela[3], instancia.divisores.fecha)) --seta o texto da direita

		barra.icone:SetTexture (tabela[5])
		barra.icone:SetTexCoord (0, 1, 0, 1)

		barra:Show() --> mostra a barra

		if (index == 15) then
			break
		end
	end

end

-- detalhes info enemies
function atributo_damage:MontaDetalhesEnemy (spellid, barra)

	for _, barra in _ipairs (info.barras3) do
		barra:Hide()
	end

	local barras = info.barras3
	local instancia = info.instancia

	local other_actor = barra.other_actor
	if (other_actor) then
		self = other_actor
	end

	local spell = self.spells:PegaHabilidade (spellid)

	local targets = spell.targets
	local target_pool = {}

	for target_name, amount in _pairs (targets) do
		local classe
		local this_actor = info.instancia.showing (1, target_name)
		if (this_actor) then
			classe = this_actor.classe or "UNKNOW"
		else
			classe = "UNKNOW"
		end

		target_pool [#target_pool+1] = {target_name, amount, classe}
	end

	_table_sort (target_pool, _detalhes.Sort2)

	local max_ = target_pool [1] and target_pool [1][2] or 0

	local barra
	for index, tabela in _ipairs (target_pool) do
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

		barra.texto_esquerdo:SetText (index .. ". " .. _detalhes:GetOnlyName (tabela [1])) --seta o texto da esqueda
		_detalhes:name_space_info (barra)

		if (spell.total > 0) then
			barra.texto_direita:SetText (_detalhes:comma_value (tabela[2]) .." (".. _cstr("%.1f", tabela[2] / spell.total * 100) .."%)") --seta o texto da direita
		else
			barra.texto_direita:SetText (tabela[2] .." (0%)") --seta o texto da direita
		end

		local texCoords = _detalhes.class_coords [tabela[3]]
		if (not texCoords) then
			texCoords = _detalhes.class_coords ["UNKNOW"]
		end

		local color = _detalhes.class_colors [tabela[3]]
		if (color) then
			barra.textura:SetStatusBarColor (_unpack (color))
		else
			barra.textura:SetStatusBarColor (1, 1, 1, 1)
		end

		barra.icone:SetTexture ("Interface\\AddOns\\Details\\images\\classes_small_alpha")
		barra.icone:SetTexCoord (unpack (texCoords))

		barra:Show() --> mostra a barra

		if (index == 15) then
			break
		end
	end

end

------ Detalhe Info Damage Taken
function atributo_damage:MontaDetalhesDamageTaken (nome, barra)

	for _, barra in _ipairs (info.barras3) do
		barra:Hide()
	end

	local barras = info.barras3
	local instancia = info.instancia

	local tabela_do_combate = info.instancia.showing
	local showing = tabela_do_combate [class_type] --> o que esta sendo mostrado -> [1] - dano [2] - cura --> pega o container com ._NameIndexTable ._ActorTable

	local este_agressor = showing._ActorTable[showing._NameIndexTable[nome]]

	if (not este_agressor ) then
		return
	end

	local conteudo = este_agressor.spells._ActorTable --> _pairs[] com os IDs das magias

	local actor = info.jogador.nome

	local total = este_agressor.targets [actor] or 0
	if (total <= 0) then return end

	local minhas_magias = {}

	for spellid, tabela in _pairs (conteudo) do --> da foreach em cada spellid do container
		local este_alvo = tabela.targets [actor]
		if (este_alvo) then --> esta magia deu dano no actor
			local _nome, _, _icone = _GetSpellInfo (spellid)
			_table_insert (minhas_magias, {spellid, este_alvo, este_alvo/total*100, _nome, _icone})
		end
	end

	_table_sort (minhas_magias, _detalhes.Sort2)

	--local amt = #minhas_magias
	--gump:JI_AtualizaContainerBarras (amt)

	local max_ = minhas_magias[1] and minhas_magias[1][2] or 0 --> dano que a primeiro magia vez

	local barra
	for index, tabela in _ipairs (minhas_magias) do
		barra = barras [index]

		if (not barra) then --> se a barra n�o existir, criar ela ent�o
			barra = gump:CriaNovaBarraInfo3 (instancia, index)
			barra.textura:SetStatusBarColor (1, 1, 1, 1) --> isso aqui � a parte da sele��o e descele��o
		end

		if (index == 1) then
			barra.textura:SetValue (100)
		else
			barra.textura:SetValue (tabela[2]/max_*100)
		end

		barra.texto_esquerdo:SetText (index .. "." .. tabela[4]) --seta o texto da esqueda
		_detalhes:name_space_info (barra)

		barra.texto_direita:SetText (_cstr ("%s %s%.1f%%%s", _detalhes:comma_value (tabela[2]), instancia.divisores.abre, tabela[3], instancia.divisores.fecha)) --seta o texto da direita

		barra.icone:SetTexture (tabela[5])
		barra.icone:SetTexCoord (0, 1, 0, 1)

		barra:Show() --> mostra a barra

		if (index == 15) then
			break
		end
	end

end

------ Detalhe Info Damage Done e Dps

local defenses_table = {c = {1, 1, 1, 0.5}, p = 0}
local normal_table = {c = {1, 1, 1, 0.5}, p = 0}
local misses_table = {c = {0.5, 0.1, 0.1}, p = 0}
local critical_table = {c = {1, 1, 1, 0.5}, p = 0}

local data_table = {}
local t1, t2, t3, t4 = {}, {}, {}, {}

function atributo_damage:MontaDetalhesDamageDone (spellid, barra, instancia)

	local esta_magia
	if (barra.other_actor) then
		esta_magia = barra.other_actor.spells._ActorTable [spellid]
	else
		esta_magia = self.spells._ActorTable [spellid]
	end

	if (not esta_magia) then
		return
	end

	--> icone direito superior
	local _, _, icone = _GetSpellInfo (spellid)

	_detalhes.janela_info.spell_icone:SetTexture (icone)


	local meu_tempo
	if (_detalhes.time_type == 1 or not self.grupo) then
		meu_tempo = self:Tempo()
	elseif (_detalhes.time_type == 2) then
		meu_tempo = info.instancia.showing:GetCombatTime()
	end

	local total_hits = esta_magia.counter
	local index = 1
	local data = data_table

	table.wipe (t1)
	table.wipe (t2)
	table.wipe (t3)
	table.wipe (t4)
	table.wipe (data)

	--> GERAL
		local media = total_hits > 0 and esta_magia.total / total_hits or 0
		local hits_per_second = meu_tempo > 0 and total_hits / meu_tempo or 0

		local this_dps = nil
		if (esta_magia.counter > esta_magia.c_amt) then
			this_dps = Loc ["STRING_DPS"] .. ": " .. _detalhes:comma_value (meu_tempo > 0 and esta_magia.total / meu_tempo or 0)
		else
			this_dps = Loc ["STRING_DPS"] .. ": " .. Loc ["STRING_SEE_BELOW"]
		end

		local spellschool, schooltext = esta_magia.spellschool, ""
		if (spellschool) then
			local t = _detalhes.spells_school [spellschool]
			if (t and t.name) then
				schooltext = t.formated
			end
		end

		local hits_string = "" .. total_hits
		local cast_string = Loc ["STRING_CAST"] .. ": "

		local misc_actor = info.instancia.showing (4, self:name())
		if (misc_actor) then

			local uptime_spellid = esta_magia.id
			local debuff_uptime = misc_actor.debuff_uptime_spells and misc_actor.debuff_uptime_spells._ActorTable [uptime_spellid] and misc_actor.debuff_uptime_spells._ActorTable [uptime_spellid].uptime
			if (debuff_uptime) then
				hits_string = hits_string .. "  |cFFDDDD44(" .. _math_floor (debuff_uptime / info.instancia.showing:GetCombatTime() * 100) .. "% uptime)|r"
			end

			local spell_cast = misc_actor.spell_cast and misc_actor.spell_cast [spellid]

			if (not spell_cast and misc_actor.spell_cast) then
				local spellname = GetSpellInfo (spellid)
				if (spellname) then
					for casted_spellid, amount in _pairs (misc_actor.spell_cast) do
						if (GetSpellInfo (casted_spellid) == spellname) then
							spell_cast = amount .. " (|cFFFFFF00?|r)"
						end
					end
				end
			end
			if (not spell_cast) then
				spell_cast = "(|cFFFFFF00?|r)"
			end
			cast_string = cast_string .. spell_cast
		end

		gump:SetaDetalheInfoTexto ( index, 100,
			--Loc ["STRING_GERAL"],
			cast_string,
			Loc ["STRING_DAMAGE"]..": ".._detalhes:ToK (esta_magia.total),
			schooltext, --offhand,
			Loc ["STRING_AVERAGE"] .. ": " .. _detalhes:comma_value (media),
			this_dps,
			Loc ["STRING_HITS"]..": " .. hits_string)

	--> NORMAL
		local normal_hits = esta_magia.n_amt
		if (normal_hits > 0) then
			local normal_dmg = esta_magia.n_dmg
			local media_normal = normal_dmg/normal_hits

			normal_table.p = normal_hits/total_hits*100

			data[#data+1] = t1

			t1[1] = esta_magia.n_amt
			t1[2] = normal_table
			t1[3] = Loc ["STRING_NORMAL_HITS"]
			t1[4] = Loc ["STRING_MINIMUM_SHORT"] .. ": " .. _detalhes:comma_value (esta_magia.n_min)
			t1[5] = Loc ["STRING_MAXIMUM_SHORT"] .. ": " .. _detalhes:comma_value (esta_magia.n_max)
			t1[6] = Loc ["STRING_AVERAGE"] .. ": " .. _detalhes:comma_value (media_normal)
			t1[7] = Loc ["STRING_DPS"] .. ": " .. _detalhes:comma_value (media_normal * hits_per_second)
			t1[8] = normal_hits .. " [|cFFC0C0C0" .. _cstr ("%.1f", normal_hits/total_hits*100) .. "%|r]"

		end

	--> CRITICO
		if (esta_magia.c_amt > 0) then
			local media_critico = esta_magia.c_dmg/esta_magia.c_amt
			local crit_dps = media_critico * hits_per_second

			critical_table.p = esta_magia.c_amt/total_hits*100

			data[#data+1] = t2

			t2[1] = esta_magia.c_amt
			t2[2] = critical_table
			t2[3] = Loc ["STRING_CRITICAL_HITS"]
			t2[4] = Loc ["STRING_MINIMUM_SHORT"] .. ": " .. _detalhes:comma_value (esta_magia.c_min)
			t2[5] = Loc ["STRING_MAXIMUM_SHORT"] .. ": " .. _detalhes:comma_value (esta_magia.c_max)
			t2[6] = Loc ["STRING_AVERAGE"] .. ": " .. _detalhes:comma_value (media_critico)
			t2[7] = Loc ["STRING_DPS"] .. ": " .. _detalhes:comma_value (crit_dps)
			t2[8] = esta_magia.c_amt .. " [|cFFC0C0C0" .. _cstr ("%.1f", esta_magia.c_amt/total_hits*100) .. "%|r]"

		end

	--> Outros erros: GLACING, resisted, blocked, absorbed
		local outros_desvios = esta_magia.g_amt + esta_magia.b_amt
		local parry = esta_magia ["PARRY"] or 0
		local dodge = esta_magia ["DODGE"] or 0
		local erros = parry + dodge

		if (outros_desvios > 0 or erros > 0) then

			local porcentagem_defesas = (outros_desvios+erros) / total_hits * 100

			data[#data+1] = t3
			defenses_table.p = porcentagem_defesas

			t3[1] = outros_desvios+erros
			t3[2] = defenses_table
			t3[3] = Loc ["STRING_DEFENSES"]
			t3[4] = Loc ["STRING_GLANCING"] .. ": " .. _math_floor (esta_magia.g_amt/esta_magia.counter*100) .. "%"
			t3[5] = Loc ["STRING_PARRY"] .. ": " .. parry
			t3[6] = Loc ["STRING_DODGE"] .. ": " .. dodge
			t3[7] = Loc ["STRING_BLOCKED"] .. ": " .. _math_floor (esta_magia.b_amt/esta_magia.counter*100)
			t3[8] = (outros_desvios+erros) .. " / " .. _cstr ("%.1f", porcentagem_defesas) .. "%"

		end

	--> Erros de Ataque	--ability.missType  -- {"ABSORB", "BLOCK", "DEFLECT", "DODGE", "EVADE", "IMMUNE", "MISS", "PARRY", "REFLECT", "RESIST"}
		local miss = esta_magia["MISS"] or 0
		local parry = esta_magia["PARRY"] or 0
		local dodge = esta_magia["DODGE"] or 0
		local misses = miss + parry + dodge

		if (misses > 0) then
			local percentage_misses = misses/total_hits*100

			data[#data+1] = t4

			misses_table.p = percentage_misses

			t4[1] = misses
			t4[2] = misses_table
			t4[3] = Loc["STRING_FAIL_ATTACKS"]
			t4[4] = Loc["STRING_MISS"]..": "..miss
			t4[5] = Loc["STRING_PARRY"]..": "..parry
			t4[6] = Loc["STRING_DODGE"]..": "..dodge
			t4[7] = ""
			t4[8] = misses.." / ".._cstr("%.1f", percentage_misses).."%"
		end
	--_detalhes:BuildPlayerDetailsSpellChart()
	--DetailsPlayerDetailSmallChart.ShowChart (_detalhes.janela_info.grupos_detalhes [5].bg, info.instancia.showing, info.instancia.showing.cleu_events, self.nome, false, spellid, 1, 2, 3, 4, 5, 6, 7, 8, 15)

	--> spell damage chart
	--events: 1 2 3 4 5 6 7 8 15


	_table_sort (data, _detalhes.Sort1)

	for index, tabela in _ipairs (data) do
		gump:SetaDetalheInfoTexto (index+1, tabela[2], tabela[3], tabela[4], tabela[5], tabela[6], tabela[7], tabela[8])
	end

	for i = #data+2, 5 do
		gump:HidaDetalheInfo (i)
	end

end

function atributo_damage:MontaTooltipDamageTaken (esta_barra, index)

	local aggressor = info.instancia.showing [1]:PegarCombatente (_, esta_barra.nome_inimigo)
	local container = aggressor.spells._ActorTable
	local habilidades = {}

	local total = 0

	for spellid, spell in _pairs (container) do
		for target_name, amount in _pairs (spell.targets) do
			if (target_name == self.nome) then
				total = total + amount
				habilidades [#habilidades+1] = {spellid, amount}
			end
		end
	end

	_table_sort (habilidades, _detalhes.Sort2)

	GameTooltip:AddLine (index..". "..esta_barra.nome_inimigo)
	GameTooltip:AddLine (Loc ["STRING_DAMAGE_TAKEN_FROM2"]..":")
	GameTooltip:AddLine (" ")

	for index, tabela in _ipairs (habilidades) do
		local nome, _, icone = _GetSpellInfo (tabela[1])
		if (index < 8) then
			GameTooltip:AddDoubleLine (_cstr ("%d. |T%s:0|t %s", index, icone, nome), _cstr ("%s (%.1f%%)", _detalhes:comma_value (tabela[2]), tabela[2]/total*100), 1, 1, 1, 1, 1, 1)
		else
			GameTooltip:AddDoubleLine (_cstr ("%d. %s", index, nome), _cstr ("%s (%.1f%%)", _detalhes:comma_value (tabela[2]), tabela[2]/total*100), .65, .65, .65, .65, .65, .65)
		end
	end

	return true
	--GameTooltip:AddDoubleLine (meus_danos[i][4][1]..": ", meus_danos[i][2].." (".._cstr("%.1f", meus_danos[i][3]).."%)", 1, 1, 1, 1, 1, 1)

end

local targets_tooltips_table = {}

function atributo_damage:MontaTooltipAlvos (esta_barra, index, instancia)

	local inimigo = esta_barra.nome_inimigo
	local habilidades = targets_tooltips_table

	for i = 1, #habilidades do
		local t = habilidades [i]
		t[1], t[2], t[3] = "", 0, "" --name, total, icon
	end

	local total = self.total

	local i = 1
	local spell_cache = {}

	for spellid, spell in _pairs (self.spells._ActorTable) do
		for target_name, amount in _pairs (spell.targets) do
			if (target_name == inimigo) then
				local cached = spell_cache[spellid]
				if not cached then
					local _nome, _, _icone = _GetSpellInfo (spellid)
					cached = {name = _nome, icon = _icone}
					spell_cache[spellid] = cached
				end

				local t = habilidades [i]
				if (not t) then
					habilidades [i] = {}
					t = habilidades [i]
				end
				t[1], t[2], t[3] = cached.name, amount, cached.icon
				i = i + 1
			end
		end
	end

	--> add pets
	for _, PetName in _ipairs (self.pets) do
		local PetActor = instancia.showing (class_type, PetName)
		if (PetActor) then
			local PetSkillsContainer = PetActor.spells._ActorTable
			for _spellid, _skill in _pairs (PetSkillsContainer) do

				local alvos = _skill.targets
				for target_name, amount in _pairs (alvos) do
					if (target_name == inimigo) then

						local t = habilidades [i]
						if (not t) then
							habilidades [i] = {}
							t = habilidades [i]
						end

						local cached = spell_cache[_spellid]
						if not cached then
							local _nome, _, _icone = _GetSpellInfo (_spellid)
							cached = {name = _nome, icon = _icone}
							spell_cache[_spellid] = cached
						end
						t[1], t[2], t[3] = cached.name .. " (" .. PetName:gsub ((" <.*"), "") .. ")", amount, cached.icon

						i = i + 1
					end
				end
			end
		end
	end

	_table_sort (habilidades, _detalhes.Sort2)

	--get time type
	local meu_tempo
	if (_detalhes.time_type == 1 or not self.grupo) then
		meu_tempo = self:Tempo()
	elseif (_detalhes.time_type == 2) then
		meu_tempo = info.instancia.showing:GetCombatTime()
	end

	local is_dps = info.instancia.sub_atributo == 2

	if (is_dps) then
		GameTooltip:AddLine (index..". "..inimigo)
		GameTooltip:AddLine (Loc ["STRING_DAMAGE_DPS_IN"] .. ":")
		GameTooltip:AddLine (" ")
	else
		GameTooltip:AddLine (index..". "..inimigo)
		GameTooltip:AddLine (Loc ["STRING_DAMAGE_FROM"] .. ":")
		GameTooltip:AddLine (" ")
	end

	for index, tabela in _ipairs (habilidades) do

		if (tabela [2] < 1) then
			break
		end

		if (index < 8) then
			if (is_dps) then
				GameTooltip:AddDoubleLine (_cstr ("%d. |T%s:0|t %s", index, tabela[3], tabela[1]), _cstr ("%s (%.1f%%)", _detalhes:comma_value ( _math_floor (tabela[2] / meu_tempo) ), tabela[2]/total*100), 1, 1, 1, 1, 1, 1)
			else
				GameTooltip:AddDoubleLine (_cstr ("%d. |T%s:0|t %s", index, tabela[3], tabela[1]), _cstr ("%s (%.1f%%)", SelectedToKFunction (_, tabela[2]), tabela[2]/total*100), 1, 1, 1, 1, 1, 1)
			end
		else
			if (is_dps) then
				GameTooltip:AddDoubleLine (_cstr ("%d. %s", index, tabela[1]), _cstr ("%s (%.1f%%)", _detalhes:comma_value ( _math_floor (tabela[2] / meu_tempo) ), tabela[2]/total*100), .65, .65, .65, .65, .65, .65)
			else
				GameTooltip:AddDoubleLine (_cstr ("%d. %s", index, tabela[1]), _cstr ("%s (%.1f%%)", SelectedToKFunction (_, tabela[2]), tabela[2]/total*100), .65, .65, .65, .65, .65, .65)
			end
		end
	end

	return true

end

--> controla se o dps do jogador esta travado ou destravado
function atributo_damage:Iniciar (iniciar)
	if (iniciar == nil) then
		return self.dps_started --> retorna se o dps esta aberto ou fechado para este jogador
	elseif (iniciar) then
		self.dps_started = true
		self:RegistrarNaTimeMachine() --coloca ele da timeMachine
	else
		self.dps_started = false
		self:DesregistrarNaTimeMachine() --retira ele da timeMachine
	end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> core functions

	--> limpa as tabelas tempor�rias ao resetar
		function atributo_damage:ClearTempTables()
			for i = #ntable, 1, -1 do
				ntable [i] = nil
			end
			for i = #vtable, 1, -1 do
				vtable [i] = nil
			end
			for i = #bs_table, 1, -1 do
				bs_table [i] = nil
			end

			if (bs_tooltip_table) then
				wipe (bs_tooltip_table)
			end
			if (frags_tooltip_table) then
				wipe (frags_tooltip_table)
			end
			wipe (bs_index_table)
			wipe (tooltip_temp_table)
			wipe (tooltip_void_zone_temp)
		end

	--> atualize a funcao de abreviacao
		function atributo_damage:UpdateSelectedToKFunction()
			SelectedToKFunction = ToKFunctions [_detalhes.ps_abbreviation]
			FormatTooltipNumber = ToKFunctions [_detalhes.tooltip.abbreviation]
			TooltipMaximizedMethod = _detalhes.tooltip.maximize_method
			headerColor = _detalhes.tooltip.header_text_color
		end

	--> diminui o total das tabelas do combate
		function atributo_damage:subtract_total (combat_table)
			combat_table.totals [class_type] = combat_table.totals [class_type] - self.total
			if (self.grupo) then
				combat_table.totals_grupo [class_type] = combat_table.totals_grupo [class_type] - self.total
			end
		end

	--> restaura e liga o ator com a sua shadow durante a inicializa��o (startup function)
		function atributo_damage:r_onlyrefresh_shadow (actor)
			--> criar uma shadow desse ator se ainda n�o tiver uma
				local overall_dano = _detalhes.tabela_overall [1]
				local shadow = overall_dano:GetShadowOf (actor, true)

			--> restaura a meta e indexes ao ator
			_detalhes.refresh:r_atributo_damage (actor, shadow)

			--> copia o container de alvos (captura de dados)
				for target_name, amount in _pairs (actor.targets) do
					--> cria e soma o valor do total
					if (not shadow.targets [target_name]) then
						shadow.targets [target_name] = 0
					end
				end

			--> copia o container de habilidades (captura de dados)
				for spellid, habilidade in _pairs (actor.spells._ActorTable) do
					--> cria e soma o valor
					local habilidade_shadow = shadow.spells:PegaHabilidade (spellid, true, nil, true)
					--> refresh e soma os valores dos alvos
					for target_name, amount in _pairs (habilidade.targets) do
						--> cria e soma o valor do total
						if (not habilidade_shadow.targets [target_name]) then
							habilidade_shadow.targets [target_name] = 0
						end
					end

				end

			--> copia o container de friendly fire (captura de dados)
				for target_name, ff_table in _pairs (actor.friendlyfire) do
					--> cria ou pega a shadow
					local friendlyFire_shadow = shadow.friendlyfire [target_name] or shadow:CreateFFTable (target_name)
					--> some as spells
					for spellid, amount in _pairs (ff_table.spells) do
						friendlyFire_shadow.spells [spellid] = 0
					end
				end

			return shadow
		end

		function atributo_damage:r_connect_shadow (actor, no_refresh, combat_object)

			--check if there's a custom combat, if not just use the overall container
			local host_combat = combat_object or _detalhes.tabela_overall

			--check if the host combat object has a shadow actor for this actor, if not, just create one new
				local overall_dano = host_combat [1]
				local shadow = overall_dano:GetShadowOf (actor, true)

			shadow.boss_fight_component = actor.boss_fight_component or shadow.boss_fight_component
			shadow.fight_component = actor.fight_component or shadow.fight_component
			shadow.grupo = actor.grupo or shadow.grupo

			--check if need to restore meta tables and indexes for this actor
			if (not no_refresh) then
				_detalhes.refresh:r_atributo_damage (actor, shadow)
			end

			--> tempo decorrido (captura de dados)
				local end_time = actor.end_time
				if (not actor.end_time) then
					end_time = time()
				end

				local tempo = end_time - actor.start_time
				shadow.start_time = shadow.start_time - tempo

			--> pets (add unique pet names)
				for _, petName in _ipairs (actor.pets) do
					local hasPet = false
					for i = 1, #shadow.pets do
						if (shadow.pets[i] == petName) then
							hasPet = true
							break
						end
					end

					if (not hasPet) then
						shadow.pets [#shadow.pets+1] = petName
					end
				end

			--> total de dano (captura de dados)
				shadow.total = shadow.total + actor.total
				shadow.totalabsorbed = shadow.totalabsorbed + actor.totalabsorbed
			--> total de dano sem o pet (captura de dados)
				shadow.total_without_pet = shadow.total_without_pet + actor.total_without_pet
			--> total de dano que o ator sofreu (captura de dados)
				shadow.damage_taken = shadow.damage_taken + actor.damage_taken
			--> total do friendly fire causado
				shadow.friendlyfire_total = shadow.friendlyfire_total + actor.friendlyfire_total

			--> total no combate overall (captura de dados)
				host_combat.totals[1] = host_combat.totals[1] + actor.total
				if (actor.grupo) then
					host_combat.totals_grupo[1] = host_combat.totals_grupo[1] + actor.total
				end

			--> copia o damage_from (captura de dados)
				for nome, _ in _pairs (actor.damage_from) do
					shadow.damage_from [nome] = true
				end

			--> copia o container de alvos (captura de dados)
				for target_name, amount in _pairs (actor.targets) do
					shadow.targets [target_name] = (shadow.targets [target_name] or 0) + amount
				end

			--> copiar o container de raid targets
				for flag, amount in _pairs (actor.raid_targets) do
					
					shadow.raid_targets = shadow.raid_targets or {} --deu invalido noutro dia
					shadow.raid_targets [flag] = (shadow.raid_targets [flag] or 0) + amount
				end

			--> copia o container de habilidades (captura de dados)
				for spellid, habilidade in _pairs (actor.spells._ActorTable) do
					--> cria e soma o valor
					local habilidade_shadow = shadow.spells:PegaHabilidade (spellid, true, nil, true)
					--> refresh e soma os valores dos alvos
					for target_name, amount in _pairs (habilidade.targets) do
						habilidade_shadow.targets [target_name] = (habilidade_shadow.targets [target_name] or 0) + amount
					end
					--> soma todos os demais valores
					for key, value in _pairs (habilidade) do
						if (_type (value) == "number") then
							if (key ~= "id" and key ~= "spellschool") then
								if (not habilidade_shadow [key]) then
									habilidade_shadow [key] = 0
								end

								if (key == "n_min" or key == "c_min") then
									if (value > 0 and (habilidade_shadow [key] == 0 or habilidade_shadow [key] > value)) then
										habilidade_shadow [key] = value
									end
								elseif (key == "n_max" or key == "c_max") then
									if (habilidade_shadow [key] < value) then
										habilidade_shadow [key] = value
									end
								else
									habilidade_shadow [key] = habilidade_shadow [key] + value
								end

							end
						end
					end
				end

			--> copia o container de friendly fire (captura de dados)
				for target_name, ff_table in _pairs (actor.friendlyfire) do
					--> cria ou pega a shadow
					local friendlyFire_shadow = shadow.friendlyfire [target_name] or shadow:CreateFFTable (target_name)
					--> soma o total
					friendlyFire_shadow.total = friendlyFire_shadow.total + ff_table.total
					--> some as spells
					for spellid, amount in _pairs (ff_table.spells) do
						friendlyFire_shadow.spells [spellid] = (friendlyFire_shadow.spells [spellid] or 0) + amount
					end
				end

			return shadow
		end

function atributo_damage:ColetarLixo (lastevent)
	return _detalhes:ColetarLixo (class_type, lastevent)
end




-------------------------------------------add function to show than f skull

function _detalhes.refresh:r_atributo_damage (este_jogador, shadow)
	--> restaura metas do ator
		_setmetatable (este_jogador, _detalhes.atributo_damage)
		este_jogador.__index = _detalhes.atributo_damage
	--> restaura as metas dos containers
		_detalhes.refresh:r_container_habilidades (este_jogador.spells, shadow and shadow.spells)
end

function _detalhes.clear:c_atributo_damage (este_jogador)
	este_jogador.__index = nil
	este_jogador.shadow = nil
	este_jogador.links = nil
	este_jogador.minha_barra = nil

	_detalhes.clear:c_container_habilidades (este_jogador.spells)
end



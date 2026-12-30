-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> attributes functions for customs
--> DAMAGEDONE

--> customized display script

local _detalhes = _detalhes
local Loc = LibStub("AceLocale-3.0"):GetLocale("Details")
local _

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> local pointers

	local _table_sort = table.sort --lua local
	local _pairs = pairs --lua local

	local _GetSpellInfo = _detalhes.getspellinfo -- api local

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> constants

	local atributo_custom = _detalhes.atributo_custom

	local ToKFunctions = _detalhes.ToKFunctions
	local FormatTooltipNumber = ToKFunctions [8]

	function atributo_custom:UpdateDamageDoneBracket()
		FormatTooltipNumber = ToKFunctions [_detalhes.tooltip.abbreviation]
	end

	local temp_table = {}

	local target_func = function (main_table)
		local i = 1
		for name, amount in _pairs (main_table) do
			local t = temp_table [i]
			if (not t) then
				t = {"", 0}
				temp_table [i] = t
			end

			t[1] = name
			t[2] = amount

			i = i + 1
		end
	end

	local spells_used_func = function (main_table, target)
		local i = 1
		for spellid, spell_table in _pairs (main_table) do
			local target_amount = spell_table.targets [target]
			if (target_amount) then
				local t = temp_table [i]
				if (not t) then
					t = {"", 0}
					temp_table [i] = t
				end

				t[1] = spellid
				t[2] = target_amount

				i = i + 1
			end
		end
	end

	local function SortOrder (main_table, func, ...)
		for i = 1, #temp_table do
			temp_table [i][1] = ""
			temp_table [i][2] = 0
		end

		func (main_table, ...)

		_table_sort (temp_table, _detalhes.Sort2)

		return temp_table
	end

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> damagedone tooltip

	local build_done_tooltip = function (class_type, from_key, amount_label, tooltip_method)
		return function (self, actor, target, spellid, combat, instance)

			if (spellid) then

				local custom = instance:GetCustomObject()
				if (custom:IsSpellTarget()) then
					local targetname = actor.nome
					local this_actor = combat (class_type, targetname)
					local source = custom:GetSource()
					if (source == "[player]") then source = _detalhes.playername end

					if (this_actor) then
						for name, _ in _pairs (this_actor [from_key]) do
							local aggressor = combat (class_type, name)
							if (aggressor and (source == "[all]" or source == name or (source == "[raid]" and aggressor.grupo))) then
								local spell = aggressor.spells._ActorTable [spellid]
								if (spell) then
									local on_me = spell.targets [targetname]
									if (on_me and on_me > 0) then
										GameCooltip:AddLine (aggressor.nome, FormatTooltipNumber (_, on_me))
										_detalhes:AddTooltipBackgroundStatusbar()
									end
								end
							end
						end
					end

					return
				else
					local name, _, icon = _GetSpellInfo (spellid)
					GameCooltip:AddLine (name)
					GameCooltip:AddIcon (icon, 1, 1, 14, 14)

					local spell = actor.spells and actor.spells._ActorTable [spellid]
					if (spell) then
						GameCooltip:AddLine (Loc [amount_label] .. ": ", spell.total)
						GameCooltip:AddLine (Loc ["STRING_HITS"] .. ": ", spell.counter)
						GameCooltip:AddLine (Loc ["STRING_CRITICAL_HITS"] .. ": ", spell.c_amt)
					end
				end

			elseif (target) then

				if (target == "[all]") then
					SortOrder (actor.targets, target_func)

					for i = 1, #temp_table do
						local t = temp_table [i]
						if (t[2] < 1) then
							break
						end

						GameCooltip:AddLine (t[1], FormatTooltipNumber (_, t[2]))
						_detalhes:AddTooltipBackgroundStatusbar()
						GameCooltip:AddIcon ([[Interface\FriendsFrame\StatusIcon-Offline]], 1, 1, 14, 14)
					end

				elseif (target == "[raid]") then
					local roster = combat.raid_roster

					SortOrder (actor.targets, target_func)

					for i = 1, #temp_table do
						local t = temp_table [i]

						if (t[2] < 1) then
							break
						end

						if (roster [t[1]]) then
							GameCooltip:AddLine (t[1], FormatTooltipNumber (_, t[2]))
							_detalhes:AddTooltipBackgroundStatusbar()
						end
					end

				elseif (target == "[player]") then
					local target_amount = actor.targets [_detalhes.playername]
					if (target_amount) then
						GameCooltip:AddLine (_detalhes.playername, FormatTooltipNumber (_, target_amount))
						_detalhes:AddTooltipBackgroundStatusbar()
					end
				else
					SortOrder (actor.spells._ActorTable, spells_used_func, target)

					for i = 1, #temp_table do
						local t = temp_table [i]

						if (t[2] < 1) then
							break
						end

						local name, _, icon = _GetSpellInfo (t[1])
						GameCooltip:AddLine (name, FormatTooltipNumber (_, t[2]))
						_detalhes:AddTooltipBackgroundStatusbar()
						GameCooltip:AddIcon (icon, 1, 1, 14, 14)
					end

					--for index, pet_name in ipairs (actor.pets) do

					--end
				end

			else
				actor [tooltip_method] (actor, instance)
			end
		end
	end

	atributo_custom.damagedoneTooltip = build_done_tooltip (1, "damage_from", "STRING_DAMAGE", "ToolTip_DamageDone")
	atributo_custom.healdoneTooltip = build_done_tooltip (2, "healing_from", "STRING_HEAL", "ToolTip_HealingDone")

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> damagedone search

	local function add_spell_target (class_type, name, amount, combat, instance_container)
		if (not amount or amount <= 0) then return end
		local target = combat (class_type, name)
		if (not target) then return end

		instance_container:AddValue (target, amount, true)
		atributo_custom._TargetActorsProcessedTotal = atributo_custom._TargetActorsProcessedTotal + amount
		if (not atributo_custom._TargetActorsProcessed [name]) then
			atributo_custom._TargetActorsProcessed [name] = true
			atributo_custom._TargetActorsProcessedAmt = atributo_custom._TargetActorsProcessedAmt + 1
		end
	end

	function atributo_custom:damagedone (actor, source, target, spellid, combat, instance_container)

		if (spellid) then --> spell is always damagedone
			local spell = actor.spells._ActorTable [spellid]
			if (spell) then
				if (target) then
					if (target == "[all]" or target == "[raid]") then
						for name, amount in _pairs (spell.targets) do
							if (target == "[all]" or combat.raid_roster [name]) then
								add_spell_target (actor.tipo, name, amount, combat, instance_container)
							end
						end
					else
						local name = target == "[player]" and _detalhes.playername or target
						add_spell_target (actor.tipo, name, spell.targets [name], combat, instance_container)
					end
					return 0, true
				else
					return spell.total
				end
			else
				return 0
			end

		elseif (target) then

			if (target == "[all]") then
				local total = 0
				for target_name, amount in _pairs (actor.targets) do
					total = total + amount
				end
				return total

			elseif (target == "[raid]") then
				local total = 0
				for target_name, amount in _pairs (actor.targets) do
					if (combat.raid_roster [target_name]) then
						total = total + amount
					end
				end
				return total

			elseif (target == "[player]") then
				return actor.targets [_detalhes.playername] or 0

			else
				return actor.targets [target] or 0

			end
		else
			return actor.total or 0

		end

	end
	atributo_custom.healdone = atributo_custom.damagedone

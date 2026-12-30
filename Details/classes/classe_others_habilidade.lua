-- misc ability file
	local _detalhes = 		_G._detalhes
	local _

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> local pointers


-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> constants

	local habilidade_misc		=	_detalhes.habilidade_misc

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> internals

	function habilidade_misc:NovaTabela (id, link, token)

		local _newMiscSpell = {
			id = id,
			counter = 0,
			targets = {}
		}

		if (token == "BUFF_UPTIME" or token == "DEBUFF_UPTIME") then
			_newMiscSpell.uptime = 0
			_newMiscSpell.actived = false
			_newMiscSpell.activedamt = 0 --s�o quantos estao ativados no momento
			_newMiscSpell.refreshamt = 0
			_newMiscSpell.appliedamt = 0

		elseif (token == "SPELL_INTERRUPT") then
			_newMiscSpell.interrompeu_oque = {}

		elseif (token == "SPELL_DISPEL" or token == "SPELL_STOLEN") then
			_newMiscSpell.dispell_oque = {}

		elseif (token == "SPELL_AURA_BROKEN" or token == "SPELL_AURA_BROKEN_SPELL") then
			_newMiscSpell.cc_break_oque = {}

		end

		return _newMiscSpell
	end

	function habilidade_misc:Add (serial, nome, flag, who_nome, token, spellID, spellName)
		if (spellID == "BUFF_OR_DEBUFF") then

			if (spellName == "COOLDOWN") then
				self.counter = self.counter + 1
				--> target
				self.targets [nome] = (self.targets [nome] or 0) + 1
				-- self.targets [who_nome] = (self.targets [who_nome] or 0) + 1

			elseif (spellName == "BUFF_UPTIME_REFRESH") then
				if (self.actived_at and self.actived) then
					self.uptime = self.uptime + _detalhes._tempo - self.actived_at
					self.refreshamt = self.refreshamt + 1
					token.buff_uptime = token.buff_uptime + _detalhes._tempo - self.actived_at --> token = actor misc object
				end
				self.actived_at = _detalhes._tempo
				self.actived = true

			elseif (spellName == "BUFF_UPTIME_OUT") then
				if (self.actived_at and self.actived) then
					self.uptime = self.uptime + _detalhes._tempo - self.actived_at
					token.buff_uptime = token.buff_uptime + _detalhes._tempo - self.actived_at --> token = actor misc object
				end
				self.actived = false
				self.actived_at = nil

			elseif (spellName == "BUFF_UPTIME_IN") then
				if self.actived and self.actived_at then return end
				self.actived = true
				self.activedamt = self.activedamt + 1
				self.appliedamt = self.appliedamt + 1
				self.actived_at = _detalhes._tempo

			elseif spellName == "DEBUFF_UPTIME_IN" or spellName == "DEBUFF_UPTIME_REFRESH" or spellName == "DEBUFF_UPTIME_OUT" then
				-- Measure the union of active targets. A refresh can be the first event seen.
				local target = serial and serial ~= "" and serial or nome
				if not target then return end
				local active = self.activeTargets or {}
				if spellName == "DEBUFF_UPTIME_OUT" then
					if not active[target] then return end
					active[target] = nil
					self.activedamt = self.activedamt - 1
				elseif not active[target] then
					active[target] = true
					self.activedamt = self.activedamt + 1
					if spellName == "DEBUFF_UPTIME_IN" then
						self.appliedamt = self.appliedamt + 1
					end
				end
				if spellName == "DEBUFF_UPTIME_REFRESH" then
					self.refreshamt = self.refreshamt + 1
				end
				if self.actived_at then
					local elapsed = _detalhes._tempo - self.actived_at
					self.uptime = self.uptime + elapsed
					token.debuff_uptime = token.debuff_uptime + elapsed
				end
				self.actived = self.activedamt > 0
				self.activeTargets = self.actived and active or nil
				self.actived_at = self.actived and _detalhes._tempo or nil

			end

		elseif (token == "SPELL_INTERRUPT") then
			self.counter = self.counter + 1

			if spellID then
				self.interrompeu_oque [spellID] = (self.interrompeu_oque [spellID] or 0) + 1
			end

			--> target
			self.targets [nome] = (self.targets [nome] or 0) + 1

		elseif (token == "SPELL_RESURRECT") then
			self.ress = (self.ress or 0) + 1
			--> target
			self.targets [nome] = (self.targets [nome] or 0) + 1

		elseif (token == "SPELL_DISPEL" or token == "SPELL_STOLEN") then
			self.dispell = (self.dispell or 0) + 1

			if spellID then
				self.dispell_oque [spellID] = (self.dispell_oque [spellID] or 0) + 1
			end

			--> target
			self.targets [nome] = (self.targets [nome] or 0) + 1

		elseif (token == "SPELL_AURA_BROKEN_SPELL" or token == "SPELL_AURA_BROKEN") then
			self.cc_break = (self.cc_break or 0) + 1

			if (not self.cc_break_oque [spellID]) then
				self.cc_break_oque [spellID] = 1
			else
				self.cc_break_oque [spellID] = self.cc_break_oque [spellID] + 1
			end

			--> target
			self.targets [nome] = (self.targets [nome] or 0) + 1
		end

	end

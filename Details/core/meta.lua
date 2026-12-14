-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	local _detalhes = 		_G._detalhes
	local _tempo = time()

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> local pointers
	local _
	local _ipairs = ipairs --lua local
	local _table_remove = table.remove --lua local
	local _table_wipe = table.wipe --lua local
	local _time = time --lua local

	local _InCombatLockdown = InCombatLockdown --wow api local

	local atributo_damage =	_detalhes.atributo_damage --details local
	local atributo_heal =		_detalhes.atributo_heal --details local
	local atributo_energy =		_detalhes.atributo_energy --details local
	local atributo_misc =		_detalhes.atributo_misc --details local


-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> constants

	local class_type_dano = _detalhes.atributos.dano
	local class_type_cura = _detalhes.atributos.cura
	local class_type_e_energy = _detalhes.atributos.e_energy
	local class_type_misc = _detalhes.atributos.misc

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--> core

	--> reconstr�i o mapa do container
		local function ReconstroiMapa(tabela)
			local mapa = {}
			for i = 1, #tabela._ActorTable do
				if tabela._ActorTable[i] and tabela._ActorTable[i].nome then
					mapa[tabela._ActorTable[i].nome] = i
				end
			end
			tabela._NameIndexTable = mapa
		end

	local actor_types = {atributo_damage, atributo_heal, atributo_energy, atributo_misc}
	local refresh_actor = {
		_detalhes.refresh.r_atributo_damage,
		_detalhes.refresh.r_atributo_heal,
		_detalhes.refresh.r_atributo_energy,
		_detalhes.refresh.r_atributo_misc,
	}

	--> reaplica as tabelas no overall
		function _detalhes:RestauraOverallMetaTables()

			local combate = _detalhes.tabela_overall
			combate.overall_refreshed = true

			_detalhes.refresh:r_combate (combate)

			_detalhes.refresh:r_container_combatentes (combate [class_type_dano])
			_detalhes.refresh:r_container_combatentes (combate [class_type_cura])
			_detalhes.refresh:r_container_combatentes (combate [class_type_e_energy])
			_detalhes.refresh:r_container_combatentes (combate [class_type_misc])

			_detalhes.refresh:r_container_combatentes (combate [5]) --ghost container

			local todos_atributos = {combate [class_type_dano]._ActorTable, combate [class_type_cura]._ActorTable, combate [class_type_e_energy]._ActorTable, combate [class_type_misc]._ActorTable}

			for class_type, atributo in _ipairs (todos_atributos) do
				for _, esta_classe in _ipairs (atributo) do

					local nome = esta_classe.nome

					if (_detalhes.remove_realm_from_name) then
						esta_classe.displayName = nome:gsub (("%-.*"), "")
					else
						esta_classe.displayName = nome
					end

					refresh_actor [class_type] (_detalhes.refresh, esta_classe)

				end
			end

			for class_type, atributo in _ipairs (todos_atributos) do
				for _, esta_classe in _ipairs (atributo) do
					if (esta_classe.ownerName) then --> nome do owner
						esta_classe.owner = combate (class_type, esta_classe.ownerName)
					end
				end
			end

		end

	--> reaplica indexes e metatables
		function _detalhes:RestauraMetaTables()

				_detalhes.refresh:r_atributo_custom()

			--> container de pets e hist�rico
				_detalhes.refresh:r_container_pets (_detalhes.tabela_pets)
				_detalhes.refresh:r_historico (_detalhes.tabela_historico)

			--> tabelas dos combates
				local combate_overall = _detalhes.tabela_overall
				local overall_dano = combate_overall [class_type_dano] --> damage atalho
				local overall_cura = combate_overall [class_type_cura] --> heal atalho
				local overall_energy = combate_overall [class_type_e_energy] --> energy atalho
				local overall_misc = combate_overall [class_type_misc] --> misc atalho

				local tabelas_do_historico = _detalhes.tabela_historico.tabelas --> atalho

				for i = #tabelas_do_historico-1, 1, -1 do
					local combat = tabelas_do_historico [i]
					combat.previous_combat = tabelas_do_historico [i+1]
				end

			--> tempo padrao do overall

				local overall_saved = combate_overall.overall_refreshed

				if (not overall_saved) then
					combate_overall.start_time = GetTime()
					combate_overall.end_time = GetTime()
				end

			--> inicia a recupera��o das tabelas e montagem do overall
				if (#tabelas_do_historico > 0) then
					for index, combate in _ipairs (tabelas_do_historico) do

						--> recupera a meta e indexes da tabela do combate
						_detalhes.refresh:r_combate (combate, combate_overall)

						--> aumenta o tempo do combate do overall, seta as datas e os combates armazenados
						if (not overall_saved and combate.overall_added) then

							if (combate.end_time and combate.start_time) then
								combate_overall.start_time = combate_overall.start_time - (combate.end_time - combate.start_time)
							end
							--
							if (combate_overall.data_inicio == 0) then
								combate_overall.data_inicio = combate.data_inicio or 0
							end
							combate_overall.data_fim = combate.data_fim or combate_overall.data_fim
							--
							if (not _detalhes.tabela_overall.overall_enemy_name) then
								_detalhes.tabela_overall.overall_enemy_name = combate.is_boss and combate.is_boss.name or combate.enemy
							else
								if (_detalhes.tabela_overall.overall_enemy_name ~= (combate.is_boss and combate.is_boss.name or combate.enemy)) then
									_detalhes.tabela_overall.overall_enemy_name = "-- x -- x --"
								end
							end

							combate_overall.segments_added =combate_overall.segments_added or {}
							local date_start, date_end = combate:GetDate()
							combate_overall.segments_added[#combate_overall.segments_added+1] = {name = combate:GetCombatName (true), elapsed = combate:GetCombatTime(), clock = date_start}

						end

						--> recupera a meta e indexes dos 4 container
						_detalhes.refresh:r_container_combatentes (combate [class_type_dano], overall_dano)
						_detalhes.refresh:r_container_combatentes (combate [class_type_cura], overall_cura)
						_detalhes.refresh:r_container_combatentes (combate [class_type_e_energy], overall_energy)
						_detalhes.refresh:r_container_combatentes (combate [class_type_misc], overall_misc)

						--> ghost container
						if (combate[5]) then
							_detalhes.refresh:r_container_combatentes (combate [5], combate_overall [5])
						end

						--> tabela com os 4 tabelas de jogadores
						local todos_atributos = {combate [class_type_dano]._ActorTable, combate [class_type_cura]._ActorTable, combate [class_type_e_energy]._ActorTable, combate [class_type_misc]._ActorTable}

						local rebuild = combate.overall_added and not overall_saved
						for class_type, atributo in _ipairs (todos_atributos) do
							local target = rebuild and actor_types [class_type] or _detalhes.refresh
							local restore = rebuild and target.r_connect_shadow or refresh_actor [class_type]
							for _, esta_classe in _ipairs (atributo) do

								local nome = esta_classe.nome

								if (_detalhes.remove_realm_from_name) then
									esta_classe.displayName = nome:gsub (("%-.*"), "")
								else
									esta_classe.displayName = nome
								end

								restore (target, esta_classe)

							end
						end

						--> reconstr�i a tabela dos pets
						for class_type, atributo in _ipairs (todos_atributos) do
							for _, esta_classe in _ipairs (atributo) do
								if (esta_classe.ownerName) then --> nome do owner
									esta_classe.owner = combate (class_type, esta_classe.ownerName)
								end
							end
						end

					end
				--fim
				end


		end

	local cleanup_instance = function (esta_instancia)
		if (esta_instancia.StatusBar.left) then
			esta_instancia.StatusBarSaved = {
				["left"] = esta_instancia.StatusBar.left.real_name or "NONE",
				["center"] = esta_instancia.StatusBar.center.real_name or "NONE",
				["right"] = esta_instancia.StatusBar.right.real_name or "NONE",
			}
			esta_instancia.StatusBarSaved.options = {
				[esta_instancia.StatusBarSaved.left] = esta_instancia.StatusBar.left.options,
				[esta_instancia.StatusBarSaved.center] = esta_instancia.StatusBar.center.options,
				[esta_instancia.StatusBarSaved.right] = esta_instancia.StatusBar.right.options
			}
		end

		--> erase all widgets frames

		esta_instancia.scroll = nil
		esta_instancia.baseframe = nil
		esta_instancia.bgframe = nil
		esta_instancia.bgdisplay = nil
		esta_instancia.freeze_icon = nil
		esta_instancia.freeze_texto = nil
		esta_instancia.barras = nil
		esta_instancia.showing = nil
		esta_instancia._version = nil

		esta_instancia.h_baixo = nil
		esta_instancia.h_esquerda = nil
		esta_instancia.h_direita = nil
		esta_instancia.h_cima = nil
		esta_instancia.break_snap_button = nil
		esta_instancia.alert = nil

		esta_instancia.StatusBar = nil
		esta_instancia.lastIcon = nil
		esta_instancia.firstIcon = nil

		esta_instancia.menu_attribute_string = nil

		esta_instancia.wait_for_plugin_created = nil
		esta_instancia.waiting_raid_plugin = nil
		esta_instancia.waiting_pid = nil
	end

	function _detalhes:DoInstanceCleanup()
		for _, esta_instancia in _ipairs (_detalhes.tabela_instancias) do
			cleanup_instance (esta_instancia)
		end
		for _, esta_instancia in _ipairs (_detalhes.unused_instances) do
			cleanup_instance (esta_instancia)
		end
	end

	local for_each_saved_combat = function (func)
		local combats = _detalhes.tabela_historico.tabelas or {}
		local overall_added
		if (not _detalhes.overall_clear_logout) then
			combats[#combats+1] = _detalhes.tabela_overall
			overall_added = true
		end
		for _, combat in _ipairs (combats) do
			func (combat)
		end
		if (overall_added) then
			tremove (combats, #combats)
		end
	end

	function _detalhes:DoOwnerCleanup()
		for_each_saved_combat (function (combat)
			for index, container in _ipairs (combat) do
				for index, esta_classe in _ipairs (container._ActorTable) do
					esta_classe.owner = nil
				end
			end
		end)
	end

	function _detalhes:DoClassesCleanup()
		for_each_saved_combat (function (combat)
			for class_type, container in _ipairs (combat) do
				for index, esta_classe in _ipairs (container._ActorTable) do

					esta_classe.displayName = nil
					esta_classe.minha_barra = nil

					if (class_type == class_type_dano) then
						_detalhes.clear:c_atributo_damage (esta_classe)
					elseif (class_type == class_type_cura) then
						_detalhes.clear:c_atributo_heal (esta_classe)
					elseif (class_type == class_type_e_energy) then
						_detalhes.clear:c_atributo_energy (esta_classe)
					elseif (class_type == class_type_misc) then
						_detalhes.clear:c_atributo_misc (esta_classe)
					end

				end
			end
		end)
	end

	function _detalhes:DoContainerCleanup()
		for_each_saved_combat (function (combat)
			_detalhes.clear:c_combate (combat)
			for index, container in _ipairs (combat) do
				_detalhes.clear:c_container_combatentes (container)
			end
		end)
	end

	function _detalhes:DoContainerIndexCleanup()
		for_each_saved_combat (function (combat)
			for index, container in _ipairs (combat) do
				_detalhes.clear:c_container_combatentes_index (container)
			end
		end)
	end

	local erase_ungrouped_actors = function (combat, keep_all, subtract)
		local todos_atributos = {combat [class_type_dano] or {}, combat [class_type_cura] or {}, combat [class_type_e_energy] or {}, combat [class_type_misc] or {}}
		for class_type, _tabela in _ipairs (todos_atributos) do
			local conteudo = _tabela._ActorTable
			if (conteudo and not keep_all) then
				local index, cleaned = 1, 0
				local actor = conteudo [1]
				while (actor) do --search key: ~deletar ~apagar
					local can_erase = not (actor.grupo or actor.boss or actor.boss_fight_component or actor.pvp_component or actor.fight_component)
					local owner = actor.owner
					if (can_erase and owner) then
						local owner_index = combat [class_type]._NameIndexTable [owner.nome]
						if (owner_index and combat [class_type]._ActorTable [owner_index]) then
							can_erase = not (owner.grupo or owner.boss or owner.boss_fight_component or owner.fight_component)
						end
					end

					if (can_erase) then
						if (subtract and not owner) then
							actor:subtract_total (combat)
						end
						_table_remove (conteudo, index)
						cleaned = cleaned + 1
					else
						index = index + 1
					end
					actor = conteudo [index]
				end

				if (cleaned > 0) then
					ReconstroiMapa (_tabela)
				end
			end
		end
	end

	--> limpa indexes, metatables e shadows
		function _detalhes:PrepareTablesForSave()

		--> clear instances
			_detalhes:DoInstanceCleanup()
			_detalhes:DoClassesCleanup() --aumentou 1 combat
			_detalhes:DoContainerCleanup() --aumentou 1 combat

		--> clear combats
			local tabelas_de_combate = {}
			local historico_tabelas = _detalhes.tabela_historico.tabelas or {}

			--> remove os segmentos de trash
			for i = #historico_tabelas, 1, -1  do
				local combate = historico_tabelas [i]
				if (combate:IsTrash()) then
					table.remove (historico_tabelas, i)
				end
			end

			--> remove os segmentos > que o limite permitido para salvar
			if (_detalhes.segments_amount_to_save and _detalhes.segments_amount_to_save < _detalhes.segments_amount) then
				for i = _detalhes.segments_amount, _detalhes.segments_amount_to_save+1, -1  do
					if (_detalhes.tabela_historico.tabelas [i]) then
						table.remove (_detalhes.tabela_historico.tabelas, i)
					end
				end
			end

			--> limpa a tabela overall
			if (_detalhes.overall_clear_logout) then
				_detalhes.tabela_overall = nil
				_detalhes_database.tabela_overall = nil
				for _, combat in _ipairs (historico_tabelas) do
					combat.overall_added = nil
				end
			else
				_detalhes.tabela_overall.previous_combat = nil
				erase_ungrouped_actors (_detalhes.tabela_overall)
			end

			for _, _tabela in _ipairs (historico_tabelas) do
				tabelas_de_combate [#tabelas_de_combate+1] = _tabela
			end

			for tabela_index, _combate in _ipairs (tabelas_de_combate) do

				--> limpa a tabela do grafico
				if (_detalhes.clear_graphic) then
					_combate.TimeData = {}
				end

				--> limpa a referencia do ultimo combate
				_combate.previous_combat = nil

				erase_ungrouped_actors (_combate, _combate.is_boss and not _combate.pvp, true)
			end

			--> panic mode
				if (_detalhes.segments_panic_mode and _detalhes.can_panic_mode) then
					if (_detalhes.tabela_vigente.is_boss) then
						_detalhes.tabela_historico = _detalhes.historico:NovoHistorico()
					end
				end

			--> clear all segments on logoff
				if (_detalhes.data_cleanup_logout) then
					_detalhes.tabela_historico = _detalhes.historico:NovoHistorico()
					_detalhes.tabela_overall = nil
					_detalhes_database.tabela_overall = nil
				end

			--> clear customs
				_detalhes.clear:c_atributo_custom()

			--> clear owners
				_detalhes:DoOwnerCleanup()

			--> cleaer container indexes
				_detalhes:DoContainerIndexCleanup()
		end

	function _detalhes:reset_window (instancia)
		if (instancia.segmento == -1) then
			instancia.showing[instancia.atributo].need_refresh = true
			instancia.v_barras = true
			instancia:ResetaGump()
			instancia:AtualizaGumpPrincipal (true)
		end
	end

	function _detalhes:IniciarColetaDeLixo (forcar, lastevent)

		if (not forcar) then
			if (_detalhes.ultima_coleta + _detalhes.intervalo_coleta > _detalhes._tempo + 1)  then
				return
			elseif (_detalhes.in_combat or _InCombatLockdown() or _detalhes:IsInInstance()) then
				_detalhes:ScheduleTimer ("IniciarColetaDeLixo", 5)
				return
			end
		else
			if (type (forcar) ~= "boolean") then
				if (forcar == 1) then
					if (_detalhes.in_combat or _InCombatLockdown()) then
						_detalhes:ScheduleTimer ("IniciarColetaDeLixo", 5, forcar)
						return
					end
				end
			end
		end

		if (_detalhes.debug) then
			if (forcar) then
				_detalhes:Msg ("(debug) collecting garbage with forced state: ", forcar)
			else
				_detalhes:Msg ("(debug) collecting garbage.")
			end
		end

		--> reseta o cache do parser
		_detalhes:ClearParserCache()

		--> limpa barras que n�o est�o sendo usadas nas inst�ncias.
		for index, instancia in _ipairs (_detalhes.tabela_instancias) do
			if (instancia.barras and instancia.barras [1]) then
				for i, barra in _ipairs (instancia.barras) do
					if (not barra:IsShown()) then
						barra.minha_tabela = nil
					end
				end
			end
		end

		--> faz a coleta nos 4 atributos
		local damage = atributo_damage:ColetarLixo (lastevent)
		local heal = atributo_heal:ColetarLixo (lastevent)
		local energy = atributo_energy:ColetarLixo (lastevent)
		local misc = atributo_misc:ColetarLixo (lastevent)

		local limpados = damage + heal + energy + misc

		--> refresh nas janelas
		if (limpados > 0) then
			_detalhes:InstanciaCallFunction (_detalhes.reset_window)
		end

		_detalhes:ManutencaoTimeMachine()

		--> elimina pets antigos
		_detalhes:LimparPets()
		if (not _detalhes.in_combat) then
			_detalhes:ClearCCPetsBlackList()
		end

		--> reseta cache de specs
		_detalhes:ResetSpecCache()

		--> wipa container de escudos
		_table_wipe (_detalhes.escudos)

		_detalhes.ultima_coleta = _detalhes._tempo

		if (_detalhes.debug) then
			collectgarbage()
			UpdateAddOnMemoryUsage()
		end

	end

	--> combates Normais
	local function FazColeta (_combate, tipo, intervalo_overwrite)

		local conteudo = _combate [tipo]._ActorTable
		local _iter = {index = 1, data = conteudo[1], cleaned = 0}
		local _tempo  = _time()

		--local links_removed = 0

		while (_iter.data) do

			local _actor = _iter.data
			local can_garbage = false

			local t
			if (intervalo_overwrite) then
				t =  _actor.last_event + intervalo_overwrite
			else
				t = _actor.last_event + _detalhes.intervalo_coleta
			end

			if (t < _tempo and not _actor.grupo and not _actor.boss and not _actor.fight_component and not _actor.boss_fight_component) then
				local owner = _actor.owner
				if (owner) then
					if (not owner.grupo and not owner.boss and not owner.boss_fight_component) then
						can_garbage = true
					end
				else
					can_garbage = true
				end
			end

			if (can_garbage) then
				if (not _actor.owner) then --> pet
					_actor:subtract_total (_combate)
				end

				_iter.cleaned = _iter.cleaned+1

				if (_actor.tipo == 1 or _actor.tipo == 2) then
					_actor:DesregistrarNaTimeMachine()
				end

				_table_remove (conteudo, _iter.index)
				_iter.data = conteudo [_iter.index]
			else
				_iter.index = _iter.index + 1
				_iter.data = conteudo [_iter.index]
			end

		end

		if (_iter.cleaned > 0) then
			ReconstroiMapa (_combate [tipo])
			_combate [tipo].need_refresh = true
		end

		return _iter.cleaned
	end

	--> Combate overall
	function _detalhes:ColetarLixo (tipo, lastevent)

		--print ("fazendo coleta...")

		local limpados = 0

		--> monta a lista de combates
		local tabelas_de_combate = {}
		for _, _tabela in _ipairs (_detalhes.tabela_historico.tabelas) do
			if (_tabela ~= _detalhes.tabela_vigente) then
				tabelas_de_combate [#tabelas_de_combate+1] = _tabela
			end
		end
		tabelas_de_combate [#tabelas_de_combate+1] = _detalhes.tabela_vigente

		--> faz a coleta em todos os combates para este atributo
		for _, _combate in _ipairs (tabelas_de_combate) do
			limpados = limpados + FazColeta (_combate, tipo, lastevent)
		end

		--> limpa a tabela overall para o atributo atual (limpa para os 4, um de cada vez atrav�s do ipairs)
		local _overall_combat = _detalhes.tabela_overall
		local conteudo = _overall_combat [tipo]._ActorTable
		local _iter = {index = 1, data = conteudo[1], cleaned = 0} --> ._ActorTable[1] para pegar o primeiro index

		while (_iter.data) do

			local _actor = _iter.data

			local can_garbage = false
			if (not _actor.grupo and not _actor.owner and not _actor.boss_fight_component and not _actor.fight_component) then
				can_garbage = true
			end

			if (can_garbage) then --> n�o h� refer�ncias a este objeto

				if (not _actor.owner) then --> pet
					_actor:subtract_total (_overall_combat)
				end

				--> apaga a refer�ncia deste jogador na tabela overall
				_iter.cleaned = _iter.cleaned+1

				_table_remove (conteudo, _iter.index)

				_iter.data = conteudo [_iter.index]
			else
				_iter.index = _iter.index + 1
				_iter.data = conteudo [_iter.index]
			end

		end

		--> termina o coletor de lixo
		if (_iter.cleaned > 0) then
			_overall_combat[tipo].need_refresh = true
			ReconstroiMapa (_overall_combat [tipo])
			limpados = limpados + _iter.cleaned
		end

		if (limpados > 0) then
			_detalhes:InstanciaCallFunction (_detalhes.ScheduleUpdate)
			_detalhes:AtualizaGumpPrincipal (-1)
		end

		return limpados
	end

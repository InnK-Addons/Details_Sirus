local Details = _G._detalhes
local L = LibStub("AceLocale-3.0"):GetLocale("Details")
local parser = Details.parser
local active = Details.escudos
local shields, schools, suppressed = Details.AbsorbSpells, Details.AbsorbSchools, Details.SuppressedAbsorbs
local band = bit.band
local talents = LibStub("LibGroupTalents-1.0")
local willName = GetSpellInfo(49189)
local willRanks = {49189, 50149, 50150}
local powerWord = {}
for _, id in ipairs({17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901, 25217, 25218, 48065, 48066, 308143}) do
	powerWord[id] = true
end
local priority = {[28527] = 7, [47753] = 8}
for rank, ranks in pairs({
	[3] = Details.MageFrostWardSpells, [4] = Details.MageFireWardSpells,
	[5] = Details.WarlockShadowWardSpells, [9] = Details.MageIceBarrierSpells,
	[10] = Details.WarlockSacrificeSpells
}) do
	for id in pairs(ranks) do priority[id] = rank end
end

local function targetKey(guid, name)
	return guid and guid ~= "" and guid or name
end

local function note(sample, aura)
	if sample.target ~= aura.target or sample.seen[aura.id] then return end
	local age = sample.time - aura.time
	if (aura.removed and math.abs(age) <= 0.25) or (not aura.removed and age >= 0 and age <= 2) then
		if #sample.ids < 6 then
			sample.ids[#sample.ids + 1] = aura.id
			sample.seen[aura.id] = true
		end
	end
end

local recent, samples = {}, {}
local cursor, count, total = 0, 0, 0

function parser:ObserveAbsorbAura(time, guid, name, flags, id, removed)
	if not flags or band(flags, 7) == 0 or not id or not time then return end
	cursor = cursor % 96 + 1
	local aura = recent[cursor] or {}
	recent[cursor] = aura
	aura.target, aura.time, aura.id, aura.removed = targetKey(guid, name), time, id, removed
	if removed then
		for i = #samples, 1, -1 do
			if time - samples[i].time > 0.25 then break end
			note(samples[i], aura)
		end
	end
end

local function unmatched(time, key, flags, amount, school, attack)
	if not flags or band(flags, 7) == 0 then return end
	count, total = count + 1, total + amount
	if not parser.traceAbsorbs or not time then return end
	local sample = {time = time, target = key, amount = amount, school = school, attack = attack, ids = {}, seen = {}}
	if #samples == 8 then table.remove(samples, 1) end
	samples[#samples + 1] = sample
	for i = 0, #recent - 1 do
		local aura = recent[(cursor - i - 1) % #recent + 1]
		if time - aura.time > 2 then break end
		note(sample, aura)
	end
end

function Details:AbsorbDiagnostics(command)
	command = command:lower()
	local id = tonumber(command)
	if id and id > 0 and id < 2147483648 and id == math.floor(id) then
		local status = shields[id] and L["ABSORB_KNOWN"] or suppressed[id] and L["ABSORB_SUPPRESSED"] or L["ABSORB_UNKNOWN"]
		self:Msg(L["ABSORB_CHECK"]:format(id, GetSpellInfo(id) or "?", status, schools[id] or suppressed[id] or (shields[id] and 127) or 0))
		return
	elseif command == "clear" then
		wipe(samples)
		count, total = 0, 0
	elseif command == "on" or command == "off" then
		parser.traceAbsorbs = command == "on"
	end
	if command == "clear" or command == "on" or command == "off" then
		wipe(recent)
		cursor = 0
	end
	self:Msg(L["ABSORB_SUMMARY"]:format(count, total, parser.traceAbsorbs and "on" or "off"))
	for i = 1, #samples do
		local s = samples[i]
		self:Msg(L["ABSORB_SAMPLE"]:format(s.attack or 0, s.school or 0, s.amount, #s.ids > 0 and table.concat(s.ids, ", ") or "-"))
	end
	self:Msg("/details absorbs   on / off / clear / ID")
end

local function removeEntry(key, list, index)
	local entry = table.remove(list, index)
	entry.pending = nil
	if #list == 0 then active[key] = nil end
end

local function activeShields(key, time)
	local list = active[key]
	if list and time then
		-- An aura removal may be missing from the combat log.
		for i = #list, 1, -1 do
			local entry = list[i]
			local duration = shields[entry.spellid]
			if duration and not entry.pending and time > entry.timestamp + duration then
				removeEntry(key, list, i)
			end
		end
	end
	return active[key]
end

function parser:ApplyShield(time, serial, name, flags, guid, target, id, spell)
	local key = targetKey(guid, target)
	if not key or not time then return end
	local list = activeShields(key, time)
	if not list then
		list = {}
		active[key] = list
	end
	local entry
	for i = 1, #list do
		local shield = list[i]
		if shield.spellid == id and shield.serial == serial then
			entry = table.remove(list, i)
			break
		end
	end
	entry = entry or {spellid = id, serial = serial, rank = suppressed[id] and 1 or priority[id] or 11}
	entry.timestamp, entry.name, entry.flags, entry.spellname = time, name or entry.name, flags or entry.flags, spell or entry.spellname
	entry.pending, entry.limit = nil, nil
	if powerWord[id] and #list == 0 and UnitGetTotalAbsorbs and target and guid and UnitGUID(target) == guid then
		local pool = UnitGetTotalAbsorbs(target)
		if pool and pool > 0 then entry.limit = pool end
	end
	local i = #list + 1
	while i > 1 do
		local prev = list[i - 1]
		if prev.rank < entry.rank or (prev.rank == entry.rank and prev.timestamp <= time) then break end
		list[i] = prev
		i = i - 1
	end
	list[i] = entry
end

function parser:RemoveShield(serial, guid, target, id)
	local key = targetKey(guid, target)
	local list = active[key]
	if not list then return end
	for i = 1, #list do
		local entry = list[i]
		if entry.serial == serial and entry.spellid == id then
			if entry.pending then return end
			local function expire()
				if entry.pending ~= expire or active[key] ~= list then return end
				for j = 1, #list do
					if list[j] == entry then
						removeEntry(key, list, j)
						return
					end
				end
			end
			entry.pending = expire
			C_Timer.After(0.1, expire)
			return
		end
	end
end

local function willOfTheNecropolis(guid, target, absorbed, damage, overkill)
	if not damage or damage <= 0 or not guid or not willName then return end
	local hit = damage + absorbed
	local rank = math.floor(absorbed * 20 / hit + 0.5)
	if not willRanks[rank] or math.floor(hit * rank / 20) ~= absorbed then return end
	if not overkill or overkill <= 0 then
		if not target or UnitGUID(target) ~= guid then return end
		local hp, maximum = UnitHealth(target), UnitHealthMax(target)
		if not hp or not maximum or maximum <= 0 or hp * 100 > maximum * 35 then return end
	end
	if talents:GUIDHasTalent(guid, willName) == rank then return willRanks[rank] end
end

function parser:heal_absorb(token, time, _, _, _, guid, name, flags, amount, school, attack, damage, overkill)
	local key = targetKey(guid, name)
	local list = activeShields(key, time)
	local passive = willOfTheNecropolis(guid, name, amount, damage, overkill)
	if list then
		for i = 1, #list do
			local entry = list[i]
			local id = entry.spellid
			local mask = schools[id] or suppressed[id]
			if not mask or (school and band(school, mask) ~= 0) then
				if entry.pending or (powerWord[id] and damage and damage > 0 and not passive) then
					removeEntry(key, list, i)
				end
				if suppressed[id] then return id, amount end
				if passive then return passive, amount end
				local credit = amount
				if entry.limit then
					credit = math.min(amount, entry.limit)
					entry.limit = entry.limit - credit
					if entry.limit <= 0 and list[i] == entry then removeEntry(key, list, i) end
				end
				self:heal(token, time, entry.serial or "", entry.name, entry.flags, guid, name, flags, id, entry.spellname or GetSpellInfo(id) or "?", nil, credit, 0, 0, nil, true)
				if credit == amount then return end
				amount = amount - credit
				break
			end
		end
	end
	if passive then return passive, amount end
	unmatched(time, key, flags, amount, school, attack)
	return 0, amount
end

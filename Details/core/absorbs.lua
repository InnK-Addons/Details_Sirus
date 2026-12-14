local Details = _G._detalhes
local L = LibStub("AceLocale-3.0"):GetLocale("Details")
local parser = Details.parser
local active = Details.escudos
local shields, schools, suppressed = Details.AbsorbSpells, Details.AbsorbSchools, Details.SuppressedAbsorbs
local band = bit.band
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

function parser:ApplyShield(time, serial, name, flags, guid, target, id, spell)
	local key = targetKey(guid, target)
	if not key or not time then return end
	local list = active[key]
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
	entry.pending = nil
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
						table.remove(list, j)
						if #list == 0 then active[key] = nil end
						return
					end
				end
			end
			entry.pending = expire
			C_Timer:After(0.1, expire)
			return
		end
	end
end

function parser:heal_absorb(token, time, _, _, _, guid, name, flags, amount, school, attack)
	local key = targetKey(guid, name)
	local list = active[key]
	if list then
		for i = 1, #list do
			local entry = list[i]
			local id = entry.spellid
			local mask = schools[id] or suppressed[id]
			if not mask or (school and band(school, mask) ~= 0) then
				if suppressed[id] then return end
				return self:heal(token, time, entry.serial or "", entry.name, entry.flags, guid, name, flags, id, entry.spellname or GetSpellInfo(id) or "?", nil, amount, 0, 0, nil, true)
			end
		end
	end
	unmatched(time, key, flags, amount, school, attack)
end

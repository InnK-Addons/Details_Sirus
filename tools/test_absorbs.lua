local function band(a, b)
	local result, bitValue = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then result = result + bitValue end
		a, b, bitValue = math.floor(a / 2), math.floor(b / 2), bitValue * 2
	end
	return result
end

local timers, messages, hits = {}, {}, {}
local p = {}
local d = {parser = p, escudos = {}, MageFireWardSpells = {[543] = 30}}
local loc = {ABSORB_SUMMARY = "%d %d %s", ABSORB_SAMPLE = "%d %d %d %s", ABSORB_CHECK = "%d %s %s %d", ABSORB_KNOWN = "known"}
local rank, pool, hp, maximum = nil, 0, 67302, 67302
local env = {
	UnitGetTotalAbsorbs = function() return pool end,
	UnitGUID = function() return "target" end,
	UnitHealth = function() return hp end,
	UnitHealthMax = function() return maximum end,
	_G = {_detalhes = d}, bit = {band = band}, LibStub = function(lib)
		if lib == "LibGroupTalents-1.0" then return {GUIDHasTalent = function() return rank end} end
		return {GetLocale = function() return loc end}
	end,
	C_Timer = {After = function(delay, fn) assert(delay == 0.1) timers[#timers+1] = fn end},
	GetSpellInfo = function() return "shield" end, wipe = function(t) for i in pairs(t) do t[i] = nil end end,
	ipairs = ipairs, pairs = pairs, table = table, tonumber = tonumber, math = math
}
for _, path in ipairs({"Details/functions/absorbs.lua", "Details/core/absorbs.lua"}) do
	setfenv(assert(loadfile(path)), env)()
end

function d:Msg(text) messages[#messages+1] = text end
function p:heal(_, _, serial, _, _, _, _, _, id, _, _, value, _, _, _, shield)
	assert(shield and value == 150)
	hits[#hits+1] = {id, serial}
end
local function apply(t, id, serial)
	p:ApplyShield(t, serial or "owner", "name", 1, "target", "unit", id, "shield")
end
local function hit(school, expected, serial, target)
	local before = #hits
	p:heal_absorb("SPELL_DAMAGE", 5, "npc", "source", 8, target or "target", "unit", 1, 150, school, 123)
	assert(#hits == before + (expected and 1 or 0))
	if expected then
		assert(hits[#hits][1] == expected)
		assert(hits[#hits][2] == (serial or "owner"))
	end
end

for _, id in ipairs({26467, 27539, 47788, 51052, 51271, 54808, 58597, 65684, 319521, 320175, 320439, 374829}) do
	assert(not d.AbsorbSpells[id])
end
for _, id in ipairs({17, 43020, 48066, 50461, 55019, 319895, 374830, 381814, 382874, 382875, 383156}) do
	assert(d.AbsorbSpells[id])
end
for id, duration in pairs({[115295] = 30, [116849] = 12}) do
	assert(d.AbsorbSpells[id] == duration)
	apply(1, id)
	hit(1, id)
	hit(32, id)
	env.wipe(d.escudos)
end
assert(d.AbsorbSchools[313530] == 126 and d.AbsorbSchools[62606] == 1)
apply(1, 382874)
apply(2, 382875)
hit(1, 382874)
hit(32, 382875)
hit(nil)
hit(1, nil, nil, "another")
env.wipe(d.escudos)
apply(1, 48066)
apply(2, 43020)
apply(3, 48066)
assert(#d.escudos.target == 2)
hit(1, 43020)
apply(4, 543)
hit(4, 543)
hit(16, 43020)
apply(5, 65686)
hit(4)
hit(32, 43020)
env.wipe(d.escudos)
apply(1, 17)
apply(2, 17, "second")
p:RemoveShield("owner", "target", "unit", 17)
hit(2, 17)
apply(3, 17)
timers[1]()
assert(#d.escudos.target == 2)
hit(2, 17, "second")
p:RemoveShield("second", "target", "unit", 17)
p:RemoveShield("second", "target", "unit", 17)
assert(#timers == 2)
timers[2]()
hit(2, 17)
p:RemoveShield("owner", "target", "unit", 17)
timers[3]()
assert(not d.escudos.target)
d:AbsorbDiagnostics("clear")
d:AbsorbDiagnostics("on")
p:ObserveAbsorbAura(4.99, "target", "unit", 1, 1111, true)
p:ObserveAbsorbAura(4.99, "elsewhere", "unit", 1, 3333, false)
hit(8)
p:ObserveAbsorbAura(5.1, "target", "unit", 1, 2222, true)
p:ObserveAbsorbAura(5.2, "target", "unit", 1, 1111, true)
d:AbsorbDiagnostics("")
assert(messages[#messages-2] == "1 150 on")
assert(messages[#messages-1] == "123 8 150 1111, 2222")
d:AbsorbDiagnostics("382875")
assert(messages[#messages] == "382875 shield known 126")
for i = 1, 500 do
	p:ObserveAbsorbAura(5, "target", "unit", 1, i, false)
	hit(1)
end
env.wipe(messages)
d:AbsorbDiagnostics("off")
assert(#messages == 10 and messages[1] == "501 75150 off")
d:AbsorbDiagnostics("clear")
assert(messages[#messages-1] == "0 0 off")
local credited = 0
function p:heal(_, _, _, _, _, _, _, _, id, _, _, value)
	assert(id == 48066)
	credited = credited + value
end
local function attack(hit, absorbed, overkill)
	return p:heal_absorb("SPELL_DAMAGE", 5, "npc", "source", 8, "target", "unit", 1, absorbed, 1, 123, hit - absorbed, overkill or 0)
end

rank, hp = 3, 37253
apply(4, 48066)
p:RemoveShield("owner", "target", "unit", 48066)
assert(not attack(71335, 41286) and credited == 41286)
assert(not d.escudos.target)
hp = 15462
assert(attack(25636, 3845) == 50150)
assert(attack(19470, 2920, 1088) == 50150)
assert(credited == 41286)
timers[#timers]()
apply(6, 48066)
assert(attack(25636, 3845) == 50150 and credited == 41286)
hp = 60000
assert(not attack(25636, 3845) and credited == 45131)
assert(not d.escudos.target)
rank, hp = nil, 15462
assert(attack(25636, 3845) == 0)
rank = 2
assert(attack(25636, 3845) == 0)
assert(attack(10000, 1000) == 50149)
rank = 1
assert(attack(10000, 500) == 49189)
rank, pool, credited = 3, 18825, 0
apply(7, 48066)
attack(2197, 2197)
local unknown, remainder = attack(71335, 41286)
assert(unknown == 0 and remainder == 24658 and credited == 18825)
assert(not d.escudos.target)
pool, credited = 0, 0
apply(8, 48066)
p:RemoveShield("owner", "target", "unit", 48066)
attack(400, 400)
assert(attack(400, 400) == 0 and credited == 400)
print("Absorb tests passed")

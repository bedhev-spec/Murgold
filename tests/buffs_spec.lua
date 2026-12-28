-- The buffs of a farm: looked at every 3 seconds, counted from their end times, never taken from a hidden value. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same = T.C, T.same
local SECRET, NEVER = {}, {}
C.hidden[SECRET] = true

local up, broken = {}, false -- the buffs on the player
local function game()
    C_UnitAuras = { GetBuffDataByIndex = function(unit, i)
        assert(unit == "player")
        if broken then error("restricted") end
        return up[i]
    end }
    C_MountJournal = { GetMountFromSpell = function(id) return id == 458 and 7 or nil end }
end
game()
-- left: seconds until its end; none: a buff without an end.
local function aura(id, left, long) return { spellId = id, duration = left and (long or 3600) or 0, expirationTime = left and C.now + left or 0 } end

local ns
MurgoldDB = nil; T.load(true); ns = T.ns(); C.wait(5)
local function start(...) up = { ... }; ns.Recorder.start(); return ns.Recorder.current() end
-- A look after this many seconds, with these buffs; their "left" counts from that look.
local function after(seconds, ...)
    up = { ... }
    for _, one in ipairs(up) do
        if one ~= SECRET and one.expirationTime ~= 0 then one.expirationTime = one.expirationTime + seconds end
    end
    C.wait(seconds)
end
local function stop()
    C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or")
    ns.Recorder.stop()
    local run = MurgoldDB.runs[#MurgoldDB.runs]
    same(ns.Recorder.current(), nil); same(run.looked, nil, "nothing temporary is kept"); same(#C.reported, 0, tostring(C.reported[1]))
    return run
end
local function text(run)
    if run.buffs == nil then return "none" end
    local list = {}
    for _, one in ipairs(run.buffs) do list[#list + 1] = one.id .. ":" .. one.t end
    if not run.stop then table.sort(list) end -- the order says something only at Stop
    return table.concat(list, " ")
end
local function is(run, expected, why) same(text(run), expected, why) end

-- There at both looks, the same or renewed in time: the whole time. Stop looks a last time.
local run = start(aura(1, 3000)); is(run, "", "looked, nothing counted yet")
after(100, aura(1, 2900)); is(run, "1:100"); after(100, aura(1, 3600)); is(run, "1:200", "renewed")
C.now = C.now + 50; is(stop(), "1:250")
run = start(aura(1, 50, 100)); after(80, aura(1, 70, 100)); is(run, "1:80", "renewed just in time"); stop()
-- There, but it had run out in between: until it ran out, and again from when it came back
run = start(aura(1, 100, 100)); after(300, aura(1, 80, 100)); is(run, "1:120"); stop()
-- Gone: until its end, at most until now. Without an end, when it went is not known
run = start(aura(1, 60, 100), aura(2, 3000), aura(3)); after(100, aura(3)); is(run, "1:60 2:100 3:100"); after(100); is(run, "1:60 2:100 3:100"); stop()
-- Not there before: from when it came; at most from the last look; without an end, from now
run = start(); after(200, aura(1, 3500), aura(2, 3000), aura(3)); is(run, "1:100 2:200"); after(100, aura(1, 3400), aura(2, 2900), aura(3))
is(run, "1:200 2:300 3:100"); stop()
-- Looked, and there was none
start(); after(400); is(stop(), "")

-- A fight hides all of them: the end times bridge it
run = start(aura(1), aura(2, 150, 200)); after(100, SECRET); after(100, SECRET); after(100, aura(1)); is(run, "1:300 2:150"); same(run.looked, 300); is(stop(), "1:300 2:150")
-- Stop in a fight: the buffs of the last look, until now or their end
start(aura(1), aura(2, 150, 200), aura(3, 3000)); after(100, aura(1), aura(2, 50, 200), aura(3, 2900)); after(200, SECRET); is(stop(), "1:300 3:300 2:150")
-- A death takes the buffs: until the look that does not find them
run = start(aura(1, 3000)); after(100, aura(1, 2900)); C.fire("PLAYER_DEAD"); after(20); after(280); is(run, "1:120"); C.fire("PLAYER_UNGHOST"); is(stop(), "1:120")

-- A hidden value, first or later, and an error of the game: the look counts for nothing
for why, hide in pairs({
    ["a hidden aura"] = function() up = { aura(2), SECRET } end,
    ["a hidden first aura"] = function() up = { SECRET, aura(2) } end,
    ["a hidden id"] = function() up = { aura(2), { spellId = SECRET, duration = 0, expirationTime = 0 } } end,
    ["a hidden first id"] = function() up = { { spellId = SECRET, duration = 0, expirationTime = 0 }, aura(2) } end,
    ["a hidden length"] = function() up = { aura(2), { spellId = 3, duration = SECRET, expirationTime = 0 } } end,
    ["a hidden end"] = function() up = { aura(2), { spellId = 3, duration = 0, expirationTime = SECRET } } end,
    ["an error"] = function() broken = true end,
    ["no such call"] = function() C_UnitAuras = nil end,
}) do
    run = start(aura(1)); after(100, aura(1))
    hide(); C.wait(100); is(run, "1:100", why); same(run.looked, 100, why); same(#C.reported, 0, why)
    broken = false; game()
    after(100, aura(1)); is(run, "1:300", why .. ": bridged"); is(stop(), "1:300", why)
end
-- Nobody could ever look: no key, never "without". The farm starts, records and stops all the same
broken = true; run = start(aura(1)); after(400, aura(1)); is(run, "none"); C.fire("PLAYER_LOGOUT"); is(stop(), "none"); broken = false
start(SECRET); after(400, SECRET); is(stop(), "none")
-- Hidden for most of the farm, from its start: looks cover less than half of it
start(SECRET); after(201, aura(1)); after(199, aura(1)); is(stop(), "none", "199 of 400 s")
start(SECRET); after(200, aura(1)); after(200, aura(1)); is(stop(), "1:200", "half is enough")

-- /reload: what was counted is saved; the time until the next look is lost
run = start(aura(1)); after(100, aura(1)); C.now = C.now + 50; C.fire("PLAYER_LOGOUT"); is(run, "1:150", "a look at logout")
C.now = C.now + 30; T.load(false); ns = T.ns(); run = ns.Recorder.current(); is(run, "1:150"); same(run.looked, 150)
after(100, aura(1)); is(run, "1:150", "the first look after it"); after(100, aura(1)); is(run, "1:250"); is(stop(), "1:250")

-- The setting off: nothing is recorded
MurgoldDB.noBuffs = true; run = start(aura(1)); after(100, aura(1)); is(run, "none"); same(run.looked, nil); is(stop(), "none"); MurgoldDB.noBuffs = nil
-- Turned off during a farm: the key goes, at the next look or at Stop
run = start(aura(1)); after(100, aura(1)); MurgoldDB.noBuffs = true; after(3, aura(1)); is(run, "none"); same(run.looked, nil)
-- and on again: counted anew from the next look
MurgoldDB.noBuffs = nil; after(10, aura(1)); is(run, ""); after(200, aura(1)); is(run, "1:200"); is(stop(), "1:200")
start(aura(1)); after(100, aura(1)); MurgoldDB.noBuffs = true; C.now = C.now + 3; is(stop(), "none"); MurgoldDB.noBuffs = nil
-- Turned on in the middle of a farm
MurgoldDB.noBuffs = true; run = start(aura(1)); after(100, aura(1)); MurgoldDB.noBuffs = nil; after(100, aura(1)); after(200, aura(1)); is(run, "1:200"); is(stop(), "1:200")
MurgoldDB.noBuffs = true; start(aura(1)); after(201, aura(1)); MurgoldDB.noBuffs = nil; after(1, aura(1)); after(198, aura(1)); is(stop(), "none", "looked at less than half"); MurgoldDB.noBuffs = nil

-- Two farms in a row: nothing of the first leaks into the second
start(aura(1), aura(2, 3000)); after(400, aura(1), aura(2, 2600)); stop(); C.wait(500)
run = start(aura(1)); is(run, ""); after(400, aura(1)); is(stop(), "1:400")

-- A farm without loot is thrown away: the next one starts from nothing
start(aura(1)); after(100, aura(1)); ns.Recorder.stop(); C.wait(500); run = start(aura(1)); is(run, ""); stop()

-- Left out: under a minute, tracking, the Argent Dawn, mounts
local function all()
    return aura(1, 3000, 59), aura(2, 3000, 60), aura(3), aura(2580), aura(2383), aura(1494), aura(17670), aura(458)
end
start(all()); after(400, all()); is(stop(), "2:400 3:400")
-- Ghost auras
start(aura(8326), aura(20584), aura(3)); after(400, aura(8326), aura(20584), aura(3)); is(stop(), "3:400")
-- The game cannot tell a mount: the buff stays
C_MountJournal = { GetMountFromSpell = function() error("no") end }; start(aura(458)); after(400, aura(458)); is(stop(), "458:400")
C_MountJournal = nil; start(aura(458)); after(400, aura(458)); is(stop(), "458:400"); game()
-- Two auras of one spell are one buff, the longest
start(aura(1, 100), aura(1, 300), aura(1, 200), aura(2), aura(2, 100)); after(400); is(stop(), "1:300")
start(); after(400, aura(1), aura(1)); after(100, aura(1), aura(1)); is(stop(), "1:100")
-- Kept from 5 % of the farm, the longest first, the lower id first among equals, at most 12
start(aura(1, 50), aura(2, 49)); after(1000); is(stop(), "1:50")
local many, expected = {}, {}
for i = 1, 14 do many[i] = aura(200 - i, 100 + 10 * math.ceil(i / 2)) end
start(unpack(many)); after(1000)
is(stop(), "186:170 187:170 188:160 189:160 190:150 191:150 192:140 193:140 194:130 195:130 196:120 197:120")

-- An error while looking or at Stop stays here: the farm is kept, without buffs
run = start(aura(1)); after(100, aura(1)); run.looked = {}; after(100, aura(1)); same(#C.reported, 0)
local n = #MurgoldDB.runs; is(stop(), "none"); same(#MurgoldDB.runs, n + 1)

-- A damaged save. The one reader gives only whole entries
local function read(buffs)
    local list = ns.Buffs.read({ buffs = buffs })
    return text({ buffs = list })
end
same(read(nil), "none", "a farm of 1.0"); same(read("x"), "none"); same(read(3), "none"); same(read({}), "")
same(read({ 5, "x", {}, { id = "a", t = 1 }, { id = 1, t = "1" }, { id = 1, t = -1 }, { id = 0, t = 3 }, { id = 2, t = 0 / 0 }, { id = 3, t = math.huge },
    { id = math.huge, t = 3 }, { id = 4, t = 7 }, { id = 5, t = 0 } }), "4:7 5:0")
local function mended(buffs, looked)
    local farm = { buffs = buffs, looked = looked }
    ns.Run.mend(farm, "Player-1", 1)
    return text(farm), farm.looked
end
for _, bad in ipairs({ "x", -1, 0 / 0, math.huge, {} }) do
    local buffs, looked = mended({ { id = 1, t = 2 } }, bad); same(buffs, "1:2"); same(looked, nil, tostring(bad))
end
same(select(2, mended({}, 7)), 7); same(mended("x", 7), "none"); same(select(2, mended("x", 7)), nil); same(mended(nil, 7), "none"); same(select(2, mended(nil, 7)), nil)
-- Entries that are not whole are dropped by the next look, and no buff lasts longer than the farm
run = start(aura(1)); run.buffs = { "x", { id = 1, t = 99999 }, { id = 7 } }; after(400, aura(1)); is(stop(), "1:400")

-- A farm in progress of 1.0 has no key: looks that cover its second half count, fewer do not
for _, case in ipairs({ { 399, "1:400" }, { 400, "none" } }) do
    run = start(); run.buffs, run.seconds = nil, case[1]; C.fire("PLAYER_LOGOUT"); run.buffs, run.looked = nil, nil
    T.load(false); ns = T.ns(); after(1, aura(1)); after(400, aura(1)); is(stop(), case[2])
end
-- Started by this version, stopped by 1.0, which leaves unknown keys alone: partial buffs go at the next login
local half = { id = 90, start = 1, stop = 2, seconds = 1, buffs = { { id = 1, t = 1 } }, looked = 1 }
local whole = { id = 91, start = 3, stop = 4, seconds = 1, buffs = { { id = 1, t = 1 } } }
MurgoldDB.runs = { half, whole }; T.load(true); ns = T.ns()
same(text(half), "none"); same(half.looked, nil); same(text(whole), "1:1")
-- Also after a single look
run = start(aura(1)); same(run.looked, 0); MurgoldDB.runs = { run }; MurgoldDB.active = {}; run.stop = run.start; T.load(true); ns = T.ns(); same(text(run), "none", "one look only"); same(run.looked, nil)
-- A farm in progress keeps both
start(aura(1)); after(100, aura(1)); C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); run = ns.Recorder.current(); is(run, "1:100"); same(run.looked, 100)
print("ok")

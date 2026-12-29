-- Did a buff make a dungeon faster? Its latest farms with and without each buff. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, farm = T.C, T.same, T.farm
T.load(true)
local ns = T.ns()
local Run, Dungeons = ns.Run, ns.Dungeons

-- A farm of a dungeon that took this long, with these buffs: ids, there for the whole farm, or { id, seconds }. nil: nobody looked.
local made = 0
local function ran(seconds, buffs, more)
    made = made + 1
    local list
    if buffs then
        list = {}
        for i, one in ipairs(buffs) do list[i] = type(one) == "table" and { id = one[1], t = one[2] } or { id = one, t = seconds } end
    end
    local all = { ev = { 60, 1, 0, 100 }, party = { seconds }, buffs = list }
    for key, value in pairs(more or {}) do all[key] = value end
    return farm(made, "ZF", "dungeon", 500 - made, seconds, all)
end
local function times(n, seconds, buffs, more) local list = {}; for i = 1, n do list[i] = ran(seconds, buffs, more) end return list end
-- The saved farms: each argument is a farm or a list of farms.
local function runs(...)
    local list = {}
    for _, part in ipairs({ ... }) do
        for _, one in ipairs(part.seconds and { part } or part) do list[#list + 1] = one end
    end
    MurgoldDB.runs = list; Run.changed(list)
    return list
end
local function of(run) return Dungeons.buffs(Run.spot(run or MurgoldDB.runs[1])) end
-- "id:saved with/without", and "+n" for those that cannot be compared yet.
local function text(run)
    local found = of(run)
    if not found then return "none" end
    local list = {}
    for i, one in ipairs(found) do list[i] = one.id .. ":" .. one.saved .. " " .. one.with.count .. "/" .. one.without.count end
    return table.concat(list, ", ") .. " +" .. found.more
end

runs(); same(Dungeons.buffs("dungeon|alone|ZF"), nil); same(Dungeons.buffs(nil), nil)

-- 3 with and 3 without: the median time of each side, the difference of the minutes, the gold per hour of each
runs(ran(2400, { 1 }), ran(6000, { 1 }), ran(2400, { 1 }), times(3, 3000, {}))
same(text(), "1:10 3/3 +0")
local one = of()[1]; same(one.id, 1); same(one.with.seconds, 2400); same(one.without.seconds, 3000); same(one.with.rate, 150); same(one.without.rate, 120)
-- Fewer than 3 on one side: nothing to compare
runs(times(2, 2400, { 1 })); same(text(), "none")
runs(times(2, 2400, { 1 }), times(3, 3000, {})); same(text(), "none", "2 and 3")
runs(times(3, 2400, { 1 }), times(2, 3000, {})); same(text(), "none", "3 and 2")

-- Consumables with a short buff, by its spell: used at least once against not used. 2459 and 287975 are Swiftness (2379), 250935 is a Spell Burst (1251924), 858 heals
local function drank(n, seconds, ...)
    local items, used, more = {}, {}, nil
    for i, item in ipairs({ ... }) do if type(item) == "table" then more = item else items[i] = { link = T.link(item, "Potion " .. item), vendor = 1 }; used[#used + 1], used[#used + 2] = 60 * i, i end end
    local all = { items = items, used = used }; for key, value in pairs(more or {}) do all[key] = value end
    return times(n, seconds, {}, all)
end
runs(drank(3, 2400, 2459), drank(3, 3000)); same(text(), "2379:10 3/3 +0"); same(of()[1].item.link, T.link(2459, "Potion 2459"))
runs(drank(2, 2400, 2459), drank(1, 2400, 287975), drank(3, 3000)); same(text(), "2379:10 3/3 +0", "two items, one buff"); runs(drank(3, 3000, 2459, 2459, 2459), drank(3, 2400)); same(text(), "2379:-10 3/3 +0", "slower is told too")
runs(drank(3, 2400, 858), drank(3, 3000)); same(text(), "none", "healing is no buff"); runs(drank(2, 2400, 2459), drank(3, 3000)); same(text(), "none", "2 and 3")
runs(drank(3, 2400, 2459), drank(2, 3000), times(1, 3000, {}, { items = {} })); same(text(), "none", "nobody looked at one"); runs(drank(3, 2400, 2459), drank(2, 3000), times(1, 3000, {}, { used = "x" })); same(text(), "none", "a damaged one")
runs(drank(3, 2400, 2459), drank(3, 3000), drank(1, 3000, 250935)); same(text(), "2379:10 3/4 +1", "another one waits")
-- Beside a long buff; and one with a list of buffs too: only its use counts, never the time that was seen
runs(drank(3, 2400, 2459, { buffs = { { id = 1, t = 2400 } } }), drank(3, 3000)); same(text(), "1:10 3/3, 2379:10 3/3 +0")
-- Used just before the start: the farm had it, whatever its list of uses says
local BEFORE = { buffs = { { id = 2379, t = 900 } } }
runs(drank(3, 2400, 2459), drank(3, 3000, BEFORE)); same(text(), "none", "all six had it"); runs(drank(2, 2400, 2459), drank(1, 2400, BEFORE), drank(3, 3000)); same(text(), "2379:10 3/3 +0", "with")
-- Used and seen for the whole farm: one line, not two
runs(drank(3, 2400, 2459, { buffs = { { id = 2379, t = 2400 } } }), drank(3, 3000)); same(text(), "2379:10 3/3 +0", "once"); assert(of()[1].item)
-- Nobody used it in a farm, only before: the spell has a name too. A farm without a list of uses says nothing about a short buff
runs(drank(3, 2400, BEFORE), drank(3, 3000)); same(text(), "2379:10 3/3 +0"); same(of()[1].item, nil)
runs(times(3, 2400, { 2379 }), times(3, 3000, {})); same(text(), "none", "nobody looked at the uses")
-- A full list of buffs may miss a short one taken before the start: such a farm is not "without", but "with" when it was used
local FULL = { buffs = {} }; for i = 1, 12 do FULL.buffs[i] = { id = 100 + i, t = 1 } end
runs(drank(3, 2400, 2459), drank(3, 3000, FULL)); same(of(), nil, "nothing is known of three"); runs(drank(3, 2400, 2459, FULL), drank(3, 3000)); same(of()[1].id, 2379); same(#of(), 1)
-- Farms that have no list of buffs all the same
runs(drank(3, 2400, 2459, { buffs = false }), drank(3, 3000, { buffs = false })); same(text(), "2379:10 3/3 +0")
MurgoldDB.noBuffs = true; same(of(), nil); MurgoldDB.noBuffs = nil

-- A farm that nobody looked at is neither with nor without; a damaged one too
local two = runs(times(3, 2400, { 1 }), times(2, 3000, {}))
runs(two, ran(3000, nil)); same(text(), "none", "no key")
runs(two, ran(3000, nil, { buffs = "x" })); same(text(), "none", "a damaged one")
runs(two, ran(3000, {})); same(text(), "1:10 3/3 +0", "looked, there was none")

-- Half of the farm: with. A second less: without
runs(times(2, 2400, { 1 }), ran(2400, { { 1, 1200 } }), times(3, 3000, {})); same(text(), "1:10 3/3 +0")
runs(times(2, 2400, { 1 }), ran(2400, { { 1, 1199 } }), times(3, 3000, {})); same(text(), "none")
runs(times(3, 2400, { 1 }), ran(2400, { { 1, 1199 } }), times(2, 3000, {})); same(text(), "1:10 3/3 +0")

-- The difference of the minutes on screen; none when the times differ by under 5 %
local function saved(with, without) runs(times(3, with, { 1 }), times(3, without, {})); return of()[1].saved end
same(saved(2280, 2400), 2, "5 %"); same(saved(2340, 2460), 0, "just under 5 %"); same(saved(3000, 2400), -10, "slower"); same(saved(2460, 2400), 0, "slower under 5 %")
same(saved(2909, 3091), 4, "48 and 52 on screen, 182 s apart"); same(saved(2400, 2420), 0)
same(saved(1169, 1171), 0, "19 and 20 on screen, 2 s apart"); same(saved(1171, 1169), 0, "and slower")
same(saved(1140, 1200), 1, "5 % to the second"); same(saved(1141, 1200), 0, "one second less")
same(saved(340, 370), 0, "over 5 %, but 6 and 6 on screen")

-- Most time saved first, slower ones last; equal: the lower id first
runs(times(3, 1800, { 9 }), times(3, 2400, { 5, 3 }), times(3, 3000, { 1 }))
same(text(), "9:15 3/6, 3:0 3/6, 5:0 3/6, 1:-15 3/6 +0")

-- Buffs seen with and without that cannot be compared yet: not one that is always there, nor one never there for half
runs(ran(2400, { 1, 2, 3, { 4, 130 } }), times(2, 2400, { 1, 3 }), times(2, 3000, { 3 }), ran(3000, { 3, 2 }))
same(text(), "1:10 3/3 +1")

-- A full list was cut: a buff that is not on it is unknown in that farm, when its shortest one was there for half
local function full(seconds, shortest)
    local list = {}
    for id = 101, 111 do list[#list + 1] = id end
    list[#list + 1] = { 112, shortest }
    return ran(seconds, list)
end
local base = runs(times(3, 2400, { 1 }), times(2, 3000, {}))
local function without(last)
    runs(base, last)
    for _, line in ipairs(of() or {}) do if line.id == 1 then return line.without.count end end
end
same(without(full(3000, 1500)), nil, "unknown"); same(without(full(3000, 1499)), 3, "a shorter one was kept: it was not there for half")
local eleven = {}; for i = 1, 11 do eleven[i] = 100 + i end
same(without(ran(3000, eleven)), 3, "11 are not a cut list")
-- and a buff that the full list has is still told
runs(full(2400, 2400), full(2400, 2400), full(2400, 2400), times(3, 3000, {})); same(of()[1].id, 101); same(of()[1].with.count, 3)

-- Alone and in a group are kept apart
local GROUP = { party = { 60, 60, 0, 0, 3000 } }
runs(times(3, 2400, { 1 }), times(3, 3000, {}, GROUP)); same(text(), "none")
runs(times(3, 2400, { 1 }), times(3, 3000, {}), times(3, 3000, { 1 }, GROUP), times(3, 2400, {}, GROUP))
same(text(), "1:10 3/3 +0"); same(text(MurgoldDB.runs[7]), "1:-10 3/3 +0")
-- and the wings of one dungeon
local function wing(boss) return { instance = 189, boss = { { t = 1, id = boss } } } end
runs(times(3, 2400, { 1 }, wing(448)), times(3, 3000, {}, wing(447))); same(text(), "none")
runs(times(3, 2400, { 1 }, wing(448)), times(3, 3000, {}, wing(448)), times(3, 3000, { 1 }, wing(447)), times(3, 2400, {}, wing(447)))
same(text(), "1:10 3/3 +0"); same(text(MurgoldDB.runs[7]), "1:-10 3/3 +0")

-- Only the 20 latest that make the usual gold; one without the key is not replaced by an older one. The last made is the latest.
local function latest(others, ...)
    local list = { ran(2400, { 1 }) } -- the oldest
    for _ = 1, others do list[#list + 1] = ran(3000, {}) end
    for _ = 1, 2 do list[#list + 1] = ran(2400, { 1 }) end
    for _, more in ipairs({ ... }) do list[#list + 1] = ran(more[1], more[2]) end
    runs(list)
    return text(list[1])
end
same(latest(17), "1:10 3/17 +0", "20 farms")
same(latest(18), "none", "the 21st is not counted")
same(latest(17, { 3000 }), "none", "not replaced")
same(latest(17, { 240, {} }), "1:10 3/17 +0", "a short farm takes no place among the 20")

-- Gold per hour at the kind of price that farms are compared at
local ITEM = { ev = { 600, 1, 1, 1 } }
runs(times(3, 2400, { 1 }, ITEM), times(3, 3000, {}, ITEM)); same(of()[1].with.rate, 142500); same(of()[1].without.rate, 114000)
MurgoldDB.prices = "tsm"; C.wait(1); same(of()[1].with.rate, 1500); same(of()[1].without.rate, 1200); MurgoldDB.prices = nil; C.wait(1); same(of()[1].with.rate, 142500)

-- The setting: off, nothing to compare, also without any change in a farm
MurgoldDB.noBuffs = true; same(of(), nil); MurgoldDB.noBuffs = nil; same(text(), "1:10 3/3 +0")
-- Kept until a farm changes: a new one, then a deletion
local kept = of(); same(of(), kept)
local live = { guid = "Player-9" }; MurgoldDB.active[live.guid] = live; Run.changed(live); same(of(), kept, "a loot of the farm in progress adds nothing up again"); MurgoldDB.active[live.guid] = nil
local new = ran(2400, { 1 }); table.insert(MurgoldDB.runs, new); Run.changed(new); same(text(), "1:10 4/3 +0")
ns.Farms.delete(new); same(text(), "1:10 3/3 +0")
print("ok")

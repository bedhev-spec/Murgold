-- The dungeons farmed: figures, lines, order, and what a change in a farm does. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, farm = T.C, T.same, T.farm
T.load(true)
local ns = T.ns()
local Run, Dungeons = ns.Run, ns.Dungeons
-- A farm of a dungeon that gave this gold in this time; the ones made later are newer.
local made = 0
local function gave(place, gold, minutes, more)
    made = made + 1
    local all = { ev = { 60, 1, 0, gold }, party = { minutes * 60 } }; for key, value in pairs(more or {}) do all[key] = value end
    return farm(made, place, "dungeon", 500 - made, minutes * 60, all)
end
local GROUP = { party = { 60, 60, 0, 0, 3000 } }
local function lines(sort) local names = {}; for i, one in ipairs(Dungeons.list(sort)) do names[i] = one.place .. (one.grouped and "+" or "") end return table.concat(names, " ") end
local function runs(list) MurgoldDB.runs = list; Run.changed(list) end
local function only() return Dungeons.list("rate")[1] end

runs({}); same(#Dungeons.list("rate"), 0)

-- The figures of 1, 2, 3 and 4 farms: medians, and the mean by time
runs({ gave("ZF", 100, 60) }); local one = only(); same(one.usual.rate, 100); same(one.usual.ah, 100); same(one.usual.seconds, 3600); same(one.usual.count, 1); same(one.few, true)
runs({ gave("ZF", 100, 60), gave("ZF", 300, 30) }); one = only(); same(one.usual.rate, 350); same(one.usual.ah, 200); same(one.usual.seconds, 2700); same(one.usual.mean, 400 / 5400 * 3600); same(one.few, true)
runs({ gave("ZF", 100, 60), gave("ZF", 90000, 60), gave("ZF", 300, 60) }); one = only(); same(one.usual.rate, 300, "one lucky farm does not move it"); same(one.usual.mean, 90400 / 3); same(one.few, false)
runs({ gave("ZF", 100, 60), gave("ZF", 200, 60), gave("ZF", 400, 60), gave("ZF", 90000, 60) }); same(only().usual.rate, 300)
-- The vendor gold has its own median
runs({ farm(1, "ZF", "dungeon", 9, 3600) }); same(only().usual.vendor, T.VENDOR); same(only().usual.ah, T.AH)

-- Too short, or without auction prices: listed, not counted
runs({ gave("ZF", 100, 60), gave("ZF", 900, 4), gave("ZF", 900, 60, { noAH = true }), gave("ZF", 700, 5) }); one = only(); same(#one.farms, 4); same(#one.counted, 2); same(one.usual.count, 2); same(one.few, true); same(one.farms[1], MurgoldDB.runs[4], "the newest first"); same(one.counted[2], MurgoldDB.runs[1])
runs({ gave("ZF", 900, 4) }); one = only(); same(one.usual, nil); same(one.few, true); same(one.people, 0)

-- Only the 20 latest that count make the figures
local many = { gave("ZF", 90000, 60) }; for i = 2, 21 do many[i] = gave("ZF", i <= 11 and 100 or 200, 60) end
runs(many); one = only(); same(#one.farms, 21); same(one.usual.count, 20); same(one.usual.rate, 150); same(one.usual.mean, 150)
-- The usual gold of a farm there now is the same amount
same(Run.usual(MurgoldDB.runs, farm(99, "ZF", "dungeon", 0, 3600)), 150)

-- Alone and in a group are two lines; the open world is none
runs({ gave("ZF", 100, 60), gave("ZF", 200, 60, GROUP), farm(50, "ZF", "world", 1, 3600), gave("Uldaman", 300, 60) }); same(lines("rate"), "Uldaman ZF+ ZF"); assert(Dungeons.get(Run.spot(MurgoldDB.runs[1])) ~= Dungeons.get(Run.spot(MurgoldDB.runs[2]))); same(Dungeons.get("dungeon|alone|Rien"), nil)

-- Orders. Few farms after the others, no amount last; by number of farms they are like the others; ties always the same way
local list = {}
for i = 1, 3 do list[#list + 1] = gave("Long", 500, 120); list[#list + 1] = gave("Court", 300, 30); list[#list + 1] = gave("B", 300, 30) end
for _ = 1, 4 do list[#list + 1] = gave("Vide", 900, 2) end; list[#list + 1] = gave("Peu", 90000, 60)
runs(list); same(lines("rate"), "B Court Long Peu Vide"); same(lines("ah"), "Long B Court Peu Vide"); same(lines("count"), "Vide B Court Long Peu")

-- Farms of two characters among those that make the figures
runs({ gave("ZF", 100, 60), gave("ZF", 100, 60, { guid = "Player-2" }), gave("ZF", 100, 60) }); same(only().people, 2)
many[1].guid = "Player-2"; runs(many); same(only().people, 1, "the old one makes no figure")

-- Kept until a farm changes: an item at the vendor price, a deletion, a farm that ends. The farm in progress is not there.
runs({ farm(1, "ZF", "dungeon", 9, 3600), farm(2, "ZF", "dungeon", 8, 3600) }); same(only().usual.ah, T.AH)
local totals, reads = Run.totals, 0; Run.totals = function(...) reads = reads + 1; return totals(...) end
only(); Dungeons.list("ah"); Dungeons.list("count"); same(reads, 0, "another order adds nothing up again"); Run.totals = totals
for _, run in ipairs(MurgoldDB.runs) do Run.swap(run, run.items[1]) end; same(only().usual.ah, T.VENDOR)
ns.Farms.delete(MurgoldDB.runs[1]); same(#only().farms, 1); ns.Farms.delete(MurgoldDB.runs[1]); same(only(), nil)
T.world.kind, T.world.name, T.world.id = "party", "Uldaman", 70; C.wait(5); SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); Run.add(run, 1, Run.source(run, 8127), 0, 500); same(only(), nil)
C.wait(600); SlashCmdList.MURGOLD("rec"); same(only().place, "Uldaman"); same(only().farms[1], run); same(only().usual.ah, 500)

print("ok")

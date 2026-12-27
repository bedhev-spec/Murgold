-- What a farm found: what each boss left. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm = T.C, T.same, T.has, T.farm
T.load(true)
local ns = T.ns()

-- The names of the creatures, as another addon may list them: in English
MurgoldDB.npc = { [7272] = "Zombie", [600] = "Taskmaster" }
ForeverDungeonJournalDB = { runLogNames = { [3975] = "Herod", [4543] = "Scalps" } }
local TRASH, HEROD, OTHER, CHEST = 1, 2, 3, 4
-- looted: how many corpses of the trash, of Herod and of the other one. The coin of each event is its gold.
local function run(boss, looted, ev)
    return farm(1, "Monastère", "dungeon", 9, 3600, { boss = boss, ev = ev, from = { { npc = 7272, looted = looted[1] }, { npc = 3975, looted = looted[2] }, { npc = 4543, looted = looted[3] }, { kind = "gather" } } })
end
local function gold(...)
    local out = {}
    for index, boss in ipairs(ns.Finds.bosses(run(...))) do out[index] = boss.from and tostring(boss.vendor) or "-" end
    return table.concat(out, " ")
end
local function herod(t, name) return { t = t, id = 448, name = name } end

-- "Hérode" is "Herod" in the list: his corpse is the first one opened after the kill
same(gold({ herod(500, "Hérode") }, { 9, 1, 0 }, { 10, TRASH, 0, 5, 512, HEROD, 0, 70, 520, TRASH, 0, 6 }), "70")
same(gold({ herod(500) }, { 9, 1, 0 }, { 10, TRASH, 0, 5, 512, HEROD, 0, 70 }), "70", "the game hides his name")
-- From 2 seconds before to 90 seconds after
for at, found in pairs({ [497] = "-", [498] = "70", [590] = "70", [591] = "-" }) do same(gold({ herod(500, "Hérode") }, { 0, 1, 0 }, { at, HEROD, 0, 70 }), found, at) end
-- Not a creature opened more often than the boss died, nor one opened before, nor a chest
same(gold({ herod(500, "Hérode") }, { 2, 0, 0 }, { 510, TRASH, 0, 5, 530, TRASH, 0, 5 }), "-"); same(gold({ herod(500, "Hérode") }, { 1, 0, 0 }, { 10, TRASH, 0, 5, 510, TRASH, 0, 5 }), "-"); same(gold({ herod(500, "Hérode") }, { 0, 0, 0 }, { 510, CHEST, 0, 5 }), "-")
-- The first of two that could be his
same(gold({ herod(500, "Hérode") }, { 0, 1, 1 }, { 510, OTHER, 0, 8, 520, HEROD, 0, 70 }), "8"); same(gold({ herod(500, "Hérode") }, { 0, 1, 1 }, { 510, HEROD, 0, 70, 520, OTHER, 0, 8 }), "70")
-- Killed twice: each kill has its own loot, also while the second corpse is still closed
same(gold({ herod(500, "Hérode"), herod(1500, "Hérode") }, { 0, 2, 0 }, { 510, HEROD, 0, 70, 1499, HEROD, 0, 9 }), "70 9"); same(gold({ herod(500, "Hérode"), herod(1500, "Hérode") }, { 0, 1, 0 }, { 510, HEROD, 0, 70 }), "70 0")
-- A name that is the same is sure, at any time, and that corpse is no one else's
MurgoldDB.npc[4543] = "Chef"
same(gold({ { t = 495, id = 1 }, { t = 500, id = 2, name = "Chef" } }, { 0, 1, 1 }, { 501, OTHER, 0, 8, 503, HEROD, 0, 70, 900, OTHER, 0, 1 }), "70 9")
MurgoldDB.npc[3975] = "Chef"; same(gold({ { t = 500, id = 2, name = "Chef" } }, { 0, 1, 1 }, { 501, OTHER, 0, 8, 503, HEROD, 0, 70 }), "78", "two creatures of his name"); MurgoldDB.npc[3975] = nil
-- Two bosses without a known name: a corpse belongs to one
same(gold({ { t = 495, id = 1 }, { t = 500, id = 2 } }, { 0, 1, 0 }, { 503, HEROD, 0, 70 }), "70 -")

-- Its items: the best first, coin too, without what only came out of a container
local list = ns.Finds.bosses(run({ herod(500, "Hérode") }, { 0, 1, 0 }, { 510, HEROD, 0, 400, 510, HEROD, 2, 1, 511, HEROD, 1, 1, 512, HEROD, 2, 1, 513, HEROD, 3, 1, 514, HEROD, 3, -1 }))[1]
same(#list.items, 3); same(list.items[1].index, 1); same(list.items[1].ah, 95000); same(list.items[2].index .. "x" .. list.items[2].count, "2x2"); same(list.items[3].index, 0); same(list.ah, 95000 + 1400 + 400); same(list.vendor, 1000 + 1400 + 400)

-- On the screen: his gold beside his name as the game wrote it
MurgoldDB.runs = { run({ herod(500, "Hérode") }, { 9, 1, 0 }, { 10, TRASH, 0, 5, 512, HEROD, 0, 7000 }) }
ns.open(); C.press("Tous les farms"); C.press("Monastère"); C.press("Boss"); assert(has("Hérode") and has("70s") and not has("—"))

print("ok")

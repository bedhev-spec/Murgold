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
    for index, boss in ipairs(ns.Finds.bosses(run(...))) do out[index] = boss.from and tostring(boss.ah) or "-" end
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
same(#list.items, 3); same(list.items[1].index, 1); same(list.items[1].ah, 95000); same(list.items[2].index .. "x" .. list.items[2].count, "2x2"); same(list.items[3].index, 0); same(list.ah, 95000 + 1400 + 400)

-- Two encounters with one name: the corpse belongs to one of them, and its gold is there once
do
    local one = run({ herod(500, "Herod"), { t = 600, id = 9999, name = "Herod" } }, { 1, 1, 0 }, { 505, HEROD, 0, 400, 610, HEROD, 0, 30, 800, TRASH, 0, 50 }); ns.Run.changed(one); same(ns.Run.totals(one).ah, 480)
    local sum = 0; for _, from in ipairs(ns.Finds.sources(one)) do sum = sum + from.ah end; same(sum, 480, "the sources")
    local rows, rest = ns.Finds.story(one, 1); sum = rest; for _, row in ipairs(rows) do sum = sum + row.ah end; same(sum, 480); assert(rest >= 0, "the rest: " .. rest)
    one = run({ herod(500, "Herod"), { t = 600, id = 9999, name = "Herod" } }, { 1, 1, 0 }, { 505, HEROD, 0, 400, 620, TRASH, 0, 70 }); ns.Run.changed(one); local bosses = ns.Finds.bosses(one); same(bosses[1].ah, 400); same(bosses[2].ah, 0, "the corpse of another creature is not his")
end
-- Who gave the gold, the best first: a boss killed twice is one line with all he left, enemies after their gold, what was gathered is not there
MurgoldDB.npc[4543] = nil
local function who(...)
    local out = {}
    for index, one in ipairs(ns.Finds.sources(run(...))) do out[index] = (one.boss and "*" or "") .. (one.name or "?") .. " x" .. one.kills .. " " .. one.ah .. " " .. #one.items .. " " .. (one.npc or "-") end
    return table.concat(out, ", ")
end
same(who({ herod(500, "Hérode"), herod(1500, "Hérode") }, { 9, 2, 1 }, { 10, TRASH, 0, 50, 510, HEROD, 0, 7, 510, CHEST, 0, 900, 600, OTHER, 0, 20, 1510, HEROD, 0, 8, 1511, HEROD, 2, 1 }), "*Hérode x2 715 2 3975, Zombie x9 50 0 7272, Scalps x1 20 0 4543")
same(who({ herod(500, "Hérode") }, { 2, 0, 0 }, { 10, TRASH, 0, 50 }), "Zombie x2 50 0 7272, *Hérode x1 0 0 -", "a boss without loot is there too"); same(who({}, { 0, 0, 0 }, { 10, CHEST, 0, 900 }), "")
MurgoldDB.npc[4543] = "Chef"; same(who({ { t = 500, id = 2, name = "Chef" } }, { 0, 1, 1 }, { 501, OTHER, 0, 8, 503, TRASH, 0, 4 }), "*Chef x1 8 1 4543, Zombie x0 4 0 7272")

-- What a creature of his name gave before him (a pocket picked, a guard) is not lost: another line, and the lines add up to the farm
do
    local function chief(t) return { t = t, id = 2, name = "Chef" } end
    same(who({ chief(500) }, { 0, 0, 3 }, { 10, OTHER, 0, 40, 20, OTHER, 0, 60, 510, OTHER, 0, 7 }), "Chef x2 100 0 4543, *Chef x1 7 1 4543")
    same(who({ chief(500) }, { 0, 0, 0 }, { 497, OTHER, 0, 40, 510, OTHER, 0, 7 }), "Chef x0 40 0 4543, *Chef x1 7 1 4543", "a pocket has no corpse")
    local first, again = run({ chief(500), chief(1500) }, { 1, 0, 3 }, { 10, OTHER, 0, 40, 20, TRASH, 0, 5, 510, OTHER, 0, 7, 1510, OTHER, 0, 8 }), run({ chief(500) }, { 0, 0, 2 }, { 10, OTHER, 0, 1, 510, OTHER, 0, 2 })
    local sum = 0; for _, one in ipairs(ns.Finds.sources(first)) do sum = sum + one.ah end; same(sum, ns.Run.totals(first).ah)
    local _, both = ns.Finds.together({ first, again }); same(#both, 3, "in several farms too"); same(both[1].ah .. " " .. both[1].kills .. " " .. tostring(both[1].boss), "41 2 nil"); same(both[2].ah .. " " .. both[2].kills .. " " .. tostring(both[2].boss), "17 3 true")
end

-- Killed twice: his best three of both kills, the same item once
do
    local boss = ns.Finds.sources(run({ herod(500, "Hérode"), herod(1500, "Hérode") }, { 0, 2, 0 }, { 510, HEROD, 2, 1, 511, HEROD, 3, 1, 1510, HEROD, 1, 1, 1511, HEROD, 2, 2 }))[1]
    same(#boss.items, 3); same(boss.items[1].index, 1); same(boss.items[2].index .. "x" .. boss.items[2].count, "2x3"); same(boss.items[2].ah, 2100); same(boss.ah, 95000 + 2100 + 50)
    -- In the story what he left is not told again as a find of its own, from his first kill on
    local rows, rest = ns.Finds.story(run({ herod(500, "Hérode"), herod(1500, "Hérode") }, { 0, 2, 0 }, { 510, HEROD, 1, 1, 1510, HEROD, 2, 1 }), 9); same(#rows, 2); same(rows[1].t .. " " .. rows[1].ah, "500 95000"); same(rows[2].t .. " " .. rows[2].ah, "1500 700"); same(rest, 0)
    -- His hide was gathered: it is in that part only
    local info = C_Item.GetItemInfoInstant; C_Item.GetItemInfoInstant = function(link) return 1, "", "", "", 1, link:find("Dent", 1, true) and 7 or 2, 6 end
    local beast = run({ herod(500, "Hérode") }, { 0, 1, 0 }, { 510, HEROD, 2, 1, 511, HEROD, 3, 1 }); same(ns.Finds.sources(beast)[1].ah, 50); same(ns.Finds.bosses(beast)[1].ah, 50); same((ns.Gathered.split(beast)).ah, 700); local rows, rest = ns.Finds.story(beast, 9); same(#rows, 2, "the hide is a find of its own"); same(rows[2].ah, 700); same(rest, 0); C_Item.GetItemInfoInstant = info
end

-- A rare is told like a boss, once, with all its corpses gave and from its first loot; without its hide, and not when it was the boss
MurgoldDB.rare[7272] = true
do
    local ev = { 10, TRASH, 0, 5, 20, TRASH, 1, 1, 510, HEROD, 0, 7, 900, TRASH, 2, 1, 950, OTHER, 0, 3 }
    local list = ns.Finds.bosses(run({ herod(500, "Hérode") }, { 2, 1, 1 }, ev)); same(#list, 2); local rare = list[2]; same(rare.rare, true); same(rare.name, "Zombie"); same(rare.t, 10); same(rare.kills, 2); same(rare.ah, 5 + 95000 + 700); same(#rare.items, 3); same(list[1].rare, nil)
    same(who({ herod(500, "Hérode") }, { 2, 1, 1 }, ev), "*Zombie x2 95705 3 7272, *Hérode x1 7 1 3975, Chef x1 3 0 4543"); same(ns.Finds.sources(run({}, { 2, 1, 1 }, ev))[1].rare, true)
    local rows, rest = ns.Finds.story(run({ herod(500, "Hérode") }, { 2, 1, 1 }, ev), 9); same(#rows, 2, "its items are not told again"); same(rows[1].boss.rare, true); same(rows[2].boss.name, "Hérode"); same(rest, 3)
    MurgoldDB.rare[4543] = true; same(who({}, { 2, 1, 1 }, ev), "*Zombie x2 95705 3 7272, Herod x1 7 0 3975, *Chef x1 3 1 4543", "two rares are two lines"); MurgoldDB.rare[4543] = nil
    local one = run({}, { 1, 0, 0 }, { 10, TRASH, 1, 1 }); local _, both = ns.Finds.together({ one, one }); same(#both, 1); same(both[1].rare, true); same(both[1].kills, 2)
    same(#ns.Finds.bosses(run({}, { 1, 0, 0 }, { 10, HEROD, 0, 1 })), 0, "nothing noted for it"); MurgoldDB.rare[3975] = true; same(#ns.Finds.bosses(run({ herod(500, "Hérode") }, { 0, 1, 0 }, { 510, HEROD, 0, 7 })), 1, "the boss")
    -- On both pages: the silver dragon and the word, the gold one for the boss
    MurgoldDB.rare[3975] = nil; local farm_ = run({ herod(500, "Hérode") }, { 2, 1, 1 }, ev); MurgoldDB.runs = { farm_ }; ns.open(); ns.State.farm(farm_)
    local function dragons() local out = {}; C.each(function(w) if w.kind == "Texture" and w.atlas and w.atlas:find("icon%-elite") and w.sub ~= 9 then out[#out + 1] = { C.box(w)[2], w.atlas:match("%a+$") } end end, MurgoldWindow); table.sort(out, function(a, b) return a[1] < b[1] end); for i, one in ipairs(out) do out[i] = one[2] end return table.concat(out, " ") end
    C.press("Résumé"); assert(C.line("Zombie rare") and not C.line("Hérode rare")); same(dragons(), "gold silver gold", "the graph, then the story"); C.press("Butin"); assert(C.line("Zombie rare × 2") and not C.line("Hérode rare")); same(dragons(), "silver gold")
    -- A rare alone, in the open world: told in order too, and it takes the place of one find
    local alone = run({}, { 1, 0, 0 }, { 10, TRASH, 0, 5 }); alone.kind = "world"; MurgoldDB.runs = { alone }; ns.Run.changed(alone); ns.State.farm(alone); C.press("Résumé"); assert(C.find("Rares et meilleurs objets") and C.line("Zombie rare") and not C.find("Meilleures trouvailles")); same(dragons(), "silver")
    MurgoldDB.rare[7272] = nil; ns.Window.draw(); assert(C.find("Meilleures trouvailles") and not C.find("Rares et meilleurs objets")); MurgoldDB.rare[7272] = true; C.escape()
end
MurgoldDB.rare[7272] = nil

-- On the page: at most ten lines, but every boss. His loot is on the line, his name opens his page
do
    local boss, from, ev = {}, {}, {}
    for i = 1, 14 do from[i] = { npc = 100 + i, looted = 1 }; MurgoldDB.npc[100 + i] = "Bête " .. i .. "."; for _, v in ipairs({ 5, i, 0, 100 - i }) do ev[#ev + 1] = v end end
    for i = 1, 3 do boss[i] = { t = 500 * i, id = i, name = "Chef " .. i .. "." }; from[14 + i] = { npc = 200 + i, looted = 1 }; for _, v in ipairs(i < 3 and { 500 * i + 5, 14 + i, 2, 1 } or {}) do ev[#ev + 1] = v end end
    local one = farm(1, "Ici", "dungeon", 9, 3600, { boss = boss, from = from, ev = ev }); MurgoldDB.runs = { one }; ns.open(); ns.State.farm(one); C.press("Butin")
    local beasts, chiefs = 0, 0; for _, text in ipairs(C.texts(MurgoldWindow)) do if text:find("^Bête") then beasts = beasts + 1 elseif text:find("^Chef") then chiefs = chiefs + 1 end end
    same(beasts, 7); same(chiefs, 3); assert(has("Bête 7%.") and not has("Bête 8%.") and T.at("Chef 1%.")[2] < T.at("Chef 3%.")[2]); assert(T.at("Qui a rapporté")[2] < T.at("Chef 1%.")[2] and T.at("Chef 3%.")[2] < T.at("Tout le butin")[2])
    C.move(C.find("Chef 3%.")); same(T.tooltip(), "Aucun butin noté pour ce boss."); C.move(C.find("Chef 1%.")); same(T.tooltip(), nil)
    C.press("Chef 1%."); same(ns.State.page, "mobs"); same(ns.State.mob, 201); C.escape()
end

-- Two creatures of his name: both pages open the one looted first after a kill
MurgoldDB.npc[3975], MurgoldDB.npc[4543] = "Chef", "Chef"
for _, first in ipairs({ HEROD, OTHER }) do
    MurgoldDB.runs = { run({ { t = 500, id = 2, name = "Chef" } }, { 0, 1, 1 }, { 501, first, 0, 8, 503, HEROD + OTHER - first, 0, 70 }) }; ns.Run.changed(MurgoldDB.runs[1])
    for _, tab in ipairs({ "Résumé", "Butin" }) do ns.open(); ns.State.farm(MurgoldDB.runs[1]); C.press(tab); C.press("Chef"); same(ns.State.mob, first == HEROD and 3975 or 4543, tab); C.escape() end
end
do
    local function chief(t) return { t = t, id = 2, name = "Chef" } end
    local function creatures(...)
        local list, out = run(...), {}
        for index, boss in ipairs(ns.Finds.bosses(list)) do out[index] = boss.npc or "-" end
        for _, one in ipairs(ns.Finds.sources(list)) do if one.boss then out[#out + 1] = one.npc or "-" end end
        return table.concat(out, " ")
    end
    same(creatures({ chief(500) }, { 0, 1, 1 }, { 5, HEROD, 0, 8, 510, OTHER, 0, 70 }), "4543 4543", "a guard of his name, looted before the kill")
    same(creatures({ chief(500) }, { 0, 2, 1 }, { 5, HEROD, 0, 8, 510, OTHER, 0, 70, 520, HEROD, 0, 8 }), "4543 4543", "and another one after it")
    same(creatures({ chief(500), chief(900) }, { 0, 1, 1 }, { 5, HEROD, 0, 8, 510, OTHER, 0, 70 }), "4543 4543 4543", "nothing from the second kill")
    same(creatures({ chief(500), chief(900) }, { 0, 1, 1 }, { 5, HEROD, 0, 8, 910, OTHER, 0, 70 }), "4543 4543 4543", "nothing from the first kill")
    same(creatures({ chief(500), chief(900) }, { 0, 1, 2 }, { 510, OTHER, 0, 70, 905, HEROD, 0, 8, 910, OTHER, 0, 70 }), "4543 4543 4543", "a guard before him at the second kill")
    same(creatures({ chief(500) }, { 0, 1, 1 }, { 5, OTHER, 0, 8 }), "3975 3975", "nothing from him: the first source of his name")
    same(who({ chief(500) }, { 0, 1, 1 }, { 5, HEROD, 0, 40, 510, OTHER, 0, 7 }), "Chef x1 40 0 3975, *Chef x1 7 1 4543", "the line of the guard opens the guard")
    same(who({ chief(500) }, { 0, 2, 1 }, { 5, HEROD, 0, 40, 510, OTHER, 0, 7, 600, HEROD, 0, 1 }), "Chef x2 40 0 3975, *Chef x1 8 1 4543", "also when a guard is looted again after him")
    local older, newer = run({ chief(500) }, { 0, 0, 1 }, { 510, OTHER, 0, 70 }), run({ chief(500) }, { 0, 1, 0 }, { 5, HEROD, 0, 8 })
    local function chosen(...)
        local _, sources = ns.Finds.together({ ... })
        for _, one in ipairs(sources) do if one.boss then return one.npc end end
    end
    same(chosen(newer, older), 4543, "several farms: the creature that left something"); same(chosen(older, newer), 4543)
    same(chosen(run({ chief(500) }, { 0, 1, 0 }, { 510, HEROD, 0, 70 }), older), 3975, "both left something: the newest farm")
    local hidden = run({ { t = 500, id = 2 } }, { 0, 0, 0 }, {})
    same(chosen(hidden, newer), 3975, "his name hidden and nothing opened in the newest farm"); same(chosen(newer, hidden), 3975, "or in an older one")
end
MurgoldDB.npc[3975], MurgoldDB.npc[4543] = nil, nil
-- The name of each creature is read once, however many bosses there are
local read, asked = ns.Read.npcName, 0; ns.Read.npcName = function(...) asked = asked + 1; return read(...) end
gold({ herod(500, "Hérode"), herod(900, "Hérode"), herod(1500, "Hérode") }, { 9, 1, 0 }, { 512, HEROD, 0, 70 }); same(asked, 3); ns.Read.npcName = read

-- On the screen: his gold beside his name as the game wrote it
MurgoldDB.runs = { run({ herod(500, "Hérode") }, { 9, 1, 0 }, { 10, TRASH, 0, 5, 512, HEROD, 0, 7000 }) }
ns.open(); C.press("Tous les farms"); C.press("Monastère"); C.press("Butin"); assert(has("Hérode") and has("70s") and not has("—"))

print("ok")

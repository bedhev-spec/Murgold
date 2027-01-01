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
runs({ gave("ZF", 100, 60) }); local one = only(); same(one.usual.rate, 100); same(one.usual.gold, 100); same(one.usual.seconds, 3600); same(one.usual.count, 1); same(one.few, true)
runs({ gave("ZF", 100, 60), gave("ZF", 300, 30) }); one = only(); same(one.usual.rate, 350); same(one.usual.gold, 200); same(one.usual.seconds, 2700); same(one.usual.mean, 400 / 5400 * 3600); same(one.few, true)
runs({ gave("ZF", 100, 60), gave("ZF", 90000, 60), gave("ZF", 300, 60) }); one = only(); same(one.usual.rate, 300, "one lucky farm does not move it"); same(one.usual.mean, 90400 / 3); same(one.few, false)
runs({ gave("ZF", 100, 60), gave("ZF", 200, 60), gave("ZF", 400, 60), gave("ZF", 90000, 60) }); same(only().usual.rate, 300)
-- The vendor gold has its own median
runs({ farm(1, "ZF", "dungeon", 9, 3600) }); same(only().usual.vendor, T.VENDOR); same(only().usual.gold, T.AH)

-- Too short, or without auction prices: listed, not counted
runs({ gave("ZF", 100, 60), gave("ZF", 900, 4), gave("ZF", 900, 60, { noAH = true }), gave("ZF", 700, 5) }); one = only(); same(#one.farms, 4); same(#one.counted, 2); same(one.usual.count, 2); same(one.few, true); same(one.farms[1], MurgoldDB.runs[4], "the newest first"); same(one.counted[2], MurgoldDB.runs[1])
runs({ gave("ZF", 900, 4) }); one = only(); same(one.usual, nil); same(one.few, true); same(one.people, 0)

-- Only the 20 latest that count make the figures
local many = { gave("ZF", 90000, 60) }; for i = 2, 21 do many[i] = gave("ZF", i <= 11 and 100 or 200, 60) end
runs(many); one = only(); same(#one.farms, 21); same(one.usual.count, 20); same(one.usual.rate, 150); same(one.usual.mean, 150)
-- The usual gold of a farm there now is the same amount
same(Run.usual(MurgoldDB.runs, farm(99, "ZF", "dungeon", 0, 3600), "ah"), 150)

-- Alone and in a group are two lines; the open world is none
runs({ gave("ZF", 100, 60), gave("ZF", 200, 60, GROUP), farm(50, "ZF", "world", 1, 3600), gave("Uldaman", 300, 60) }); same(lines("rate"), "Uldaman ZF+ ZF"); assert(Dungeons.get(Run.spot(MurgoldDB.runs[1])) ~= Dungeons.get(Run.spot(MurgoldDB.runs[2]))); same(Dungeons.get("dungeon|alone|Rien"), nil)

-- Orders. Few farms after the others, no amount last; by number of farms they are like the others; ties always the same way
local list = {}
for i = 1, 3 do list[#list + 1] = gave("Long", 500, 120); list[#list + 1] = gave("Court", 300, 30); list[#list + 1] = gave("B", 300, 30) end
for _ = 1, 4 do list[#list + 1] = gave("Vide", 900, 2) end; list[#list + 1] = gave("Peu", 90000, 60)
runs(list); same(lines("rate"), "B Court Long Peu Vide"); same(lines("gold"), "Long B Court Peu Vide"); same(lines("count"), "Vide B Court Long Peu")

-- Farms of two characters among those that make the figures
runs({ gave("ZF", 100, 60), gave("ZF", 100, 60, { guid = "Player-2" }), gave("ZF", 100, 60) }); same(only().people, 2)
many[1].guid = "Player-2"; runs(many); same(only().people, 1, "the old one makes no figure")

-- Kept until a farm changes: an item at the vendor price, a deletion, a farm that ends. The farm in progress is not there.
runs({ farm(1, "ZF", "dungeon", 9, 3600), farm(2, "ZF", "dungeon", 8, 3600) }); same(only().usual.gold, T.AH)
local totals, reads = Run.totals, 0; Run.totals = function(...) reads = reads + 1; return totals(...) end
only(); Dungeons.list("gold"); Dungeons.list("count"); same(reads, 0, "another order adds nothing up again"); Run.totals = totals
for _, run in ipairs(MurgoldDB.runs) do Run.swap(run, run.items[1]) end; same(only().usual.gold, T.VENDOR)
ns.Farms.delete(MurgoldDB.runs[1]); same(#only().farms, 1); ns.Farms.delete(MurgoldDB.runs[1]); same(only(), nil)
T.world.kind, T.world.name, T.world.id = "party", "Uldaman", 70; C.wait(5); SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); Run.add(run, 1, Run.source(run, 8127), 0, 500); same(only(), nil)
C.wait(600); SlashCmdList.MURGOLD("rec"); same(only().place, "Uldaman"); same(only().farms[1], run); same(only().usual.gold, 500)

-- The page. Nothing yet, then one line for each, the best gold per hour first, and the detail of the first one
T.world.kind = "none"; local has, at, tooltip, State = T.has, T.at, T.tooltip, ns.State
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local function listed() local names = {}; C.each(function(w) if w.kind == "Button" and w.cells then names[#names + 1] = w.name.text end end) return table.concat(names, " ") end
local function small() local list = {}; C.each(function(w) if w.kind == "Button" and C.box(w)[3] == 27 then list[#list + 1] = w end end) return list end
runs({}); ns.open("places"); assert(has("Donjons") and has("Aucun donjon%. Termine un farm dans un donjon pour le voir ici%.") and not has("Résumé")); C.press("HV par farm"); C.press("HV par heure")
list = {}; for i = 1, 25 do list[i] = gave("Mara", 1000 + i, 60) end; list[26] = gave("Mara", 900, 4); list[27] = gave("Mara", 900, 60, { noAH = true })
for i = 1, 3 do list[#list + 1] = gave("Mara", 5000, 60, GROUP); list[#list + 1] = farm(60 + i, "Tanaris", "world", 3, 3600) end; list[#list + 1] = gave("Peu", 90000, 62); list[#list + 1] = gave("Vide", 1, 2)
runs(list); ns.Window.draw(); same(listed(), "Mara Mara Peu Vide"); assert(not has("%d+ farms?")); assert(has("D'après tes 20 derniers farms de chaque donjon%. Taxe HV de 5 %% déduite%."))
assert(has("En groupe · 3 farms") and has("En groupe · 1 h 00 d'habitude") and has("Seul · 1 h 00 d'habitude") and not has("Seul · 1 h 02 d'habitude.*") and has("Seul · trop peu de farms"), table.concat(C.texts(), "\n")); same(#small(), 0, "nothing to delete here")
C.press("Farms"); same(State.placeSort, "count"); same(listed(), "Mara Mara Peu Vide"); local first = Dungeons.list("count")[1]; C.press("Farms"); assert(ns.State.back.placeSort); assert(Dungeons.list("count", true)[4] == first, "the most farms last"); same(Dungeons.list("rate", true)[4].place, "Vide"); same(Dungeons.list("rate", true)[3].place, "Peu"); same(listed(), "Peu Vide Mara Mara"); C.press("Farms"); same(listed(), "Mara Mara Peu Vide"); C.press("Mara"); assert(has("Seul · 27 farms") and has("Depuis le %d.*") and not has("Résumé") and not has("Butin"))
-- What the figures rest on, and why the mean is another amount
assert(has(money(1015)) and C.line("1 h 00 d'habitude") and has("D'habitude, sur tes 20 derniers farms.") and has("En moyenne " .. money(1015) .. " / h, coups de chance compris%.") and has("2 farms non comptés.")); assert(not has("Farms de .*"))
C.move(C.find("D'habitude, sur tes 20 derniers farms.")); assert(tooltip():find("^Médiane")); C.move(C.find("En moyenne .*")); assert(tooltip():find("^Tout l'or")); C.move(C.find("2 farms non comptés.")); assert(tooltip():find("^Moins de 5 minutes")); C.move(1, 1)
-- The latest farms, those that do not count with a dash; a click opens the farm, on its page of the list; the menu comes back to the dungeon
local rows = 0; for _, text in ipairs(C.texts()) do if text:find("^%d.* · 1 h 00$") or text:find("^%d.* · 4 min$") then rows = rows + 1 end end; same(rows, 20); assert(has("—"))
State.tab = "loot"; C.press(".* · 4 min"); same(State.page, "all"); same(State.run, list[26]); same(State.tab, "sum"); assert(has("%d sur 6") and has("Donjon · 4 min · .*"), table.concat(C.texts(), "\n")); local lit = 0; C.each(function(w) if w.cells and w.on then lit = lit + 1; assert(w.name.text == "Mara") end end); same(lit, 1)
C.press("Donjons"); assert(has("Seul · 27 farms"))
-- From a farm to its dungeon, whatever the order of the list
C.press("Tous les farms"); State.set("run", list[28]); same(#small(), 2); local gate; for _, b in ipairs(small()) do if b.icon and C.box(b)[1] < C.box(small()[1])[1] + 1 and (not gate or C.box(b)[1] < C.box(gate)[1]) then gate = b end end
local box = C.box(gate); C.move(box[1] + 9, box[2] + 9); same(tooltip(), "Tous tes farms ici"); C.click(box[1] + 9, box[2] + 9); same(State.page, "places"); assert(has("En groupe · 3 farms"))
C.press("Tous les farms"); State.set("run", list[29]); same(#small(), 1, "not for the open world")
-- Few farms, none that counts, two characters
C.press("Donjons"); C.press("Peu"); assert(has("1 farm : trop peu pour comparer.") and not has("En moyenne.*") and has("Seul · 1 farm")); C.press("Vide"); assert(has("Il faut un farm de 5 min ou plus, avec un addon de prix.") and has("1 farm non compté.") and not has(".*trop peu pour comparer%."))
list[28].guid = "Player-2"; Run.changed(list[28]); State.set("place", "dungeon|group|Mara"); assert(has("Farms de 2 personnages, mélangés."), table.concat(C.texts(), "\n"))
-- The chosen dungeon loses its last farm: the first line takes its place
C.press("Peu"); ns.Farms.delete(list[#list - 1]); C.press("HV par heure"); assert(has("En groupe · 3 farms")); same(listed(), "Mara Mara Vide")
-- A loot of the farm in progress moves nothing here; its own card has the way to the dungeon only once a farm there is finished
T.world.kind, T.world.name = "party", "Neuf"; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); same(State.page, "places", "the page stays"); State.farm((ns.Recorder.current())); same(State.page, "all"); same(#small(), 0)
C.press("Donjons"); State.set("place", "dungeon|alone|Mara"); local view; C.each(function(w) if w.kind == "ScrollFrame" then view = w end end); C.wheel(view, -1); local before = view.offset; assert(before > 0); run = ns.Recorder.current(); Run.add(run, 1, Run.source(run, 8127), 0, 500); C.wait(10); C.wait(10); same(view.offset, before); same(listed(), "Mara Mara Vide")
C.wait(600); SlashCmdList.MURGOLD("rec"); C.wait(3); same(State.page, "places"); same(listed(), "Mara Mara Neuf Vide")
C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); same(State.page, "places"); State.farm((ns.Recorder.current())); same(#small(), 1, "a farm there is finished"); SlashCmdList.MURGOLD("rec"); C.wait(3)
-- The card of the farm in progress looks for its dungeon without adding the others up, after each loot
do
    local get, asked = Dungeons.get, 0; Dungeons.get = function(...) asked = asked + 1; return get(...) end
    SlashCmdList.MURGOLD("rec"); C.wait(3); run = ns.Recorder.current(); State.farm(run); same(#small(), 1); asked = 0
    Run.add(run, 1, Run.source(run, 8127), 0, 500); C.wait(10); same(#small(), 1); same(asked, 0); Dungeons.get = get; SlashCmdList.MURGOLD("rec"); C.wait(3)
end
-- More dungeons than a page: from a farm, the list turns to the line
list = {}; for i = 1, 12 do list[i] = gave("Lieu" .. i, 1000 - i, 60) end; runs(list); C.press("Tous les farms"); State.set("run", list[12]); State.set("place", Run.spot(list[12])); assert(has("3 sur 3") and has("Lieu12"))
-- Back to the page: the list shows the chosen one again
local function chosen() local name; C.each(function(w) if w.kind == "Button" and w.cells and w.on then name = w.name.text end end) return name end
C.press("Tous les farms"); C.press("Donjons"); assert(has("3 sur 3")); same(chosen(), "Lieu12"); State.set("page", "opts"); State.set("page", "places"); same(chosen(), "Lieu12")
-- A farm that began first and ended last: the page says since then
list[12].start = list[12].start - 40 * 86400; list[1].place = "Lieu12"; MurgoldDB.runs = { list[1], list[12] }; Run.changed(list[12]); ns.Window.draw(); assert(has("Depuis le " .. ns.Text.date(list[12].start)), table.concat(C.texts(), "\n"))
MurgoldDB.runs = { list[12], list[1] }; Run.changed(list[1]); ns.Window.draw(); assert(has("Depuis le " .. ns.Text.date(list[12].start)), "the first one of two")

-- Scarlet Monastery: one name for four dungeons. Its last boss tells which; none, or two of them, are the other farms.
do
    local NAME = "Monastère écarlate"
    local function wing(gold, ...) local bosses = {}; for i, id in ipairs({ ... }) do bosses[i] = { t = i, id = id, name = ({ [447] = "Doan", [448] = "Hérode", [1] = "Un autre" })[id] } end return gave(NAME, gold, 60, { instance = 189, boss = bosses }) end
    list = { wing(100, 448), wing(200, 1, 448), wing(300, 448, 448), wing(9000, 447), wing(5000), wing(6000, 447, 448), wing(7000, 1), wing(800, 450), gave(NAME, 50, 60), gave("ZF", 10, 60, { instance = 209, boss = { { t = 1, id = 600, name = "Ukorz" } } }) }
    runs(list); local by = {}; for _, one in ipairs(Dungeons.list("rate")) do by[one.place] = #one.farms end
    same(by[NAME .. ", Hérode"], 3); same(by[NAME .. ", Doan"], 1); same(by[NAME .. ", autres farms"], 3); same(by[NAME .. ", boss inconnu"], 1); same(by[NAME], 1, "the game hid the dungeon"); same(by.ZF, 1); same(#Dungeons.list("rate"), 6)
    -- "Habituel ici" of a farm there now is the amount of its line; the way from the farm leads to it
    local function others(run) return #ns.Farms.others(run) > 0 end -- the way to its line
    local now = wing(1, 448); now.start = C.clock + C.now; same(Run.usual(MurgoldDB.runs, now, "ah"), 200); same(Dungeons.get(Run.spot(now)).usual.rate, 200); now.party = GROUP.party; assert(not others(now), "never in a group"); now.party = { 3600 }; assert(others(now) and not others(farm(99, "Ailleurs", "dungeon", 0, 3600)))
    -- Before its last boss, a farm in progress is of no wing yet
    now.boss, now.stop = {}, nil; same(Run.usual(MurgoldDB.runs, now, "ah"), nil); assert(not others(now)); now.boss = { { t = 1, id = 448 } }; same(Run.usual(MurgoldDB.runs, now, "ah"), 200); assert(others(now))
    now.boss, now.stop = {}, now.start + 3600; assert(Run.usual(MurgoldDB.runs, now, "ah") and others(now), "a finished one is one of the others")
    -- The game hid the name of the boss in the newest farm only
    list[3].boss[1].name, list[3].boss[2].name = nil, nil; Run.changed(list[3]); same(Dungeons.get(Run.spot(list[3])).place, NAME .. ", Hérode")
    ns.Window.draw(); State.set("run", list[2]); State.set("place", Run.spot(list[2])); assert(has(NAME .. ", Hérode") and has("Seul · 3 farms"))
end

print("ok")

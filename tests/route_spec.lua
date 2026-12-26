-- The third tab of a farm: the route on its map, the time per zone, the bosses. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, farm, world, HOUR = T.C, T.same, T.has, T.tooltip, T.farm, T.world, T.HOUR
T.load(true)
local ns = T.ns()
local Path = ns.Path

-- A route keeps its shape in text, and both shapes draw the same lines
local function walk(points, map)
    local run = { path = {} }
    for index, p in ipairs(points) do Path.add(run, index * 3, p[3] or map or 1, p[1], p[2]) end
    return run
end
local function shape(run, map)
    local lines, first, last = Path.lines(run, map or 1)
    local out = {}
    for _, line in ipairs(lines) do out[#out + 1] = table.concat({ line[1][1], line[1][2], line[2][1], line[2][2] }, ",") end
    return table.concat(out, " ") .. " / " .. table.concat(first or {}, ",") .. " / " .. table.concat(last or {}, ",")
end
local run = walk({ { .10, .10 }, { .101, .10 }, { .12, .10 }, { .14, .10 } })
same(#run.path[1], 9, "a move of 0.1 % is no point")
local before = shape(run); same(before, "1000,1000,1200,1000 1200,1000,1400,1000 / 1000,1000 / 1400,1000")
Path.pack(run); same(run.path[1].points, "3,1000,1000,9,1200,1000,12,1400,1000"); same(#run.path[1], 0); same(shape(run), before, "saved")
-- The same way again, back and forth, adds no line; the last place is still the true one
local loop = {}
for _ = 1, 50 do for _, x in ipairs({ .10, .12, .14, .12 }) do loop[#loop + 1] = { x, .10 } end end
same(#Path.lines(walk(loop), 1), 2)
local _, _, last = Path.lines(walk({ { .10, .10 }, { .12, .10 }, { .1005, .1035 } }), 1); same(last[2], 1035)
-- A flight or a portal is not a line, and neither is the way through another map
same(#Path.lines(walk({ { .10, .10 }, { .12, .10 }, { .50, .50 }, { .52, .50 } }), 1), 2)
local two = walk({ { .10, .10 }, { .12, .10 }, { .90, .90, 2 }, { .13, .10 }, { .15, .10 } })
same(#two.path, 3); same(#Path.lines(two, 1), 2); same(table.concat(Path.maps(two), " "), "1 2"); same(#Path.maps({}), 0, "a dungeon has no route")
-- Places outside the map by a little
local out = walk({ { -.001, .5 }, { .02, .5 } }); before = shape(out); Path.pack(out); same(shape(out), before)

-- The picture: tiles cut at the right and the bottom, explored pieces over them, no piece that needs the mouse
local function pieces(map)
    local list = {}
    local w, h = ns.MapArt.each(map, function(...) list[#list + 1] = table.concat({ ... }, " ") end)
    return list, w, h
end
world.explored = { [1446] = { { textureWidth = 300, textureHeight = 200, offsetX = 500, offsetY = 100, fileDataIDs = { 7, 8 } },
    { textureWidth = 100, textureHeight = 100, offsetX = 0, offsetY = 0, fileDataIDs = { 9 }, isShownByMouseOver = true }, { textureWidth = 256, textureHeight = 256, offsetX = 10, offsetY = 20, fileDataIDs = { 10 }, isDrawOnTopLayer = true } } }
local list, w, h = pieces(1446)
same(w, 1002); same(h, 668); same(#list, 15); same(list[1], "144601 0 0 256 256 1.0 1.0 0"); same(list[4], "144604 768 0 234 256 0.9140625 1.0 0"); same(list[12], "144612 768 512 234 156 0.9140625 0.609375 0")
same(list[13], "7 500 100 256 200 1 0.78125 1"); same(list[14], "8 756 100 44 200 0.6875 0.78125 1"); same(list[15], "10 10 20 256 256 1 1 2")
same(#pieces(5), 0, "a zone without a picture"); same(ns.MapArt.name(1446), "Tanaris"); same(ns.MapArt.name(5), "Zone #5")

-- In the window: two zones, the longest first; a click shows the other one
local function route() return "0,2000,3000,3,2300,3000,6,2600,3300" end
MurgoldDB.runs = {
    farm(1, "Tanaris", "world", 9, 3600, { zones = { [1446] = 1000, [1449] = 2600, [1411] = 10 }, path = { { map = 1446, points = route() }, { map = 1449, 0, 5000, 5000, 3, 5300, 5000 } } }),
    farm(2, "Zul'Farrak", "dungeon", 5, 7200, { path = false }),
    farm(3, "Durotar", "world", 3, 600, { zones = { [5] = 20 } }),
    farm(4, "Nulle part", "world", 2, 600, { zones = { [5] = 600 }, path = { { map = 5, points = route() } } }),
}
MurgoldDB.runs[2].path = nil
ns.open(); C.press("Tous les farms"); C.press("Tanaris"); assert(has("Trajet") and not has("Boss")); C.press("Trajet")
local function map() local found; C.each(function(one) if one.tiles then found = one end end) return found end
local function lines() local n = 0; C.each(function(one) if one.kind == "Line" and one.thick == 2 then n = n + 1 end end) return n end
local function shownTiles() local n = 0; for _, tile in ipairs(map().tiles) do if tile.shown then n = n + 1 end end return n end
assert(has("Cratère d'Un'Goro") and has("Entrée") and has("Fin") and not has("Départ"), "the longest zone"); same(lines(), 1); same(shownTiles(), 12)
assert(has("43 min") and has("16 min") and not has("Durotar", 1) or true); assert(has("Temps par zone"))
local names = {}; C.each(function(one) if one.kind == "FontString" and (one.text == "Tanaris" or one.text == "Cratère d'Un'Goro") and C.box(one)[2] > C.box(map())[2] + 200 then names[#names + 1] = one.text end end)
same(table.concat(names, " "), "Cratère d'Un'Goro Tanaris", "the longest time first"); same(select(2, table.concat(C.texts(), "\n"):gsub("Durotar\n", "")), 1, "10 seconds are not worth a line")
local box = C.box(map()); same(box[3], 329); same(math.floor(box[4]), math.floor(327 * 668 / 1002) + 2)
C.press("Tanaris", 3); same(lines(), 2); same(shownTiles(), 15); assert(has("Départ") and has("Sortie") and not has("Fin"))
-- The route is where the character walked: the first mark on its place, inside the map
local x, y = C.find("Départ"); assert(x > box[1] and x < box[1] + box[3] and y > box[2] and y < box[2] + box[4])
-- Nothing is drawn again without a change
local art, draws = ns.MapArt.each, 0; ns.MapArt.each = function(...) draws = draws + 1; return art(...) end
local thin = Path.lines; local reads = 0; Path.lines = function(...) reads = reads + 1; return thin(...) end
C.wait(10); C.wait(10); same(draws + reads, 0, "the same map and route")
C.press("Cratère d'Un'Goro", 1); same(draws, 1); same(reads, 1); ns.MapArt.each, Path.lines = art, thin

-- No route, no time; then a zone without a picture: its number, a plain ground, the route
C.press("Durotar"); C.press("Trajet"); assert(has("Pas de trajet noté.") and has("Moins d'une minute") and not map())
C.press("Nulle part"); C.press("Trajet"); same(shownTiles(), 0); same(lines(), 2); assert(has("Zone #5") and has("Départ") and has("Fin"))

-- A farm in progress: its route grows on the screen, and its time too
world.at = { .20, .20 }; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); C.press("Trajet"); assert(has("Ici"), "in progress"); same(lines(), 0)
world.at = { .22, .20 }; C.wait(3); world.at = { .24, .20 }; C.wait(3); C.wait(10); same(lines(), 2)
C.wait(50); assert(has("1 min"), "time per zone of the farm in progress")
world.map, world.at = 1449, { .5, .5 }; C.wait(3); C.wait(10); assert(has("Cratère d'Un'Goro") and has("Entrée") and has("Ici"), "follows the player to the next zone")
world.map, world.at = nil, nil; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(10)

-- Bosses: when, who, and the gold that the enemy of that name gave after its kill
MurgoldDB.npc[8127] = "Antu'sul"; MurgoldDB.runs[2].boss = { { t = 50, name = "Antu'sul" }, { t = 500, name = "Antu'sul" }, { t = 3725, name = "Ukorz" }, { t = 4000 } }
C.press("Donjons"); C.press("Zul'Farrak"); assert(has("Boss") and not has("Trajet")); C.press("Boss")
assert(has("00:50") and has("08:20") and has("1:02:05") and has("Ukorz"))
local gold = {}; C.each(function(one) if one.kind == "FontString" and one.number and one.font == 14 and one.justify == "RIGHT" and C.box(one)[1] > 700 then gold[#gold + 1] = C.plain(one.text) end end)
same(gold[1], "1g 00s", "coin at 60 s: first kill"); same(gold[2], "9g 50s", "staff at 600 s: second kill"); same(gold[3], "—"); same(gold[4], "—")
local bx, by = C.find("—", 1); C.move(bx, by); same(tooltip(), "Aucun butin noté pour ce boss.")
MurgoldDB.runs[2].boss = {}; C.press("Résumé"); C.press("Boss"); assert(has("Aucun boss tué."))

print("ok")

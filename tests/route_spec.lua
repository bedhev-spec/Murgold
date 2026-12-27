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
local run = walk({ { .10, .10 }, { .111, .10 }, { .12, .10 }, { .14, .10 } })
same(#run.path[1], 9, "a move of 1.1 % is no point")
local before = shape(run); same(before, "1000,1000,1200,1000 1200,1000,1400,1000 / 1000,1000 / 1400,1000")
Path.pack(run); same(run.path[1].points, "3,1000,1000,9,1200,1000,12,1400,1000"); same(#run.path[1], 0); same(shape(run), before, "saved")
-- The same way again, back and forth, adds no line; the last place is still the true one
local loop = {}
for _ = 1, 50 do for _, x in ipairs({ .10, .12, .14, .12 }) do loop[#loop + 1] = { x, .10 } end end
same(#Path.lines(walk(loop), 1), 2)
local _, _, last = Path.lines(walk({ { .10, .10 }, { .12, .10 }, { .1005, .1035 } }), 1); same(last[2], 1035)
same(#Path.lines(walk({ { .1081, .1081 }, { .1195, .1195 }, { .1081, .1081 } }), 1), 0, "a turn on the spot")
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

-- A zone the game has tiles for but no measures
local layers = C_Map.GetMapArtLayers; C_Map.GetMapArtLayers = function() end; same(#pieces(1446), 0); C_Map.GetMapArtLayers = layers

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
assert(has("43 min") and has("17 min") and has("Temps par zone"))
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

-- Another farm with the same route on the same map is still another farm
local twin = farm(5, "Tanaris 2", "world", 1, 3600, { zones = { [1449] = 50 }, path = { { map = 1446, points = "" }, { map = 1449, 0, 6000, 6000, 3, 6300, 6000 } } })
MurgoldDB.runs[5] = twin; local function start() local found; C.each(function(one) if one.kind == "Line" and one.thick == 2 then found = one.from[3] end end) return math.floor(found) end
local old = start(); C.press("Tous les farms"); C.press("Tanaris 2"); C.press("Trajet"); assert(old ~= start()); MurgoldDB.runs[5] = nil
-- Two zones of one farm with as many lines: each has its own
twin.zones, twin.path = { [1446] = 90, [1449] = 80 }, { { map = 1446, 0, 1000, 1000, 3, 1500, 1000 }, { map = 1449, 0, 6000, 6000, 3, 6300, 6000 } }; MurgoldDB.runs[5] = twin; ns.Run.changed(twin)
C.press("Tous les farms"); C.press("Tanaris 2"); C.press("Trajet"); C.press("Cratère d'Un'Goro"); old = start(); assert(ns.State.zone.run == twin); C.press("Tanaris", 2); assert(old ~= start(), "the lines of the other zone")
C.press("Résumé"); ns.State.delete(); same(ns.State.zone, nil, "a deleted farm is not kept in memory"); assert(MurgoldDB.runs[5] == nil)
-- The word of a place at the right edge is written to its left; the tiles are as small as the map
MurgoldDB.runs[1].path[2] = { map = 1449, 0, 9900, 5000, 3, 9500, 5000 }; C.press("Tanaris"); C.press("Trajet"); local mx, _, mark = C.find("Entrée"); local edge = C.box(map()); assert(mx + mark:GetStringWidth() / 2 < edge[1] + edge[3])
C.press("Tanaris", 3); local low = 0; for _, tile in ipairs(map().tiles) do local b = C.box(tile); low = math.max(low, b[2] + b[4]) end; edge = C.box(map()); assert(low <= edge[2] + edge[4] and low > edge[2] + edge[4] - 3)

-- No route, no time; then a zone without a picture: its number, a plain ground, the route
C.press("Durotar"); C.press("Trajet"); assert(has("Pas de trajet noté.") and has("Moins d'une minute") and not map())
C.press("Nulle part"); C.press("Trajet"); same(shownTiles(), 0); same(lines(), 2); assert(has("Zone #5") and has("Départ") and has("Fin")); same(math.floor(C.box(map())[4]), 220, "3 by 2")

-- A farm in progress: its route grows on the screen, and its time too
world.at = { .20, .20 }; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); C.press("Trajet"); assert(has("Ici"), "in progress"); same(lines(), 0)
world.at = { .22, .20 }; C.wait(3); world.at = { .24, .20 }; C.wait(3); C.wait(10); same(lines(), 2)
C.wait(50); assert(has("1 min"), "time per zone of the farm in progress")
local write, written = ns.Canvas.line, 0; ns.Canvas.line = function(...) written = written + 1; return write(...) end
world.at = { .22, .20 }; C.wait(3); C.wait(10); same(written, 0, "back on the same way: no line is written again"); same(lines(), 2); world.at = { .22, .22 }; C.wait(3); C.wait(10); assert(written > 0); same(lines(), 3); ns.Canvas.line = write
local real, veil, points = IsInInstance, {}, #ns.Recorder.current().path[1]; C.hidden[veil] = true
IsInInstance = function() return veil end; world.at = { .30, .30 }; C.wait(6); same(#ns.Recorder.current().path[1], points, "no point while the game hides where this is"); IsInInstance = real; world.at = { .22, .22 }
world.map, world.at = 1449, { .5, .5 }; C.wait(3); C.wait(10); assert(has("Cratère d'Un'Goro") and has("Entrée") and has("Ici"), "follows the player to the next zone")
local mine = ns.Recorder.current(); ns.Run.add(mine, 1, ns.Run.source(mine, 8127), 0, 5); world.map, world.at = nil, nil; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(10)
same(#MurgoldDB.runs, 5); same(#mine.path[1], 0); assert(mine.path[1].points:find("^%d+,2000,2000,%d+,2200,2000"), "saved as text"); MurgoldDB.runs[5] = nil

-- More zones than fit on a line: they go on below, inside the detail
local many = farm(6, "Voyage", "world", 1, 3600, { zones = {}, path = {} }); for i, id in ipairs({ 1446, 1449, 1411, 5, 6, 7 }) do many.path[i], many.zones[id] = { map = id, points = route() }, 100 * i end
MurgoldDB.runs[#MurgoldDB.runs + 1] = many; C.press("Tous les farms"); C.press("Voyage"); C.press("Trajet"); local rows, wide = {}, C.box(map())
for _, name in ipairs({ "Tanaris", "Cratère d'Un'Goro", "Durotar", "Zone #5", "Zone #6", "Zone #7" }) do local n = 1; while true do local _, _, w = C.find(name, n); if not w then break end; local b = C.box(w); if b[1] >= wide[1] and b[2] < wide[2] and b[2] > wide[2] - 60 then rows[math.floor(b[2])] = true; assert(b[1] + b[3] <= wide[1] + wide[3], name) end; n = n + 1 end end
local lineCount = 0; for _ in pairs(rows) do lineCount = lineCount + 1 end; same(lineCount, 2)
-- An old farm of a dungeon that still has a route shows its bosses
many.kind = "dungeon"; C.press("Résumé"); C.press("Boss"); assert(has("Aucun boss tué.")); table.remove(MurgoldDB.runs)

-- Bosses: when, who, and the gold that the enemy of that name gave after its kill
MurgoldDB.npc[8127] = "Antu'sul"; MurgoldDB.runs[2].boss = { { t = 50, id = 595, name = "Antu'sul" }, { t = 500, id = 595, name = "Antu'sul" }, { t = 3725, id = 600, name = "Ukorz" }, { t = 4000, id = 601 } }
C.press("Tous les farms"); C.press("Zul'Farrak"); assert(has("Boss") and not has("Trajet")); C.press("Boss")
assert(has("00:50") and has("08:20") and has("1:02:05") and has("Ukorz"))
local gold = {}; C.each(function(one) if one.kind == "FontString" and one.number and one.font == 14 and one.justify == "RIGHT" and C.box(one)[1] > 700 then gold[#gold + 1] = C.plain(one.text) end end)
same(gold[1], "1g 00s", "coin at 60 s: first kill"); same(gold[2], "9g 50s", "staff at 600 s: second kill"); same(gold[3], "—"); same(gold[4], "—"); assert(C.find("Boss", 2))
local bx, by = C.find("—", 1); C.move(bx, by); same(tooltip(), "Aucun butin noté pour ce boss.")
MurgoldDB.runs[2].boss = {}; C.press("Résumé"); C.press("Boss"); assert(has("Aucun boss tué."))

print("ok")

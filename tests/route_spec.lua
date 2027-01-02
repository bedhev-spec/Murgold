-- The way of a farm on its map, over its loot: the route, the time per zone, where the gold fell. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, farm, world, HOUR = T.C, T.same, T.has, T.tooltip, T.farm, T.world, T.HOUR
MurgoldDB = { v = 1, theme = "forever" }; T.load(true) -- where only the route is drawn with lines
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

-- A part of the picture: the tiles are cut at each side of it, the others are hidden, and the same tiles are used again
do
    local frame, tiles, made = CreateFrame("Frame", nil, UIParent), {}, 0
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
    local function paint(view, map, width)
        local high = ns.MapArt.paint(frame, tiles, map or 1446, 10, 20, width or 334, 2, function() made = made + 1; return frame:CreateTexture(nil, "BACKGROUND", nil, 1) end, view)
        local list = {}
        for _, tile in ipairs(tiles) do if tile.shown then list[tile.file] = { C.box(tile), tile.coord } end end
        return list, high
    end
    local function near(got, ...) for i, want in ipairs({ ... }) do assert(math.abs(got[i] - want) < 1e-6, table.concat(got, " ")) end end
    local list, high = paint(); near({ high }, 668 / 3); near(list[144601][1], 10, 20, 256 / 3, 256 / 3); near(list[144601][2], 0, 1, 0, 1); near(list[144612][1], 266, 20 + 512 / 3, 78, 52); near(list[144612][2], 0, 234 / 256, 0, 156 / 256); near(list[7][2], 0, 1, 0, .78125)
    -- From 200, 100 to 701, 434 of 1002 by 668: twice as large as before
    list, high = paint({ 200 / 1002, 100 / 668, .5, .5 }); near({ high }, 334 * 2 / 3)
    near(list[144601][1], 10, 20, 56 * 2 / 3, 156 * 2 / 3); near(list[144601][2], 200 / 256, 1, 100 / 256, 1) -- cut at the left and the top
    near(list[144607][1], 10 + 312 * 2 / 3, 20 + 156 * 2 / 3, 189 * 2 / 3, 178 * 2 / 3); near(list[144607][2], 0, 189 / 256, 0, 178 / 256) -- at the right and the bottom
    near(list[7][1], 10 + 300 * 2 / 3, 20, 201 * 2 / 3, 200 * 2 / 3); near(list[7][2], 0, 201 / 256, 0, .78125) -- an explored piece, whose file is taller than it
    near(list[10][1], 10, 20, 66 * 2 / 3, 176 * 2 / 3); near(list[10][2], 190 / 256, 1, 80 / 256, 1)
    for _, file in ipairs({ 8, 144604, 144609, 144612 }) do same(list[file], nil, "outside") end
    same(made, 15); list = paint(); near(list[144612][1], 266, 20 + 512 / 3, 78, 52); near(list[144601][2], 0, 1, 0, 1); same(made, 15, "whole again, with the same tiles")
    list, high = paint(nil, 5); same(next(list), nil); same(high, nil)
end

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
ns.open(); C.press("Tous les farms"); C.press("Tanaris"); assert(not has("Trajet") and not has("Boss"), "two tabs"); C.press("Butin")
local function map() local found; C.each(function(one) if one.tiles then found = one end end) return found end
local function lines() local n = 0; C.each(function(one) if one.kind == "Line" and one.thick == 2 then n = n + 1 end end) return n end
local function shownTiles() local n = 0; for _, tile in ipairs(map().tiles) do if tile.shown then n = n + 1 end end return n end
assert(has("Cratère d'Un'Goro 43 min") and has("Tanaris 17 min") and has("Entrée") and has("Fin") and not has("Départ"), "the longest zone"); same(lines(), 1); same(shownTiles(), 4, "three times closer: the tiles around it")
assert(C.box(map())[2] < T.at("Qui a rapporté")[2], "over the loot"); same(select(2, table.concat(C.texts(), "\n"):gsub("Durotar\n", "")), 1, "a zone without a route has no name here")
local box = C.box(map()); same(box[3], 380); same(math.floor(box[4] + .5), math.floor(378 * 668 / 1002 + .5) + 2)
C.press("Tanaris 17 min"); same(lines(), 2); same(shownTiles(), 5); assert(has("Départ") and has("Sortie") and not has("Fin"))
-- The route is where the character walked: the first mark on its place, inside the map
local x, y = C.find("Départ"); assert(x > box[1] and x < box[1] + box[3] and y > box[2] and y < box[2] + box[4])
-- Nothing is drawn again without a change
local art, draws = ns.MapArt.each, 0; ns.MapArt.each = function(...) draws = draws + 1; return art(...) end
local thin = Path.lines; local reads = 0; Path.lines = function(...) reads = reads + 1; return thin(...) end
C.wait(10); C.wait(10); same(draws + reads, 0, "the same map and route")
C.press("Cratère d'Un'Goro 43 min"); same(draws, 1); same(reads, 1); ns.MapArt.each, Path.lines = art, thin

-- Another farm with the same route on the same map is still another farm
local twin = farm(5, "Tanaris 2", "world", 1, 3600, { zones = { [1449] = 50 }, path = { { map = 1446, points = "" }, { map = 1449, 0, 6000, 6000, 3, 6500, 6000 } } })
MurgoldDB.runs[5] = twin; local function start() local found; C.each(function(one) if one.kind == "Line" and one.thick == 2 then found = one.from[3] end end) return math.floor(found) end
local old = start(); C.press("Tous les farms"); C.press("Tanaris 2"); C.press("Butin"); assert(old ~= start()); MurgoldDB.runs[5] = nil
-- Even when both routes fill the same place with as many lines
do
    local function path(points) return { zones = { [1449] = 50 }, path = { { map = 1449, points = points } } } end
    local a, b = farm(5, "Est", "world", 1, 3600, path("0,5000,5000,9,5400,5000,18,5400,5400")), farm(6, "Sud", "world", 1, 3600, path("0,5000,5000,9,5000,5400,18,5400,5400"))
    local function corner() local flat; C.each(function(w) if w.kind == "Line" and w.thick == 2 and flat == nil then flat = math.abs(w.from[4] - w.till[4]) < .01 end end) return flat end
    MurgoldDB.runs[5], MurgoldDB.runs[6] = a, b; ns.State.farm(a); C.press("Butin"); local east = corner(); ns.State.farm(b); C.press("Butin"); assert(east and not corner())
    -- An error in the middle of a drawing: the farm before is drawn again as a whole
    b.path[1].map, b.zones = 1446, { [1446] = 50 }; ns.Run.changed(b)
    for _, one in ipairs({ { ns.MapArt, "paint" }, { ns.Canvas, "line" }, { ns.Finds, "places" } }) do
        ns.State.farm(a); C.press("Butin"); local real, broken = one[1][one[2]], false; one[1][one[2]] = function(...) real(...); broken = true; error("broken") end
        C.expects = true; pcall(function() ns.State.farm(b); C.press("Butin") end); one[1][one[2]] = real; assert(broken, one[2]); ns.State.farm(a); C.press("Butin"); C.expects = nil
        local edge = {}; C.each(function(w) if w.kind == "Line" and w.thick == 5 then edge[#edge + 1] = w.from[4] - w.till[4] end end); assert(#edge == 2 and math.abs(edge[1]) < .01, one[2]); assert(corner(), one[2]); same(lines(), 2)
        for _, tile in ipairs(map().tiles) do assert(not tile.shown or tile.file > 144900, one[2]) end
    end
    C.reported = {}
    MurgoldDB.runs[5], MurgoldDB.runs[6] = nil, nil
end
-- Two zones of one farm with as many lines: each has its own
twin.zones, twin.path = { [1446] = 90, [1449] = 80 }, { { map = 1446, 0, 1000, 1000, 3, 1500, 1000 }, { map = 1449, 0, 6000, 6000, 3, 6300, 6000 } }; MurgoldDB.runs[5] = twin; ns.Run.changed(twin)
C.press("Tous les farms"); C.press("Tanaris 2"); C.press("Butin"); C.press("Cratère d'Un'Goro 1 min"); old = start(); assert(ns.State.zone.run == twin); C.press("Tanaris 2 min"); assert(old ~= start(), "the lines of the other zone")
C.press("Résumé"); ns.State.delete(); same(ns.State.zone, nil, "a deleted farm is not kept in memory"); assert(MurgoldDB.runs[5] == nil); C.wait(1)
-- The word of a place at the right edge is written to its left; the tiles are as small as the map
MurgoldDB.runs[1].path[2] = { map = 1449, 0, 9900, 5000, 3, 9500, 5000 }; C.press("Tanaris"); C.press("Butin"); local mx, _, mark = C.find("Entrée"); local edge = C.box(map()); assert(mx + mark:GetStringWidth() / 2 < edge[1] + edge[3])
C.press("Tanaris 17 min"); local low = 0; for _, tile in ipairs(map().tiles) do if tile.shown then local b = C.box(tile); low = math.max(low, b[2] + b[4]) end end; edge = C.box(map()); assert(low <= edge[2] + edge[4] and low > edge[2] + edge[4] - 3)

-- No route, no time; then a zone without a picture: its number, a plain ground, the route
C.press("Durotar"); C.press("Butin"); assert(has("Qui a rapporté") and not map(), "the loot alone")
C.press("Nulle part"); C.press("Butin"); same(shownTiles(), 0); same(lines(), 2); assert(not has("Zone #5.*") and has("Départ") and has("Fin")); same(math.floor(C.box(map())[4]), 254, "3 by 2")

local function near(got, want, why) assert(math.abs(got - want) < .02, (why or "") .. ": " .. got .. " instead of " .. want) end
-- The view: all of the route with some room, three times closer at most, inside the zone, on a map up to a square for a tall route
do
    local one = farm(8, "Vue", "world", 1, 3600, { zones = { [1446] = 900, [5] = 800 } }); MurgoldDB.runs[#MurgoldDB.runs + 1] = one
    -- The route on a map: how high the map is, and where it stands in it, { left, top, right, bottom }
    local function look(points, on)
        one.path = { { map = 1446, points = points }, { map = 5, points = points } }; ns.Run.changed(one); ns.State.farm(one); C.press("Butin"); C.press(on or "Tanaris 15 min"); ns.Window.draw()
        local m, box = C.box(map()), { 999, 999, 0, 0 }
        C.each(function(w) if w.kind == "Line" and w.thick == 2 then for _, p in ipairs({ w.from, w.till }) do box[1], box[2], box[3], box[4] = math.min(box[1], p[3]), math.min(box[2], -p[4]), math.max(box[3], p[3]), math.max(box[4], -p[4]) end end end)
        for _, tile in ipairs(map().tiles) do local b = tile.shown and C.box(tile); assert(not b or b[1] >= m[1] + .99 and b[2] >= m[2] + .99 and b[1] + b[3] <= m[1] + m[3] - .99 and b[2] + b[4] <= m[2] + m[4] - .49, "no tile over the edge") end
        return m[4] - 2, unpack(box)
    end
    local high, left, top, right, bottom = look("0,5000,5000,9,5300,5000"); same(high, 252); near(right - left, .03 * 3 * 378, "three times"); near((left + right) / 2, 1 + 378 / 2, "in the middle"); near(top, 1 + 378 / 3, "in the middle")
    -- Tall: the map grows as the route needs, then the zoom falls
    local function walk_(x1, y1, x2, y2) local n, list = math.ceil(math.max(math.abs(x2 - x1), math.abs(y2 - y1)) / 400), {}; for i = 0, n do list[#list + 1] = i * 9 .. "," .. math.floor(x1 + (x2 - x1) * i / n + .5) .. "," .. math.floor(y1 + (y2 - y1) * i / n + .5) end return table.concat(list, ",") end
    high, left, top, right, bottom = look(walk_(5000, 3000, 5000, 6200)); same(high, math.floor(.32 * 3 * (378 * 2 / 3) + 36 + .5)); near(bottom - top, .32 * 3 * (378 * 2 / 3), "still three times"); assert(math.abs(top - 19) < .5 and math.abs(high + 2 - bottom - 19) < .5, "18 at the top and the bottom")
    high, left, top, right, bottom = look(walk_(5000, 2000, 5000, 8000)); same(high, 378, "a square"); near(top, 19, "18 at the top"); near(bottom, 1 + 378 - 18, "and at the bottom")
    high, left, top, right, bottom = look(walk_(2000, 5000, 8000, 5000)); same(high, 252); near(left, 19, "18 at the left"); near(right, 1 + 378 - 18, "and at the right")
    -- At a corner of the zone nothing of the outside shows; over the whole zone the picture is whole
    high, left, top = look("0,100,100,9,400,100"); near(left, 1 + .01 * 3 * 378, "the left edge"); near(top, 1 + .01 * 3 * (378 * 2 / 3), "the top edge"); high, left, top, right, bottom = look("0,9600,9900,9,9900,9900"); near(right, 1 + .99 * 378 * 3 - 2 * 378, "the right edge"); near(bottom, 1 + .99 * (378 * 2 / 3) * 3 - 2 * (378 * 2 / 3), "the bottom edge")
    high, left, top, right, bottom = look(walk_(100, 100, 9900, 9900)); same(high, 252); near(left, 1 + 3.78, "the whole zone"); near(bottom, 1 + .99 * (378 * 2 / 3), "the whole zone"); same(shownTiles(), 15)
    -- A place without a line counts too: gold can be there
    high, left, top, right, bottom = look("0,5000,5000,9,5300,5000,20,5000,9000"); local x, y = C.find("Sortie"); local m = C.box(map()); assert(y > m[2] and y < m[2] + m[4]); same(high, math.floor(.4 * 3 * (378 * 2 / 3) + 36 + .5))
    -- A part of the zone explored later is drawn in the same view
    look("0,5000,5000,9,5300,5000"); local seen, new = table.concat(map().view, " "), { textureWidth = 100, textureHeight = 100, offsetX = 500, offsetY = 300, fileDataIDs = { 77 } }; table.insert(world.explored[1446], new); ns.Window.draw()
    local found; for _, tile in ipairs(map().tiles) do found = found or tile.shown and tile.file == 77 end; assert(found, "explored later"); same(table.concat(map().view, " "), seen); table.remove(world.explored[1446])
    -- A route that ends where it started, and one that goes back up: its farthest places count
    high, left, top, right, bottom = look(walk_(5000, 4000, 5000, 7000) .. "," .. walk_(5000, 7000, 7000, 5000) .. "," .. walk_(7000, 5000, 5000, 4000)); same(high, math.floor(.3 * 3 * (378 * 2 / 3) + 36 + .5)); assert(top > 18 and bottom < high - 16, bottom); near(right - left, .2 * 3 * 378)
    -- A farm that ends while the map of a zone it left is shown
    local m = map(); m:show(one, 1446, "Départ", "Sortie", true); local size = m.view[4]; m:show(one, 1446, "Départ", "Sortie", false); assert(m.view[4] < size)
    -- Without a picture it is the same view on a plain ground
    high, left, top, right, bottom = look(walk_(5000, 2000, 5000, 8000), "Zone #5 13 min"); same(high, 378); near(top, 19, "plain ground"); same(shownTiles(), 0)
    table.remove(MurgoldDB.runs); C.press("Nulle part"); C.press("Butin")
end

-- A farm in progress: its route grows on the screen, and its time too
world.at = { .20, .20 }; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); ns.State.set("run", (ns.Recorder.current())); C.press("Butin"); assert(has("Ici"), "in progress"); same(lines(), 0)
world.at = { .22, .20 }; C.wait(3); world.at = { .24, .20 }; C.wait(3); C.wait(10); same(lines(), 2)
local write, written = ns.Canvas.line, 0; ns.Canvas.line = function(...) written = written + 1; return write(...) end
world.at = { .22, .20 }; C.wait(3); C.wait(10); same(written, 0, "back on the same way: no line is written again"); same(lines(), 2); world.at = { .22, .22 }; C.wait(3); C.wait(10); assert(written > 0); same(lines(), 3); ns.Canvas.line = write
local real, veil, points = IsInInstance, {}, #ns.Recorder.current().path[1]; C.hidden[veil] = true
IsInInstance = function() return veil end; world.at = { .30, .30 }; C.wait(6); same(#ns.Recorder.current().path[1], points, "no point while the game hides where this is"); same(#ns.Recorder.current().path, 1, "nor a dungeon"); IsInInstance = real; world.at = { .22, .22 }
world.map, world.at = 1449, { .5, .5 }; C.wait(3); C.wait(10); assert(has("Tanaris 1 min") and has("Cratère d'Un'Goro") and has("Entrée") and has("Ici"), "follows the player to the next zone")
local mine = ns.Recorder.current(); ns.Run.add(mine, 1, ns.Run.source(mine, 8127), 0, 5); world.map, world.at = nil, nil; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(10)
same(#MurgoldDB.runs, 5); same(#mine.path[1], 0); assert(mine.path[1].points:find("^%d+,2000,2000,%d+,2200,2000"), "saved as text"); MurgoldDB.runs[5] = nil

-- The view of a farm in progress stays while the route is inside, and gets room to grow when it moves. At the end it is the exact one
do
    local function view() return table.concat(map().view, " ") end
    local function to(x, y) world.at = { x, y }; C.wait(3); C.wait(10) end
    world.map, world.at = nil, { .30, .20 }; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); ns.State.set("run", (ns.Recorder.current())); C.press("Butin"); assert(has("Ici")); local first = view(); near(map().view[3], 1 / 3)
    local real, painted = ns.MapArt.paint, 0; ns.MapArt.paint = function(...) painted = painted + 1; return real(...) end
    to(.30, .24); to(.34, .24); to(.38, .24); same(lines(), 3); same(view(), first, "still inside"); same(painted, 0, "a new line does not draw the picture again")
    local moves = 0
    for i = 1, 14 do
        local old = view(); to(.38 + i * .04, .24); if view() ~= old then moves = moves + 1 end
        local v = map().view; local spot = (world.at[1] - v[1]) / v[3] * 327; assert(spot >= 8 and spot <= 327 - 8, "never at the edge: " .. spot)
    end
    assert(moves >= 2 and moves <= 6, moves); same(painted, moves)
    -- Near the edge of the zone there is nothing more to show
    for i = 1, 4 do to(.94 + i * .015, .24) end; first = view(); near(map().view[1] + map().view[3], 1); to(.998, .26); same(view(), first)
    local mine = ns.Recorder.current(); ns.Run.add(mine, 1, ns.Run.source(mine, 8127), 0, 5) -- an empty farm is not kept
    first, painted = map().view[3], 0; world.at = nil; SlashCmdList.MURGOLD("rec"); C.wait(10); ns.State.farm(mine); C.press("Butin"); assert(has("Fin")); same(painted, 1); assert(map().view[3] < first, "closer again"); near(map().view[3], .698 / (1 - 36 / 327)); ns.MapArt.paint = real
    table.remove(MurgoldDB.runs)
end

-- A farm in progress near the corners of the zone, then up and to the left; a second farm and a second zone start with a view of their own
do
    local function view() return table.concat(map().view, " ") end
    local function to(x, y) world.at = { x, y }; C.wait(3); C.wait(10) end
    local function start(x, y) world.map, world.at = 1446, { x, y }; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); ns.State.set("run", (ns.Recorder.current())); C.press("Butin"); near(map().view[3], 1 / 3, "a new view") end
    local function walk(...) for _, at in ipairs({ ... }) do to(at[1], at[2]) end end
    local function stop() world.map, world.at = nil, nil; SlashCmdList.MURGOLD("rec"); C.wait(10) end
    -- Nearly as tall as the zone: its view is as high as the zone, and stays
    start(.25, .01); local tall = {}; for i = 1, 24 do tall[i] = { .25, .01 + i * .04 } end; walk(unpack(tall)); near(map().view[2], 0); near(map().view[4], 1)
    local first = view(); walk({ .25, .985 }, { .25, .999 }); same(view(), first, "a tall route"); stop()
    start(.03, .03); local first = view(); to(.005, .005); same(view(), first, "at the corner"); same(map().view[1] + map().view[2], 0); for i = 1, 11 do to(.005 + i * .04, .005 + i * .04) end; first = view(); assert(map().view[3] > .4); to(.001, .001); same(view(), first, "a longer route at the corner"); stop()
    start(.97, .97); first = view(); to(.995, .995); same(view(), first, "at the other corner")
    for _, by in ipairs({ { 0, -.04 }, { -.04, 0 } }) do
        local moves = 0
        for _ = 1, 12 do
            local old = view(); to(world.at[1] + by[1], world.at[2] + by[2]); if view() ~= old then moves = moves + 1 end
            local v = map().view; assert((world.at[1] - v[1]) / v[3] * 378 >= 8 and (world.at[2] - v[2]) / v[3] * (378 * 2 / 3) >= 8, "never at the edge")
        end
        assert(moves >= 1, moves)
    end
    first = view(); assert(map().view[3] > .68); to(.999, .999); same(view(), first, "a longer route at the other corner"); stop(); start(.60, .60); to(.60, .64); to(.60, .68); stop(); start(.60, .62); near(map().view[2] + map().view[4] / 2, .62, "not the view of the farm before")
    for i = 1, 9 do to(.60, .62 - i * .04) end; assert(map().view[4] / map().view[3] > 1.2, "a tall one")
    world.map, world.at = 1449, { .60, .50 }; C.wait(3); C.wait(10); near(map().view[4], 1 / 3, "the next zone"); near(map().view[2] + map().view[4] / 2, .50, "the next zone")
    -- The zone the player chose keeps its view while the character goes over the border and back; at the end it is the exact one
    C.press("Tanaris %d+ min"); assert(has("Sortie")); first = view(); assert(map().view[4] > .5)
    for _ = 1, 2 do world.map, world.at = 1446, { .60, .30 }; C.wait(3); C.wait(10); assert(has("Ici")); same(view(), first, "over the border"); world.map, world.at = 1449, { .60, .50 }; C.wait(3); C.wait(10); assert(has("Sortie")); same(view(), first, "and back") end
    local mine = ns.Recorder.current(); ns.Run.add(mine, 1, ns.Run.source(mine, 8127), 0, 5); stop(); ns.State.farm(mine); C.press("Butin"); ns.State.set("zone", { run = mine, map = 1446 }); C.wait(10)
    assert(has("Sortie")); near(map().view[4], (.36 * 3 * 218 + 36) / 218 / 3, "the exact one"); table.remove(MurgoldDB.runs)
end

-- More zones than fit on a line: they go on below, inside the detail
local many = farm(6, "Voyage", "world", 1, 3600, { zones = {}, path = {} }); for i, id in ipairs({ 1446, 1449, 1411, 5, 6, 7 }) do many.path[i], many.zones[id] = { map = id, points = route() }, 100 * i end
MurgoldDB.runs[#MurgoldDB.runs + 1] = many; C.press("Tous les farms"); C.press("Voyage"); C.press("Butin"); local rows, wide = {}, C.box(map())
for _, name in ipairs({ "Tanaris", "Cratère d'Un'Goro", "Durotar", "Zone #5", "Zone #6", "Zone #7" }) do local n = 1; while true do local _, _, w = C.find(name .. " %d+ min", n); if not w then break end; local b = C.box(w); if b[1] >= wide[1] and b[2] < wide[2] and b[2] > wide[2] - 60 then rows[math.floor(b[2])] = true; assert(b[1] + b[3] <= wide[1] + wide[3], name) end; n = n + 1 end end
local lineCount = 0; for _ in pairs(rows) do lineCount = lineCount + 1 end; same(lineCount, 2)
-- An old farm of a dungeon that still has a route has no map
many.kind = "dungeon"; ns.Window.draw(); assert(has("Qui a rapporté") and not map()); table.remove(MurgoldDB.runs)

-- Where the character was at a time: the last point before it, the first one before the route starts, nothing without a route
do
    local at = Path.walk({ path = { { map = 1, points = "10,100,200,20,300,400" }, { map = 2, 30, 500, 600 } } })
    local function is(t, ...) same(table.concat({ at(t) }, " "), table.concat({ ... }, " "), t) end
    is(0, 1, 100, 200); is(19, 1, 100, 200); is(20, 1, 300, 400); is(29, 1, 300, 400); is(999, 2, 500, 600); is(20, 1, 300, 400); same(Path.walk({ path = {} })(5), nil); same(Path.walk({})(5), nil)
end

-- A dungeon in the middle of the route: what falls there is on no map, before and after the farm is saved
do
    local one = { path = {} }; Path.leave(one, 1); same(#one.path, 0, "nothing before the first place")
    Path.add(one, 3, 1446, .10, .10); Path.leave(one, 10.5); Path.leave(one, 13); Path.add(one, 60, 1446, .10, .105); Path.add(one, 63, 1449, .5, .5); Path.leave(one, 70)
    for _ = 1, 2 do
        same(#one.path, 5, "one part for each stay"); local maps, latest = Path.maps(one); same(table.concat(maps, " "), "1446 1449"); same(latest, 1449)
        local at = Path.walk(one); for t, map in pairs({ [9] = 1446, [10] = 0, [59] = 0, [60] = 1446, [69] = 1449, [70] = 0 }) do same(at(t), map, t) end
        same(#Path.lines(one, 1446), 0, "no line through the dungeon"); Path.pack(one)
    end
    -- In the game: the farm goes in and comes out
    local inside, real = false, IsInInstance; IsInInstance = function() return inside end
    world.map, world.at = 1446, { .30, .30 }; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); local mine = ns.Recorder.current(); ns.State.set("run", mine); C.press("Butin"); assert(has("Ici"))
    ns.Run.add(mine, select(2, ns.Recorder.current()), ns.Run.source(mine, 8127), 0, 500); inside = true; C.wait(9); C.wait(10); assert(map() and has("Sortie") and not has("Ici"), "the map of the zone it left")
    ns.Run.add(mine, select(2, ns.Recorder.current()), ns.Run.source(mine, 8127), 0, 7000); C.wait(10); same(#ns.Finds.places(mine, 1446), 1); same(select(2, ns.Finds.places(mine, 1446)), 500, "not the gold of the dungeon")
    inside = false; world.at = { .30, .31 }; C.wait(4); C.wait(10); assert(has("Ici")); ns.Run.add(mine, select(2, ns.Recorder.current()), ns.Run.source(mine, 8127), 0, 30); same(select(2, ns.Finds.places(mine, 1446)), 530)
    inside = true; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(10); IsInInstance = real; world.map, world.at = nil, nil
    ns.State.farm(mine); C.press("Butin"); assert(map() and has("Départ") and has("Sortie") and not has("Fin"), "ended in the dungeon"); same(select(2, ns.Finds.places(mine, 1446)), 530, "saved"); table.remove(MurgoldDB.runs)
end

-- A round that ends near where it began, as from a town and back: its two words are at one side of the map, and never over each other or outside
do
    local seed, apart, finds = 7, 0, 0; local function R() seed = (seed * 16807) % 2147483647; return seed / 2147483647 end -- the same rounds in each Lua
    local corners = { { { .3, .303 }, { .6, .303 }, { .6, .75 }, { .3, .75 }, { .3, .3 } }, { { .3, .747 }, { .6, .747 }, { .6, .3 }, { .3, .3 }, { .3, .75 } } } -- it ends in the corner, over or under its beginning
    for round = 1, 62 do
        local run = farm(1, "Tanaris", "world", 3, 3600, { zones = { [1446] = 3600 }, ev = {} }); run.path = {}; local cx, cy, rx, ry, from = .35 + R() * .3, .35 + R() * .3, .08 + R() * .22, .08 + R() * .22, R() * 2 * math.pi
        for i, at in ipairs(corners[round - 60] or {}) do Path.add(run, i * 20, 1446, at[1], at[2]) end
        for i = 0, round <= 60 and 40 or -1 do local a = from + i / 40 * 2 * math.pi; Path.add(run, i * 20, 1446, cx + rx * math.cos(a) + R() * .01, cy + ry * math.sin(a) + R() * .01) end
        local till = round <= 60 and 800 or 100; run.ev = { 20, 1, 1, 1, till - 20, 1, 1, 1, till, 1, 1, 1 } -- finds at both ends, where the words are
        local parent = CreateFrame("Frame", nil, UIParent); parent:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 100, -100); parent:SetSize(400, 800); local one = ns.RouteMap.new(parent); one:SetPoint("TOPLEFT"); one:show(run, 1446, "Départ", "Arrivée", nil)
        local words, box = one.layers[4].pools.text, C.box(one); local a, b = C.box(words[1]), C.box(words[2]); assert(a[1] + a[3] <= b[1] or b[1] + b[3] <= a[1] or math.abs(a[2] - b[2]) >= 14, "round " .. round)
        for _, word in ipairs({ a, b }) do assert(word[1] >= box[1] and word[1] + word[3] <= box[1] + box[3] and word[2] >= box[2] and word[2] + word[4] <= box[2] + box[4], "inside, round " .. round) end
        for _, pin in ipairs(one.layers[4].pools.area) do
            local p = pin.shown and C.box(pin); finds = finds + (p and 1 or 0)
            for _, word in ipairs(p and { a, b } or {}) do assert(p[1] >= word[1] + word[3] or p[1] + p[3] <= word[1] or p[2] >= word[2] + word[4] or p[2] + p[4] <= word[2], "a find over a word, round " .. round) end
        end
        if math.abs(a[2] - b[2]) == 15 then apart = apart + 1 end; parent:Hide()
    end
    assert(apart > 5, "some were moved"); same(finds, 62, "one find on each map")
end

-- The gold on the map: a dot where it fell, the largest for the most; the three best finds beside their place, none over another or over a word
local rich = farm(7, "Riche", "world", 1, 3600, { zones = { [1446] = 300, [1449] = 60 }, path = { { map = 1446, points = "0,5000,5000,100,5100,5000,200,9900,9900,300,2000,2000" }, { map = 1449, points = "400,5000,5000" } },
    items = {}, ev = { 0, 1, 0, 100, 50, 1, 0, 300, 400, 1, 0, 9000 } })
for i = 1, 5 do rich.items[i] = { link = T.link(20 + i, "Trouvaille " .. i), vendor = i * 1000 }; for _, v in ipairs({ i == 5 and 200 or 100, 1, i, 1 }) do rich.ev[#rich.ev + 1] = v end end
rich.items[6] = { link = T.link(30, "Ailleurs"), vendor = 4500 }; for _, v in ipairs({ 450, 1, 6, 1 }) do rich.ev[#rich.ev + 1] = v end
local spots, most, best = ns.Finds.places(rich, 1446); same(#spots, 2); same(spots[1][3], 400 + 10000); same(spots[2][3], 5000); same(most, 10400)
same(#best, 2, "the third one is on the other map"); same(best[1][3].item, rich.items[5]); same(best[2][3].item, rich.items[4]); same(best[1][1] .. " " .. best[1][2], "9900 9900")
MurgoldDB.rare[8127] = true; same(#select(3, ns.Finds.places(rich, 1446)), 2, "what a rare left is on the map too"); MurgoldDB.rare[8127] = nil
-- What was found in a dungeon on the way is on no map, and takes no picture from the others
rich.path[3], rich.path[4] = { map = 0, points = "420,0,0" }, { map = 1449, points = "440,5000,5000" }; rich.items[7] = { link = T.link(31, "Dedans"), vendor = 9999 }; for _, v in ipairs({ 430, 1, 7, 1 }) do rich.ev[#rich.ev + 1] = v end; ns.Run.changed(rich)
same(#select(3, ns.Finds.places(rich, 1446)), 2); same(#select(3, ns.Finds.places(rich, 1449)), 1); rich.path[3], rich.path[4], rich.items[7] = nil, nil, nil; for _ = 1, 4 do table.remove(rich.ev) end; ns.Run.changed(rich)
MurgoldDB.runs[#MurgoldDB.runs + 1] = rich; ns.State.farm(rich); C.press("Butin"); C.press("Tanaris 5 min"); local ground = C.box(map())
-- The map is worked out again after a change of this farm, not after the loot of another one
do
    local real, count = Path.lines, 0; Path.lines = function(...) count = count + 1; return real(...) end
    ns.Run.changed(MurgoldDB.runs[1]); ns.Window.draw(); same(count, 0, "another farm"); ns.Run.changed(rich); ns.Window.draw(); same(count, 1, "this farm"); Path.lines = real
end
local function pins() local list = {}; C.each(function(w) if w.kind == "Texture" and w.sub == 6 and C.box(w)[3] == 22 and C.box(w)[4] == 22 and C.box(w)[2] < ground[2] + ground[4] then list[#list + 1] = C.box(w) end end, map()); return list end
local list = pins(); same(#list, 2); for i, pin in ipairs(list) do
    assert(pin[1] >= ground[1] and pin[2] >= ground[2] and pin[1] + 22 <= ground[1] + ground[3] and pin[2] + 22 <= ground[2] + ground[4], "inside the map"); assert(i == 1 or math.abs(pin[1] - list[1][1]) >= 22 or math.abs(pin[2] - list[1][2]) >= 22)
    for _, word in ipairs({ "Départ", "Sortie" }) do local b = T.at(word); assert(pin[1] >= b[1] + b[3] or pin[1] + 22 <= b[1] or pin[2] >= b[2] + b[4] or pin[2] + 22 <= b[2], word) end
end
C.move(list[1][1] + 11, list[1][2] + 11); same(tooltip(), "[Trouvaille 5] | 03:20 · 50s")
-- A price that changes and a new loot are drawn, without a move
ns.Run.swap(rich, rich.items[1]); local reads = 0; local lines_ = Path.lines; Path.lines = function(...) reads = reads + 1; return lines_(...) end; ns.Window.draw(); same(reads, 1); ns.Window.draw(); same(reads, 1); ns.Run.add(rich, 500, 1, 0, 5); ns.Window.draw(); same(reads, 2); Path.lines = lines_
table.remove(MurgoldDB.runs)

print("ok")

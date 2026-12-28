-- The bar under the list of dungeons: it hides the graph, so twice as many dungeons are there, and brings it back. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, farm = T.C, T.same, T.has, T.at, T.farm
local ns, State
local SHOW, HIDE = "Voir le graphique détaillé", "Masquer"

-- Ten dungeons, three farms in each; the first one gives the most. short: that dungeon has only farms of three minutes.
local function open(short)
    T.load(true); ns = T.ns(); State = ns.State
    local runs = {}
    for i = 1, 10 do for k = 1, 3 do runs[#runs + 1] = farm(#runs + 1, "Donjon " .. string.char(64 + i), "dungeon", 100 - #runs, i == short and 200 or 3600, { ev = { 60, 1, 0, 200000 - i * 10000 } }) end end
    MurgoldDB.runs = runs; ns.Run.changed(runs); ns.open("places"); ns.Window.draw()
end
local function rows() local count = 0; C.each(function(w) if w.kind == "Button" and w.h == 54 then count = count + 1 end end, MurgoldWindow); return count end
local function bar() local label = select(3, C.find(has(SHOW) and SHOW or has("Graphique des farms") and "Graphique des farms" or "Pas encore de graphique", 1, MurgoldWindow)); return label.parent, C.box(label.parent) end
local function press() local _, b = bar(); C.click(b[1] + 200, b[2] + 14) end
local function graph() return has("Farm par farm") end

for _, theme in ipairs({ "modern", "forever" }) do
    MurgoldDB = { v = 1, theme = theme }; C.now = 1000; open()
    -- Shown at first: four dungeons, the bar between them and the graph, with the name of the chosen dungeon
    same(rows(), 4); assert(graph() and has(HIDE) and has("Donjon A · 3 farms") and has("1 sur 3")); same(MurgoldDB.noGraph, nil)
    local _, b = bar(); local last = at("Donjon D"); assert(b[2] > last[2] + 30 and b[2] + b[4] <= at("Farm par farm")[2]); same(b[3], 658)
    -- Hidden: eight, and the bar at the foot beside the pager
    press(); same(MurgoldDB.noGraph, true); same(rows(), 8); assert(not graph() and not has(HIDE) and has(SHOW) and has("Donjon A · 3 farms") and has("1 sur 2")); _, b = bar(); last = at("Donjon H"); assert(b[2] >= last[2] + 34, "below the last line"); assert(b[1] + b[3] < at("‹")[1] - 6, "beside the pager"); same(State.place, ns.Run.spot(MurgoldDB.runs[1]))
    -- Kept after a /reload, and the other pages do not change
    open(); same(rows(), 8); assert(has(SHOW) and not graph()); C.press("Tous les farms"); same(rows(), 7); assert(not has(SHOW)); C.press("Donjons"); assert(has(SHOW))
    -- Back again
    C.wait(1); press(); same(MurgoldDB.noGraph, nil); same(rows(), 4); assert(graph() and has(HIDE)); C.wait(1)
    -- The page is the one of the chosen dungeon, both ways
    State.set("place", ns.Run.spot(MurgoldDB.runs[16])); same(State.at, 2); assert(has("Donjon F · 3 farms")); press(); same(State.at, 1); C.wait(1); press(); same(State.at, 2); assert(has("Donjon F · 3 farms")); C.wait(1)
    -- From a page without it too: the bar names it all the same
    State.set("at", 3); assert(has("Donjon F · 3 farms")); press(); same(State.at, 1); assert(has("Donjon F")); C.wait(1); press(); C.wait(1)
end

-- The second click of a double click, where a dungeon came, chooses none and turns nothing back; a later one does
MurgoldDB = { v = 1 }; C.now = 2000; open(); local _, b = bar(); local x, y = b[1] + 200, b[2] + 14
C.click(x, y); local chosen = State.place; C.click(x, y); same(State.place, chosen); same(MurgoldDB.noGraph, true); C.wait(1); C.click(x, y); assert(State.place ~= chosen, "a click on a dungeon again"); press(); press(); same(MurgoldDB.noGraph, nil, "a double click shows it")

-- What comes fades in, once: the graph, or the lines in its place; not when the page opens, turns or is drawn again
local function arrivals() local n, lines = 0, 0; C.each(function(w) if w.arrival then n = n + w.arrival.plays; if w.kind == "Button" then lines = lines + 1 end end end, MurgoldWindow); return n, lines end
MurgoldDB = { v = 1 }; C.now = 3000; open(); same(arrivals(), 0); press(); local n, lines = arrivals(); same(n, 4); same(lines, 4); ns.Window.draw(); State.set("at", 2); State.set("at", 1); C.press("Ennemis"); C.press("Donjons"); same(arrivals(), 4); C.wait(1); press(); C.each(function(w) if w.arrival and w.kind == "Frame" then same(w.arrival.plays, 1); n = "graph" end end, MurgoldWindow); same(n, "graph")
open(); same(arrivals(), 0)

-- A dungeon whose farms are too short: shown, it says so and still hides; hidden, the bar says so and takes no click. Another dungeon brings it back.
MurgoldDB = { v = 1 }; C.now = 4000; open(2); State.set("place", ns.Run.spot(MurgoldDB.runs[4])); assert(has("Pas encore de graphique pour ce donjon%.") and has("Donjon B · 3 farms") and has(HIDE)); press(); C.wait(1)
assert(has("Pas encore de graphique") and not has(SHOW) and has("Donjon B · 3 farms")); local button = bar(); same(button.enabled, false); press(); same(MurgoldDB.noGraph, true); State.set("place", ns.Run.spot(MurgoldDB.runs[1])); assert(has(SHOW)); same(button.enabled, true); press(); assert(graph()); C.wait(1)

-- Nothing found, or no dungeon at all: no bar and no graph, shown or hidden
for _, hidden in ipairs({ false, true }) do
    MurgoldDB.noGraph = hidden or nil; State.search("places", "xyz"); assert(has("Aucun donjon trouvé%.") and not graph() and not has(SHOW) and not has(HIDE)); State.search("places", ""); same(has(SHOW), hidden); same(graph(), not hidden)
    local runs = MurgoldDB.runs; MurgoldDB.runs = {}; ns.Run.changed({}); ns.Window.draw(); assert(has("Aucun donjon%. Termine.*") and not graph() and not has(SHOW) and not has(HIDE)); MurgoldDB.runs = runs; ns.Run.changed({}); ns.Window.draw()
end
-- An error in the bar: the graph of the dungeon chosen next is drawn all the same
MurgoldDB = { v = 1 }; C.now = 5000; open(); local outline, drawn = ns.Canvas.outline, 0
ns.Canvas.outline = function(_, _, _, _, high) if high == 28 then error("bar") end end; C.reported = {}
local key = ns.Blocks.key; ns.Blocks.key = function(...) drawn = drawn + 1; return key(...) end
State.set("place", ns.Run.spot(MurgoldDB.runs[4])); assert(#C.reported > 0 and drawn > 0, "the graph"); ns.Canvas.outline, ns.Blocks.key, C.reported = outline, key, {}
print("ok")

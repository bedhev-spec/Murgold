-- The small button over the graph of the dungeons: it hides the graph, so twice as many dungeons are there, and brings it back. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, farm = T.C, T.same, T.has, T.at, T.farm
local ns, State
local SHOW, HIDE = "Voir le graphique des farms", "Masquer"

-- Ten dungeons, three farms in each; the first one gives the most. short: that dungeon has only farms of three minutes.
local function open(short)
    T.load(true); ns = T.ns(); State = ns.State
    local runs = {}
    for i = 1, 10 do for k = 1, 3 do runs[#runs + 1] = farm(#runs + 1, "Donjon " .. string.char(64 + i), "dungeon", 100 - #runs, i == short and 200 or 3600, { ev = { 60, 1, 0, 200000 - i * 10000 } }) end end
    MurgoldDB.runs = runs; ns.Run.changed(runs); ns.open("places"); ns.Window.draw()
end
local function rows() local count = 0; C.each(function(w) if w.kind == "Button" and w.h == 54 then count = count + 1 end end, MurgoldWindow); return count end
local function bar() local label = select(3, C.find(has(SHOW) and SHOW or has(HIDE) and HIDE or "Pas encore de graphique", 1, MurgoldWindow)); return label.parent, C.box(label.parent) end
local function press() local _, b = bar(); C.click(b[1] + b[3] / 2, b[2] + b[4] / 2); C.wait(.3) end -- the graph is gone after its slide
local function graph() return has("Farm par farm") end

for _, theme in ipairs({ "modern", "forever" }) do
    MurgoldDB = { v = 1, theme = theme }; C.now = 1000; open()
    -- Shown at first: four dungeons, and the button at the right, on the line of the choices of the graph
    same(rows(), 4); assert(graph() and has(HIDE) and has("1 sur 3")); same(MurgoldDB.noGraph, nil)
    local _, b = bar(); local last = at("Donjon D"); local way = at("Farm par farm"); assert(b[2] > last[2] + 30); assert(math.abs(b[2] + b[4] / 2 - way[2] - way[4] / 2) <= 1, "on one line"); same(b[1] + b[3], C.box(bar().parent)[1] + 14 + 658); assert(b[3] < 120, "small")
    -- Hidden: eight, and the button at the foot, facing the pager
    press(); same(MurgoldDB.noGraph, true); same(rows(), 8); assert(not graph() and not has(HIDE) and has(SHOW) and has("1 sur 2")); _, b = bar(); last = at("Donjon H"); assert(b[2] >= last[2] + 34, "below the last line"); assert(b[1] + b[3] < at("‹")[1] - 6, "beside the pager"); same(State.place, ns.Run.spot(MurgoldDB.runs[1]))
    -- Kept after a /reload, and the other pages do not change
    open(); same(rows(), 8); assert(has(SHOW) and not graph()); C.press("Tous les farms"); same(rows(), 7); assert(not has(SHOW)); C.press("Donjons"); assert(has(SHOW))
    -- Back again
    C.wait(1); press(); same(MurgoldDB.noGraph, nil); same(rows(), 4); assert(graph() and has(HIDE)); C.wait(1)
    -- The page is the one of the chosen dungeon, both ways
    State.set("place", ns.Run.spot(MurgoldDB.runs[16])); same(State.at, 2); press(); same(State.at, 1); C.wait(1); press(); same(State.at, 2); C.wait(1)
    -- From a page without it too
    State.set("at", 3); press(); same(State.at, 1); assert(has("Donjon F")); C.wait(1); press(); C.wait(1)
end

-- The second click of a double click, where a dungeon came, chooses none and turns nothing back; a later one does
MurgoldDB = { v = 1 }; C.now = 2000; open(); local _, b = bar(); local x, y = b[1] + b[3] / 2, b[2] + b[4] / 2
C.click(x, y); local chosen = State.place; C.click(x, y); same(State.place, chosen); same(MurgoldDB.noGraph, true); C.wait(1); C.click(x, y); assert(State.place ~= chosen, "a click on a dungeon again"); press(); press(); same(MurgoldDB.noGraph, nil, "a double click shows it")
-- It came under the mouse with a click on something else: that second click does nothing
open(); C.wait(1); C.press("Donjon B"); bar().scripts.OnClick(bar()); same(MurgoldDB.noGraph, nil, "a double click on a dungeon"); C.wait(1); bar().scripts.OnClick(bar()); same(MurgoldDB.noGraph, true)

-- What comes fades in, once: the lines in place of the graph; not when the page opens, turns or is drawn again
local function arrivals() local n, lines = 0, 0; C.each(function(w) if w.arrival then n = n + w.arrival.plays; if w.kind == "Button" then lines = lines + 1 end end end, MurgoldWindow); return n, lines end
MurgoldDB = { v = 1 }; C.now = 3000; open(); same(arrivals(), 0); press(); local n, lines = arrivals(); same(n, 4); same(lines, 4); ns.Window.draw(); State.set("at", 2); State.set("at", 1); C.press("Ennemis"); C.press("Donjons"); same(arrivals(), 4);
open(); same(arrivals(), 0)

-- The graph slides, both ways. It is gone after that, and at once when the window is drawn, or was closed, in the middle
do
    local function tap() C.wait(1); local _, b = bar(); C.click(b[1] + b[3] / 2, b[2] + b[4] / 2) end
    local function slides() local coming, leaving = 0, 0; C.each(function(w) if w.coming then coming = coming + w.coming.plays end if w.leaving then leaving = leaving + w.leaving.plays end end, MurgoldWindow); return coming .. " " .. leaving end
    MurgoldDB = { v = 1 }; C.now = 3500; open(); same(slides(), "0 0"); tap(); assert(graph() and rows() == 8 and has(SHOW), "on its way out"); C.wait(.3); assert(not graph(), "gone")
    tap(); assert(graph() and rows() == 4); C.wait(.3); assert(graph(), "it stays"); same(slides(), "1 1")
    tap(); ns.Window.draw(); assert(not graph(), "drawn meanwhile"); tap(); C.wait(.3); assert(graph(), "an old end hides nothing"); tap(); C.escape(); C.wait(2); ns.open("places"); assert(not graph(), "closed meanwhile"); tap(); C.wait(.3); assert(graph()); same(slides(), "3 3"); same(#C.reported, 0)
    -- up from 28 below while it comes, down as far while it goes
    local function told(group) local out = {}; for i, one in ipairs(group.steps) do out[i] = one.order .. " " .. one.seconds .. " " .. (one.offset and one.offset[1] .. "," .. one.offset[2] or one.from .. ">" .. one.to) end return table.concat(out, " | ") end
    C.each(function(w) if w.leaving then same(told(w.coming), "1 0 0,-28 | 1 0 0>0 | 2 0.25 0,28 | 2 0.25 0>1"); same(told(w.leaving), "2 0.25 0,-28 | 2 0.25 1>0") end end, MurgoldWindow)
    -- the whole interface hidden in the middle; a click before a late end; a farm that started just before the click
    tap(); C.wait(.1); local going; C.each(function(w) if w.leaving then going = w end end, MurgoldWindow); UIParent:Hide(); C.wait(1); UIParent:Show(); assert(not going.shown, "hidden with the interface"); ns.open(); assert(not graph()); tap(); C.wait(.3); tap(); local late; C.each(function(w) if w.leaving then late = w end end, MurgoldWindow); State.showGraph(true); ns.Skin.slide(late); if late.leaving.playing then late.leaving.finished() end; assert(graph(), "a late end")
    C.wait(1); tap(); C.wait(1); local _, b = bar(); SlashCmdList.MURGOLD("rec"); C.click(b[1] + b[3] / 2, b[2] + b[4] / 2); same(State.page, "places"); assert(graph() and rows() == 4); C.wait(1); SlashCmdList.MURGOLD("rec")
end

-- A dungeon whose farms are too short: shown, it says so and still hides; hidden, the button says so and takes no click. Another dungeon brings it back.
MurgoldDB = { v = 1 }; C.now = 4000; open(2); State.set("place", ns.Run.spot(MurgoldDB.runs[4])); assert(has("Pas encore de graphique pour ce donjon%.") and has(HIDE)); press(); C.wait(1)
assert(has("Pas encore de graphique") and not has(SHOW)); local button = bar(); same(button.enabled, false); press(); same(MurgoldDB.noGraph, true); State.set("place", ns.Run.spot(MurgoldDB.runs[1])); assert(has(SHOW)); same(button.enabled, true); press(); assert(graph()); C.wait(1)

-- Nothing found, or no dungeon at all: no button and no graph, shown or hidden
for _, hidden in ipairs({ false, true }) do
    MurgoldDB.noGraph = hidden or nil; State.search("places", "xyz"); assert(has("Aucun donjon trouvé%.") and not graph() and not has(SHOW) and not has(HIDE)); State.search("places", ""); same(has(SHOW), hidden); same(graph(), not hidden)
    local runs = MurgoldDB.runs; MurgoldDB.runs = {}; ns.Run.changed({}); ns.Window.draw(); assert(has("Aucun donjon%. Termine.*") and not graph() and not has(SHOW) and not has(HIDE)); MurgoldDB.runs = runs; ns.Run.changed({}); ns.Window.draw()
end
-- An error in the button: the graph of the dungeon chosen next is drawn all the same
MurgoldDB = { v = 1 }; C.now = 5000; open(); local outline, drawn = ns.Canvas.outline, 0
ns.Canvas.outline = function(_, x, _, _, high) if x == 0 and high == 23 then error("button") end end; C.reported = {}
local key = ns.Blocks.key; ns.Blocks.key = function(...) drawn = drawn + 1; return key(...) end
C.expects = true; State.set("place", ns.Run.spot(MurgoldDB.runs[4])); assert(#C.reported > 0 and drawn > 0, "the graph"); ns.Canvas.outline, ns.Blocks.key, C.reported = outline, key, {}; C.expects = nil
print("ok")

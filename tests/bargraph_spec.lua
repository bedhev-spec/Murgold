-- The graph under the farm bar: opened and closed, kept, drawn only when something is new. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, world = T.C, T.same, T.has, T.tooltip, T.world
-- In Forever, where no other ground has the colour of the one behind a graph
MurgoldDB = { v = 1, theme = "forever" }; T.load(true)
local ns = T.ns()
local TITLE = "Or au cours du farm"
local function rec() C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(1) end
local function button() local found; C.each(function(w) if w.kind == "Button" and w.icon then found = w end end) return found end
local function toggle() local b = C.box(button()); C.click(b[1] + 12, b[2] + 12) end
local function frameOf(text) return C.box(select(3, C.find(text)).parent) end
local function find(copper, at) local run = ns.Recorder.current(); ns.Run.add(run, at, ns.Run.source(run, 8127), 0, copper) end

-- Closed at first; the button opens it under the bar, and says what it does
rec(); assert(has("Stop") and not has(TITLE)); local b = C.box(button()); C.move(b[1] + 12, b[2] + 12); same(tooltip(), "Afficher le graphique")
toggle(); assert(has(TITLE) and has("HV") and has("Vendeur")); same(MurgoldDB.graph, true); assert(button().icon.coord[3] > button().icon.coord[4], "arrow up")
local bar, graph = frameOf("Tanaris"), frameOf(TITLE); same(graph[1], bar[1]); same(graph[3], bar[3]); same(graph[2], bar[2] + bar[4] + 4, "just below"); assert(C.find("0") and C.find("1g"))
same(tooltip(), "Masquer le graphique", "at once")

-- Values under the mouse; a click there opens nothing
find(20000, 30); C.wait(60)
C.move(graph[1] + 6 + 38 + 300, graph[2] + 80); assert(tooltip():find("HV = 2g 00s", 1, true), tooltip()); C.click(graph[1] + 6 + 38 + 300, graph[2] + 80); same(ns.State.big, false); C.move(1, 1)

-- Drawn when gold comes, else every five seconds; nothing at all when closed
local draw, draws = ns.Graph.run, 0
ns.Graph.run = function(...) draws = draws + 1; return draw(...) end
C.wait(5); draws = 0; for _ = 1, 10 do C.wait(.5) end; same(draws, 1, "five seconds"); C.wait(.5); draws = 0; find(500, 70); C.wait(.5); find(500, 71); C.wait(.5); same(draws, 0); C.wait(1); same(draws, 1, "gold came: within two seconds"); C.wait(.5); same(draws, 1)
toggle(); assert(not has(TITLE)); same(MurgoldDB.graph, nil); draws = 0; find(500, 80); C.wait(20); same(draws, 0, "closed"); toggle(); same(draws, 1, "up to date at once")

-- A long farm: a pixel is many seconds, so it is drawn less often
ns.Recorder.current().seconds = 7000; C.wait(30); draws = 0; for _ = 1, 38 do C.wait(.5) end; same(draws, 0, "19 seconds are less than a pixel"); C.wait(.5); C.wait(.5); C.wait(.5); same(draws, 1)

-- The next farm starts with its own graph, already open; a /reload keeps it open too
rec(); assert(not has(TITLE)); draws = 0; rec(); assert(has(TITLE)); assert(draws > 0, "not the graph of the farm before")
T.load(false); ns = T.ns(); C.wait(3); assert(has(TITLE))

-- The offer to stop comes under the graph. At the bottom of the screen both go above the bar, without covering each other.
ns.Recorder.current().offer = "Ukorz est mort."; C.wait(1); local offer = frameOf("Ukorz est mort."); graph = frameOf(TITLE); same(offer[2], graph[2] + graph[4] + 4)
rec(); MurgoldDB.bar = { "BOTTOM", "BOTTOM", 0, 100 }; T.load(true); ns = T.ns(); rec(); graph = frameOf(TITLE); bar = frameOf("Tanaris"); same(graph[2] + graph[4], bar[2] - 4, "above")
ns.Recorder.current().offer = "Ukorz est mort."; C.wait(1); offer = frameOf("Ukorz est mort."); same(offer[2] + offer[4], graph[2] - 4)
-- Room for the graph alone, not for the offer too
rec(); MurgoldDB.bar = { "BOTTOM", "BOTTOM", 0, 180 }; T.load(true); ns = T.ns(); rec(); bar = frameOf("Tanaris"); assert(frameOf(TITLE)[2] > bar[2]); ns.Recorder.current().offer = "Ukorz est mort."; C.wait(1); assert(frameOf(TITLE)[2] < bar[2] and frameOf("Ukorz est mort.")[2] < frameOf(TITLE)[2])

-- Without Auctionator only the vendor's line
Auctionator = nil; C.wait(.5); assert(not has("HV"), "at once"); Auctionator = T.shop

-- A farm that is over is not kept in memory by the graph
T.load(true); ns = T.ns(); C.wait(5); if ns.Recorder.current() then SlashCmdList.MURGOLD("rec"); C.wait(5) end
MurgoldDB.graph = true; local paint, held = ns.BarGraph.draw, nil; ns.BarGraph.draw = function(one, ...) held = one; return paint(one, ...) end
SlashCmdList.MURGOLD("rec"); C.wait(2); assert(held.run == ns.Recorder.current() and held.run); SlashCmdList.MURGOLD("rec"); C.wait(1); same(held.run, nil)

-- The ground behind a graph: a small one has it, under everything else and only behind the plot; the large one does not
local function grounds(root)
    local color, list = ns.Skin.color.plot, {}
    C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == color[1] and w.color[2] == color[2] and w.color[3] == color[3] then list[#list + 1] = w end end, root)
    return list
end
if not ns.Recorder.current() then SlashCmdList.MURGOLD("rec") end; C.wait(1); if not has(TITLE) then toggle() end; same(#grounds(), 1, "the graph of the bar"); same(grounds()[1].sub, -1)
ns.open("all"); ns.State.tab = "sum"; ns.Window.draw(); local ground = grounds(MurgoldWindow); same(#ground, 1); same(ground[1].sub, -1)
local x, y, w, h = unpack(C.box(ground[1])); local mark = C.box(select(3, C.find("0", 1, MurgoldWindow))); assert(w > 200 and w < 380 and h > 90 and h < 142 and mark[1] + mark[3] < x, "the amounts stay outside")
ns.State.set("big", true); C.each(function(b) if b.kind == "FontString" and b.text == "Réduire" then same(#grounds(b.parent.parent), 0, "the large graph") end end)
ns.State.set("big", false); C.escape()
-- It follows the switch of the bar. The session: its farms in a row, without the time between them, up to the time and the gold on top
local ALL = "Or de tes farms depuis la connexion"
local function coin(copper) local run, now = ns.Recorder.current(); ns.Run.add(run, now, ns.Run.source(run, 8127), 0, copper) end
local function last(seconds) local _, now = ns.Recorder.current(); C.wait(seconds - now) end
local function over(part) -- what is told at a part of the time
    local box = frameOf(has(ALL) and ALL or TITLE); C.move(1, 1); C.move(box[1] + 200, box[2] + 80); local w = C.over; local p = w.plot
    C.move(C.box(w)[1] + p.left - w.x + part * (p.right - p.left), box[2] + 80); return tooltip()
end
MurgoldDB = nil; T.load(true); ns = T.ns(); C.wait(1); MurgoldDB.graph, MurgoldDB.barSession = true, true
rec(); last(300); coin(30000); last(595); rec(); C.wait(4000); world.zone = "Durotar"; rec(); last(100); coin(60000); last(300); C.wait(5)
assert(has(ALL) and not has(TITLE)); assert(has("Farm 1") and has("Farm 2") and has("9g 00s") and has("15 min"))
same(over(.2), "Farm 1 = Tanaris | Temps = 3 min | HV = 0c | Vendeur = 0c"); same(over(.6), "Farm 1 = Tanaris | Temps = 9 min | HV = 3g 00s | Vendeur = 3g 00s"); same(over(.7), "Farm 2 = Durotar | Temps = 11 min | HV = 3g 00s | Vendeur = 3g 00s"); same(over(1), "Farm 2 = Durotar | Temps = 15 min | HV = 9g 00s | Vendeur = 9g 00s"); C.move(1, 1)
-- The line between two farms stands where the second one starts
local lines = 0; C.each(function(w) if w.kind == "Texture" and w.w == 1 and w.color and w.color[1] == ns.Skin.color.flag[1] and w.color[2] == ns.Skin.color.flag[2] then lines = lines + 1 end end, select(3, C.find(ALL)).parent); same(lines, 1)
-- A click on the name: this farm alone, at once, and back
local name = T.at("Session"); C.click(name[1] + 3, name[2] + 3); assert(has(TITLE) and not has(ALL) and not has("Farm 1")); assert(over(1):find("Vendeur = 6g 00s", 1, true), tooltip()); C.move(1, 1)
name = T.at("Durotar"); C.click(name[1] + 3, name[2] + 3); assert(has(ALL) and has("Farm 1")); assert(over(1):find("HV = 9g 00s", 1, true), tooltip()); C.move(1, 1)
-- The farms that are over are read once, and it is drawn as rarely as the other one
local before, reads, farms, paints = ns.Graph.before, 0, ns.Graph.farms, 0; ns.Graph.before = function(...) reads = reads + 1; return before(...) end; ns.Graph.farms = function(...) paints = paints + 1; return farms(...) end
C.wait(5); paints = 0; for _ = 1, 20 do C.wait(.5) end; same(reads, 0); same(paints, 2)
-- One of them deleted, also in a pause
ns.Recorder.flip(); C.wait(1); ns.Farms.delete(MurgoldDB.runs[1]); C.wait(1); same(reads, 1); assert(has(ALL) and has("Farm 1") and not has("Farm 2")); same(over(1):match("^[^|]+"), "Farm 1 = Durotar "); C.move(1, 1); ns.Recorder.flip(); C.wait(1)
-- Many: a number where the word has no room, nothing where neither has
rec(); for i = 1, 30 do local one = T.farm(i, "Tanaris", "world", 0, i == 30 and 6000 or 300); one.stop = time(); MurgoldDB.runs[#MurgoldDB.runs + 1] = one end; ns.Run.changed({}); rec(); C.wait(1); assert(has(ALL) and has("Farm 31") and not has("Farm 5") and not has("5"))
-- A damaged one is left out. The rest cannot be read: this farm alone, and the question below the bar is there. It comes back by itself
MurgoldDB.runs[2].ev = nil; ns.Run.changed(MurgoldDB.runs[2]); C.reported = {}; C.wait(1); assert(has(ALL)); same(#C.reported, 0)
ns.Graph.before = function() error("broken") end; ns.Run.changed({}); ns.Recorder.current().offer = "Fini ?"; C.wait(1); assert(has(TITLE) and not has(ALL) and has("Session") and has("Fini ?") and has("Continuer")); for _ = 1, 100 do C.wait(.5) end; same(#C.reported, 1, "once a minute"); for _ = 1, 24 do C.wait(.5) end; same(#C.reported, 2); ns.Graph.before = before; for _ = 1, 130 do C.wait(.5) end; assert(has(ALL) and not has(TITLE))
-- An item that arrives in a pause is drawn at once, and only once
ns.Recorder.current().offer = nil; coin(10000); C.wait(3); ns.Recorder.flip(); C.wait(1); paints = 0; coin(20000); C.wait(.5); same(paints, 1); local top = select(3, C.find("Session")).parent; assert(over(1):find("HV = " .. C.plain(top.gold.text), 1, true), tooltip()); C.move(1, 1); C.wait(5); same(paints, 1); ns.Recorder.flip(); ns.Graph.farms = farms

-- The graph fails: the bar and its Stop are there all the same
T.load(true); ns = T.ns(); C.wait(5); if ns.Recorder.current() then SlashCmdList.MURGOLD("rec"); C.wait(5) end
ns.BarGraph.draw = function() error("broken") end; C.reported = {}; SlashCmdList.MURGOLD("rec"); ns.Recorder.current().offer = "Fini ?"; C.wait(1); assert(#C.reported > 0, "the game is told"); assert(has("Stop") and has("Farm %d+") and has(".* / h") and has("Fini ?") and has("Continuer")); C.press("Stop"); same(ns.Recorder.current(), nil)

print("ok")

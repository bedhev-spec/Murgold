-- The graph under the farm bar: opened and closed, kept, drawn only when something is new. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, world, link = T.C, T.same, T.has, T.tooltip, T.world, T.link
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
C.frame(.2); local bar, graph = frameOf("Tanaris"), frameOf(TITLE); same(graph[1], bar[1]); same(graph[3], bar[3]); same(graph[2], bar[2] + bar[4] + 4, "just below"); assert(C.find("0") and C.find("1g"))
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

-- The ground behind a graph, under everything else and only behind the plot: the large one is on a card of nearly the same colour, and has a darker one
local function grounds(root, name)
    local color, list = ns.Skin.color[name or "plot"], {}
    C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == color[1] and w.color[2] == color[2] and w.color[3] == color[3] then list[#list + 1] = w end end, root)
    return list
end
if not ns.Recorder.current() then SlashCmdList.MURGOLD("rec") end; C.wait(1); if not has(TITLE) then toggle() end; same(#grounds(), 1, "the graph of the bar"); same(grounds()[1].sub, -1)
ns.open("all"); ns.State.tab = "sum"; ns.Window.draw(); local ground = grounds(MurgoldWindow); same(#ground, 1); same(ground[1].sub, -1)
local x, y, w, h = unpack(C.box(ground[1])); local mark = C.box(select(3, C.find("0", 1, MurgoldWindow))); assert(w > 200 and w < 380 and h > 90 and h < 142 and mark[1] + mark[3] < x, "the amounts stay outside")
ns.State.set("big", true); C.each(function(b) if b.kind == "FontString" and b.text == "Réduire" then same(#grounds(b.parent.parent), 0); same(#grounds(b.parent.parent, "well"), 1, "the large graph") end end)
ns.State.set("big", false); C.escape()
-- It follows the switch of the bar. The session: a bar for the gold per hour of each farm, and the line of their average, the amounts that the farm bar tells
local ALL, SHORT = "Or par heure de chaque farm", "Moins de 5 minutes : trop peu pour une moyenne."
local function coin(copper) local run, now = ns.Recorder.current(); ns.Run.add(run, now, ns.Run.source(run, 8127), 0, copper) end
local function last(seconds) local _, now = ns.Recorder.current(); C.wait(seconds - now) end
local function panel() return select(3, C.find(has(ALL) and ALL or TITLE)).parent end
local function over(part) -- what is told at a part of the width
    local box = C.box(panel()); C.move(1, 1); C.move(box[1] + 200, box[2] + 80); local w = C.over; local p = w.plot
    C.move(C.box(w)[1] + p.left - w.x + part * (p.right - p.left), box[2] + 80); return tooltip()
end
local function rects(name, test) -- in a colour, from the left: { x, y, width, height }
    local color, list = ns.Skin.color[name], {}
    C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == color[1] and w.color[2] == color[2] and w.color[3] == color[3] then local b = C.box(w); if test(b) then list[#list + 1] = b end end end, panel())
    table.sort(list, function(a, b) return a[1] < b[1] end); return list
end
local function bars(name) return rects(name or "ah", function(b) return b[4] ~= 9 end) end -- not the square of the key
local function line() return rects("text", function(b) return b[4] == 2 end) end
local function near(a, b, why) assert(math.abs(a - b) < .6, (why or "") .. ": " .. a .. " and " .. b) end
MurgoldDB = nil; T.load(true); ns = T.ns(); C.wait(1); MurgoldDB.graph, MurgoldDB.barSession = true, true
local function key() local found = 0; C.each(function(w) if w.kind == "FontString" and C.plain(w.text) == "Session" then found = found + 1 end end, panel()); return found end
-- The first farm: nothing to tell before 5 minutes
rec(); coin(30000); last(290); assert(has(ALL) and not has(TITLE) and has(SHORT) and has("Farm 1") and has("1g")); same(#bars(), 0); same(#line(), 0); same(key(), 0, "no line, no name for it"); local said = C.box(select(3, C.find(SHORT))); for _, grid in ipairs(rects("grid", function() return true end)) do assert(grid[2] < said[2] or grid[2] > said[2] + said[4], "a line through the words") end; assert(over(.5):find("^Farm 1 = Tanaris | HV par heure = — | Temps = 4 min"), tooltip()); C.move(1, 1)
-- A pause draws the time it stands at: 5 minutes on the bar are 5 minutes here
last(298); last(300); same(#bars(), 0, "not drawn since"); ns.Recorder.flip(); C.wait(.5); same(#bars(), 1); assert(not has(SHORT)); ns.Recorder.flip()
last(306); assert(not has(SHORT)); same(#bars(), 1); same(#line(), 1); same(key(), 1); near(line()[1][2] + 1, bars()[1][2], "alone it is its own average")
last(600); rec(); C.wait(4000); world.zone = "Durotar"; rec(); last(100); coin(60000); last(290)
-- A farm of less than 5 minutes has its number and no bar. Its gold is in the average
same(#bars(), 1); assert(has("Farm 1") and has("Farm 2") and not has(SHORT)); assert(over(.8):find("^Farm 2 = Durotar | HV par heure = — | Temps = 4 min | HV = 6g 00s"), tooltip()); C.move(1, 1); assert(line()[1][2] < bars()[1][2] - 10, "the average is higher")
last(600); C.wait(5); local one, two = unpack(bars()); same(#bars(), 2); same(one[3], two[3]); near(one[4] * 2, two[4], "twice the gold in the same time"); near(one[2] + one[4], two[2] + two[4], "on the same ground"); near(two[2] + two[4] - line()[1][2] - 1, (one[4] + two[4]) / 2, "the average")
same(over(.2):gsub("%d+g %d+s", "N", 1), "Farm 1 = Tanaris | HV par heure = N | Temps = 10 min | HV = 3g 00s | Vendeur = 3g 00s"); same(over(1):gsub("%d+g %d+s", "N", 1), "Farm 2 = Durotar | HV par heure = N | Temps = 10 min | HV = 6g 00s | Vendeur = 6g 00s")
local rate = tonumber(over(1):match("HV par heure = (%d+)g")); assert(rate >= 35 and rate <= 36, tooltip()); C.move(1, 1)
-- Of the farm in progress, the time up to now and not up to its last save
coin(1e8); for _ = 1, 5 do C.wait(5); assert(over(1):find("HV par heure = " .. C.plain(ns.Prices.money(ns.Run.rate(ns.Run.totals(ns.Recorder.current()).ah, panel().at))), 1, true), tooltip()) end
C.now = C.now + 60; local live, now = ns.Recorder.current(); assert(now - live.seconds >= 60); ns.Bar.refresh(); same(panel().at, now); assert(over(1):find("HV par heure = " .. C.plain(ns.Prices.money(ns.Run.rate(ns.Run.totals(live).ah, now))), 1, true), tooltip()); C.move(1, 1); coin(-1e8); C.wait(5)
-- It is drawn as rarely as the other one
local new, paints = ns.Plot.new, 0; ns.Plot.new = function(...) paints = paints + 1; return new(...) end
C.wait(5); paints = 0; for _ = 1, 20 do C.wait(.5) end; same(paints, 2)
-- A click on the name: this farm alone, at once, and back
local name = T.at("Session"); C.click(name[1] + 3, name[2] + 3); assert(has(TITLE) and not has(ALL) and not has("Farm 1")); assert(over(1):find("Vendeur = 6g 00s", 1, true), tooltip()); C.move(1, 1)
name = T.at("Durotar"); C.click(name[1] + 3, name[2] + 3); assert(has(ALL) and has("Farm 1") and not has(TITLE))
-- Closed in a pause, and open again in the next one, less than five seconds of farm later
ns.Recorder.flip(); C.wait(1); toggle(); ns.Recorder.flip(); C.wait(3); ns.Recorder.flip(); C.wait(1); toggle(); same(panel().at, select(2, ns.Recorder.current())); ns.Recorder.flip(); C.wait(5)
-- In a pause: gold that still arrives is drawn at once, and only once
ns.Recorder.flip(); C.wait(1); paints = 0; coin(20000); C.wait(.5); same(paints, 1); assert(over(1):find("HV = 8g 00s", 1, true), tooltip()); C.move(1, 1); C.wait(5); same(paints, 1)
-- Nor does a session that is known late, after a /reload, wait for the end of the pause
local current = ns.Purse.current; ns.Purse.current = function() end; C.wait(.5); paints = 0; C.wait(5); same(paints, 0); ns.Purse.current = current; C.wait(.5); same(paints, 1)
-- A farm deleted in a pause is gone at once
ns.Farms.delete(MurgoldDB.runs[1]); C.wait(.5); same(paints, 2); same(#bars(), 1); assert(has("Farm 1") and not has("Farm 2")); assert(over(1):find("^Farm 1 = Durotar"), tooltip()); C.move(1, 1); ns.Recorder.flip(); C.wait(1)
-- One lucky farm does not flatten the others: three times the average, and an arrow. The mouse still tells its amount
local function past(list) -- minutes and copper of finished farms
    ns.Recorder.stop(); MurgoldDB.runs = {}
    for i, of in ipairs(list) do local farm = T.farm(i, "Tanaris", "world", 0, of[1] * 60, { ev = { 1, 1, 0, of[2] } }); farm.stop = time(); farm.clock = { 0, farm.stop - farm.seconds }; MurgoldDB.runs[i] = farm end
    ns.Run.changed({}); rec(); C.wait(1)
end
local function arrows() local found = 0; C.each(function(w) if w.kind == "Texture" and w.w == 8 and w.h == 8 and w.coord and w.coord[3] > w.coord[4] then found = found + 1 end end, panel()); return found end
past({ { 60, 100000 }, { 60, 100000 }, { 6, 1000000 }, { 60, 100000 } }); local high = bars(); same(#high, 4); same(arrows(), 1); near(high[3][4], 3 * (high[3][2] + high[3][4] - line()[1][2] - 1), "three times"); assert(high[1][4] > 5); assert(over(.5):find("HV par heure = 1000g", 1, true), tooltip()); C.move(1, 1)
past({ { 60, 100000 }, { 60, 200000 } }); same(arrows(), 0)
-- The average above every bar, from a farm too short for its own: still inside
past({ { 60, 100000 }, { 4, 900000 } }); same(#bars(), 1); same(arrows(), 0); local ground = rects("plot", function() return true end)[1]; assert(line()[1][2] > ground[2] + 2 and line()[1][2] < bars()[1][2] - 20, "the line leaves the graph")
-- Many: numbers only, for all of them, up to the last
local many = {}; for i = 1, 9 do many[i] = { 30, 100000 } end; past(many); assert(has("1") and has("2") and has("9") and has("10") and not has("Farm %d+")); same(#bars(), 9)
for i = 1, 31 do many[i] = { 30, 100000 } end; past(many); assert(has("32") and has("30") and not has("31") and not has("1") and not has("Farm %d+")); same(#bars(), 31); local before = -1; for _, b in ipairs(bars()) do assert(b[1] > before, "one bar over another"); before = b[1] + b[3] end
-- A damaged one is left out
MurgoldDB.runs[2].ev = nil; ns.Run.changed(MurgoldDB.runs[2]); C.reported = {}; C.wait(1); same(#bars(), 30); same(#C.reported, 0)
-- An error in it: the amounts and the question below the bar are there, and it comes back by itself
C.expects = true; local frame = panel(); ns.Plot.new = function() error("broken") end; ns.Run.changed({}); ns.Recorder.current().offer = "Fini ?"; C.wait(1); same(#C.reported, 1, "not at every look"); same(#C.texts(frame), 0, "empty, not half drawn"); assert(frame:IsShown()); assert(has("Session") and has("Fini ?") and has("Continuer")); ns.Plot.new = new; for _ = 1, 12 do C.wait(.5) end; same(#bars(), 30); ns.Recorder.current().offer = nil; C.expects = nil
-- Without Auctionator: at vendor prices, in the colour of the vendor
past({ { 60, 10000 } }); local sold = MurgoldDB.runs[1]; sold.items, sold.ev = { { link = link(10, "Bâton"), vendor = 20000, ah = 900000 } }, { 1, 1, 1, 1 }; ns.Run.changed(sold); C.wait(.5); assert(over(.1):find("HV par heure = 85g 50s", 1, true), tooltip()); C.move(1, 1)
Auctionator = nil; C.wait(.5); assert(not has("HV") and has("Vendeur") and has(ALL)); same(#bars(), 0); same(#bars("vendor"), 1); assert(over(.1):find("Vendeur par heure = 2g 00s", 1, true), tooltip()); assert(over(.1):find("Vendeur par heure = ", 1, true) and not tooltip():find("HV", 1, true), tooltip()); C.move(1, 1); Auctionator = T.shop

-- The graph fails: the bar and its Stop are there all the same
T.load(true); ns = T.ns(); C.wait(5); if ns.Recorder.current() then SlashCmdList.MURGOLD("rec"); C.wait(5) end
C.expects = true; ns.BarGraph.draw = function() error("broken") end; C.reported = {}; MurgoldDB.barSession = nil; SlashCmdList.MURGOLD("rec"); ns.Recorder.current().offer = "Fini ?"; C.wait(1); assert(#C.reported > 0, "the game is told"); assert(has("Stop") and has("Farm %d+") and has(".* / h") and has("Fini ?") and has("Continuer")); C.press("Stop"); same(ns.Recorder.current(), nil); C.expects = nil

print("ok")

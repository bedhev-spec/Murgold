-- The pages in detail: order, limits of lists and graphs, colours, a farm that starts at a bad moment. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, tooltip, farm, HOUR, start, AH, VENDOR = T.C, T.same, T.has, T.at, T.tooltip, T.farm, T.HOUR, T.start, T.AH, T.VENDOR
T.load(true)
local ns = T.ns()
local color = ns.Skin.color

local function money(copper) return C.plain(ns.Prices.money(copper)) end
local function tint(text, index) return select(3, C.find(text, index)).tint end
local function painted(name, alpha)
    local list, c = {}, color[name]
    C.each(function(w)
        if w.kind == "Texture" and w.color and w.color[1] == c[1] and w.color[2] == c[2] and w.color[3] == c[3] and w.color[4] == (alpha or 1) then list[#list + 1] = C.box(w) end
    end)
    return list
end
-- The names of the rows shown in the list, from the top.
local function listed()
    local names = {}
    C.each(function(w) if w.kind == "Button" and w.cells then names[#names + 1] = w.name.text end end)
    return table.concat(names, " ")
end
local function press(...) for _, one in ipairs({ ... }) do C.press(one) end end
local function bin() C.now = C.now + 1; C.each(function(w) if w.kind == "Button" and C.box(w)[3] == 27 then local b = C.box(w); C.click(b[1] + 13, b[2] + 13) end end) end
local function toggle() C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(10) end

local coin = { ev = { 60, 1, 0, 10000 } }
MurgoldDB.runs = {}
for i = 1, 9 do MurgoldDB.runs[i] = farm(i, "F" .. i, i == 9 and "dungeon" or "world", 100 - i * 10, 3600, coin) end
MurgoldDB.runs[5] = farm(5, "F5", "world", 50, 3600, { noAH = true })
C.wait(HOUR); T.change(500); ns.open()

-- Pages and orders: equal farms newest first; each page starts at its top and shows its newest farm
press("Tous les farms"); same(listed(), "F9 F8 F7 F6 F5 F4"); 
press("›"); same(listed(), "F3 F2 F1"); press("Monde ouvert"); same(listed(), "F8 F7 F6 F5 F4 F3"); press("›"); same(listed(), "F2 F1"); press("‹"); assert(C.find("F8", 2), "the newest of the page is open"); 
press("Tous les farms", "Or %(HV%)"); same(listed(), "F9 F8 F7 F6 F4 F3", "in each section"); press("›"); same(listed(), "F2 F1 F5"); assert(has("—")); press("F5"); assert(not has(money(AH)) and has("Or estimé avec HV"))
-- One of the last page is deleted: the first page, with the farm that takes its place
bin(); press("Supprimer"); assert(has("1 sur 2")); same(listed(), "F9 F8 F7 F6 F4 F3", "on the page of the newest farm, that is open now"); same(#MurgoldDB.runs, 8)

-- A farm that starts while the question is open does not take its place
C.wait(1); press("F4"); bin(); assert(has("Supprimer le farm « F4 » du .* %?")); toggle(); assert(has("Supprimer le farm « F4 » du .* %?")); press("Supprimer"); same(#MurgoldDB.runs, 7); for _, run in ipairs(MurgoldDB.runs) do assert(run.place ~= "F4") end
-- It is then followed; in the list it is in progress. Without loot it leaves nothing on the screen.
assert(has("En cours") and has("En cours · .*") and has("Prix HV du moment, .*")); toggle(); assert(not has("En cours · .*") and has("Prix HV du %d.*") and not has("Rien pour l'instant")); same(#MurgoldDB.runs, 7)
press("Monde ouvert"); C.press("Or %(HV%)"); press("Butin"); local order, chosen = ns.State.sort, ns.State.run; toggle(); same(ns.State.sort, order, "the order stays"); assert(order ~= "date"); same(ns.State.run, chosen); assert(not has("Meilleures trouvailles"), "on its tab"); toggle(); same(ns.State.run, chosen); ns.State.set("tab", "sum"); ns.State.set("sort", "date")
-- Started and still going while the window was closed: the page stays
press("Monde ouvert", "F8"); C.escape(); toggle(); ns.open(); assert(C.find("F8", 2)); toggle()

-- Loot: an item out of a container is not listed, an old price says its age, and the total follows a click
MurgoldDB.runs[1] = farm(1, "Uldaman", "dungeon", 5, 3600); local run = MurgoldDB.runs[1]
run.items[1].age, run.items[4], run.boss = 12, { link = T.link(13, "Sac"), vendor = 5, ah = 50000 }, { { t = 1700, id = 1, name = "Archaedas" }, { t = 1710, id = 2, name = "Ironaya" } }
for _, v in ipairs({ 1600, 1, 4, 1, 1601, 1, 4, -1 }) do run.ev[#run.ev + 1] = v end
press("Tous les farms", "Uldaman", "Butin"); assert(not has("Sac.*")); assert(has("HV 9g 50s, prix de 12 j · vendeur 10s")); assert(has(money(AH))); press("Bâton"); assert(not has(money(AH)) and has("vendeur 10s, HV ignoré")); press("Bâton"); assert(has(money(AH)))
press("Résumé"); assert(not has(".*vendeur 10s.*"), "nothing is left of the other tab")

-- The graph of a farm: values before and after a find, at both ends
local gx, gy = C.find("Or au cours du farm"); local left = gx - select(3, C.find("Or au cours du farm")):GetStringWidth() / 2 - 7 -- the title is 7 inside its band
local graph = "Or au cours du farm"
do -- its icon has the copper of our buttons under the mouse, as the two arrows of the farm bar
    local seen = 0; C.each(function(w) if w.kind == "Texture" and w:IsVisible() and w.coord and w.coord[1] == .25 and w.coord[3] == .125 and tostring(w.file):find("Glyphs") and math.abs(C.box(w)[2] + C.box(w)[4] / 2 - gy) < 3 then seen = seen + 1; same(table.concat(w.tint, " ", 1, 3), table.concat(ns.Skin.rgb("c29a78"), " ", 1, 3)) end end, MurgoldWindow)
    same(seen, 1); same(table.concat(ns.Skin.color.swap, " ", 1, 3), table.concat(ns.Skin.color.grow, " ", 1, 3))
end
do local glyph = left + 7 + math.ceil(select(3, C.find(graph)):GetStringWidth()) + 14; C.click(glyph, gy); assert(ns.State.big, "the glyph in the band enlarges"); C.wait(1); ns.State.grow(); C.wait(1) end
local function over(t) local p = T.plot(graph); C.move(p[1] + t * p[3], gy + 60); return tooltip() end
assert(over(300 / 3600):find("HV = 1g 00s | Vendeur = 1g 00s", 1, true), tooltip()); assert(over(.99):find("HV = " .. money(AH) .. " | Vendeur = " .. money(VENDOR), 1, true), tooltip()); over(1)
-- It starts under its title and ends where the page ends: the amounts of the axis take only the room they need
do
    local p, first = T.plot(graph), nil
    C.each(function(w) local b = w.kind == "FontString" and w.font == 11 and tostring(w.text):find("^[%d,]+[gs]?$") and C.box(w); if b and b[1] < p[1] and b[2] > gy and b[2] < gy + 142 then first = math.min(first or b[1], b[1]) end end, MurgoldWindow)
    assert(first and math.abs(first - left - 1) <= 1, "under the title: " .. tostring(first) .. ", " .. left); same(p[1] + p[3], left + ns.Blocks.WIDTH, "to the end")
end
-- Its scale is the gold of the farm, in silver below 1g; an empty farm keeps an axis of 1g
local plain = run.ev; local function scale(copper) run.ev = copper and { 60, 1, 0, copper } or {}; ns.Run.changed(run); ns.Window.draw() end
local function high(mark) return (at("0")[2] - at(mark)[2]) / (at("0")[2] - at("Or au cours du farm")[2]) end
scale(794); assert(high("5s") > .4 and not has("1g") and not has("0,5g"), "8 silver"); scale(150); assert(high("1s") > .4); scale(3); assert(high("1s") > .6, "not less than 1s"); scale(5000); assert(has("20s") and high("40s") > .5); scale(9000); assert(high("50s") > .4 and not has("0,5g")); scale(9999); assert(has("0,5g") and high("1g") > .6)
scale(20000); assert(high("2g") > .6 and has("1g")); scale(); assert(high("1g") > .6 and has("0,5g")); run.ev = plain; ns.Run.changed(run); ns.Window.draw()
-- Two bosses close to each other: their names on two rows of the large view
C.click(left + 100, gy + 60); assert(math.abs(at("Archaedas")[2] - at("Ironaya")[2]) >= 17, "one above the other")
local wide = select(3, C.find("Réduire")).parent.parent.level
do local n = 0; C.each(function(w) if w.kind == "Texture" and w.w == 1 and w.points.TOP and w.points.BOTTOM and w.parent.parent == MurgoldWindow then n = n + 1; assert(w.parent.level < wide, "no divider over the large graph") end end); same(n, 2) end
local foot = at("0", 2)[2]; for _, b in ipairs(painted("flag")) do assert(b[2] + b[4] > foot - 20, "a boss line goes down to the axis") end; same(#painted("flag"), 4, "two here, two in the small graph below")
local drawn, listed_ = 0, ns.List.draw; ns.List.draw = function() drawn = drawn + 1; listed_() end; ns.Window.draw(); same(drawn, 0, "nothing is drawn under the large graph"); press("Réduire"); same(drawn, 1); ns.List.draw = listed_
-- A long farm: finds at the same place of the graph are one rise
local many = farm(20, "Longue", "dungeon", 1, 3600, { ev = {} }); for i = 1, 3000 do for _, v in ipairs({ i * 1.2, 1, 0, 100 }) do many.ev[#many.ev + 1] = v end end
MurgoldDB.runs[#MurgoldDB.runs + 1] = many; press("Monde ouvert", "Tous les farms", "Longue"); same(#painted("vendor") < 400, true); assert(#painted("ah") < 400, #painted("ah"))
local x, y = C.find("Or au cours du farm"); left, gy = x - select(3, C.find("Or au cours du farm")):GetStringWidth() / 2, y; assert(over(1):find("HV = 30g 00s", 1, true), tooltip())
-- Finds that are too small to see one by one still raise the line, up to the last one
local tiny = farm(21, "Fine", "dungeon", .5, 3600, { ev = { 10, 1, 0, 1000000 } }); for i = 1, 200 do for _, v in ipairs({ 20 + i * 17, 1, 0, 500 }) do tiny.ev[#tiny.ev + 1] = v end end
MurgoldDB.runs[#MurgoldDB.runs + 1] = tiny; press("Monde ouvert", "Tous les farms", "Fine"); local tops = {}; for _, b in ipairs(painted("ah")) do if b[4] == 2 and b[3] > 2 then tops[#tops + 1] = b end end
assert(#tops > 5 and #tops < 40, #tops); table.sort(tops, function(a, b) return a[1] < b[1] end); for i = 2, #tops do assert(tops[i][2] < tops[i - 1][2], "it only rises") end
local grid; for _, b in ipairs(painted("axis")) do if b[2] > gy and (not grid or b[2] > grid[2]) and b[2] < gy + 200 then grid = b end end; local pixel = (grid[2] - tops[1][2] - 1) / 1000000; assert(math.abs(grid[2] - tops[#tops][2] - 1 - pixel * 1100000) < 1, "the end of the line is the total")
-- By date only the farms of the sections that are shown are added up, and only once
local asked, numbers = 0, ns.Farms.numbers; ns.Farms.numbers = function(run) asked = asked + 1; return numbers(run) end; for i = 1, 30 do MurgoldDB.runs[#MurgoldDB.runs + 1] = farm(100 + i, "P" .. i, "world", 500 + i, 3600, coin) end
press("Monde ouvert"); asked = 0; press("Tous les farms"); local shown, bands = 0, {}; for _, part in ipairs(ns.State.sections()[1]) do shown = shown + #part.of.list; bands[#bands + 1] = part.of.key end; assert(shown < 14 and #MurgoldDB.runs > 35, shown); assert(asked <= 2 * shown + 2, asked); ns.Farms.numbers = numbers
local value, valued = ns.Run.value, 0; ns.Run.value = function(run, ...) if run ~= ns.State.run then valued = valued + 1 end; return value(run, ...) end; ns.Window.draw(); same(valued, 0); press("›"); ns.Window.draw(); valued = 0; ns.Window.draw(); press("‹", "›"); same(valued, 0, "kept"); press("‹"); for _, run in ipairs(MurgoldDB.runs) do ns.Run.changed(run) end; ns.Window.draw(); assert(valued > 0, "counted"); ns.Run.value = value

-- Sessions: colours, a graph that crosses zero, farms of that character and time only
MurgoldDB.sessions = { { rules = 1, guid = "Player-1", who = "Perte", start = start - 40 * HOUR, stop = start - 30 * HOUR, from = ns.Purse.current().from + 40000, to = ns.Purse.current().from, gold = { 7200, 20000, 21600, -40000 }, days = { [tonumber(date("%Y%m%d", start - 40 * HOUR))] = { earned = { loot = 20000 }, spent = { repair = 60000 } } } } }
MurgoldDB.open["Player-9"] = { rules = 1, guid = "Player-9", who = "Vide", start = start, stop = start + 5, days = {}, gold = {} }
local function during(id, place, from, to, guid) return farm(id, place, "world", 0, 60, { guid = guid or "Player-1", start = start + from * HOUR, seconds = (to - from) * HOUR, clock = { 0, start + from * HOUR } }) end
MurgoldDB.runs = { during(1, "Avant", -42, -39), during(2, "Dedans", -36, -35), during(3, "Après", -31, -28), during(4, "Autre", -36, -35, "Player-2") }
press("Sessions"); assert(not has("Vide")); assert(has("2 sessions") and has(".* · 3 farms")); press("Perte")
same(tint("%-4g 00s")[1], color.down[1], "a loss in the list and in the detail"); same(tint("%-4g 00s", 2)[1], color.down[1])
local x, y = C.find("Depuis la connexion"); left = x - select(3, C.find("Depuis la connexion")):GetStringWidth() / 2; gy, graph = y, "Depuis la connexion"
assert(over(.05):find("Farm = Avant", 1, true)); assert(not over(.25):find("Farm", 1, true), tooltip()); assert(over(.45):find("Farm = Dedans", 1, true) and not tooltip():find("Autre", 1, true)); assert(over(.95):find("Farm = Après", 1, true))
local bands = painted("band", color.band[4]); same(#bands, 3); for _, b in ipairs(bands) do local p = T.plot(graph); assert(b[1] >= p[1] - .01 and b[1] + b[3] <= p[1] + p[3] + .01, "inside the plot") end
local gains, losses = painted("gain"), painted("loss"); assert(#gains > 1 and #losses > 1); local zero; C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == color.axis[1] then zero = C.box(w)[2] end end)
for _, b in ipairs(gains) do assert(b[2] + b[4] <= zero + 2, "gain above zero") end; for _, b in ipairs(losses) do assert(b[2] >= zero - 2 and b[2] < gy + 176, "loss below zero, inside the graph") end
-- Per day: the last day under the right edge
T.another(); press("Toutes ses sessions"); assert(has("%-5g") and has("0"), "marks on both sides of zero"); x, y = C.find("Par jour"); left = x - select(3, C.find("Par jour")):GetStringWidth() / 2; gy, graph = y, "Par jour"; assert(over(1):find("Résultat", 1, true)); press("Toutes ses sessions")
-- Another session opens on its own page
C.press("Perte", 1); assert(has("Or à la déconnexion")); bin(); press("Supprimer"); assert(has("1 session") and has("Or maintenant")); same(#MurgoldDB.sessions, 0)
-- A farm in progress is part of the session in progress
toggle(); press("Sessions"); assert(has(".* · 1 farm")); toggle()

-- The wheel moves the loot; the time going on does not move it back, another page does
local long = farm(30, "Butin long", "dungeon", 1, 3600, { ev = {}, items = {} })
for i = 1, 30 do long.items[i] = { link = T.link(100 + i, "Objet " .. i), vendor = 10 }; for _, v in ipairs({ i, 1, i, 1 }) do long.ev[#long.ev + 1] = v end end
MurgoldDB.runs = { long, during(2, "Dedans", -36, -35) }; press("Tous les farms", "Butin long", "Butin")
local view; C.each(function(w) if w.kind == "ScrollFrame" then view = w end end)
C.wheel(view, -1); same(view.offset, 44); C.wheel(view, -1); same(view.offset, 88); C.wait(10); C.wait(10); same(view.offset, 88); C.wheel(view, 1); same(view.offset, 44)
press("Résumé"); same(view.offset, 0); press("Butin"); C.wheel(view, -1); MurgoldDB.runs[3] = farm(31, "Jumeau", "dungeon", 2, 3600, { ev = long.ev, items = long.items })
press("Tous les farms", "Jumeau"); same(view.offset, 0); assert(has("Objet 30")); press("Tous les farms", "Dedans"); assert(not has("Objet 30") and has("Bâton"), "nothing is left of a longer page")

-- Three pages of farms, one at a time; another page starts at its first one. The foot tells the day of the prices: the day of Stop farm
MurgoldDB.runs = {}; for i = 1, 20 do MurgoldDB.runs[i] = farm(i, "N" .. i, "world", 400 - i, 3600, coin) end; MurgoldDB.runs[21] = farm(21, "Nuit", "dungeon", 100, 3600, { stop = start - 20 * HOUR })
press("Sessions", "Tous les farms", "›"); assert(has("2 sur 4")); press("Monde ouvert"); assert(has("1 sur 3")); press("Tous les farms", "Nuit"); assert(has("Prix HV du " .. ns.Text.day(start - 20 * HOUR) .. ", .*"))

-- Closed in the middle of a drag: the place is kept
local handle; for _, w in ipairs(C.frames) do if w.scripts.OnDragStart and w.parent == MurgoldWindow then handle = w end end
MurgoldDB.window = nil; handle.scripts.OnDragStart(); MurgoldWindow.moved = { "TOPLEFT", "TOPLEFT", 40, -30 }; C.escape(); same(MurgoldDB.window[3], 40)

-- The usual gold of a place: the median of the farms before this one, from three on, as in the page
local function usual(...) local runs = {}; for i, gold in ipairs({ ... }) do runs[i] = farm(i, "Ici", "world", 100 - i, 3600, { ev = { 60, 1, 0, gold } }) end; return runs, farm(50, "Ici", "world", 10, 3600, coin) end
local runs, now = usual(100, 600); same(ns.Run.usual(runs, now, "ah"), nil); runs, now = usual(600, 100, 200); same(ns.Run.usual(runs, now, "ah"), 200); runs, now = usual(100, 800, 200, 400); same(ns.Run.usual(runs, now, "ah"), 300)
runs[5] = farm(5, "Ici", "world", 5, 3600, { ev = { 60, 1, 0, 90000 } }); same(ns.Run.usual(runs, now, "ah"), 300, "not a later one"); runs[6] = farm(6, "Ici", "world", 50, 3600, { ev = { 60, 1, 0, 90000 }, noAH = true }); same(select(2, ns.Run.usual(runs, now, "ah")), 4)
-- Only the 20 latest: an old one that gave a lot changes nothing any more
local long_ = {}; for i = 1, 24 do long_[i] = i <= 4 and 90000 or 100 + i end; runs, now = usual(unpack(long_)); local gold, count = ns.Run.usual(runs, now, "ah"); same(count, 20); same(gold, 114.5)
for i = 5, 24 do runs[i].seconds = i <= 14 and 299 or 3600 end; ns.Run.changed(now); gold, count = ns.Run.usual(runs, now, "ah"); same(count, 14, "a short one takes no place"); same(gold, 121.5)

-- Gold per hour is not gold: a short farm can be the best.
MurgoldDB.runs = { farm(1, "Long", "dungeon", 90, 7200, { ev = { 60, 1, 0, 30000 } }), farm(2, "Court", "dungeon", 80, 600, { ev = { 60, 1, 0, 10000 } }) }
ns.open(); press("Tous les farms", "Or %(HV%)"); same(listed(), "Long Court"); press("HV par heure"); same(listed(), "Court Long"); press("Par date")
local crowd = farm(9, "Ici", "world", 1, 3600, { from = {}, ev = {}, items = { { link = T.link(40, "Rien"), vendor = 1 }, { link = T.link(41, "Vieux"), vendor = 1, ah = 90, atVendor = true, age = 3 }, { link = T.link(42, "Récent"), vendor = 1, ah = 90, age = 7 } } })
for i = 1, 9 do crowd.from[i] = { npc = 900 + i, looted = i }; for _, v in ipairs({ i, i, 0, 1000 - i }) do crowd.ev[#crowd.ev + 1] = v end end; for i = 1, 3 do for _, v in ipairs({ 20, 1, i, 1 }) do crowd.ev[#crowd.ev + 1] = v end end
MurgoldDB.runs = { crowd }; press("Monde ouvert", "Ici", "Résumé")
MurgoldDB.runs = usual(600, 100, 200); MurgoldDB.runs[4] = crowd; ns.Window.draw(); assert(C.line("2s habituel ici"))
press("Butin"); assert(has("HV 85c · vendeur 1c"), "seven days is not old"); press("Résumé")

-- Thirty days: not the day before them, both sessions of a character, and the first of a month in French
local function session(who, guid, ago, copper) return { rules = 1, guid = guid, who = who, start = start - ago * 24 * HOUR, stop = start - ago * 24 * HOUR + 600, gold = {}, days = { [tonumber(date("%Y%m%d", start - ago * 24 * HOUR))] = { earned = { loot = copper }, spent = {} } } } end
MurgoldDB.sessions = { session("Jaina", "Player-2", 40, 100000), session("Jaina", "Player-2", 5, 300), session("Jaina", "Player-2", 3, 20), session("Thrall", "Player-3", 2, 5000) }; press("Sessions", "Autres personnages", "Jaina", "Toutes ses sessions"); C.press("30 jours"); assert(ns.State.menu, "open"); C.wait(1); C.press("30 jours"); assert(not ns.State.menu, "closed")
same(ns.Purse.sum(ns.State.history.earned), 320); C.press("Tous les personnages"); same(ns.State.all, true); same(ns.Purse.sum(ns.State.history.earned), 5320 + ns.Purse.sum((ns.Purse.totals(ns.Purse.current())))); C.wait(1); C.press("Revenir à la session")
same(ns.Text.day(os.time({ year = 2026, month = 1, day = 1, hour = 12 })), "1er janv."); same(ns.Text.day(os.time({ year = 2026, month = 1, day = 21, hour = 12 })), "21 janv.")

-- A farm that starts after a session is not in it
MurgoldDB.sessions = { session("Jaina", "Player-2", 5, 300) }; local last = MurgoldDB.sessions[1]
local function clocked(from) return farm(1, "X", "world", 0, 60, { guid = "Player-2", start = last.start + from, stop = last.start + from + 60, clock = { 0, last.start + from } }) end
MurgoldDB.runs = { clocked(-100), clocked(10), clocked(700) }; same(#ns.Sessions.farms(last), 1); MurgoldDB.runs[1] = clocked(-30); same(#ns.Sessions.farms(last), 2)
local unread = setmetatable({ stop = last.start }, { __index = function(_, key) error("read: " .. key) end }); MurgoldDB.runs = { unread, unread, clocked(10) }; same(#ns.Sessions.farms(last), 1, "older farms are not read"); MurgoldDB.runs = { clocked(10), clocked(-500) }; same(#ns.Sessions.farms(last), 1, "the clock was put back since")
MurgoldDB.runs = { farm(1, "X", "world", 0, 120, { guid = "Player-2", start = last.start + 10, stop = last.start + 5060, clock = { 0, last.start + 10, 60, last.start + 5000 } }) }; same(ns.Sessions.farms(last)[1].to, 70, "the part played after a new login is not in it")

-- No auction prices: one line and one name, in the small graph and in the large one
MurgoldDB.runs = { farm(1, "Sans", "dungeon", 5, 3600, { noAH = true }) }; press("Tous les farms", "Sans"); same(#painted("ah"), 0); assert(#painted("vendor") > 0 and not has("HV"))
x, y = C.find("Or au cours du farm"); C.move(x + 100, y + 60); assert(tooltip():find("Vendeur", 1, true)); same(#painted("ah"), 0); C.click(x + 100, y + 60); assert(ns.State.big and not has("HV") and has("Vendeur")); same(#painted("ah"), 0); C.escape()

-- The game may hide where the mouse is in a dungeon: the tooltip that changes goes away, and nothing breaks
local frame = CreateFrame("Frame", nil, UIParent); frame:SetPoint("TOPLEFT", 1500, -900); frame:SetSize(50, 50)
local canvas, area = ns.Canvas.new(frame), nil
local function draw(tip) canvas:draw(function(c) area = c:area(0, 0, 50, 50, nil, tip) end) end
draw("un"); C.move(1520, 920); same(tooltip(), "un"); draw("deux"); same(tooltip(), "deux")
local secret = {}; C.hidden[secret] = true; rawset(area, "IsMouseOver", function() return secret end); draw("trois"); same(tooltip(), nil)

-- A boss at the very end of the farm: his picture is not cut at the edge of the panel
do
    local run = T.farm(1, "ZF", "dungeon", 2, 1500); run.boss = { { t = 1499, id = 1, name = "Ukorz" } }; MurgoldDB.runs = { run }; ns.Run.changed(run); ns.State.farm(run); ns.open("all"); ns.State.set("tab", "sum"); ns.Window.draw()
    local title, seen = T.at("Or au cours du farm"), 0; local edge = title[1] + ns.Blocks.WIDTH; title = title[2]
    C.each(function(w) if w.kind == "Texture" and w.w == 14 and tostring(w.atlas):find("elite") and w:IsVisible() and C.box(w)[2] > title then seen = seen + 1; assert(C.box(w)[1] + 14 <= edge, C.box(w)[1] + 14 .. " of " .. edge) end end, MurgoldWindow); same(seen, 1)
end

-- The clock of the computer was a year behind when the session began: the large graph keeps to a few names of times
do
    local now, texts = time(), 0; MurgoldDB.sessions = { { rules = 1, guid = "Player-1", who = "Leeroy", start = now - 365 * 86400, stop = now, days = { { earned = { loot = 900 }, spent = {} } }, gold = { 60, 900 }, from = 0, to = 900 } }
    ns.State.ses = MurgoldDB.sessions[1]; ns.open("ses"); ns.State.set("ses", MurgoldDB.sessions[1]); ns.State.set("big", true); ns.Window.draw(); assert(ns.State.big and has("Depuis la connexion"))
    C.each(function(w) if w.kind == "FontString" and w:IsVisible() and w.text and w.text:find("^%d+ h") then texts = texts + 1 end end, MurgoldWindow); assert(texts >= 5 and texts <= 12, texts); ns.State.set("big", false)
end
-- Many farms of one place in a session: their names leave the large graph its room, and each keeps its line
do
    local names, lines, texts, short = {}, 0, 0, 0; for i = 1, 60 do names[i] = { t = i * 900, name = "Monastère écarlate" } end
    local top, _, rows = ns.Plot.flags(names, 60 * 900, ns.Plot.side("Vendeur", "99999g 99s")); same(rows, 8); assert(top <= 160, top)
    local c = {}; function c.rect(_, _, y) lines = lines + 1; if y == top then short = short + 1 end end; function c.text() texts = texts + 1 end
    ns.Plot.drawFlags({ c = c, top = top, bottom = 400, x = function(t) return t end }, 0, names, rows); same(lines, 60); assert(texts >= 8 and texts < 60, texts); same(short, 60 - texts, "a line without a name stays below the names")
end

-- Large: the plot has the dark ground of the graphs of My gold, on a card like theirs, and is as wide as its last amounts let it be
do
    local function large(copper)
        MurgoldDB.runs = { farm(1, "Tanaris", "world", 5, 3600, { ev = { 60, 1, 0, copper } }) }; ns.open("all"); ns.State.farm(MurgoldDB.runs[1]); C.wait(1); ns.State.grow("gold"); C.wait(1)
        local card, plot, last; local ground = table.concat(ns.Skin.color.well, " ", 1, 3)
        C.each(function(w) if w.kind == "Texture" and w:IsVisible() and (w.w or 0) > 800 and (w.h or 0) > 300 then if w.h > 500 then card = C.box(w) elseif table.concat(w.color, " ", 1, 3) == ground then plot = C.box(w) end end end, MurgoldWindow)
        C.each(function(w) if w.kind == "FontString" and w:IsVisible() and w.text == ns.Prices.money(copper) and w.number then last = C.box(w) end end, MurgoldWindow)
        assert(card and plot, "the grounds")
        local function ground(text) for _, w in ipairs(select(3, C.find(text)).parent.kids) do if w.kind == "Texture" and w.layer == "BACKGROUND" then return table.concat(w.tint, " ") end end end
        same(ground("Réduire"), ground("Démarrer"), "the colour of our main button")
        assert(last[1] >= plot[1] + plot[3] + 8 and last[1] + last[3] <= card[1] + card[3] - 12, "the amount is between the plot and the edge of the card")
        ns.State.grow(); return plot[3]
    end
    large(500); ns.State.grow("gold"); C.wait(1) -- coin: the same at both prices
    local names = {}; C.each(function(w) if w.kind == "FontString" and w.text == "HV" then names[#names + 1] = C.box(w) end end, select(3, C.find("Réduire")).parent.parent); table.sort(names, function(one, two) return one[2] < two[2] end)
    same(#names, 2); assert(names[2][2] >= names[1][2] + names[1][4], "the name at the line is below the one in the key"); ns.State.grow()
    local poor, rich = large(500), large(99999 * 10000 + 9900); assert(poor > rich and rich > 902, poor .. " " .. rich)
end

-- One of three on the second page is deleted: the list goes to the farm that is shown then
MurgoldDB.runs = {}; for i = 1, 10 do MurgoldDB.runs[i] = farm(i, "G" .. i, "world", 100 - i * 5, 3600, coin) end
ns.Run.changed(MurgoldDB.runs[1]); ns.State.set("page", "all"); ns.State.order("sort", "date", false); press("›"); same(listed(), "G3 G2 G1"); press("G1"); C.wait(1); bin(); press("Supprimer"); same(ns.State.run.place, "G10"); same(listed(), "G10 G9 G8 G7 G6 G5 G4")

-- A click area that is not drawn any more holds nothing: a deleted farm leaves the memory
do
    local state, areas, held = T.ns().State, 0, 0
    MurgoldDB.runs = {}; for i = 1, 12 do MurgoldDB.runs[i] = T.farm(i, "Zul'Farrak", "party", i, 1800, { map = 209 }) end; T.ns().Run.changed(MurgoldDB.runs[1])
    for _, page in ipairs({ "gold", "places", "mobs", "ses", "world", "party", "gold", "opts" }) do state.set("page", page) end
    for _, w in ipairs(C.frames) do if w.scripts.OnClick and (w.show or w.dots) and not w.shown then areas = areas + 1; if w.click or w.pressed or w.info or w.same then held = held + 1 end end end
    assert(areas > 0, "no area found"); same(held, 0)
end

-- An area that a drawing uses again for something else, at the same place, is not the one that was pressed: the quick second click does nothing. Also when only the first one had a name for what it stays
for _, name in ipairs({ false, "first" }) do
    local frame = CreateFrame("Frame", nil, UIParent); frame:SetSize(100, 100); frame:SetPoint("TOPLEFT", 0, 0); frame:SetFrameStrata("HIGH"); frame:SetFrameLevel(500); local canvas, did = T.ns().Canvas.new(frame), ""
    local function draw(what, same_) canvas:draw(function(c) local area = c:area(0, 0, 100, 100, function() did = did .. what; draw("b") end); if same_ then area.same = same_ end end) end
    C.wait(1); draw("a", name or nil); C.click(50, 50); C.click(50, 50); same(did, "a"); C.wait(1); C.click(50, 50); same(did, "ab"); frame:Hide()
end

print("ok")

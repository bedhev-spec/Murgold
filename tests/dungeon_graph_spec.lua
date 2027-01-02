-- The two graphs of a dungeon under the list: the gold during its latest farms, and one bar for each farm that counts. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, tooltip, farm = T.C, T.same, T.has, T.at, T.tooltip, T.farm
T.load(true)
local ns = T.ns()
local State, Run = ns.State, ns.Run
local function money(copper) return C.plain(ns.Prices.money(copper)) end
-- Farms of one hour in one dungeon, one a day: rates[1] is the oldest. more(i): other fields of a farm.
local function show(rates, more)
    local list = {}
    for i, rate in ipairs(rates) do
        local all = { ev = { 60, 1, 0, rate } }
        for key, value in pairs(more and more(i) or {}) do all[key] = value end
        list[i] = farm(i, "ZF", "dungeon", (#rates - i) * 24 + 2, 3600, all)
    end
    MurgoldDB.runs = list; Run.changed(list); State.page, State.place = "places", nil; ns.open("places"); ns.Window.draw()
end
local function changed() for _, run in ipairs(MurgoldDB.runs) do Run.changed(run) end end
local function flat(count, rate) local list = {}; for i = 1, count do list[i] = rate end return list end

-- The bars on the screen from the left: { x, y, width, height, alpha }. Then the line { x, y, width }, and where the graph starts.
local ah, gain, white, thin = ns.Skin.color.ah, ns.Skin.color.gain, ns.Skin.color.text, ns.Skin.color.caption
local function is(w, color) return w.color and w.color[1] == color[1] and w.color[2] == color[2] and w.color[3] == color[3] end
local root, wide = MurgoldWindow, ns.Plot.WIDE.width
local function edge() return C.box(select(3, C.find(".*erniers? farms?", 1, root)).parent)[1] + 14 end
local function each(fn) C.each(function(w) local b = w.kind == "Texture" and w.color and w:IsVisible() and C.box(w); if b and b[1] >= edge() - 1 and b[1] < edge() + wide and b[2] > at("Farm par farm")[2] + 41 then fn(w, b) end end, root) end -- in the graph, not in the key over it
local function read()
    local bars, lines = {}, {}
    each(function(w, b)
        assert(b[1] + b[3] <= edge() + wide + 1, "inside")
        if is(w, ah) then bars[#bars + 1] = { b[1], b[2], b[3], b[4], w.color[4] or 1 } end
        if is(w, white) and b[4] == 2 then lines[#lines + 1] = b end
    end)
    table.sort(bars, function(a, b) return a[1] < b[1] end)
    return bars, lines
end
local function faint(bars) local count = 0; for _, bar in ipairs(bars) do if bar[5] < .5 then count = count + 1 end end return count end
local function over(bar) C.move(bar[1] + bar[3] / 2, bar[2] + bar[4] - 1); return tooltip() end

-- The gold during a farm comes first; the other graph with its button, and the choice is kept, also after a /reload
show(flat(5, 50000)); same(MurgoldDB.byFarm, nil); assert(has("5 derniers farms") and has("Dernier") and not has("Habituel")); C.press("Farm par farm"); same(MurgoldDB.byFarm, true); assert(has("Habituel") and not has("Dernier")); C.press("5 derniers farms"); same(MurgoldDB.byFarm, nil); assert(has("Dernier") and not has("Habituel"))
C.press("Farm par farm"); T.load(true); ns = T.ns(); State, Run, root = ns.State, ns.Run, MurgoldWindow; show(flat(5, 50000)); assert(has("Habituel")); same(#read(), 5)

-- From the first farm on. How many bars: the 40 latest. The line is over the 20 that make it, from three farms on; the older ones are faint, the last one is full.
for _, one in ipairs({ { 1, 1 }, { 2, 2 }, { 3, 3 }, { 5, 5 }, { 21, 21 }, { 40, 40 }, { 300, 40 } }) do
    show(flat(one[1], 50000)); local bars, lines = read(); local shown = one[2]
    same(#bars, shown, one[1]); same(faint(bars), math.max(0, shown - 20)); same(bars[#bars][5], 1); same(#lines, one[1] < 3 and 0 or 1); same(has("Habituel"), one[1] >= 3)
    assert(bars[1][3] <= 46 and bars[1][3] > 4); for i = 2, #bars do assert(bars[i][1] > bars[i - 1][1] + bars[i - 1][3], "bars do not touch") end
    if lines[1] then local first = bars[math.max(1, shown - 19)]; assert(lines[1][1] <= first[1] and (shown <= 20 or lines[1][1] >= bars[shown - 20][1] + bars[shown - 20][3])); assert(lines[1][1] + lines[1][3] >= bars[#bars][1] + bars[#bars][3]); assert(math.abs(lines[1][2] + 1 - first[2]) < 1, "on the usual amount") end
    local above = 0; C.each(function(w) if w.kind == "FontString" and w:IsVisible() and w.font == 12 + ns.Skin.art.numbers and C.plain(w.text) == "5g 00s" and C.box(w)[2] > at("Farm par farm")[2] and C.box(w)[1] < edge() + wide then above = above + 1 end end, root); same(above, one[1] <= 12 and one[1] or 0, "the amounts above, when there is room"); assert(one[1] == 1 and has("Dernier farm") or has(math.min(10, one[1]) .. " derniers farms"))
end
-- The names of the days do not touch
show(flat(40, 50000)); local days = {}; C.each(function(w) if w.kind == "FontString" and w:IsVisible() and w.text:find("^%d+ %a") and w.font == 12 and C.box(w)[1] < edge() + wide and C.box(w)[2] > at("Farm par farm")[2] then days[#days + 1] = C.box(w) end end, root); table.sort(days, function(a, b) return a[1] < b[1] end); assert(#days > 5, #days); for i = 2, #days do assert(days[i][1] > days[i - 1][1] + days[i - 1][3]) end

-- The mouse: the newest at the right, day and hour, amounts; who, only when there are two; the item when it is over a quarter of the farm
show({ 10000, 20000, 30000 }); local bars = read(); assert(bars[3][4] > bars[2][4] and bars[2][4] > bars[1][4]); assert(math.abs(bars[2][4] / bars[1][4] - 2) < .05, "from zero")
same(over(bars[3]), ns.Text.when(MurgoldDB.runs[3].start) .. " | HV par heure = " .. money(30000) .. " | Pièces, gris et blancs = " .. money(30000) .. " / h | Verts et mieux = 0c / h | Or (HV) = " .. money(30000) .. " | Durée = 1 h 00")
assert(over(bars[1]):find("HV par heure = " .. money(10000), 1, true)); C.click(bars[1][1] + 2, bars[1][2] + 5); same(State.big, false, "it is large already")
show({ 10000, 20000, 30000 }, function(i) return { who = i == 1 and "Jaina" or "Rexxar", guid = "Player-" .. (i == 1 and 2 or 1), ev = i == 2 and { 60, 1, 1, 1, 70, 1, 0, 1 } or { 60, 1, 0, 20000, 70, 1, 2, 1 } } end); bars = read()
assert(over(bars[1]):find("Personnage = Jaina", 1, true) and not tooltip():find("Meilleur"), tooltip()); assert(over(bars[2]):find("Personnage = Rexxar", 1, true)); assert(tooltip():find("Meilleur objet = %[?Bâton%]? " .. money(95000) .. "$"), tooltip())
show(flat(25, 50000), function(i) return i < 4 and { who = "Jaina", guid = "Player-2" } or { who = "Rexxar" } end); bars = read(); assert(over(bars[1]):find("Personnage = Jaina", 1, true), "also when the other one made only old farms")

-- One lucky farm does not flatten the others: cut at three times the usual amount, with a mark and its real amount above it and under the mouse.
show({ 10000, 11000, 900000, 12000, 10500 }); bars = read(); assert(bars[3][4] < bars[1][4] * 3.6 and bars[3][4] > bars[1][4] * 3); assert(over(bars[3]):find("HV par heure = " .. money(900000), 1, true)); local marks = {}; C.each(function(w) if w.kind == "Texture" and w.w == 8 and w.h == 8 and w:IsVisible() and C.box(w)[1] > edge() and C.box(w)[2] > at("Farm par farm")[2] then marks[#marks + 1] = C.box(w) end end); same(#marks, 1); local told = at("90g 00s"); assert(marks[1][2] + 8 <= told[2] + 2 and told[2] + told[4] <= bars[3][2] + 3, "the mark, the amount, the bar")
-- The line of the usual amount does not run through an amount
MurgoldDB.byFarm = true; show({ 99000, 93000, 107000, 102000 }); bars, lines = read(); same(#lines, 1); for _, rate in ipairs({ 99000, 93000, 107000, 102000 }) do local b = at(money(rate)); assert(b[2] + b[4] <= lines[1][2] + 3 or b[2] >= lines[1][2] - 1, money(rate) .. " is struck through") end
-- Two parts in each bar: coins, gray and white below, green or better on it; as wide, as pale, and together as high as the gold of the farm
local function tops() local list = {}; each(function(w, b) if is(w, gain) then list[#list + 1] = { b[1], b[2], b[3], b[4], w.color[4] or 1 } end end); table.sort(list, function(a, b) return a[1] < b[1] end); return list end
local function mixed(count, base) show(flat(count, 1), function(i) return { ev = { 60, 1, 0, base * i, 70, 1, 1, 1 } } end); return read(), tops() end
local low, green = mixed(5, 20000); same(#low, 5); same(#green, 5); assert(has("Pièces, gris et blancs") and has("Verts et mieux") and has("Habituel"))
for i = 1, 5 do
    local a, b = low[i], green[i]; same(b[1], a[1]); same(b[3], a[3]); same(b[5], a[5]); assert(math.abs(b[2] + b[4] + 1 - a[2]) < .01, "one on the other")
    assert(math.abs((a[4] + 1 + b[4]) / a[4] - (20000 * i + 95000) / (20000 * i)) < .01, "true heights"); assert(over(a):find("Pièces, gris et blancs = " .. money(20000 * i) .. " / h | Verts et mieux = " .. money(95000) .. " / h", 1, true), tooltip())
end
-- The amount of the first part beside its bar while there is room: free of the bars, inside the graph, never under the usual line
local function asides()
    local list = {}; C.each(function(w) if w.kind == "FontString" and w.number and w:IsVisible() and w.tint[1] == ah[1] and w.tint[2] == ah[2] then list[#list + 1] = w end end, root)
    table.sort(list, function(one, two) return C.box(one)[1] < C.box(two)[1] end); return list
end
local function beside(count, base)
    local a, b = mixed(count, base); local _, line = read(); line = line[1]; local list = asides()
    for found, w in ipairs(list) do
        local box = C.box(w); assert(box[1] >= a[found][1] + a[found][3] and box[1] + box[3] <= (a[found + 1] and a[found + 1][1] or edge() + wide), "free"); same(C.plain(w.text), money(base * found))
        assert(box[2] + box[4] <= a[found][2] + a[found][4], "over the days"); if line then local middle = box[2] + box[4] / 2; assert(math.abs(middle - line[2] - 1) >= 8, "struck through") end
    end
    return #list
end
for count, shown in pairs({ [1] = 1, [2] = 2, [3] = 3, [5] = 5, [6] = 0, [12] = 0, [13] = 0, [40] = 0 }) do same(beside(count, 20000), shown, count) end
same(beside(4, 100), 4, "at the bottom"); same(beside(3, 95000), 3, "on the usual line"); same(beside(4, 12340000), 0, "too long")
-- One part only: one colour, and no amount beside it that says the same
show(flat(4, 1), function() return { ev = { 60, 1, 1, 1 } } end); same(#read(), 0); same(#tops(), 4); same(#asides(), 0); show(flat(4, 50000)); same(#tops(), 0); same(#asides(), 0)
-- Older farms are pale in both colours. A cut bar shows its first part in full, or nothing else when that is over the top
low, green = mixed(25, 100); same(#green, 25); for i = 1, 25 do same(green[i][5], i == 25 and 1 or i <= 5 and .35 or .6) end
for _, big in ipairs({ 10000, 900000 }) do
    show(flat(5, 10000), function(i) return i == 3 and { ev = { 60, 1, 0, big, 70, 1, 1, 9 } } or {} end); low, green = read(), tops()
    if big == 10000 then same(#green, 1); assert(math.abs(low[3][4] - low[1][4]) < .01); assert(low[3][4] + 1 + green[1][4] < low[1][4] * 3.6) else same(#green, 0); assert(low[3][4] > low[1][4] * 2.9 and low[3][4] < low[1][4] * 3.6) end
end
-- Farms that gave nothing
show({ 0, 0, 0 }); bars = read(); same(#bars, 0); assert(has("Farm par farm"))
-- Several farms of one day: its name once
show(flat(5, 50000)); for i, run in ipairs(MurgoldDB.runs) do run.start = MurgoldDB.runs[5].start - (5 - i) * 60 end; changed(); ns.Window.draw(); local names, day = 0, ns.Text.day(MurgoldDB.runs[5].start); C.each(function(w) if w.kind == "FontString" and w.text == day and w.font == 12 then names = names + 1 end end, root); same(names, 1)

-- The gold during a farm. Each farm ends at its own time and gold; the last one in front, the best one when it is another, the others thin
MurgoldDB.byFarm = nil
local function ends(color, alpha) -- the right end of the line of a colour, and its height there
    local x, y = 0, nil
    each(function(w, b) if is(w, color) and (w.color[4] or 1) == alpha and b[1] + b[3] > x + .01 then x, y = b[1] + b[3], b[2] + b[4] / 2 end end)
    return x, y
end
local function during(list) show(flat(#list, 1), function(i) return { seconds = list[i][1], ev = list[i][2], boss = list[i][3] } end) end
during({ { 1000, { 100, 1, 0, 10000 } }, { 2000, { 100, 1, 0, 40000 } }, { 4000, { 100, 1, 0, 30000 } }, { 3000, { 100, 1, 0, 10000, 1500, 1, 0, 10000 }, { { t = 1500, id = 1, name = "Ukorz" }, { t = 9000, id = 2 } } } })
local plot; each(function(w, b) if w.sub == -1 then plot = b end end); same(plot[1] + plot[3], edge() + wide)
local function x(t) return plot[1] + plot[3] * t / 4000 end
local function near(a, b, why) assert(math.abs(a - b) < 1.6, (why or "") .. ": " .. a .. " instead of " .. b) end
local lastX, lastY = ends(ah, 1); local bestX, bestY = ends(gain, 1); near(lastX, x(3000), "the last"); near(bestX, x(2000), "the best"); near(ends(thin, .38), x(4000), "the others"); near((plot[2] + plot[4] - bestY) / (plot[2] + plot[4] - lastY), 2, "twice the gold")
assert(has("Dernier") and has("Meilleur") and has("Pire") and has("L'autre") and has("4 derniers farms") and not has("Habituel"))
C.move(x(1000), plot[2] + 60); same(tooltip(), "Temps = 17 min | Dernier, " .. ns.Text.day(MurgoldDB.runs[4].start) .. " = " .. money(10000) .. " | Meilleur, " .. ns.Text.day(MurgoldDB.runs[2].start) .. " = " .. money(40000) .. " | Pire, " .. ns.Text.day(MurgoldDB.runs[1].start) .. " = " .. money(10000)); C.move(x(1510), plot[2] + 60); assert(tooltip():find("^Ukorz | ") and tooltip():find("= " .. money(20000), 1, true), tooltip()); C.move(x(3999), plot[2] + 60); assert(tooltip():find("^Boss | "), "a boss of a later moment stays inside")
local badges = 0; C.each(function(w) if w.kind == "Texture" and tostring(w.atlas):find("elite") and w:IsVisible() and C.box(w)[2] > at("Farm par farm")[2] and C.box(w)[1] < edge() + wide then badges = badges + 1; assert(C.box(w)[1] + C.box(w)[3] / 2 <= plot[1] + plot[3] + 1) end end, root); same(badges, 2)
-- After the end of a farm its line has no dot
local function dots() local n = 0; C.each(function(w) if w.kind == "Texture" and w.w == 9 and w.h == 9 and w:IsVisible() and C.box(w)[1] >= edge() and C.box(w)[2] > at("Farm par farm")[2] + 41 then n = n + 1 end end, root); return n end
for t, count in pairs({ [900] = 3, [1100] = 2, [2500] = 1, [3500] = 0 }) do C.move(x(t), plot[2] + 60); same(dots(), count, t) end
-- The legend names only what is drawn
during({ { 1000, { 100, 1, 0, 10000 } } }); assert(has("Dernier farm") and has("Dernier") and not has("Meilleur") and not has("Les autres") and not has("L'autre")); C.move(plot[1] + 200, plot[2] + 60); assert(not tooltip():find("Meilleur"), tooltip())
local loss = ns.Skin.color.loss
local function legend(gold) -- the names of the key and the colours of the thick lines, for farms that gave this much, the latest last
    local list = {}; for i, copper in ipairs(gold) do list[i] = { 1000, { 100, 1, 0, copper } } end; during(list)
    local names = {}; for _, name in ipairs({ "Dernier", "Dernier et meilleur", "Dernier et pire", "Meilleur", "Pire", "L'autre", "Les autres" }) do if has(name) then names[#names + 1] = name end end
    for name, color in pairs({ ah = ah, gain = gain, loss = loss }) do if ends(color, 1) > 0 then names[name] = true end end
    return table.concat(names, ", "), (names.ah and "orange " or "") .. (names.gain and "green " or "") .. (names.loss and "red" or "")
end
local function reads(gold, key, colors) local a, b = legend(gold); same(a, key); same(b, colors) end
reads({ 10000, 20000 }, "Dernier et meilleur, Pire", "green red"); reads({ 20000, 10000 }, "Dernier et pire, Meilleur", "green red"); reads({ 10000, 30000, 20000 }, "Dernier, Meilleur, Pire", "orange green red")
C.move(plot[1] + 200, plot[2] + 60); assert(tooltip():find("Dernier, .* | Meilleur, .* = " .. money(30000) .. " | Pire, .* = " .. money(10000)), tooltip())
reads({ 10000, 15000, 30000, 20000 }, "Dernier, Meilleur, Pire, L'autre", "orange green red"); reads({ 10000, 15000, 16000, 30000, 20000 }, "Dernier, Meilleur, Pire, Les autres", "orange green red")
reads({ 20000, 20000 }, "Dernier, L'autre", "orange "); reads({ 20000, 20000, 10000 }, "Dernier et pire, Meilleur, L'autre", "green red") -- the same gold: no best and no worst
-- Ten farms at most, of a dungeon with more
show(flat(30, 50000), function(i) return { seconds = i <= 20 and 9000 or 3600 } end); assert(has("10 derniers farms") and has("1 h 00") and not has("2 h 30"))

-- Four dungeons on a page, with the graph below them; on the other pages six lines and three sections
local function rows() local n = 0; C.each(function(w) if w.kind == "Button" and w.w == 658 and w.h == 54 and w:IsVisible() then n = n + 1; assert(State.page ~= "places" or C.box(w)[2] + 54 < at("Farm par farm")[2]) end end, root); return n end
local many = {}; for i = 1, 10 do many[i] = farm(i, "Lieu" .. i, "dungeon", i, 3600, { ev = { 60, 1, 0, 1000 * i } }) end; MurgoldDB.runs = many; Run.changed(many[1]); State.place = nil; ns.open("places"); same(rows(), 4); assert(has("1 sur 3")); assert(has("Lieu10") and not has("Lieu6"))
State.set("place", Run.spot(many[1])); assert(has("3 sur 3"), "the page of the chosen one"); same(rows(), 2); C.press("Tous les farms"); same(rows(), 6); assert(has("1 sur 2") and not has("Farm par farm")); C.press("Donjons"); same(rows(), 2)
-- A dungeon without a farm that counts, and none at all
many[1].noAH = true; Run.changed(many[1]); ns.Window.draw(); assert(has("Pas encore de graphique pour ce donjon.") and not has("Farm par farm")); MurgoldDB.runs = {}; Run.changed(many[1]); State.place = nil; ns.Window.draw(); assert(not has("Pas encore de graphique.*") and not has("Farm par farm"))

-- Drawn again only when one of its farms changed: not at each loot of the farm in progress
show(flat(5, 50000)); local calls, real = 0, ns.Plot.new; ns.Plot.new = function(...) calls = calls + 1; return real(...) end
ns.Window.draw(); Run.version = Run.version + 1; ns.Window.draw(); same(calls, 0); Run.changed(MurgoldDB.runs[1]); ns.Window.draw(); same(calls, 1); C.press("Farm par farm"); same(calls, 2); C.press("Sessions"); calls = 0; C.press("Donjons"); same(calls, 0); ns.Plot.new = real
-- The loot of the farm in progress adds nothing up again for the dungeons; its end does, and so does a price changed in a finished farm
do
    show(flat(5, 50000)); T.C.wait(6); SlashCmdList.MURGOLD("rec"); C.wait(2); ns.open("places"); ns.Window.draw(); local typical, together, sums = Run.typical, ns.Finds.together, 0; Run.typical = function(...) sums = sums + 1; return typical(...) end; ns.Finds.together = function(...) sums = sums + 1; return together(...) end
    for _ = 1, 5 do C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.wait(3) end; same(sums, 0, "at each loot"); Run.changed(MurgoldDB.runs[1]); ns.Window.draw(); same(sums, 2, "a finished farm"); SlashCmdList.MURGOLD("rec"); ns.open("places"); ns.Window.draw(); assert(sums > 1, "the end"); Run.typical, ns.Finds.together = typical, together
end
-- Thousands of loots: the graph keeps no more points than it has pixels, and the last amount is right
do
    MurgoldDB.byFarm = nil; local ev = {}; for i = 1, 4000 do ev[#ev + 1], ev[#ev + 2], ev[#ev + 3], ev[#ev + 4] = i, 1, 0, 10 end
    local steps, most, final = ns.Plot.steps, 0, nil; ns.Plot.steps = function(p, points, ...) most, final = math.max(most, #points / 2), points[#points]; return steps(p, points, ...) end
    during({ { 4000, ev } }); ns.Plot.steps = steps; assert(most > 300 and most <= wide + 2, most); same(final, 40000)
end
-- An error in it is told once, and the list and the detail are there all the same
C.expects = true; C.reported[1] = nil; ns.Plot.new = function() error("no graph") end; Run.changed(MurgoldDB.runs[1]); ns.Window.draw(); ns.Window.draw(); same(#C.reported, 1); C.reported[1] = nil; ns.Plot.new = real; assert(has("Derniers farms")); same(rows(), 1); C.expects = nil
-- An error in the lines of another page: the graph does not stay over them
C.expects = true; show(flat(5, 50000)); assert(has("Farm par farm")); local numbers = ns.Farms.numbers; ns.Farms.numbers = function() error("no numbers") end; C.press("Tous les farms"); assert(not has("Farm par farm")); ns.Farms.numbers = numbers; C.reported = {}; C.expects = nil

-- With the colorblind mode of the game or one of its filters: a sign at the end of the line of the best, the worst and the latest farm, and the same one in the key. Without them only colours
do
    MurgoldDB.byFarm = nil
    local cvar = {}; C_CVar = { GetCVar = function(name) assert(name == "colorblindMode" or name == "colorblindSimulator", name); return cvar[name] end }
    local NAMES = { [.75] = "last" }
    -- "best gain x y" ... of the signs in the graph, then those of the key, from the left
    local function signs()
        local graph, key, top = {}, {}, at("Farm par farm")[2] + 41
        C.each(function(w)
            if not (w.kind == "Texture" and w:IsVisible() and tostring(w.file):find("Glyphs") and w.w == 12 and w.coord[3] >= .125 and math.max(w.coord[3], w.coord[4]) == .25 and w.coord[1] >= .5) then return end
            local b, color = C.box(w), nil; if b[1] < edge() - 7 or b[1] > edge() + wide or b[2] < at("Farm par farm")[2] - 20 then return end
            for _, name in ipairs({ "gain", "loss", "ah" }) do if math.abs(w.tint[1] - ns.Skin.color[name][1]) < .001 and math.abs(w.tint[2] - ns.Skin.color[name][2]) < .001 then color = name end end
            local list = b[2] + 6 > top and graph or key
            list[#list + 1] = { x = b[1] + 6, y = b[2] + 6, what = (NAMES[w.coord[1]] or w.coord[3] > w.coord[4] and "best" or "worst") .. " " .. tostring(color) }
        end, root)
        local function told(list) table.sort(list, function(a, b) return a.x < b.x end); local all = {}; for i, one in ipairs(list) do all[i] = one.what end return table.concat(all, ", ") end
        return told(graph), told(key), graph, key
    end
    -- The latest farm is the longest, the worst the shortest
    local function four() show({ 90000, 20000, 50000, 40000 }, function(i) return { seconds = ({ 1800, 900, 1200, 3600 })[i] } end) end
    for _, off in ipairs({ {}, { colorblindMode = "0", colorblindSimulator = "0" }, { colorblindMode = "x" } }) do cvar = off; four(); same(signs(), ""); same(select(2, signs()), "", "the key has its lines") end
    for _, on in ipairs({ { colorblindMode = "1", colorblindSimulator = "0" }, { colorblindMode = "0", colorblindSimulator = "2" }, { colorblindSimulator = "3" } }) do
        cvar = on; four(); local graph, key, where, beside = signs(); same(graph, "worst loss, best gain, last ah"); same(key, "last ah, best gain, worst loss"); assert(has("Meilleur") and has("Pire") and has("Dernier") and has("L'autre"))
        -- Each one on the end of its line
        for _, one in ipairs(where) do
            local found; each(function(w, b) local color = ns.Skin.color[one.what:match("%a+$")]; if is(w, color) and b[4] == 2 and math.abs(b[1] + b[3] - one.x) < 1 and math.abs(b[2] + 1 - one.y) < 1 then found = true end end); assert(found, one.what .. ": beside its line")
        end
        -- In the key each one stands before its word, on its line, and after the word before
        local before = 0; for i, word in ipairs({ "Dernier", "Meilleur", "Pire" }) do local b = C.box(select(3, C.find(word, 1, root))); assert(beside[i].x - 6 >= before and beside[i].x + 6 <= b[1] and b[1] - beside[i].x < 13 and math.abs(b[2] + b[4] / 2 - beside[i].y) <= 2, word); before = b[1] + b[3] end
        assert(math.abs(where[3].x - where[1].x - wide * .75) < wide * .03, "a quarter of the time"); assert(where[2].y < where[3].y and where[3].y < where[1].y, "more gold is higher")
    end
    -- One farm that is two of them has one sign; farms that gave the same have no best
    show({ 20000, 50000, 90000 }); same(signs(), "best gain, worst loss"); same(select(2, signs()), "best gain, worst loss"); show({ 90000, 50000, 20000 }); same(select(2, signs()), "worst loss, best gain"); show(flat(3, 50000)); same(signs(), "last ah")
    -- Lines that end at the same place: each sign is on its own line, and none covers another, also when a boss gave much at the very end
    for _, case in ipairs({ { 0, 60000 }, { 30000, 60000 }, { 0, 89900 }, { 30000, 89900 }, { 0, 60000, { 60, 1, 0, 20000, 3532, 1, 0, 1000, 3540, 1, 0, 70000 } } }) do local late, least = case[1], case[2]
        show({ least, 91000, 90000 }, function(i) local all = ({ least, 91000, 90000 })[i]; return { ev = i == 2 and case[3] or late > 0 and { 60, 1, 0, all - late, 3590, 1, 0, late } or { 60, 1, 0, all } } end)
        local graph, _, where = signs(); assert(graph:find("best gain") and graph:find("last ah") and graph:find("worst loss") and #where == 3, graph)
        for i, one in ipairs(where) do
            for j = 1, i - 1 do assert(math.abs(one.x - where[j].x) >= 11.9 or math.abs(one.y - where[j].y) >= 11.9, "covered") end
            local found; each(function(w, b) if is(w, ns.Skin.color[one.what:match("%a+$")]) and b[4] == 2 and b[1] - 1 <= one.x and b[1] + b[3] + 1 >= one.x and math.abs(b[2] + 1 - one.y) < 1 then found = true end end); assert(found, one.what .. ": not on its line")
        end
    end
    -- No room before the end of a short one: at its start
    show({ 20000, 20100, 20050 }, function(i) return { seconds = i == 1 and 36000 or 300 } end); local short, _, where = signs(); same(#where, 3, short); for _, one in ipairs(where) do assert(one.x >= edge() + 12, "on the graph") end
    show({ 50, 90000, 100 }, function(i) return { seconds = i == 2 and 36000 or 300 } end); same(#select(3, signs()), 3, "no place left: it stays at the start")
    -- The player turns the mode on, and off again: seen at the next look, with the same farms
    cvar = {}; four(); same(signs(), ""); cvar = { colorblindMode = "1" }; ns.Window.draw(); same(signs(), "worst loss, best gain, last ah"); cvar = { colorblindMode = "0" }; ns.Window.draw(); same(signs(), "")
    -- In the open window without a click: the colours with the signs, and back
    local function lines(hex) local count = 0; each(function(w, b) local c = w.color; if b[4] == 2 and ("%02x%02x%02x"):format(math.floor(c[1] * 255 + .5), math.floor(c[2] * 255 + .5), math.floor(c[3] * 255 + .5)) == hex then count = count + 1 end end); return count > 0 end
    for _ = 1, 2 do
        cvar = { colorblindMode = "0" }; C.wait(1); assert(lines("1f9e5a") and lines("e66767") and not lines("419977") and not lines("f24e71"), "as before"); same(signs(), "")
        cvar = { colorblindSimulator = "1" }; C.wait(1); assert(lines("419977") and lines("f24e71") and not lines("1f9e5a") and not lines("e66767"), "with a filter"); same(signs(), "worst loss, best gain, last ah")
    end
    -- What the game hides, or cannot be read: only colours
    C.hidden["1"] = true; cvar = { colorblindMode = "1", colorblindSimulator = "1" }; four(); same(signs(), ""); C.hidden["1"] = nil
    C_CVar.GetCVar = function() error("gone") end; four(); same(signs(), ""); assert(has("Meilleur")); C_CVar = nil; four(); same(signs(), ""); assert(has("Meilleur"))
end

print("ok")

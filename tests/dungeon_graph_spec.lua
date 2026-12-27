-- The graph of a dungeon: one bar for each farm that counts. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, farm = T.C, T.same, T.has, T.tooltip, T.farm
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
    MurgoldDB.runs = list; Run.changed(list); State.page, State.place, State.big = "places", nil, false; ns.open("places"); ns.Window.draw()
end
local function changed() for _, run in ipairs(MurgoldDB.runs) do Run.changed(run) end end
local function flat(count, rate) local list = {}; for i = 1, count do list[i] = rate end return list end

-- The bars on the screen from the left, small or large: { x, y, width, height, faint }. Then the line { x, y, width }, and the marks of cut bars.
local ah, white = ns.Skin.color.ah, ns.Skin.color.text
local function is(w, color) return w.color and w.color[1] == color[1] and w.color[2] == color[2] and w.color[3] == color[3] end
local function read()
    local root = MurgoldWindow; if State.big then root = select(3, C.find("Réduire")).parent.parent end -- the small one stays behind the large one
    local title = C.box(select(3, C.find("Farm par farm", 1, root)))
    local left, top = title[1], title[2]
    local wide, tall = State.big and 1024 or 329, State.big and 520 or 175
    local bars, lines = {}, {}
    C.each(function(w)
        local b = w.kind == "Texture" and w.color and C.box(w)
        if not b or b[1] < left - 1 or b[1] > left + wide or b[2] < top + 15 or b[2] > top + tall then return end
        if is(w, ah) and w.w ~= 9 then assert(b[1] + b[3] <= left + wide and b[2] + b[4] <= top + tall); bars[#bars + 1] = { b[1], b[2], b[3], b[4], (w.color[4] or 1) < .9 } end
        if is(w, white) and w.h == 2 then lines[#lines + 1] = b end
    end, root)
    table.sort(bars, function(a, b) return a[1] < b[1] end)
    return bars, lines, left, top
end
local function faint(bars) local count = 0; for _, bar in ipairs(bars) do if bar[5] then count = count + 1 end end return count end
local function over(bar) C.move(bar[1] + bar[3] / 2, bar[2] + bar[4] - 1); return tooltip() end

-- How many bars: all of a few, the 40 latest, large the 200 latest. The line from three farms on, over the 20 that make it; the older ones are faint.
for _, one in ipairs({ { 1, 1, 1 }, { 2, 2, 2 }, { 3, 3, 3 }, { 5, 5, 5 }, { 21, 21, 21 }, { 40, 40, 40 }, { 300, 40, 200 } }) do
    show(flat(one[1], 50000))
    for _, big in ipairs({ false, true }) do
        State.set("big", big); local bars, lines = read(); local shown = one[big and 3 or 2]
        same(#bars, shown, one[1] .. (big and " large" or "")); same(faint(bars), math.max(0, shown - 20)); same(#lines, one[1] > 2 and 1 or 0); same(has("Habituel"), one[1] > 2)
        assert(bars[1][3] <= (big and 20 or 7) and bars[1][3] > 1); for i = 2, #bars do assert(bars[i][1] > bars[i - 1][1] + bars[i - 1][3], "bars do not touch") end
        if lines[1] then local first = bars[math.max(1, shown - 19)]; assert(lines[1][1] <= first[1] and (shown <= 20 or lines[1][1] >= bars[shown - 20][1] + bars[shown - 20][3])); assert(math.abs(lines[1][2] + 1 - first[2]) < 1, "on the usual amount") end
        if shown > 20 then assert(bars[shown - 20][5] and not bars[shown - 19][5]) end
    end
end

-- The mouse: the newest at the right, day and hour, amounts; who, only when there are two; the item when it is over a quarter of the farm
show({ 10000, 20000, 30000 }); local bars = read(); assert(bars[3][4] > bars[2][4] and bars[2][4] > bars[1][4]); assert(math.abs(bars[2][4] / bars[1][4] - 2) < .05, "from zero")
assert(over(bars[3]):find(ns.Text.when(MurgoldDB.runs[3].start), 1, true) == 1, tooltip()); same(tooltip(), ns.Text.when(MurgoldDB.runs[3].start) .. " | HV par heure = " .. money(30000) .. " | Or (HV) = " .. money(30000) .. " | Durée = 1 h 00")
assert(over(bars[1]):find("HV par heure = " .. money(10000), 1, true))
show({ 10000, 20000, 30000 }, function(i) return { who = i == 1 and "Jaina" or "Rexxar", guid = "Player-" .. (i == 1 and 2 or 1), ev = i == 2 and { 60, 1, 1, 1, 70, 1, 0, 1 } or { 60, 1, 0, 20000, 70, 1, 2, 1 } } end); bars = read()
assert(over(bars[1]):find("Personnage = Jaina", 1, true) and not tooltip():find("Meilleur"), tooltip()); assert(over(bars[2]):find("Personnage = Rexxar", 1, true)); assert(tooltip():find("Meilleur objet = %[?Bâton%]? " .. money(95000) .. "$"), tooltip())

show(flat(25, 50000), function(i) return i < 4 and { who = "Jaina", guid = "Player-2" } or { who = "Rexxar" } end); bars = read(); assert(over(bars[1]):find("Personnage = Jaina", 1, true), "also when the other one made only old farms")

-- One lucky farm does not flatten the others: cut at three times the usual amount, with a mark and its real amount under the mouse. Two farms are never cut.
show({ 10000, 11000, 900000, 12000, 10500 }); bars = read(); assert(bars[3][4] < bars[1][4] * 3.6 and bars[3][4] > bars[1][4] * 3); assert(over(bars[3]):find("HV par heure = " .. money(900000), 1, true)); local marks = 0; C.each(function(w) if w.kind == "Texture" and w.w == 8 and w.h == 8 and C.box(w)[2] < bars[3][2] and C.box(w)[2] > bars[3][2] - 14 then marks = marks + 1 end end); same(marks, 1)
show({ 10000, 900000 }); bars = read(); assert(bars[2][4] > bars[1][4] * 50)
-- Farms that gave nothing
show({ 0, 0, 0 }); bars = read(); same(#bars, 0); assert(has("Farm par farm"))

-- Several farms of one day: its name once. The names stay inside.
show(flat(5, 50000)); for i, run in ipairs(MurgoldDB.runs) do run.start = MurgoldDB.runs[5].start - (5 - i) * 60 end; changed(); ns.Window.draw(); local names, day = 0, ns.Text.day(MurgoldDB.runs[5].start); C.each(function(w) if w.kind == "FontString" and w.text == day and w.font == 11 then names = names + 1 end end); same(names, 1)

-- Large with the button or a click on the graph; small again with Réduire or Escape. The name of the dungeon stands over it.
show(flat(5, 50000)); bars = read(); C.click(bars[1][1], bars[1][2] + 5); same(State.big, true); assert(has("ZF") and has("Seul · 5 farms") and has("Réduire")); C.wait(1); C.press("Réduire"); same(State.big, false); C.wait(1); State.set("big", true); C.escape(); same(State.big, false); same(State.page, "places")
-- The last farm that counts is gone while it is large
State.set("big", true); for _, run in ipairs(MurgoldDB.runs) do run.noAH = true end; changed(); ns.Window.draw(); same(State.big, false); assert(not has("Farm par farm") and has("Il faut un farm de 5 minutes ou plus, avec Auctionator.")); MurgoldDB.runs = {}; Run.changed({}); State.big = true; ns.Window.draw(); same(State.big, false)

print("ok")

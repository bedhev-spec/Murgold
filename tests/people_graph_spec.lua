-- The graphs of all characters: each one in its colour, small and large. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, HOUR = T.C, T.same, T.HOUR
local DAY = 24 * HOUR
local ns, color, now, canvas, of

local function key(at) return tonumber(date("%Y%m%d", at)) end
-- One hour long; up and down: by reason
local function session(who, ago, from, up, down)
    local start = now - ago * DAY
    return { rules = 1, guid = "Player-" .. who, who = who, start = start, stop = start + HOUR, from = from, to = from + ns.Purse.sum(up) - ns.Purse.sum(down), gold = {}, days = { [key(start)] = { earned = up, spent = down } } }
end
local function begin(theme, make)
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse = {}, {}, {}, {}, nil, nil; GameTooltip:Hide()
    C.clock = time({ year = 2026, month = 12, day = 26, hour = 12 }) - C.now
    MurgoldDB = { v = 1, theme = theme }; T.load(true); ns = T.ns(); color, now = ns.Skin.color, time()
    MurgoldDB.sessions = make()
    ns.Purse.current().guid = "Player-Me"; ns.Purse.current().who = "Me"; ns.Purse.current().from, ns.Purse.current().to = 0, 0
end
-- Draws one graph alone, its corner at 100, 100. Returns its height, its size and its plot.
local function draw(graph, big, span)
    of = ns.History.read(nil, span or "year")
    local frame = CreateFrame("Frame", nil, UIParent); frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 100, -100); frame:SetSize(1100, 600)
    if canvas then canvas.frame:Hide() end
    canvas = ns.Canvas.new(frame)
    local height; canvas:draw(function(c) height = ns.PeopleGraph[graph](c, 0, 0, of, big) end)
    local ground; C.each(function(w) local p = w.plot; if p then ground = { 100 + p.left, 100 + p.top, p.right - p.left, p.bottom - p.top } end end, frame)
    return height, big and 1064 or 380, ground
end
local function painted(name, sub)
    local list, want = {}, color[name]
    C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == want[1] and w.color[2] == want[2] and w.color[3] == want[3] and (not sub or w.sub == sub) then list[#list + 1] = C.box(w) end end, canvas.frame)
    return list
end
local function tall(list) local sum = 0; for _, b in ipairs(list) do sum = sum + b[4] end; return sum end
local function rects() local n = 0; C.each(function(w) if w.kind == "Texture" then n = n + 1 end end, canvas.frame); return n end
local function over(ground, part, big) C.move(ground[1] + part * ground[3], big and 300 or 170); return T.tooltip() end
local function texts() return " " .. table.concat(C.texts(canvas.frame), " ") .. " " end

-- A day that ends under 1g with copper: each amount in the tooltip shows its copper, or they contradict the result
begin("modern", function() return { session("Ann", 1, 2000000, { mail = 1050000 }, { other = 1050016 }), session("Ben", .95, 500000, { loot = 20000 }, { repair = 20040 }) } end)
do local _, _, ground = draw("bars", false); local tip = over(ground, .1, false); for _, text in ipairs({ "Ann = -16c", "Courrier = +105g 00s 00c", "Autre = -105g 00s 16c", "Ben = -40c", "Pièces ramassées = +2g 00s 00c", "Réparations = -2g 00s 40c", "Résultat = -56c" }) do assert(tip:find(text, 1, true), text .. " in: " .. tip) end end
-- The result of the day asks for it, also when each of them has more than 1g. More than four sources: the last line is their rest
begin("modern", function() return { session("Ann", 1, 2000000, { mail = 20010 }, {}), session("Ben", .95, 500000, {}, { repair = 20066 }) } end)
do local _, _, ground = draw("bars", false); local tip = over(ground, .1, false); for _, text in ipairs({ "Ann = +2g 00s 10c", "Ben = -2g 00s 66c", "Résultat = -56c" }) do assert(tip:find(text, 1, true), text .. " in: " .. tip) end end
begin("modern", function() return { session("Ann", 1, 2000000, { mail = 90000, loot = 40000, quest = 20010 }, { other = 150000, repair = 66 }), session("Ben", .95, 500000, {}, {}) } end)
do local _, _, ground = draw("bars", false); local tip = over(ground, .1, false); assert(tip:find("Ann = -56c", 1, true) and tip:find("2 autres sources = +1g 99s 44c", 1, true), tip) end
for _, theme in ipairs({ "forever", "modern" }) do
    -- Two characters, three days: Ann 30g and 10g on one day, Ben 20g on that day; the day after Ann spends 5g
    begin(theme, function() return {
        session("Ann", 2, 1000000, { loot = 200000, quest = 100000 }, { repair = 100000 }), session("Ben", 1.95, 500000, { auction = 200000 }, {}), session("Ann", 1, 1200000, {}, { flight = 50000 }) } end)
    for _, big in ipairs({ false, true }) do
        local height, width, ground = draw("bars", big); same(height, big and 490 or 158)
        local ann, ben = painted("who1", 3), painted("who2", 3); same(#ann, 3, "up, down, down the day after"); same(#ben, 1)
        local gold = ann[1][4] / 300000 -- pixels for a copper
        same(math.floor((ann[1][4] - ann[2][4] * 3) + .5), 0, "10g down is a third of 30g up"); assert(math.abs(ben[1][4] + 1 - 200000 * gold) < .01, "a line between them"); assert(math.abs(ben[1][2] + ben[1][4] + 1 - ann[1][2]) < .01, "one over the other")
        same(ann[1][2] + ann[1][4], ann[2][2], "they meet at zero"); same(ann[1][3], big and 20 or 18); assert(ann[3][1] > ann[1][1] and ann[3][2] == ann[2][2])
        -- The mark is at the result: 40g on the first day, -5g on the second one
        local marks = painted("text", 5); same(#marks, 2); assert(math.abs(ann[2][2] - marks[1][2] - 1 - 400000 * gold) < .01); assert(math.abs(marks[2][2] + 1 - ann[3][2] - 50000 * gold) < .01)
        same(texts():find("%+40g") ~= nil, big, "over the bar, only in the large one"); same(texts():find("%-5g ") ~= nil, big)
        -- Under the mouse: who, and why; the result when there are two
        local tip = over(ground, .1, big); same(tip, "24 déc. 2026 | Ann = +20g 00s |     Pièces ramassées = +20g 00s |     Quêtes = +10g 00s |     Réparations = -10g 00s | Ben = +20g 00s |     Ventes HV = +20g 00s | Résultat = +40g 00s")
        assert(GameTooltip.lines[2]:find("^|T" .. ns.Skin.white .. ":9:9:0:0:8:8:0:8:0:8:" .. math.floor(color.who1[1] * 255 + .5) .. ":"), GameTooltip.lines[2]); assert(GameTooltip.lines[6]:find(("8:%d:%d:%d|t "):format(math.floor(color.who2[1] * 255 + .5), math.floor(color.who2[2] * 255 + .5), math.floor(color.who2[3] * 255 + .5)), 1, true))
        same(over(ground, .5, big), "25 déc. 2026 | Ann = -5g 00s |     Vols = -5g 00s"); same(over(ground, .9, big), "26 déc. 2026 | Pas d'or gagné ni dépensé."); C.move(5, 5); same(T.tooltip(), nil)

        -- What they own: Ann 100g then 120g then 115g, Ben 50g then 70g over it. From zero up.
        height, width, ground = draw("gold", big); same(height, big and 490 or 140)
        ann, ben = painted("who1", 3), painted("who2", 3); assert(#ann == #ben and #ann >= 3)
        for i = 2, #ann do same(ann[i][1], math.floor(ann[i][1]), "no seam"); assert(math.abs(ann[i - 1][1] + ann[i - 1][3] - ann[i][1]) < .01, "side by side") end
        local zero, last = ground[2] + ground[4], #ann; local pixel = ann[last][4] / 1150000
        for i = 1, last do assert(math.abs(ann[i][2] + ann[i][4] - zero) < .01, "it stands on zero"); assert(math.abs(ben[i][2] + ben[i][4] - ann[i][2]) < .01, "one on the other") end
        assert(math.abs(ann[1][4] - 1200000 * pixel) < 200000 * pixel + .01); assert(math.abs(ben[last][4] - 700000 * pixel) < .01, "the end is their gold now")
        tip = over(ground, .001, big); assert(tip:find("Or = 150g 00s", 1, true), "before the first change: " .. tip); tip = over(ground, .999, big); assert(tip:find("Or = 185g 00s", 1, true), tip); assert(over(ground, .3, big):find("^24 déc") or T.tooltip():find("^25 déc"), T.tooltip())
        same(texts():find("Total", 1, true) ~= nil, big); if big then assert(texts():find(" Ann ", 1, true) and texts():find("115g 00s", 1, true) and texts():find("70g 00s", 1, true) and texts():find("185g 00s", 1, true) and not texts():find(" Me ", 1, true), texts()) end
        C.move(5, 5)
    end
end

-- Ten characters: four colours and the others, in every period; nothing leaves the graph, and it stays light
local WHO = { "Ann", "Ben", "Cid", "Dan", "Eve", "Fay", "Gus", "Hal", "Ida", "Jon" }
local function crowd(days)
    return function()
        local list, gold = {}, {}
        for back = days, 1, -1 do for i, who in ipairs(WHO) do
            if (back * 7 + i * 3) % 5 < 3 or back == days then
                local had, up, down = gold[i] or i * 100000, (back * 7919 * i) % 90000, (back * 104729 * i) % 80000; if had + up < down then down = 0 end
                list[#list + 1] = session(who, back + i / 24, had, { loot = up, merchant = up % 7001 }, { repair = down, trainer = down % 3001 }); gold[i] = list[#list].to
            end
        end end
        return list
    end
end
for _, days in ipairs({ 1, 3, 12, 30, 170, 400 }) do
    begin(days == 30 and "forever" or nil, crowd(days))
    for _, span in ipairs(days > 30 and { "month", "quarter", "year" } or { "year" }) do for _, big in ipairs({ false, true }) do for _, graph in ipairs({ "bars", "gold" }) do
        local why = days .. " " .. span .. " " .. graph .. (big and " large" or ""); local height, width, ground = draw(graph, big, span)
        assert(rects() <= 1650, why .. ": " .. rects() .. " rectangles")
        C.each(function(w)
            local b = (w.kind == "Texture" and w.color or w.kind == "FontString" and w.text ~= "") and C.box(w)
            if not b then return end
            assert(b[1] >= 99.9 and b[1] + b[3] <= 100 + width + 1, why .. ": beside it " .. tostring(w.text)); assert(b[2] >= 99.9 and b[2] + b[4] <= 100 + height + 1, why .. ": over or under it " .. tostring(w.text) .. " " .. b[2])
            if w.kind == "Texture" and w.sub >= 3 then assert(b[1] >= ground[1] - 1.01 and b[1] + b[3] <= ground[1] + ground[3] + 1.01 and b[2] >= ground[2] - 2.01 and b[2] + b[4] <= ground[2] + ground[4] + 2.01, why .. ": out of the plot") end
        end, canvas.frame)
        for _, name in ipairs({ "who1", "who2", "who3", "who4", "others" }) do assert(#painted(name, 3) > 0, why .. ": no " .. name) end
        -- The names of the axis and the ones at the right do not touch
        local list = {}; C.each(function(w) if w.kind == "FontString" and w.text ~= "" then list[#list + 1] = { C.box(w), w.text } end end, canvas.frame)
        for i, one in ipairs(list) do for j = i + 1, #list do local a, b = one[1], list[j][1]; assert(a[1] + a[3] <= b[1] or b[1] + b[3] <= a[1] or a[2] + a[4] <= b[2] + 3 or b[2] + b[4] <= a[2] + 3, why .. ": " .. one[2] .. " over " .. list[j][2]) end end
        if graph == "bars" then -- all of it, and nothing twice: the pieces of a bar are its amounts
            local up, pieces, lines = 0, 0, 0; for _, bar in ipairs(of.bars) do up = up + bar.up + bar.down; for _ in pairs(ns.People.inBar(of, bar)) do lines = lines + 2 end end
            for _, name in ipairs({ "who1", "who2", "who3", "who4", "others" }) do pieces = pieces + tall(painted(name, 3)) end
            local p0; C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == color.axis[1] and w.color[2] == color.axis[2] then p0 = C.box(w)[2] end end, canvas.frame); assert(p0)
            local high = 0; for _, bar in ipairs(of.bars) do high = math.max(high, bar.up) end; local pixel = (p0 - ground[2]) / (high * 1.05)
            assert(math.abs(pieces - up * pixel) <= lines, why .. ": " .. pieces .. " instead of " .. up * pixel)
        end
        -- Many under the mouse: the characters, then the sources of all; no more lines than a screen has
        for _, part in ipairs({ .001, .2, .5, .8, .999 }) do local tip = over(ground, part, big); assert(tip and #GameTooltip.lines <= 18, why .. ": " .. tostring(tip)) end
        C.move(5, 5)
    end end end
end
begin(nil, crowd(3)); local _, _, ground = draw("bars", false); local tip = over(ground, .1); assert(tip:find("6 autres = ", 1, true) and tip:find("|   |     ", 1, true) and tip:find("Résultat = ", 1, true), tip); same(select(2, tip:gsub("Pièces ramassées", "")), 1, "once, for all of them")
C.move(5, 5)

-- More sources than there is room for: the largest three, the rest in one line that adds up
begin(nil, function() return { session("Ann", 1, 1000000, { loot = 500, quest = 400, merchant = 300, mail = 200 }, { repair = 100, trade = 50 }) } end)
_, _, ground = draw("bars", false); same(over(ground, .1), "25 déc. 2026 | Ann = +12s 50c |     Pièces ramassées = +5s |     Quêtes = +4s |     Ventes marchand = +3s |     3 autres sources = +50c"); C.move(5, 5)

begin(nil, function() return { session("Ann", 1, 1000000, { loot = 100, quest = 90, merchant = 80, auction = 70 }, { trainer = 5000, repair = 1 }) } end)
_, _, ground = draw("bars", false); tip = over(ground, .1); assert(tip:find("Ann = -46s 61c |     Entraîneur = -50s |     Pièces ramassées = +1s |     Quêtes = +90c |     3 autres sources = ", 1, true), "a large cost comes first: " .. tip); C.move(5, 5)

-- Nobody has gold, or it is not known: an empty graph, no error; the gold of one that is not known is not drawn
begin(nil, function() return { session("Ann", 1, 0, {}, {}) } end); for _, big in ipairs({ false, true }) do draw("bars", big); assert(texts():find("Pas d'or gagné ni dépensé.", 1, true)); draw("gold", big); same(#painted("who1", 3), 0) end
begin(nil, function() local one = session("Ann", 1, 0, { loot = 70000 }, {}); one.from, one.to = nil, nil; return { one, session("Ben", 1, 10000, { loot = 10000 }, {}) } end); draw("gold", true); assert(texts():find(" Ben ", 1, true) and not texts():find(" Ann ", 1, true)); draw("bars", true); same(#painted("who1", 3) + #painted("who2", 3) + #painted("who3", 3), 2)

-- A gain of today at the end of a month: the days before it stay what they were, small and large
begin(nil, function() return { session("Ann", 29, 1000000, { loot = 10000 }, {}), session("Ann", .1, 1010000, { loot = 9000000 }, {}), session("Ben", 20, 0, { loot = 500 }, {}) } end)
for _, big in ipairs({ false, true }) do
    local _, _, plot_ = draw("gold", big); local ann, last = painted("who1", 3), nil; last = ann[#ann]; assert(#ann > 1 and last[3] < plot_[3] * .021, last[3])
    for i = 1, #ann - 1 do assert(ann[i][4] < last[4] * .2, "before the gain: " .. ann[i][4]) end; assert(math.abs(last[1] + last[3] - plot_[1] - plot_[3]) < .01, "up to the end")
end
-- Days of losses only: the results stay inside the graph
begin(nil, function() return { session("Ann", 2, 9000000, {}, { trainer = 4000000 }), session("Ben", 1, 9000000, {}, { trainer = 4130000 }) } end)
draw("bars", true); C.each(function(w) if w.kind == "FontString" and w.text:find("^%-4") and C.box(w)[2] < 300 then assert(C.box(w)[2] >= 100, w.text .. " " .. C.box(w)[2]) end end, canvas.frame); assert(texts():find("%-413g") and texts():find("%-400g"))

-- Nearly all of it belongs to one, below or over the others: each name has its own two lines, in the order of the parts and inside the graph
for _, rich in ipairs({ 1, 7 }) do
    begin(nil, function() local list = {}; for i = 1, 7 do list[i] = session(WHO[i], 9 - i, i == rich and 100000000 or 1000 * i, { loot = 100 * i }, {}) end; return list end); draw("gold", true)
    local at, low = {}, nil; C.each(function(w) if w.kind == "FontString" and w.text ~= "" and C.box(w)[1] > 1010 and w.font == 13 and not w.number then at[#at + 1] = { y = C.box(w)[2], text = w.text } end end, canvas.frame)
    same(#at, 6, "four, the others and all"); same(at[6].text, "Total"); for _, one in ipairs(at) do assert(not low or low - one.y >= 39.9, one.text .. ": " .. one.y .. " under " .. tostring(low)); low = one.y; assert(one.y >= 100 and one.y <= 560, one.text .. " " .. one.y) end
end

-- One that spent all it had still has a part in the graph: it is named, with nothing left
begin(nil, function() return { session("Ann", 9, 900000, { loot = 100000 }, {}), session("Ben", 5, 700000, {}, { trainer = 700000 }) } end); draw("gold", true)
assert(texts():find(" Ben ", 1, true) and texts():find(" 0c ", 1, true) and not texts():find(" Me ", 1, true), texts())

-- The names of the months under the large one do not touch, wherever the history begins
C.letters = dofile("tests/letters.lua")
for _, language in ipairs({ "deDE", "frFR", "enUS" }) do
    C.locale = language
    for ago = 200, 360, 20 do
        begin("forever", function() return { session("Ann", ago, 900000, { loot = 100000 }, {}) } end); local _, _, ground = draw("gold", true); same(of.unit, "month")
        local row = {}; C.each(function(w) if w.kind == "FontString" and w.text ~= "" then local b = C.box(w); if b[2] > ground[2] + ground[4] and b[1] < ground[1] + ground[3] then row[#row + 1] = b end end end, canvas.frame)
        table.sort(row, function(a, b) return a[1] < b[1] end); assert(#row > 4)
        for i = 2, #row do local gap = row[i][1] - row[i - 1][1] - row[i - 1][3]; assert(gap >= 10, language .. " " .. ago .. ": " .. gap) end
    end
end
C.locale, C.letters = "frFR", nil

-- Amounts of 999999g each: the results over the bars are left out when they do not fit, all of them
begin(nil, function() local list = {}; for i = 1, 30 do list[i] = session("Ann", i, 0, { loot = 2000000000 }, {}); list[i].to = 0 end; list[31] = session("Ben", 3.2, 0, { loot = 100 }, {}); return list end)
draw("bars", true); assert(not texts():find("+", 1, true), texts())

print("ok")

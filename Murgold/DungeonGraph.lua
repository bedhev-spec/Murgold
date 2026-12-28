-- The two graphs of the chosen dungeon, under the list, below a bar that hides them: the gold during its latest farms, and what each farm gave per hour in two parts, the oldest at the left.
local _, ns = ...
local Skin, Canvas, Plot, Blocks, Run, Farms, State, Text, money, L = ns.Skin, ns.Canvas, ns.Plot, ns.Blocks, ns.Run, ns.Farms, ns.State, ns.Text, ns.Prices.money, ns.L
local SIZE = Plot.WIDE
local DungeonGraph = {}
ns.DungeonGraph = DungeonGraph

local LINES, BARS = 10, 40 -- farms shown: the latest that count
local CUT = 3 -- times the usual amount: one lucky farm must not flatten the others
local SLOTS = 6 -- at least: one farm alone is no wall
local NAMED = 12 -- farms, at most, with their amount above
local LEFT, TOP, HIGH = 14, 328, 28 -- of the bar above

local canvas, bar

-- The item that gave the most of a farm: name, auction gold. Nil when it is no more than a quarter of it.
local function best(run)
    local sum, top, gold = Run.totals(run), nil, 0
    for item, part in pairs(sum.items) do
        if item > 0 and (part.ah > gold or part.ah == gold and top and item < top) then top, gold = item, part.ah end
    end
    if gold > sum.ah / 4 then return Text.item(run.items[top]), gold end
end

-- The auction gold of a farm over its time, as the points of Plot.steps, and the most it had.
local function curve(run)
    local ev, points, units, gold, peak, last = run.ev, {}, {}, 0, 0, nil
    local pixel = run.seconds / SIZE.width -- one point for each: a long farm has thousands of loots, and the mouse reads them at every move
    for i = 1, #ev, 4 do
        local t, item = ev[i], ev[i + 2]
        units[item] = units[item] or select(2, Run.value(run, item, 1))
        gold = gold + units[item] * ev[i + 3]
        peak = math.max(peak, gold)
        if not last or t - last >= pixel then
            points[#points + 1], points[#points + 2], last = t, gold, t
        else
            points[#points] = gold
        end
    end
    return { run = run, points = points, gold = gold, peak = peak }
end

local THIN = { thick = 1, alpha = .38 }
local function lines(c, x, y, of)
    local list, top, length, high = {}, 1, 1, 100
    for i = 1, math.min(#of.counted, LINES) do
        local one = curve(of.counted[i])
        list[i], length, high = one, math.max(length, one.run.seconds), math.max(high, one.peak)
        if one.gold > list[top].gold then top = i end
    end
    local p = Plot.new(c, x, y, SIZE, SIZE.height, 14, SIZE.right, 0, high * 1.06, length)
    Plot.times(p)
    local last, first = list[1], top > 1 and list[top] or nil
    for _, boss in ipairs(last.run.boss) do
        local at = p.x(math.min(boss.t, length))
        c:rect(at, p.top, 1, p.bottom - p.top, "flag", 2)
        c:badge(at - 7, p.top - 14, 14)
    end
    for _, one in ipairs(list) do
        local color, look = "caption", THIN
        if one == last then color, look = "ah", {} elseif one == first then color, look = "gain", {} end
        look.stop = one.run.seconds
        Plot.steps(p, one.points, one == last and 6 or one == first and 5 or 4, function() return color end, nil, look)
    end
    Plot.hover(p, function(t, add)
        for _, boss in ipairs(last.run.boss) do
            if math.abs(math.min(boss.t, length) - t) < length * .012 then
                GameTooltip:AddLine(boss.name or "Boss")
                break
            end
        end
        local now, before = Plot.at(last.points, t), first and Plot.at(first.points, t)
        add(L("Time"), Text.duration(t))
        add(L("Latest, %1", Text.day(last.run.start)), money(now))
        if first then add(L("Best, %1", Text.day(first.run.start)), money(before)) end
        return t, { t <= last.run.seconds and { now, "ah" } or false, first and t <= first.run.seconds and { before, "gain" } } -- none after the end of a line
    end)
    local key, others = { { "ah", L("Latest") } }, #list - (first and 2 or 1)
    if first then key[2] = { "gain", L("Best") } end
    if others > 0 then key[#key + 1] = { "caption", others > 1 and L("The others") or L("The other") } end
    return key
end

local function bars(c, x, y, of)
    local farms = of.counted
    local count, usual = math.min(#farms, BARS), of.usual.rate
    local function at(i) return farms[count + 1 - i] end -- from the left
    local function whole(rate) return money(rate < 100 and rate or math.floor(rate / 100) * 100) end
    local rates, names, amounts, top, several, day, amount = {}, {}, {}, 0, false, 0, 0
    local low, good, firsts, side = {}, {}, {}, 0 -- the two parts per hour, and the first one in words
    for i = 1, count do
        local run = at(i)
        rates[i], names[i] = Run.rate(Run.totals(run).ah, run.seconds), Text.day(run.start)
        low[i], good[i] = Farms.parts(run)
        low[i], good[i] = Run.rate(low[i], run.seconds), Run.rate(good[i], run.seconds)
        amounts[i], firsts[i] = whole(rates[i]), whole(low[i])
        top, several = math.max(top, rates[i]), several or run.guid ~= at(1).guid
        day, amount = math.max(day, Plot.width(names[i], SIZE.font)), math.max(amount, Plot.width(amounts[i], SIZE.font))
        side = math.max(side, Plot.width(firsts[i], SIZE.font))
    end
    if usual > 0 then top = math.min(top, usual * CUT) end
    local p = Plot.new(c, x, y, SIZE, SIZE.height, 14, SIZE.right, 0, math.max(top, 100) * (count <= NAMED and 1.18 or 1.08), math.max(count, SLOTS))
    local room = (p.right - p.left) / p.length
    local bar, told = math.min(46, room * .62), count <= NAMED and amount + 4 <= room
    local first = count - of.usual.count + 1 -- of those that make the usual amount
    local reach = bar / 2 + 5 + side -- of an amount beside its bar: free of the next one, and inside the graph
    local beside = told and reach + 4 <= room - math.max(bar, amount) / 2 and p.x(count - .5) + reach <= p.right
    p.thick = bar + 2
    local step, named = math.max(1, math.ceil((day + 4 + math.max(0, day - room) / 2) / room)), nil -- between two names, from the right; the last one is moved to stay inside
    for i = count, 1, -1 do
        local middle, high = p.x(i - .5), p.y(math.min(rates[i], top))
        local edge, solid = math.max(high, p.y(low[i])), i == count and 1 or i < first and .35 or .6 -- between the two parts
        c:rect(middle - bar / 2, edge, bar, p.bottom - edge, "ah", 3, solid)
        c:rect(middle - bar / 2, high, bar, edge - high - 1, "gain", 3, solid)
        if beside and low[i] > 0 and good[i] > 0 then
            local level = math.min(edge, p.bottom - 8)
            if not of.few and i >= first and math.abs(level - p.y(usual)) < 9 then level = p.y(usual) + 9 end
            c:number(firsts[i], middle + bar / 2 + 5, level, SIZE.font, "ah", "LEFT")
        end
        if told and rates[i] > 0 then
            local over = high - 9
            if not of.few and i >= first and math.abs(over - p.y(usual)) < 8 then over = p.y(usual) - 9 end -- not under the line of the usual amount
            c:number(amounts[i], middle, over, SIZE.font, "text", "CENTER")
        end
        if rates[i] > top then c:glyph("down", middle - 4, high - (told and 25 or 10), 8, "caption") end
        if (count - i) % step == 0 then
            local half = Plot.width(names[i], SIZE.font) / 2
            if names[i] ~= named then c:text(names[i], math.max(p.left + half, math.min(p.right - half, middle)), p.foot, SIZE.font, "muted", "CENTER") end
            named = names[i]
        end
    end
    if not of.few then
        local from = p.x(math.max(first, 1) - 1)
        c:rect(from, p.y(usual) - 1, p.x(count) - from, 2, "text", 5)
    end
    Plot.hover(p, function(t, add)
        local index = math.min(count, math.floor(t) + 1)
        local run = at(index)
        GameTooltip:AddLine(Text.when(run.start))
        add(L("AH per hour"), money(rates[index]))
        add(L("Coins, gray and white"), money(low[index]) .. " " .. L("/ h"))
        add(L("Green or better"), money(good[index]) .. " " .. L("/ h"))
        add(L("Gold (AH)"), money(Run.totals(run).ah))
        add(L("Length"), Text.duration(run.seconds))
        if several then add(L("Character"), Text.who(run)) end
        local item, gold = best(run)
        if item then add(L("Best item"), item .. " " .. money(gold)) end
        return index - .5
    end)
    return { { "ah", L("Coins, gray and white"), true }, { "gain", L("Green or better"), true }, not of.few and { "text", L("Usual") } or nil }
end

-- The bar over the graph; or, when it is hidden, the one that brings it back, at the foot of the list. of: a line of Dungeons.
local function drawBar(of)
    local hidden = MurgoldDB.noGraph
    local can, width = of.usual or not hidden, hidden and 520 or SIZE.width
    bar.frame:ClearAllPoints()
    if hidden then bar.frame:SetPoint("BOTTOMLEFT", LEFT, 9) else bar.frame:SetPoint("TOPLEFT", LEFT, -TOP) end
    bar.frame:SetSize(width, HIGH)
    bar.frame:SetEnabled(can and true or false)
    bar:draw(function(c)
        c:rect(0, 0, width, HIGH, "mark", 0, can and .36 or .08)
        c:outline(0, 0, width, HIGH, "mark", 1, can and .8 or .25)
        c:rect(0, 0, 3, HIGH, can and "mark" or "muted", 2)
        local title = c:text(not can and L("No farm graph yet") or hidden and L("Show detailed farm graph") or L("Farm graph"), 14, HIGH / 2, can and 15 or 14, can and "heading" or "muted")
        local x, right = 26 + math.ceil(title:GetStringWidth()), width - (can and 34 or 14)
        if not hidden then right = right - math.ceil(c:text(L("Hide"), right, HIGH / 2 + 1, 13, "body", "RIGHT"):GetStringWidth()) - 12 end
        c:text(of.place .. " · " .. Text.farms(#of.farms), x, HIGH / 2 + 1, 13, can and "body" or "muted", "LEFT", right - x)
        if can then c:glyph("down", width - 23, HIGH / 2 - 5, 10, "title", hidden) end
    end)
end

function DungeonGraph.build(parent)
    local button = CreateFrame("Button", nil, parent)
    Skin.fill(button:CreateTexture(nil, "HIGHLIGHT"), "text", .08):SetAllPoints(button)
    button:SetScript("OnClick", function()
        if not State.calm() then return end
        State.showGraph(MurgoldDB.noGraph)
        if not MurgoldDB.noGraph then Skin.arrive(canvas.frame) end
    end)
    button:Hide() -- until it has a place
    bar = Canvas.new(button)
    canvas = Canvas.new(CreateFrame("Frame", nil, parent))
    canvas.frame:SetPoint("TOPLEFT")
    canvas.frame:SetSize(SIZE.width + 2 * LEFT, TOP + 59 + SIZE.height)
end

-- Drawn again only when one of its farms changed: the window draws at each loot. The totals of a farm are a new table after each change in it.
local drawn = {}
local function changed(of)
    local now = { MurgoldDB.byFarm or false }
    for i = 1, math.min(#of.counted, BARS) do now[i + 1] = Run.totals(of.counted[i]) end
    local same = #now == #drawn
    for i = 1, #now do same = same and now[i] == drawn[i] end
    drawn = now
    return not same
end

-- of: a line of Dungeons, or nil when there is none to show.
function DungeonGraph.show(of)
    if not canvas then return end -- build failed, and said so
    local open = of ~= nil and not MurgoldDB.noGraph
    canvas.frame:SetShown(open)
    bar.frame:SetShown(of ~= nil)
    if of then Skin.try(drawBar, of) end -- an error in it must not keep the graph of another dungeon on the screen
    if not open or not changed(of) then return end
    canvas:draw(function(c)
        if not of.usual then
            c:text(L("No graph for this dungeon yet."), LEFT + SIZE.width / 2, TOP + 107, 14, "text", "CENTER")
            return c:text(L("It takes a farm of 5 minutes or more, with a price addon."), LEFT + SIZE.width / 2, TOP + 129, 13, "muted", "CENTER")
        end
        local count, byFarm = math.min(#of.counted, LINES), MurgoldDB.byFarm
        local function pick(way) return function()
            MurgoldDB.byFarm = way
            State.changed()
        end end
        Blocks.choices(c, LEFT, TOP + 47, { { ns.P(count, "Latest farm", "Last %1 farms"), not byFarm, pick(nil) }, { L("Farm by farm"), byFarm, pick(true) } })
        Blocks.key((byFarm and bars or lines)(c, LEFT, TOP + 59, of))(c, LEFT + SIZE.width, TOP + 47)
    end)
end

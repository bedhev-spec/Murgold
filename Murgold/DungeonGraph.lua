-- The two graphs of the chosen dungeon, under the list, with a button that hides them: the gold during its latest farms, and what each farm gave per hour in two parts, the oldest at the left.
local _, ns = ...
local Read, Skin, Canvas, Plot, Blocks, Run, Farms, Dungeons, Sources, State, Text, money, L = ns.Read, ns.Skin, ns.Canvas, ns.Plot, ns.Blocks, ns.Run, ns.Farms, ns.Dungeons, ns.Sources, ns.State, ns.Text, ns.Prices.money, ns.L
local SIZE = Plot.WIDE
local DungeonGraph = {}
ns.DungeonGraph = DungeonGraph

local LINES, BARS = 10, 40 -- farms shown: the latest that count
local CUT = 3 -- times the usual amount: one lucky farm must not flatten the others
local SLOTS = 6 -- at least: one farm alone is no wall
local NAMED = 12 -- farms, at most, with their amount above
local LEFT, TOP, HIGH, MIDDLE = 14, 339, 23, 12 -- of the button, beside the choices

local canvas, button

-- The item that gave the most of a farm: name, gold. Nil when it is no more than a quarter of it.
local function best(run, kind)
    local sum, top, gold = Run.totals(run), nil, 0
    for item, part in pairs(sum.items) do
        if item > 0 and (part[kind] > gold or part[kind] == gold and top and item < top) then top, gold = item, part[kind] end
    end
    if gold > sum[kind] / 4 then return Text.item(run.items[top]), gold end
end

-- The gold of a farm over its time, as the points of Plot.steps, and the most it had.
local function curve(run, kind)
    local ev, points, units, gold, peak, last = run.ev, {}, {}, 0, 0, nil
    local pixel = run.seconds / SIZE.width -- one point for each: a long farm has thousands of loots, and the mouse reads them at every move
    for i = 1, #ev, 4 do
        local t, item = ev[i], ev[i + 2]
        units[item] = units[item] or select(kind == "ah" and 2 or 1, Run.value(run, item, 1))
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
-- The latest farm, the best and the worst by the gold they gave, and the others behind them.
local function lines(c, x, y, of, kind)
    local list, top, low, length, high = {}, 1, 1, 1, 100
    for i = 1, math.min(#of.counted, LINES) do
        local one = curve(of.counted[i], kind)
        list[i], length, high = one, math.max(length, one.run.seconds), math.max(high, one.peak)
        if one.gold > list[top].gold then top = i end
        if one.gold < list[low].gold then low = i end
    end
    local p = Plot.new(c, x, y, SIZE, SIZE.height, 14, SIZE.right, 0, high * 1.06, length)
    Plot.times(p)
    local last, best, worst = list[1], list[top], list[low]
    if best.gold == worst.gold then best, worst = nil, nil end
    local function tint(one) return one == best and "gain" or one == worst and "loss" or one == last and "ah" or nil end
    local signs = Read.colorblind()
    local function mark(one) return signs and (one == best and "best" or one == worst and "worst" or "last") or nil end
    local placed = {}
    local function free(x, y)
        for _, at in ipairs(placed) do if math.abs(at[1] - x) < Blocks.MARK and math.abs(at[2] - y) < Blocks.MARK then return false end end
        return true
    end
    -- At the end of its line, or further back on it when another sign is there
    local function sign(one, color)
        local t, y, pixel = one.run.seconds, p.y(one.gold), length / (p.right - p.left)
        while t > 0 and not free(p.x(t), y) do
            t = math.max(0, t - Blocks.MARK * pixel)
            y = p.y(Plot.at(one.points, t + 2 * pixel)) -- Plot.steps draws gains this close as one
        end
        placed[#placed + 1] = { p.x(t), y }
        Blocks.mark(c, mark(one), p.x(t), y, color)
    end
    for _, boss in ipairs(last.run.boss) do
        local at = p.x(math.min(boss.t, length))
        c:rect(at, p.top, 1, p.bottom - p.top, "flag", 2)
        c:badge(at - 7, p.top - 14, 14)
    end
    for _, one in ipairs(list) do
        local color = tint(one)
        local look = color and {} or THIN
        look.stop = one.run.seconds
        Plot.steps(p, one.points, one == last and 6 or color and 5 or 4, function() return color or "caption" end, nil, look)
        if color and signs then sign(one, color) end
    end
    Plot.hover(p, function(t, add)
        for _, boss in ipairs(last.run.boss) do
            if math.abs(math.min(boss.t, length) - t) < length * .012 then
                GameTooltip:AddLine(boss.name or "Boss")
                break
            end
        end
        add(L("Time"), Text.duration(t))
        local marks = {}
        local function point(one, name)
            local gold = Plot.at(one.points, t)
            add(name, money(gold))
            marks[#marks + 1] = t <= one.run.seconds and { gold, tint(one) } or false -- none after the end of a line
        end
        point(last, L("Latest, %1", Text.day(last.run.start)))
        if best and best ~= last then point(best, L("Best, %1", Text.day(best.run.start))) end
        if worst and worst ~= last then point(worst, L("Worst, %1", Text.day(worst.run.start))) end
        return t, marks
    end)
    local key = { { tint(last), best == last and L("Latest and best") or worst == last and L("Latest and worst") or L("Latest"), mark = mark(last) } }
    if best and best ~= last then key[#key + 1] = { "gain", L("Best"), mark = mark(best) } end
    if worst and worst ~= last then key[#key + 1] = { "loss", L("Worst"), mark = mark(worst) } end
    local others = #list - #key
    if others > 0 then key[#key + 1] = { "caption", others > 1 and L("The others") or L("The other") } end
    return key
end

local function bars(c, x, y, of, kind)
    local farms = of.counted
    local count, usual = math.min(#farms, BARS), of.usual.rate
    local function at(i) return farms[count + 1 - i] end -- from the left
    local function whole(rate) return money(rate < 100 and rate or math.floor(rate / 100) * 100) end
    local perHour = Farms.perHour() -- in words, as the bars were drawn
    local rates, names, amounts, top, several, day, amount = {}, {}, {}, 0, false, 0, 0
    local low, good, firsts, side = {}, {}, {}, 0 -- the two parts per hour, and the first one in words
    for i = 1, count do
        local run = at(i)
        rates[i], names[i] = Run.rate(Run.totals(run)[kind], run.seconds), Text.day(run.start)
        low[i], good[i] = Farms.parts(run, kind)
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
    local step = math.max(1, math.ceil((day + 4 + math.max(0, day - room) / 2) / room)) -- between two names, from the right; the last one is moved to stay inside
    Plot.names(p, count, step, function(i) return names[i] end)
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
    end
    if not of.few then
        local from = p.x(math.max(first, 1) - 1)
        c:rect(from, p.y(usual) - 1, p.x(count) - from, 2, "text", 5)
    end
    Plot.pick(p, count, bar, function(index, add)
        local run = at(index)
        GameTooltip:AddLine(Text.when(run.start))
        add(perHour, money(rates[index]))
        add(L("Coins, gray and white"), money(low[index]) .. " " .. L("/ h"))
        add(L("Green or better"), money(good[index]) .. " " .. L("/ h"))
        add(kind == "ah" and L("Gold (AH)") or L("Vendor gold"), money(Run.totals(run)[kind]))
        add(L("Length"), Text.duration(run.seconds))
        if several then add(L("Character"), Text.who(run)) end
        local item, gold = best(run, kind)
        if item then add(L("Best item"), item .. " " .. money(gold)) end
    end)
    return { { "ah", L("Coins, gray and white"), true }, { "gain", L("Green or better"), true }, not of.few and { "text", L("Usual") } or nil }
end

-- The button at the right over the graph; or, when it is hidden, the one that brings it back, at the foot of the list. of: a line of Dungeons.
local function drawButton(of)
    local hidden = MurgoldDB.noGraph
    local can = of.usual or not hidden
    local name = not can and L("No farm graph yet") or hidden and L("Show farm graph") or L("Hide")
    local width = math.ceil(Plot.width(name, 13, "text")) + (can and 45 or 24)
    button.width = width
    button.frame:ClearAllPoints()
    if hidden then button.frame:SetPoint("BOTTOMLEFT", LEFT, 12) else button.frame:SetPoint("TOPLEFT", LEFT + SIZE.width - width, -TOP) end
    button.frame:SetSize(width, HIGH)
    button.frame:SetEnabled(can and true or false)
    button:draw(function(c)
        c:box(0, 0, width, HIGH, "well", "frame", 0, nil, can and 1 or .4)
        c:text(name, 12, MIDDLE, 13, can and "text" or "muted")
        if can then c:glyph("down", width - 21, 7, 9, "title", hidden) end
    end)
end

function DungeonGraph.build(parent)
    local b = CreateFrame("Button", nil, parent)
    Skin.fill(b:CreateTexture(nil, "HIGHLIGHT"), "text", .08):SetAllPoints(b)
    ns.Controls.click(b, function()
        if not State.calm() then return end
        State.showGraph(MurgoldDB.noGraph)
        Skin.slide(canvas.frame, MurgoldDB.noGraph)
    end)
    b:Hide() -- until it has a place
    button = Canvas.new(b)
    canvas = Canvas.new(CreateFrame("Frame", nil, parent))
    canvas.frame:SetPoint("TOPLEFT")
    canvas.frame:SetScript("OnHide", ns.guard(function(self) if MurgoldDB.noGraph then self:Hide() end end)) -- with the window or the whole interface, in the middle of a slide that then never ends
    canvas.frame:SetSize(SIZE.width + 2 * LEFT, TOP + 48 + SIZE.height)
end

-- Drawn again only when one of its farms, the kind of price or the colorblind mode changed: the window draws at each loot. The totals of a farm are a new table after each change in it.
local drawn = {}
local function changed(of, kind)
    local now = { MurgoldDB.byFarm or false, kind, Read.colorblind() }
    for i = 1, math.min(#of.counted, BARS) do now[i + 3] = Run.totals(of.counted[i]) end
    local same = #now == #drawn
    for i = 1, #now do same = same and now[i] == drawn[i] end
    drawn = now
    return not same
end

-- of: a line of Dungeons, or nil when there is none to show.
function DungeonGraph.show(of)
    if not canvas then return end -- build failed, and said so
    local open, kind = of ~= nil and not MurgoldDB.noGraph, Sources.kind()
    canvas.frame:SetShown(open) -- hidden at once, also in the middle of a slide
    button.frame:SetShown(of ~= nil)
    if of then Skin.try(drawButton, of) end -- an error in it must not keep the graph of another dungeon on the screen
    if not open or not changed(of, kind) then return end
    local now = drawn
    drawn = {} -- until it is there: after an error it is drawn again
    canvas:draw(function(c)
        if not of.usual then
            c:text(L("No graph for this dungeon yet."), LEFT + SIZE.width / 2, TOP + 107, 14, "text", "CENTER")
            return c:text(Dungeons.need(), LEFT + SIZE.width / 2, TOP + 129, 13, "muted", "CENTER")
        end
        local count, byFarm = math.min(#of.counted, LINES), MurgoldDB.byFarm
        local function pick(way) return function()
            MurgoldDB.byFarm = way
            State.set("at", State.at)
        end end
        local room = SIZE.width - (button.width or 0) - 16 - Blocks.choices(c, LEFT, TOP + MIDDLE, { { ns.P(count, "Latest farm", "Last %1 farms"), not byFarm, pick(nil) }, { L("Farm by farm"), byFarm, pick(true) } })
        c:rect(LEFT, TOP + 28, SIZE.width, 1, "columnLine", 0)
        local parts = (byFarm and bars or lines)(c, LEFT, TOP + 48, of, kind)
        for _, part in ipairs(parts) do room = room - math.ceil(Plot.width(part[2], 12)) - 29 end
        local below = room < 0 -- long words, in French and German
        Blocks.key(parts)(c, LEFT + SIZE.width - (below and 0 or (button.width or 0) + 16), TOP + (below and 38 or MIDDLE))
    end)
    drawn = now
end

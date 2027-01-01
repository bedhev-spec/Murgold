-- The graphs, small in the detail and large over the window: gold of a farm (also under its bar, there alone or after the other farms since the login), gold of a session,
-- gold owned over a long time, and earned and spent by day, week or month.
local _, ns = ...
local Plot, Run, Purse, Text, money, signed, L = ns.Plot, ns.Run, ns.Purse, ns.Text, ns.Prices.money, ns.Prices.signed, ns.L
local SMALL, BIG = Plot.SMALL, Plot.BIG
local Graph = {}
ns.Graph = Graph

-- Adds a farm to two lines, its gold at auction and at the vendor: from a time on, and from the amounts a and v on. Returns the amounts at its end.
-- apart: seconds, closer points are one. finds: a list for what is worth more than least.
local function gather(run, from, a, v, ah, vendor, apart, finds, least)
    local own, auction = {}, {} -- of one piece of each item: a long farm has thousands of events, drawn again every 2 s
    for i = 1, #run.ev, 4 do
        local t, item, count = from + run.ev[i], run.ev[i + 2], run.ev[i + 3]
        if not own[item] then own[item], auction[item] = Run.value(run, item, 1) end
        local atAuction, last = auction[item] * count, #ah
        a, v = a + atAuction, v + own[item] * count
        if not apart or last == 0 or t - ah[last - 1] >= apart then
            ah[last + 1], vendor[last + 1] = t, t
            last = last + 2
        end
        ah[last], vendor[last] = a, v
        if finds and item > 0 and atAuction > least then finds[#finds + 1] = { t = t, gold = atAuction, total = a, item = run.items[item] } end
    end
    return a, v
end

-- priced: with auction prices; without them there is only the line of the vendor.
function Graph.run(c, x, y, run, seconds, priced, size)
    local height, big = size.height or 142, size == BIG
    local ah, vendor, finds = {}, {}, {}
    local a, v = gather(run, 0, 0, 0, ah, vendor, nil, finds, Run.totals(run).ah * .04) -- smaller finds are never named
    local length, names = math.max(seconds, 1), {}
    for index, boss in ipairs(run.boss) do names[index] = { t = math.min(boss.t, length), name = boss.name or "Boss" } end
    local top, right, rows = 14, size.right, 0
    if big then top, right, rows = Plot.flags(names, length) end
    local p = Plot.new(c, x, y, size, height, top, right, 0, (a > 0 and math.max(a, 100) or 10000) * 1.06, length)
    Plot.times(p)
    if big then
        Plot.drawFlags(p, y, names, rows)
    else
        for _, boss in ipairs(names) do
            c:rect(p.x(boss.t), p.top, 1, p.bottom - p.top, "flag", 2)
            c:badge(math.min(p.x(boss.t), p.right - 7) - 7, p.top - 14, 14) -- the panel cuts what is wider
        end
    end
    Plot.steps(p, vendor, 4, function() return "vendor" end)
    if priced then Plot.steps(p, ah, 5, function() return "ah" end, .1) end
    table.sort(finds, function(one, two) return one.gold > two.gold or one.gold == two.gold and one.t < two.t end)
    if big then
        -- Above and left of a rise the graph is empty: the biggest finds are named there, when there is room.
        local boxes = {}
        for index = 1, math.min(6, #finds) do
            local find = finds[index]
            local text = Text.item(find.item, true) .. " +" .. money(find.gold)
            local fx, fy = p.x(find.t), p.y(find.total)
            local left, free = fx - 9 - Plot.width(text, BIG.font), true
            for _, box in ipairs(boxes) do if left < box.x and fx > box.left and math.abs(box.y - fy) < 17 then free = false end end
            if free and left >= p.left + 4 and fy >= p.top + 8 then
                boxes[#boxes + 1] = { left = left, x = fx, y = fy }
                c:glyph("dot", fx - 4, fy - 4, 8, "ah")
                c:text(text, fx - 9, fy, BIG.font, "body", "RIGHT")
            end
        end
        local low = p.y(v)
        if priced then
            local high = math.min(p.y(a), low - 34)
            for _, boss in ipairs(names) do
                if boss.row == 0 and p.x(boss.t) + boss.width > p.right then high = math.max(high, p.top + 17) end -- its name is over the amounts
            end
            Plot.tail(p, L("AH"), money(a), high)
            low = math.max(low, high + 34)
        end
        Plot.tail(p, L("Vendor"), money(v), low)
    end
    Plot.hover(p, function(t, add)
        for _, boss in ipairs(names) do
            if math.abs(boss.t - t) < length * .02 then
                GameTooltip:AddLine(boss.name)
                break
            end
        end
        for _, find in ipairs(finds) do -- the largest first
            if find.gold <= a * .08 then break end
            if math.abs(find.t - t) < length * .015 then
                add(Text.item(find.item), "+" .. money(find.gold))
                break
            end
        end
        local nowAh, nowVendor = Plot.at(ah, t), Plot.at(vendor, t)
        add(L("Time"), Text.duration(t))
        if priced then add(L("AH"), money(nowAh)) end
        add(L("Vendor"), money(nowVendor))
        return t, { { nowVendor, "vendor" }, priced and { nowAh, "ah" } or nil }
    end)
    return height
end

-- What the farms before the last one of this list bring to the next graph. They are over: to make again only when one changes.
function Graph.before(farms)
    local all, before = 0, { ah = {}, vendor = {}, a = 0, v = 0, seconds = 0, farms = {} }
    for i = 1, #farms - 1 do all = all + farms[i].seconds end
    for index, run in ipairs(farms) do
        before.farms[index] = { from = before.seconds, place = run.place }
        if index < #farms then
            before.a, before.v = gather(run, before.seconds, before.a, before.v, before.ah, before.vendor, all / 400) -- 400: wider than the graph
            before.seconds = before.seconds + run.seconds
        end
    end
    return before
end
-- The farms since the login in a row, without the time between them: it ends at the time and the gold that the bar shows. run: the last one, in progress.
function Graph.farms(c, x, y, before, run, seconds, priced, size)
    local ah, vendor, farms, length = {}, {}, before.farms, math.max(before.seconds + seconds, 1)
    farms[#farms].place = run.place -- it may still get its place. Here and not under the mouse: that would keep the farm in memory after its end
    for i = 1, #before.ah do ah[i], vendor[i] = before.ah[i], before.vendor[i] end
    local a, v = gather(run, before.seconds, before.a, before.v, ah, vendor)
    local p = Plot.new(c, x, y, size, size.height, 14, size.right, 0, (a > 0 and math.max(a, 100) or 10000) * 1.06, length)
    Plot.times(p)
    for index, farm in ipairs(farms) do
        local from, to = p.x(farm.from), p.x(farms[index + 1] and farms[index + 1].from or length)
        if index > 1 then c:rect(from, p.top, 1, p.bottom - p.top, "flag", 2) end
        for _, name in ipairs({ "Farm " .. index, tostring(index) }) do -- the longest that has room over its part
            if Plot.width(name, size.font) + 6 <= to - from then
                c:text(name, from + 3, p.top - 7, size.font, "muted")
                break
            end
        end
    end
    Plot.steps(p, vendor, 4, function() return "vendor" end)
    if priced then Plot.steps(p, ah, 5, function() return "ah" end, .1) end
    Plot.hover(p, function(t, add)
        local index = 1
        while farms[index + 1] and farms[index + 1].from <= t do index = index + 1 end
        add("Farm " .. index, Text.place(farms[index].place))
        local nowAh, nowVendor = Plot.at(ah, t), Plot.at(vendor, t)
        add(L("Time"), Text.duration(t))
        if priced then add(L("AH"), money(nowAh)) end
        add(L("Vendor"), money(nowVendor))
        return t, { { nowVendor, "vendor" }, priced and { nowAh, "ah" } or nil }
    end)
end

function Graph.session(c, x, y, of, farms, big)
    local size, height, points = big and BIG or SMALL, big and BIG.height or 158, Purse.line(of)
    local length, low, high = math.max(Purse.length(of), 1), 0, 0
    for i = 2, #points, 2 do low, high = math.min(low, points[i]), math.max(high, points[i]) end
    local pad = math.max(high - low, 10000) * .06
    high = high + pad
    if low < 0 then low = low - pad end
    local names, top, right, rows = {}, 10, size.right, 0
    for index, farm in ipairs(farms) do names[index] = { t = farm.from, name = Text.place(farm.run.place) } end
    if big then top, right, rows = Plot.flags(names, length) end
    local p = Plot.new(c, x, y, size, height, top, right, low, high, length)
    Plot.times(p)
    for _, farm in ipairs(farms) do c:rect(p.x(farm.from), p.top, p.x(farm.to) - p.x(farm.from), p.bottom - p.top, "band", 0) end
    Plot.steps(p, points, 5, function(copper) return copper < 0 and "loss" or "gain" end, .14)
    if big then
        Plot.drawFlags(p, y, names, rows)
        local last = points[#points] or 0
        Plot.tail(p, L("Result"), signed(last), p.y(last))
    end
    Plot.hover(p, function(t, add)
        local copper = Plot.at(points, t)
        add(L("Clock"), date("%H:%M", of.start + t))
        add(L("Since login"), signed(copper))
        for _, farm in ipairs(farms) do if t >= farm.from and t <= farm.to then add("Farm", Text.place(farm.run.place)) end end
        return t, { { copper, copper < 0 and "loss" or "gain" } }
    end)
    return height
end

-- big: true, or the size for another page, as in Plot.
local function sizeOf(big) return type(big) == "table" and big or big and BIG or SMALL end

-- The dates under the gold over a long time, for the graphs of one character and of all.
function Graph.dates(p, of, big)
    local c, size = p.c, p.size
    local marks, short = big and 8 or 2, of.length < ns.History.SHORT
    if big == true and of.unit == "month" then marks = 6 end -- "Sept. 2026" is long
    if short then
        marks = math.min(marks, math.floor(of.length / 60)) -- no hour twice
    elseif size.still and of.length < 8 * 86400 then -- one name per day, where it begins
        local first = date("*t", of.from)
        marks = -1
        for n = 0, 8 do
            local at = math.max(0, time({ year = first.year, month = first.month, day = first.day + n, hour = 0 }) - of.from)
            if at < of.length * .95 and (n == 0 or at > of.length * .08) then c:text(Text.day(of.from + at), p.x(at), p.foot, size.font, "muted") end
        end
    end
    for i = 0, marks do
        local t = i == 0 and 0 or of.length * i / marks
        local at = of.from + t
        local text = short and Text.hour(at) or of.unit == "month" and Text.month(at) or Text.day(at)
        c:text(text, p.x(t), p.foot, size.font, "muted", i == 0 and "LEFT" or i == marks and "RIGHT" or "CENTER")
    end
end

-- What was owned over a long time. It changes at the end of each session; within them too when it is short.
function Graph.gold(c, x, y, of, big)
    local size, points = sizeOf(big), of.points
    local height = size.height or 140
    local low, high = of.open, of.open
    for i = 2, #points, 2 do low, high = math.min(low, points[i]), math.max(high, points[i]) end
    local pad = math.max((high - low) * .06, high == low and high * .005 or 0, 600) -- a flat line has round amounts beside it too
    low, high = low < high / 2 and 0 or math.max(0, low - pad), high + pad -- from 0, unless that would flatten the line
    local p = Plot.new(c, x, y, size, height, 10, size == BIG and Plot.NAMED or size.right, low, high, of.length)
    p.start, p.id = of.open, "gold"
    Graph.dates(p, of, big)
    Plot.steps(p, points, 5, function() return "coin" end, size.wash)
    if size == BIG then Plot.tail(p, L("Gold"), money(of.close), p.y(of.close)) end
    Plot.hover(p, function(t, add)
        local copper = t < (points[1] or t + 1) and of.open or Plot.at(points, t)
        GameTooltip:AddLine(Text.date(of.from + t))
        add(L("Gold"), money(copper))
        return t, { { copper, "coin" } }
    end)
    return height
end

function Graph.barName(of, index) -- in its tooltip
    local at = of.bars[index].at
    if of.unit == "month" then return Text.month(at) end
    return of.unit == "week" and L("From %1 to %2", Text.date(math.max(at, of.from)), Text.date(at + 6 * 86400)) or Text.date(at)
end
-- The plot of the bars with its names below. most: how wide a bar may be. Returns it, the width of a bar and the height.
function Graph.columns(c, x, y, of, big, most)
    local size, high, low, bars = sizeOf(big), 0, 0, of.bars
    local height = size.height or 158
    for _, one in ipairs(bars) do high, low = math.max(high, one.up), math.max(low, one.down) end
    local least = math.max(high, low) -- of each side: 1g, or less when no bar reaches it
    least = least > 0 and math.max(100, math.min(10000, least)) or 10000
    high, low = math.max(high, least), math.max(low, least)
    local p = Plot.new(c, x, y, size, height, 8, size.right, -low * 1.05, high * 1.05, #bars)
    local bar = math.min(most, (p.right - p.left) / #bars * .75)
    p.thick, p.id = bar + 2, "bars"
    if Purse.sum(of.earned) + Purse.sum(of.spent) == 0 then c:text(L("No gold earned or spent."), (p.left + p.right) / 2, p.y(0) - 16, 13, "muted", "CENTER") end
    local step = math.max(1, math.ceil((#bars - 1) / (big and 10 or 3))) -- between two names
    for i, one in ipairs(bars) do
        if (#bars - i) % step == 0 then
            local name = of.unit == "month" and Text.month(one.at) or Text.day(one.at)
            local half = Plot.width(name, size.font) / 2
            c:text(name, math.max(p.left + half, math.min(p.right - half, p.x(i - .5))), p.foot, size.font, "muted", "CENTER")
        end
    end
    return p, bar, height
end
function Graph.bars(c, x, y, of, big)
    local p, bar, height = Graph.columns(c, x, y, of, big, big and 20 or 7)
    local bars, zero = of.bars, p.y(0)
    for i, one in ipairs(bars) do
        local middle = p.x(i - .5)
        c:rect(middle - bar / 2, p.y(one.up), bar, zero - p.y(one.up), "gain", 3)
        c:rect(middle - bar / 2, zero, bar, p.y(-one.down) - zero, "loss", 3)
        local before = bars[i - 1]
        if before then c:line(p.x(i - 1.5), p.y(before.up - before.down), middle, p.y(one.up - one.down), "text") end
    end
    Plot.hover(p, function(t, add)
        local index = math.min(#bars, math.floor(t) + 1)
        local one = bars[index]
        GameTooltip:AddLine(Graph.barName(of, index))
        add(L("Earned"), money(one.up))
        add(L("Spent"), money(one.down))
        add(L("Result"), signed(one.up - one.down))
        return index - .5
    end)
    return height
end

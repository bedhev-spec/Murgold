-- The three graphs, small in the detail and large over the window (the one of a farm also under its bar): gold of a farm, gold of a session, gold by day.
local _, ns = ...
local Plot, Run, Purse, Text, money, signed = ns.Plot, ns.Run, ns.Purse, ns.Text, ns.Prices.money, ns.Prices.signed
local SMALL, BIG = Plot.SMALL, Plot.BIG
local Graph = {}
ns.Graph = Graph

-- priced: with auction prices; without them there is only the line of the vendor.
function Graph.run(c, x, y, run, seconds, priced, size)
    local height, big = size.height or 142, size == BIG
    local ah, vendor, finds, a, v = {}, {}, {}, 0, 0
    local least = Run.totals(run).ah * .04 -- smaller finds are never named
    for i = 1, #run.ev, 4 do
        local t, item, count = run.ev[i], run.ev[i + 2], run.ev[i + 3]
        local atVendor, atAuction = Run.value(run, item, count)
        a, v = a + atAuction, v + atVendor
        ah[#ah + 1], ah[#ah + 2], vendor[#vendor + 1], vendor[#vendor + 2] = t, a, t, v
        if item > 0 and atAuction > least then finds[#finds + 1] = { t = t, gold = atAuction, total = a, item = run.items[item] } end
    end
    local length, names = math.max(seconds, 1), {}
    for index, boss in ipairs(run.boss) do names[index] = { t = math.min(boss.t, length), name = boss.name or "Boss" } end
    local top, right, rows = 14, size.right, 0
    if big then top, right, rows = Plot.flags(names, length) end
    local p = Plot.new(c, x, y, size, height, top, right, 0, math.max(a, 10000) * 1.06, length)
    Plot.times(p)
    if big then
        Plot.drawFlags(p, x, y, names, rows)
    else
        for _, boss in ipairs(names) do
            c:rect(p.x(boss.t), p.top, 1, p.bottom - p.top, "flag", 2)
            c:glyph("down", p.x(boss.t) - 4, p.top - 9, 8, "caption")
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
        if priced then Plot.tail(p, "HV", money(a), math.min(p.y(a), low - 34)) end
        Plot.tail(p, "Vendeur", money(v), low)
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
        add("Temps", Text.duration(t))
        if priced then add("HV", money(nowAh)) end
        add("Vendeur", money(nowVendor))
        return t, { { nowVendor, "vendor" }, priced and { nowAh, "ah" } or nil }
    end)
    return height
end

function Graph.session(c, x, y, of, farms, big)
    local size, height, points = big and BIG or SMALL, big and BIG.height or 158, of.gold
    local length, low, high = math.max(Purse.length(of), 1), 0, 0
    for i = 2, #points, 2 do low, high = math.min(low, points[i]), math.max(high, points[i]) end
    local pad = math.max(high - low, 10000) * .06
    high = high + pad
    if low < 0 then low = low - pad end
    local names, top, right, rows = {}, 10, size.right, 0
    for index, farm in ipairs(farms) do names[index] = { t = farm.from, name = farm.run.place } end
    if big then top, right, rows = Plot.flags(names, length) end
    local p = Plot.new(c, x, y, size, height, top, right, low, high, length)
    Plot.times(p)
    for _, farm in ipairs(farms) do c:rect(p.x(farm.from), p.top, p.x(farm.to) - p.x(farm.from), p.bottom - p.top, "title", 0, .09) end
    Plot.steps(p, points, 5, function(copper) return copper < 0 and "loss" or "gain" end, .14)
    if big then
        Plot.drawFlags(p, x, y, names, rows)
        local last = points[#points] or 0
        Plot.tail(p, "Résultat", signed(last), p.y(last))
    end
    Plot.hover(p, function(t, add)
        local copper = Plot.at(points, t)
        add("Heure", date("%H:%M", of.start + t))
        add("Depuis la connexion", signed(copper))
        for _, farm in ipairs(farms) do if t >= farm.from and t <= farm.to then add("Farm", farm.run.place) end end
        return t, { { copper, copper < 0 and "loss" or "gain" } }
    end)
    return height
end

function Graph.days(c, x, y, days, big)
    local size, height, high, low = big and BIG or SMALL, big and BIG.height or 178, 10000, 10000
    for _, day in ipairs(days) do high, low = math.max(high, day.up), math.max(low, day.down) end
    local p = Plot.new(c, x, y, size, height, 8, size.right, -low * 1.05, high * 1.05, #days)
    local bar, zero = big and 20 or 7, p.y(0)
    p.thick = bar + 2
    for i, day in ipairs(days) do
        local middle = p.x(i - .5)
        c:rect(middle - bar / 2, p.y(day.up), bar, zero - p.y(day.up), "gain", 3)
        c:rect(middle - bar / 2, zero, bar, p.y(-day.down) - zero, "loss", 3)
        local before = days[i - 1]
        if before then c:line(p.x(i - 1.5), p.y(before.up - before.down), middle, p.y(day.up - day.down), "text") end
        local show = big and i % 3 == 0 or not big and (i == 1 or i == 11 or i == 21 or i == 30)
        if show then c:text(Text.day(day.at), middle, p.foot, size.font, "muted", i == 1 and "LEFT" or i == 30 and "RIGHT" or "CENTER") end
    end
    Plot.hover(p, function(t, add)
        local index = math.min(#days, math.floor(t) + 1)
        local day = days[index]
        GameTooltip:AddLine(Text.day(day.at))
        add("Gagné", money(day.up))
        add("Dépensé", money(day.down))
        add("Résultat", signed(day.up - day.down))
        return index - .5
    end)
    return height
end

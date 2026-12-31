-- The graphs of all characters, each one in its colour, small in the detail and large over the window: what they earned and spent by day, week or month, and what they own over time.
local _, ns = ...
local Skin, Plot, Graph, People, Purse, money, signed, L = ns.Skin, ns.Plot, ns.Graph, ns.People, ns.Purse, ns.Prices.money, ns.Prices.signed, ns.L
local SMALL, BIG = Plot.SMALL, Plot.BIG
local PeopleGraph = {}
ns.PeopleGraph = PeopleGraph

local COLUMNS = 100 -- of the gold over time: a year has a thousand sessions, and each column is up to fifteen rectangles
local NAMED = 150 -- room at the right of the large one, for the names
local LINES = 40 -- between two names there
local FEW = 3 -- so many characters each have their own sources in the tooltip

-- A square in a colour, inside a text.
local function square(tint)
    local c = Skin.color[tint]
    return ("|T%s:9:9:0:0:8:8:0:8:0:8:%d:%d:%d|t "):format(Skin.white, math.floor(c[1] * 255 + .5), math.floor(c[2] * 255 + .5), math.floor(c[3] * 255 + .5))
end
PeopleGraph.square = square

-- Where gold came from and went, the largest first, on no more than most lines.
local function sources(add, earned, spent, most)
    local rows = Purse.rows(earned, 1)
    for _, one in ipairs(Purse.rows(spent, 2)) do rows[#rows + 1] = { name = one.name, copper = -one.copper } end
    table.sort(rows, function(a, b)
        local x, y = math.abs(a.copper), math.abs(b.copper)
        return x > y or x == y and (a.copper > b.copper or a.copper == b.copper and a.name < b.name)
    end)
    local shown, rest = #rows > most and most - 1 or #rows, 0
    for i, one in ipairs(rows) do if i <= shown then add("    " .. one.name, signed(one.copper)) else rest = rest + one.copper end end
    if #rows > shown then add("    " .. L("%1 more sources", #rows - shown), signed(rest)) end
end

-- The tooltip of a bar: who earned and spent, and why. owned: their gold at this moment, or nil.
local function told(add, of, index, owned)
    local bar, shown = of.bars[index], People.of(of).shown
    local list, played, earned, spent = People.inBar(of, bar), {}, {}, {}
    for i in ipairs(shown) do if list[i] and Purse.sum(list[i].earned) + Purse.sum(list[i].spent) > 0 then played[#played + 1] = i end end
    GameTooltip:AddLine(Graph.barName(of, index))
    if #played == 0 then GameTooltip:AddLine(L("No gold earned or spent."), unpack(Skin.color.muted)) end
    for _, i in ipairs(played) do
        local one = list[i]
        add(square(shown[i].tint) .. Skin.paint(shown[i].name, "tip"), signed(Purse.sum(one.earned) - Purse.sum(one.spent)))
        if #played <= FEW then sources(add, one.earned, one.spent, 4) end
        for reason, copper in pairs(one.earned) do earned[reason] = (earned[reason] or 0) + copper end
        for reason, copper in pairs(one.spent) do spent[reason] = (spent[reason] or 0) + copper end
    end
    if #played > FEW then
        GameTooltip:AddLine(" ")
        sources(add, earned, spent, 6)
    end
    if #played > 1 then add(L("Result"), signed(bar.up - bar.down)) end
    if owned then add(L("Gold"), money(owned)) end
end

-- "+32g": the result over a bar.
local function short(copper)
    local size, sign = math.abs(copper), copper < 0 and "-" or copper > 0 and "+" or ""
    if size >= 9950 then return sign .. math.floor(size / 10000 + .5) .. "g" end
    if size >= 100 then return sign .. math.floor(size / 100 + .5) .. "s" end
    return sign .. math.floor(size + .5) .. "c"
end

-- Up what each one earned, down what it spent, and a mark for the result.
function PeopleGraph.bars(c, x, y, of, big)
    local p, bar, height = Graph.columns(c, x, y, of, big, big and 20 or 18)
    local shown, slot, fits = People.of(of).shown, (p.right - p.left) / #of.bars, big
    for _, one in ipairs(of.bars) do fits = fits and Plot.width(short(one.up - one.down), 13) + 6 <= slot end -- all of them or none
    local wide = math.min(bar + 2, slot)
    for i, one in ipairs(of.bars) do
        local list, middle, up, down = People.inBar(of, one), p.x(i - .5), 0, 0
        for k, who in ipairs(shown) do
            if list[k] then
                local more, less = Purse.sum(list[k].earned), Purse.sum(list[k].spent)
                local foot, top = p.y(up) - (up > 0 and 1 or 0), p.y(-down) + (down > 0 and 1 or 0) -- a line of the ground between two of them
                c:rect(middle - bar / 2, p.y(up + more), bar, foot - p.y(up + more), who.tint, 3)
                c:rect(middle - bar / 2, top, bar, p.y(-down - less) - top, who.tint, 3)
                up, down = up + more, down + less
            end
        end
        if up + down > 0 then
            local at = p.y(up - down)
            c:rect(middle - wide / 2, at - 2, wide, 4, "well", 4)
            c:rect(middle - wide / 2, at - 1, wide, 2, "text", 5)
            if fits then c:number(short(up - down), middle, math.max(p.top, p.y(up) - 9), 13, "text", "CENTER") end
        end
    end
    Plot.hover(p, function(t, add)
        local index = math.min(#of.bars, math.floor(t) + 1)
        told(add, of, index)
        return index - .5
    end)
    return height
end

-- Calls seen(t, gold) before each change, and without a time at the end. gold: what each one shown has then, always the same table.
local function walk(of, seen)
    local people, held, gold = People.of(of), {}, {}
    for i in ipairs(people.shown) do gold[i] = 0 end
    for who, one in pairs(of.people) do
        if one.open then
            held[who] = one.open
            gold[people.where[who]] = gold[people.where[who]] + one.open
        end
    end
    for i = 1, #of.points, 2 do
        seen(of.points[i], gold)
        local who, copper = of.movers[i], of.movers[i + 1]
        gold[people.where[who]], held[who] = gold[people.where[who]] + copper - held[who], copper
    end
    seen(nil, gold)
end

-- The names at the right of the large one, each beside its part, with its gold now. drawn: the ones that had gold at some time.
local function names(p, shown, tops, drawn)
    local list, c, floor = {}, p.c, p.bottom + LINES - 18
    for i, one in ipairs(shown) do
        if one.close and drawn[i] then list[#list + 1] = { name = one.name, tint = one.tint, copper = one.close, y = (tops[i] + (tops[i - 1] or p.bottom)) / 2 } end
    end
    local all = 0
    for _, one in ipairs(list) do all = all + one.copper end
    list[#list + 1] = { name = L("Total"), copper = all, y = tops[#tops] }
    for _, one in ipairs(list) do
        one.y = math.min(one.y, floor - LINES)
        floor = one.y
    end
    local roof = p.top + 14 - LINES
    for i = #list, 1, -1 do
        list[i].y = math.max(list[i].y, roof + LINES)
        roof = list[i].y
    end
    for _, one in ipairs(list) do
        local left = p.right + (one.tint and 23 or 9)
        if one.tint then c:rect(p.right + 9, one.y - 14, 9, 9, one.tint, 1) end
        c:text(one.name, left, one.y - 9, BIG.font, "muted", "LEFT", p.x0 + BIG.width - left)
        c:number(money(one.copper), left, one.y + 7, BIG.font + 1, "text")
    end
end

-- What each one owns, one over the other: the top is the gold of all of them.
function PeopleGraph.gold(c, x, y, of, big)
    local size, height, high = big and BIG or SMALL, big and BIG.height or 140, 0
    local shown = People.of(of).shown
    walk(of, function(_, gold)
        local all = 0
        for _, copper in ipairs(gold) do all = all + copper end
        high = math.max(high, all)
    end)
    local p = Plot.new(c, x, y, size, height, 10, big and NAMED or size.right, 0, math.max(high * 1.06, 100), of.length)
    p.id = "gold"
    Graph.dates(p, of, big)
    local least, parts, tops, drawn = (p.right - p.left) / COLUMNS, { { x = p.left } }, {}, {} -- parts: of the time, where nothing seems to change
    local function heights(gold)
        local list, all = {}, 0
        for i, copper in ipairs(gold) do
            all = all + copper
            list[i] = p.y(all)
        end
        return list
    end
    walk(of, function(t, gold)
        local last = parts[#parts]
        last.tops = heights(gold)
        if not t then return end
        local at = math.floor(math.min(p.x(t), p.right - least)) -- a whole pixel, or a seam shows between two parts. What changed just now has its own part too: it must not change what was before
        if at - last.x >= least then parts[#parts + 1] = { x = at } end
    end)
    for n, part in ipairs(parts) do
        local before, to, foot = parts[n - 1], parts[n + 1] and parts[n + 1].x or p.right, p.bottom
        for i, one in ipairs(shown) do
            local top = part.tops[i]
            if top < foot then
                drawn[i] = true
                c:rect(part.x, top, to - part.x, foot - top, one.tint, 3, .5)
                c:rect(part.x, top - 1, to - part.x, 2, one.tint, 4)
            end
            local last = before and before.tops[i]
            if last and math.abs(last - top) >= 1 and (top < foot or last < (before.tops[i - 1] or p.bottom)) then c:rect(part.x - 1, math.min(last, top) - 1, 2, math.abs(last - top) + 2, one.tint, 4) end
            foot = top
        end
        tops = part.tops
    end
    if big then names(p, shown, tops, drawn) end
    Plot.hover(p, function(t, add)
        local key, index = tonumber(date("%Y%m%d", of.from + t)), #of.bars
        while index > 1 and key < of.bars[index].key do index = index - 1 end
        told(add, of, index, t < (of.points[1] or t + 1) and of.open or Plot.at(of.points, t))
        return t
    end)
    return height
end

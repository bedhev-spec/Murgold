-- The farms of one dungeon as bars, the oldest at the left: auction gold per hour, and the usual amount as a line.
local _, ns = ...
local Plot, Run, Text, money = ns.Plot, ns.Run, ns.Text, ns.Prices.money
local DungeonGraph = {}
ns.DungeonGraph = DungeonGraph

local SMALL, BIG = 40, 200 -- farms shown: the latest that count
local CUT = 3 -- times the usual amount: one lucky farm must not flatten the others

-- The item that gave the most of a farm: name, auction gold. Nil when it is no more than a quarter of it.
local function best(run)
    local sum, top, gold = Run.totals(run), nil, 0
    for item, part in pairs(sum.items) do
        if item > 0 and (part.ah > gold or part.ah == gold and top and item < top) then top, gold = item, part.ah end
    end
    if gold > sum.ah / 4 then return Text.item(run.items[top]), gold end
end

-- of: a line of Dungeons. Its farms that count are the newest first.
function DungeonGraph.draw(c, x, y, of, big)
    local size, height, farms = big and Plot.BIG or Plot.SMALL, big and Plot.BIG.height or 142, of.counted
    local count, usual = math.min(#farms, big and BIG or SMALL), not of.few and of.usual.rate
    local function at(i) return farms[count + 1 - i] end -- from the left
    local rates, top, several = {}, 0, false
    for i = 1, count do
        rates[i] = Run.rate(Run.totals(at(i)).ah, at(i).seconds)
        top = math.max(top, rates[i])
        several = several or at(i).guid ~= at(1).guid
    end
    if usual and usual > 0 then top = math.min(top, usual * CUT) end
    local p = Plot.new(c, x, y, size, height, 12, size.right, 0, math.max(top, 100) * 1.04, count)
    local bar = math.min(big and 20 or 7, (p.right - p.left) / count * .75)
    local first = count - of.usual.count + 1 -- of those that make the usual amount
    p.thick = bar + 2
    local step, named = math.max(1, math.ceil((count - 1) / (big and 10 or 3))), nil -- between two names, from the right
    for i = count, 1, -1 do
        local middle, high = p.x(i - .5), p.y(math.min(rates[i], top))
        c:rect(middle - bar / 2, high, bar, p.bottom - high, "ah", 3, i < first and .4 or 1)
        if rates[i] > top then c:glyph("down", middle - 4, high - 10, 8, "caption") end
        if (count - i) % step == 0 then
            local name = Text.day(at(i).start)
            local half = Plot.width(name, size.font) / 2
            if name ~= named then c:text(name, math.max(p.left + half, math.min(p.right - half, middle)), p.foot, size.font, "muted", "CENTER") end
            named = name
        end
    end
    if usual then c:rect(p.x(math.max(first, 1) - 1), p.y(usual) - 1, p.right - p.x(math.max(first, 1) - 1), 2, "text", 5) end
    Plot.hover(p, function(t, add)
        local index = math.min(count, math.floor(t) + 1)
        local run = at(index)
        GameTooltip:AddLine(Text.when(run.start))
        add("HV par heure", money(rates[index]))
        add("Or (HV)", money(Run.totals(run).ah))
        add("Durée", Text.duration(run.seconds))
        if several then add("Personnage", Text.who(run)) end
        local item, gold = best(run)
        if item then add("Meilleur objet", item .. " " .. money(gold)) end
        return index - .5
    end)
    return height
end

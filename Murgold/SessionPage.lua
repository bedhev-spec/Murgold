-- The detail of the gold: one session, or all the sessions of a character over time, with their graphs.
local _, ns = ...
local Blocks, State, Graph, Sessions, Farms, Sales, Purse, Run, Text = ns.Blocks, ns.State, ns.Graph, ns.Sessions, ns.Farms, ns.Sales, ns.Purse, ns.Run, ns.Text
local People, PeopleGraph = ns.People, ns.PeopleGraph
local money, signed, L, P = ns.Prices.money, ns.Prices.signed, ns.L, ns.P
local SessionPage = {}
ns.SessionPage = SessionPage

local function whose() return State.all and L("All characters") or Text.who(State.ses) end
SessionPage.whose = whose

local BARS = { day = L("Per day"), week = L("Per week"), month = L("Per month") }
local LONG = {} -- large: the characters are named there, as their list is hidden
function LONG.gold(of)
    if State.all then return { id = "gold", title = L("Gold of your characters"), key = Blocks.key({}), draw = function(c, x, y, big) return PeopleGraph.gold(c, x, y, of, big) end } end
    return { id = "gold", title = L("Character's gold"), key = Blocks.key({}), draw = function(c, x, y, big) return Graph.gold(c, x, y, of, big) end }
end
function LONG.bars(of, large)
    if State.all then
        local parts = {}
        if large then for _, one in ipairs(People.of(of).shown) do if not one.idle then parts[#parts + 1] = { one.tint, one.name, true } end end end
        parts[#parts + 1] = { "text", L("Result") }
        return { id = "bars", title = BARS[of.unit], key = Blocks.key(parts, 130), draw = function(c, x, y, big) return PeopleGraph.bars(c, x, y, of, big) end }
    end
    return { id = "bars", title = BARS[of.unit], key = Blocks.key({ { "gain", L("Earned"), true }, { "loss", L("Spent"), true }, { "text", L("Result") } }),
        draw = function(c, x, y, big) return Graph.bars(c, x, y, of, big) end }
end

-- What is shown large: its title, its key and how to draw it.
function SessionPage.graph()
    if State.long() then
        local shown = LONG[State.history.open and State.graph or "bars"](State.history, true)
        shown.name, shown.about = whose(), L("Since %1", Text.date(State.history.from))
        return shown
    end
    local of, farms = State.ses, Sessions.farms(State.ses)
    return { title = L("Since login"), key = Blocks.key(#farms > 0 and { { "bandKey", L("Recorded farm"), true } } or {}), name = Text.who(of),
        about = Text.when(of.start) .. " · " .. Text.duration(Purse.length(of)),
        draw = function(c, x, y, big) return Graph.session(c, x, y, of, farms, big) end }
end

-- Earned and spent by reason, side by side.
local function reasons(c, y, earned, spent)
    y = Blocks.title(c, y, L("Where the gold comes from"))
    local low, wide, net = y, (Blocks.WIDTH - 25) / 2, Purse.sum(earned) - Purse.sum(spent)
    for index, side in ipairs({ { L("Earned"), earned }, { L("Spent"), spent } }) do
        local x, at = (index - 1) * (wide + 25), y + 22
        c:text(side[1], x, y + 10, 13, "caption")
        c:number(money(Purse.sum(side[2]), net), x + wide, y + 10, 14, "total", "RIGHT")
        c:rect(x, y + 20, wide, 1, "line", 0)
        local rows = Purse.rows(side[2], index)
        if #rows == 0 then rows[1] = { name = L("Nothing") } end
        for _, one in ipairs(rows) do
            c:text(one.name, x + ns.Skin.art.lead(one.name), at + 11, 12, "muted")
            if one.copper then c:number(money(one.copper), x + wide, at + 11, 13, "part", "RIGHT") end
            at = at + 18
        end
        low = math.max(low, at)
    end
    return low
end

-- The characters, the most gold first: what they made in this time and what they have now. A click opens the page of one, or shows who the others are.
local LINE, ARROW = 22, 16 -- height of one; room at the right for what a click does
local function characters(c, y, of)
    local people, open, lines = People.of(of), State.whole == "people", {}
    for _, one in ipairs(people.rows) do
        lines[#lines + 1] = one
        if one.list and open then for _, other in ipairs(one.list) do lines[#lines + 1] = other end end
    end
    y = Blocks.title(c, y, L("Per character")) + 18
    local idle = people.idle
    if #idle > 0 then -- left out; who they are is in the tooltip
        local tip = { L("No gold, and nothing earned\nor spent in this period:") }
        for i = 1, math.min(#idle, 12) do tip[#tip + 1] = idle[i] end
        if #idle > 12 then tip[#tip + 1] = P(#idle - 12, "and %1 other", "and %1 others") end
        local label = c:text(L("%1 without gold", #idle), 0, y - 10, 12, "muted")
        c:area(0, y - 19, math.ceil(label:GetStringWidth()) + 6, 18, nil, table.concat(tip, "\n"))
    end
    -- Each column is as wide as it needs, so a long name has the rest
    local right = Blocks.WIDTH - ARROW
    for _, column in ipairs({ { L("Gold now"), function(one) return one.close and money(one.close) or "—", "text" end }, { L("Result"), function(one) return signed(one.net), one.net > 0 and "up" or one.net < 0 and "down" or "text" end } }) do
        local wide = c:text(column[1], right, y - 10, 12, "muted", "RIGHT"):GetStringWidth()
        for i, one in ipairs(lines) do
            local amount, tint = column[2](one)
            wide = math.max(wide, c:number(amount, right, y + (i - .5) * LINE, 14, tint, "RIGHT"):GetStringWidth())
        end
        right = right - math.ceil(wide) - 14
    end
    for _, one in ipairs(lines) do
        local middle = y + LINE / 2
        if one.tint then c:rect(0, middle - 4, 9, 9, one.tint, 1) end
        Blocks.named(c, one.name, nil, 17, middle, 13, right - 17, one.tint and "body" or "muted")
        if one.list then c:glyph("down", Blocks.WIDTH - 9, middle - 4, 9, "title", open) else c:text("›", Blocks.WIDTH, middle, 14, "title", "RIGHT") end
        c:area(0, y, Blocks.WIDTH, LINE, one.list and function() State.unfold(not open and "people" or nil) end or function() State.person(one.ses) end)
        y = y + LINE
    end
    return y
end

-- Earned and spent by reason, each as a bar in the colours of the characters. The bars have one scale, so a longer one is always more gold.
local BAR = 140 -- where they begin
local function shares(c, y, of)
    y = Blocks.title(c, y, L("Where the gold comes from"))
    local shown, sides, top, wide = People.of(of).shown, { { L("Earned"), "earned" }, { L("Spent"), "spent" } }, 1, 0
    local net = Purse.sum(of.earned) - Purse.sum(of.spent)
    for index, side in ipairs(sides) do
        side.rows, side.y = Purse.rows(of[side[2]], index), y
        c:text(side[1], 0, y + 10, 13, "caption")
        c:number(money(Purse.sum(of[side[2]]), net), Blocks.WIDTH, y + 10, 14, "total", "RIGHT")
        c:rect(0, y + 20, Blocks.WIDTH, 1, "line", 0)
        if #side.rows == 0 then c:text(L("Nothing"), 0, y + 33, 13, "muted") end
        for i, one in ipairs(side.rows) do
            top = math.max(top, one.copper)
            wide = math.max(wide, c:number(money(one.copper), Blocks.WIDTH, y + 15 + i * 18, 14, "part", "RIGHT"):GetStringWidth())
        end
        y = y + 32 + 18 * math.max(1, #side.rows)
    end
    local room = Blocks.WIDTH - BAR - math.ceil(wide) - 10
    for _, side in ipairs(sides) do
        for i, one in ipairs(side.rows) do
            local middle, at, tip = side.y + 15 + i * 18, BAR, { one.name }
            Blocks.named(c, one.name, nil, 0, middle, 13, BAR - 8)
            for _, who in ipairs(shown) do
                local copper = who[side[2]][one.key] or 0
                if copper > 0 then
                    local long = room * copper / top
                    c:rect(at, middle - 4, long > 3 and long - 1 or long, 9, who.tint, 1)
                    at, tip[#tip + 1] = at + long, PeopleGraph.square(who.tint) .. who.name .. "  " .. money(copper)
                end
            end
            c:area(0, middle - 9, Blocks.WIDTH, 18, nil, table.concat(tip, "\n"))
        end
    end
    return y - 8
end

-- What was sold at the auction house, the most gold first, no more than most items. total: the auction gold of the page; what these items do not explain of it is on the last line.
local QUESTION = 134400 -- the game's question mark, for an item that neither a farm nor the bags gave
local function sold(c, y, total, most, list)
    if #list == 0 then return y end
    local width, rest, top = Blocks.WIDTH, total, math.max(1, list[1].gold)
    y = Blocks.title(c, y, L("Sold at the auction house"), nil, money(total))
    for i = 1, math.min(#list, most) do
        local one = list[i]
        c:rect(0, y + 1, math.max(1, width * (one.gold / top)), 33, "gain", 0, .2)
        if one.item then Blocks.picture(c, one.item, 4, y + 4, 27) else c:icon(QUESTION, 4, y + 4, 27, ns.Skin.color.muted) end
        local gold = c:number(money(one.gold), width - 5, y + 10, 14, "text", "RIGHT")
        Blocks.named(c, one.item and Text.item(one.item) or one.name, one.count > 1 and "× " .. one.count or nil, 39, y + 10, 13, width - 39 - 13 - math.ceil(gold:GetStringWidth()))
        c:text(one.count > 1 and L("%1 each", money(one.gold / one.count)) or L("sold once"), 39, y + 25, 12, "muted")
        if one.item then c:area(0, y, width, 35, nil, nil, one.item.link) end
        y, rest = y + 36, rest - one.gold
    end
    if rest >= 1 then
        c:text(#list > most and P(#list - most, "%1 more item, deposits returned", "%1 more items, deposits returned") or L("Deposits returned"), 39, y + 10, 13, "muted")
        c:number(money(rest), width - 5, y + 10, 14, "muted", "RIGHT")
        y = y + 20
    end
    return y
end

-- The result over some seconds, with what it makes per hour. gap: the part of it that came between the sessions, in no time.
local function result(net, seconds, gap)
    local rate = Run.rate(net - (gap or 0), seconds)
    local perHour, why = Blocks.average(rate, rate and signed(rate))
    return { L("Result"), signed(net), net < 0 and "down" or net > 0 and "up" or "text", { L("%1 per hour"), perHour, why } }
end
-- net: the result drawn beside it; while gold waits for its reason, now - before differs from it.
local function owned(live, now, before, net)
    return { live and L("Gold now") or L("Gold at logout"), now and money(now, net) or "—", "text", { L("%1 at the start"), before and money(before, net) or "—" } }
end

-- Farms with their gold; a click opens one.
local function farms(c, y, title, list)
    local top = 1
    for _, run in ipairs(list) do top = math.max(top, select(3, Farms.numbers(run)) or 0) end
    y = Blocks.title(c, y, title, Farms.unit())
    for _, run in ipairs(list) do
        local _, seconds, gold = Farms.numbers(run)
        y = Blocks.line(c, y, Text.place(run.place), Text.duration(seconds), gold and money(gold) or "—", (gold or 0) / top, function() State.farm(run) end)
    end
    return y
end

-- The sessions of this character before this one where gold moved, as many as there is room for.
local function before(c, y, low)
    local list, top, room = {}, 1, math.floor((low - y - Blocks.TITLE) / 20)
    for _, other in ipairs(Sessions.list()) do
        if #list < room and other.guid == State.ses.guid and other.start < State.ses.start then
            local earned, spent = Purse.totals(other)
            local net = Purse.sum(earned) - Purse.sum(spent)
            if net ~= 0 then list[#list + 1], top = { other, net }, math.max(top, math.abs(net)) end
        end
    end
    if #list == 0 then return y end
    y = Blocks.title(c, y, L("Previous sessions"), L("Result"))
    for _, one in ipairs(list) do
        local other, net = unpack(one)
        y = Blocks.line(c, y, Text.when(other.start), Text.duration(Purse.length(other)), signed(net), math.abs(net) / top, function() State.set("ses", other) end, net < 0 and "loss" or "gain")
    end
    return y
end

-- Of one session, or of all.
function SessionPage.figures(c, y)
    if State.long() then
        local of = State.history
        local net = Purse.sum(of.earned) - Purse.sum(of.spent)
        return Blocks.figures(c, y, { result(net, of.seconds, (of.earned.gap or 0) - (of.spent.gap or 0)), owned(State.all, of.close, of.open, net) })
    end
    local of = State.ses
    local earned, spent = Purse.totals(of)
    local net = Purse.sum(earned) - Purse.sum(spent)
    return Blocks.figures(c, y, { result(net, Purse.length(of)), owned(of == Purse.current(), of.to, of.from, net) })
end

-- low: where the page ends without scrolling.
function SessionPage.one(c, low)
    local of, mine, last, y = State.ses, {}, {}, 0
    local earned, spent = Purse.totals(of)
    local quiet = Purse.sum(earned) + Purse.sum(spent) == 0
    if quiet then
        c:text(L("No gold earned or spent."), 0, y + 11, 13, "muted")
        y = y + 24
    else
        y = reasons(c, Blocks.graph(c, y, SessionPage.graph()), earned, spent)
        local top = y
        y = sold(c, y, earned.auction or 0, 4, Sales.list({ of }, of.start))
        low = low + y - top -- the list takes no place from the previous sessions
    end
    for index, farm in ipairs(Sessions.farms(of)) do mine[index] = farm.run end
    if #mine > 0 then y = farms(c, y, L("Farms of this session"), mine) end
    y = before(c, y, low)
    if not quiet or #mine > 0 then return y end
    for i = #MurgoldDB.runs, 1, -1 do
        local run = MurgoldDB.runs[i]
        if run.guid == of.guid and #last < math.floor((low - y - Blocks.TITLE) / 20) then last[#last + 1] = run end
    end
    return #last > 0 and farms(c, y, L("Your latest farms"), last) or y
end

-- All the sessions of the character, or of all of them, as one.
function SessionPage.days(c)
    local of, y = State.history, 20
    c:text(ns.P(of.count, "%1 session · %2 played", "%1 sessions · %2 played", Text.duration(of.seconds)), 0, 9, 13, "muted")
    if State.all then
        y = Blocks.graph(c, shares(c, characters(c, y, of), of), LONG.bars(of))
        if of.open then y = Blocks.graph(c, y, LONG.gold(of)) end
    else
        if of.open then y = Blocks.graph(c, y, LONG.gold(of)) end
        y = reasons(c, Blocks.graph(c, y, LONG.bars(of)), of.earned, of.spent)
    end
    return sold(c, y, of.earned.auction or 0, 8, Sales.list(of.sessions, of.from))
end

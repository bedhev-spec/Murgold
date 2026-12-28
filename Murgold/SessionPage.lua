-- The detail of the gold: one session, or all the sessions of a character over time, with their graphs.
local _, ns = ...
local Blocks, State, Graph, Sessions, Farms, Sales, Purse, Run, Text = ns.Blocks, ns.State, ns.Graph, ns.Sessions, ns.Farms, ns.Sales, ns.Purse, ns.Run, ns.Text
local money, signed, L, P = ns.Prices.money, ns.Prices.signed, ns.L, ns.P
local SessionPage = {}
ns.SessionPage = SessionPage

local function whose() return State.all and L("All characters") or Text.who(State.ses) end
SessionPage.whose = whose

local BARS = { day = L("Per day"), week = L("Per week"), month = L("Per month") }
local LONG = {}
function LONG.gold(of)
    return { id = "gold", title = State.all and L("Gold of your characters") or L("Character's gold"), key = Blocks.key({}), draw = function(c, x, y, big) return Graph.gold(c, x, y, of, big) end }
end
function LONG.bars(of)
    return { id = "bars", title = BARS[of.unit], key = Blocks.key({ { "gain", L("Earned"), true }, { "loss", L("Spent"), true }, { "text", L("Result") } }),
        draw = function(c, x, y, big) return Graph.bars(c, x, y, of, big) end }
end

-- What is shown large: its title, its key and how to draw it.
function SessionPage.graph()
    if State.long() then
        local shown = LONG[State.history.open and State.graph or "bars"](State.history)
        shown.name, shown.about = whose(), L("Since %1", Text.date(State.history.from))
        return shown
    end
    local of, farms = State.ses, Sessions.farms(State.ses)
    return { title = L("Since login"), key = Blocks.key(#farms > 0 and { { "bandKey", L("Recorded farm"), true } } or {}), name = Text.who(of),
        about = Text.when(of.start) .. " · " .. Text.duration(Purse.length(of)),
        draw = function(c, x, y, big) return Graph.session(c, x, y, of, farms, big) end }
end

local TITLE = 40 -- what a title takes: the air above its band, and down to what is under it

-- The title of a part, in a band that sets it apart from the one above. What is at its right is a unit, or an amount. Returns the y below.
local function part(c, y, text, unit, amount)
    local width = Blocks.WIDTH
    y = y + 10
    c:rect(0, y, width, 24, "well", -1, .75)
    c:rect(0, y, width, 1, "line", 0)
    c:rect(0, y + 23, width, 1, "line", 0)
    c:text(text, 7, y + 12, 14, "heading")
    if amount then c:number(amount, width - 5, y + 12, 14, "part", "RIGHT") elseif unit then c:text(unit, width - 5, y + 12, 12, "muted", "RIGHT") end
    return y + TITLE - 10
end

-- Earned and spent by reason, side by side.
local function reasons(c, y, earned, spent)
    y = part(c, y, L("Where the gold comes from"))
    local low, wide = y, (Blocks.WIDTH - 25) / 2
    for index, side in ipairs({ { L("Earned"), earned }, { L("Spent"), spent } }) do
        local x, at = (index - 1) * (wide + 25), y + 22
        c:text(side[1], x, y + 10, 13, "caption")
        c:number(money(Purse.sum(side[2])), x + wide, y + 10, 14, "total", "RIGHT")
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

-- What was sold at the auction house, the most gold first, no more than most items. total: the auction gold of the page; what these items do not explain of it is on the last line.
local QUESTION = 134400 -- the game's question mark, for an item that neither a farm nor the bags gave
local function sold(c, y, total, most, list)
    if #list == 0 then return y end
    local width, rest, top = Blocks.WIDTH, total, math.max(1, list[1].gold)
    y = part(c, y, L("Sold at the auction house"), nil, money(total))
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
    return { L("Result"), signed(net), net < 0 and "down" or "up", { L("%1 per hour"), perHour, why } }
end
local function owned(live, now, before)
    return { live and L("Gold now") or L("Gold at logout"), now and money(now) or "—", "text", { L("%1 at the start"), before and money(before) or "—" } }
end

-- Farms with their gold; a click opens one.
local function farms(c, y, title, list)
    local top = 1
    for _, run in ipairs(list) do top = math.max(top, select(3, Farms.numbers(run)) or 0) end
    y = part(c, y, title, Farms.unit())
    for _, run in ipairs(list) do
        local _, seconds, gold = Farms.numbers(run)
        y = Blocks.line(c, y, Text.place(run.place), Text.duration(seconds), gold and money(gold) or "—", (gold or 0) / top, function() State.farm(run) end)
    end
    return y
end

-- The sessions of this character before this one where gold moved, as many as there is room for.
local function before(c, y, low)
    local list, top, room = {}, 1, math.floor((low - y - TITLE) / 20)
    for _, other in ipairs(Sessions.list()) do
        if #list < room and other.guid == State.ses.guid and other.start < State.ses.start then
            local earned, spent = Purse.totals(other)
            local net = Purse.sum(earned) - Purse.sum(spent)
            if net ~= 0 then list[#list + 1], top = { other, net }, math.max(top, math.abs(net)) end
        end
    end
    if #list == 0 then return y end
    y = part(c, y, L("Previous sessions"), L("Result"))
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
        return Blocks.figures(c, y, { result(Purse.sum(of.earned) - Purse.sum(of.spent), of.seconds, (of.earned.gap or 0) - (of.spent.gap or 0)), owned(State.all, of.close, of.open) })
    end
    local of = State.ses
    local earned, spent = Purse.totals(of)
    return Blocks.figures(c, y, { result(Purse.sum(earned) - Purse.sum(spent), Purse.length(of)), owned(of == Purse.current(), of.to, of.from) })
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
        if run.guid == of.guid and #last < math.floor((low - y - TITLE) / 20) then last[#last + 1] = run end
    end
    return #last > 0 and farms(c, y, L("Your latest farms"), last) or y
end

-- All the sessions of the character, or of all of them, as one.
function SessionPage.days(c)
    local of, y = State.history, 20
    c:text(ns.P(of.count, "%1 session · %2 played", "%1 sessions · %2 played", Text.duration(of.seconds)), 0, 9, 13, "muted")
    if of.open then y = Blocks.graph(c, y, LONG.gold(of)) end
    if State.all and #of.owners > 0 then
        y = part(c, y, L("Per character"))
        for _, one in ipairs(of.owners) do
            Blocks.row(c, y + 9, one.name, money(one.copper))
            y = y + 20
        end
        y = y - 2
    end
    y = reasons(c, Blocks.graph(c, y, LONG.bars(of)), of.earned, of.spent)
    return sold(c, y, of.earned.auction or 0, 8, Sales.list(of.sessions, of.from))
end

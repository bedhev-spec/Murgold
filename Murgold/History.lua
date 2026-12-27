-- The gold of one character, or of all, over a longer time: what they owned, what came and went, and why.
local _, ns = ...
local Purse, Sessions, Text = ns.Purse, ns.Sessions, ns.Text
local History = {}
ns.History = History

local DAY = 86400
History.SHORT = 2 * DAY -- a history this short shows hours
History.SPANS = { { "month", ns.L("30 days") }, { "quarter", ns.L("3 months") }, { "year", ns.L("1 year") }, { "all", ns.L("All") } } -- as State.span has it, and as shown

local function noon(year, month, day) return time({ year = year, month = month, day = day, hour = 12 }) end

-- The bars, oldest first: { at, key, up, down }, one per day, week or month. key: its first day, as in the days of a session.
-- first: where the history starts, so a long span over a young save still has bars that say something.
local function bars(span, first)
    local now, from = date("*t"), date("*t", first)
    local start = noon(from.year, from.month, from.day)
    if span == "month" then start = math.max(start, noon(now.year, now.month, now.day - 29))
    elseif span == "quarter" then start = math.max(start, noon(now.year, now.month, now.day - 90))
    elseif span == "year" then start = math.max(start, noon(now.year, now.month - 11, 1)) end
    local days = math.floor((noon(now.year, now.month, now.day) - start) / DAY + .5) + 1
    local list, unit, count = {}, "day", days
    if days > 182 then
        from = date("*t", start)
        unit, count = "month", (now.year - from.year) * 12 + now.month - from.month + 1
    elseif days > 31 then unit, count = "week", math.ceil(days / 7) end
    for back = count - 1, 0, -1 do
        local at
        if unit == "month" then at = noon(now.year, now.month - back, 1) else at = noon(now.year, now.month, now.day - (unit == "week" and 7 * back + 6 or back)) end
        list[#list + 1] = { at = at, key = tonumber(date("%Y%m%d", at)), up = 0, down = 0 }
    end
    return list, unit
end

-- ses: only the character of this session, or nil for all. Returns { bars, unit, from: its first second, length, points: the line of
-- what was owned { time, copper... }, open and close: owned at the start and now, nil when no session knows it, earned and spent by reason, count and seconds: of its sessions,
-- owners: with all of them, who has the gold now { name, copper }, the richest first, sessions: all that were read, the newest first }.
function History.read(ses, span)
    local list = {}
    for _, of in ipairs(Sessions.list()) do if not ses or of.guid == ses.guid then list[#list + 1] = of end end -- newest first
    local now = time()
    local first = math.min(list[#list].start, now) -- the clock of the computer may have been ahead
    local out = { earned = {}, spent = {}, points = {}, count = 0, seconds = 0, sessions = list }
    out.bars, out.unit = bars(span, first)
    local begin = date("*t", out.bars[1].at)
    out.from = math.max(first, time({ year = begin.year, month = begin.month, day = begin.day, hour = 0 }))
    out.length = math.max(now - out.from, 1)

    -- A character counts from the start with the first gold that is known of it: its first session is not a gain.
    -- With all of them, a session whose character the game hides is left out: its gold may already be there.
    local owned, total = {}, 0
    local function known(of) return of.to and (ses or of.guid) and (of.guid or 0) end
    for i = #list, 1, -1 do
        local who = known(list[i])
        if who and not owned[who] then
            owned[who] = list[i].from
            total = total + list[i].from
        end
    end
    if next(owned) then out.open = total end
    local points = out.points
    local function put(who, at, copper)
        if copper == owned[who] then return end
        at = math.min(at, now)
        total, owned[who] = total + copper - owned[who], copper
        if at <= out.from then out.open = total else points[#points + 1], points[#points + 2] = at - out.from, total end
    end
    local names = {}
    local where = {} -- the bar of a day, nil before the first
    for i = #list, 1, -1 do
        local of = list[i]
        local who, seconds = known(of), Purse.length(of)
        local stop = of.start + seconds
        if who then
            names[who] = Text.who(of)
            put(who, of.start, of.from)
            -- What happened inside a session is only seen in a short history, or when it began before the period.
            if out.length < History.SHORT or of.start < out.from and stop > out.from then
                for k = 1, #of.gold, 2 do put(who, of.start + of.gold[k], of.from + of.gold[k + 1]) end
            end
            put(who, stop, of.to)
        end
        if stop >= out.from then
            out.count, out.seconds = out.count + 1, out.seconds + math.min(seconds, stop - out.from)
            for key, day in pairs(of.days) do
                local bar = where[key]
                if bar == nil then
                    local index = #out.bars
                    while index > 0 and key < out.bars[index].key do index = index - 1 end
                    bar = out.bars[index] or false
                    where[key] = bar
                end
                if bar then
                    for reason, copper in pairs(day.earned) do bar.up, out.earned[reason] = bar.up + copper, (out.earned[reason] or 0) + copper end
                    for reason, copper in pairs(day.spent) do bar.down, out.spent[reason] = bar.down + copper, (out.spent[reason] or 0) + copper end
                end
            end
        end
    end
    out.close = out.open and total
    if not ses then
        local owners = {}
        for who, copper in pairs(owned) do owners[#owners + 1] = { name = names[who], copper = copper, who = who } end
        table.sort(owners, function(a, b) return a.copper > b.copper or a.copper == b.copper and a.who < b.who end)
        out.owners = owners
    end
    return out
end

-- The gold of one character, or of all, over a longer time: what they owned, what came and went, and why.
local _, ns = ...
local Purse, Reasons, Sessions, Text = ns.Purse, ns.Reasons, ns.Sessions, ns.Text
local History = {}
ns.History = History

local DAY = 86400
History.SHORT = 2 * DAY -- a history this short shows hours
History.SPANS = { { "month", ns.L("30 days") }, { "quarter", ns.L("3 months") }, { "year", ns.L("1 year") }, { "all", ns.L("All") } } -- as State.span has it, and as shown
History.PERIODS = { { "today", ns.L("Today") }, { "week", ns.L("7 days") }, { "half", ns.L("15 days") }, { "month", ns.L("30 days") }, { "quarter", ns.L("3 months") }, { "six", ns.L("6 months") }, { "year", ns.L("1 year") } } -- of the page of the gold
local BACK = { today = { 0, 0 }, week = { 0, 6 }, half = { 0, 14 }, month = { 0, 29 }, quarter = { 0, 90 }, six = { 6, 0 }, year = { 12, 0 } } -- months and days before today

local function noon(year, month, day) return time({ year = year, month = month, day = day, hour = 12 }) end
local function keyOf(at) return tonumber(date("%Y%m%d", at)) end

-- The noon of the first day of a period, or nil for all the time.
local function since(span)
    local now, back = date("*t"), BACK[span]
    return back and noon(now.year, now.month - back[1], now.day - back[2])
end
History.since = since

-- The bars, oldest first: { at, key, up, down }, one per day, week or month. key: its first day, as in the days of a session. Then their unit,
-- and the noon of the first day of the period: the first week or month may have begun before it.
-- first: where the history starts, so a long span over a young save still has bars that say something.
local function bars(span, first)
    local now, from = date("*t"), date("*t", first)
    local start = math.max(noon(from.year, from.month, from.day), since(span) or 0)
    local days = math.floor((noon(now.year, now.month, now.day) - start) / DAY + .5) + 1
    local list, unit, count = {}, "day", days
    if days > 185 then -- six months are weeks
        from = date("*t", start)
        unit, count = "month", (now.year - from.year) * 12 + now.month - from.month + 1
    elseif days > 31 then unit, count = "week", math.ceil(days / 7) end
    for ago = count - 1, 0, -1 do
        local at
        if unit == "month" then at = noon(now.year, now.month - ago, 1) else at = noon(now.year, now.month, now.day - (unit == "week" and 7 * ago + 6 or ago)) end
        list[#list + 1] = { at = at, key = keyOf(at), up = 0, down = 0 }
    end
    return list, unit, start
end

local function add(list, reason, copper) list[reason] = (list[reason] or 0) + copper end

-- ses: only the character of this session, or nil for all. Returns { bars, unit, from: its first second, whole: it is the whole history, length,
-- points: the line of what was owned { time, copper... }, open and close: owned at the start and now, nil when no session knows it,
-- earned and spent by reason, "gap" is the gold that changed between two sessions, count and seconds: of its sessions,
-- owners: with all of them, who has the gold now { name, copper }, the richest first, sessions: those whose gold is counted, the newest first }.
-- open + earned - spent = close. Gold that still waits for its reason is not there yet.
-- With all of them also people: by character { earned, spent: by reason, open, close: nil when its gold is not known, first: when its first session began,
-- ses: its newest one }; by: the same earned and spent in each bar, by character; movers: who made each point of the line, and what this one had then { who, copper... }.
function History.read(ses, span)
    local list, order, counted, current = {}, {}, {}, Purse.current()
    for _, of in ipairs(Sessions.list()) do if not ses or of == ses or ses.guid and of.guid == ses.guid then list[#list + 1] = of end end -- newest first
    for i = #list, 1, -1 do if list[i] ~= current then order[#order + 1] = list[i] end end
    for _, of in ipairs(list) do if ses or of.guid or of == current then counted[#counted + 1] = of end end
    if #order < #list then order[#list] = current end -- last, also after a session from a clock that was ahead: its gold is the gold of now
    local now = time()
    local first = math.min(list[#list].start, now) -- the clock of the computer may have been ahead
    local out = { earned = {}, spent = {}, points = {}, count = 0, seconds = 0, sessions = counted }
    local start
    out.bars, out.unit, start = bars(span, first)
    local begin, today = date("*t", start), keyOf(start)
    out.from = math.max(first, time({ year = begin.year, month = begin.month, day = begin.day, hour = 0 }))
    out.whole, out.length = out.from == first, math.max(now - out.from, 1)

    local where = {} -- the bar of a day, false before the period
    local function barOf(key)
        if where[key] == nil then
            local index = key >= today and #out.bars or 0
            while index > 0 and key < out.bars[index].key do index = index - 1 end
            where[key] = out.bars[index] or false
        end
        return where[key]
    end
    local people, movers = not ses and {} or nil, {}
    out.people, out.movers = people, people and movers
    if people then
        for _, of in ipairs(order) do
            if of.guid then
                local one = people[of.guid] or { earned = {}, spent = {}, first = of.start }
                people[of.guid], one.ses, one.first = one, of, math.min(one.first, of.start) -- the session in progress is last, whatever the clock said before
            end
        end
    end
    local function book(bar, up, reason, copper, who)
        local side, list = up and "up" or "down", up and "earned" or "spent"
        bar[side] = bar[side] + copper
        add(out[list], reason, copper)
        if not people then return end
        bar.by = bar.by or {}
        bar.by[who] = bar.by[who] or { earned = {}, spent = {} }
        add(bar.by[who][list], reason, copper)
        add(people[who][list], reason, copper)
    end

    -- A character counts from the start with the first gold that is known of it: its first session is not a gain.
    -- With all of them, a session whose character the game hides is left out: its gold may already be there.
    local owned, total = {}, 0
    local function known(of) return of.to and (ses or of.guid) and (of.guid or 0) end
    for _, of in ipairs(order) do
        local who = known(of)
        if who and not owned[who] then
            owned[who] = of.from
            if people then people[who].open = of.from end
            total = total + of.from
        end
    end
    if next(owned) then out.open = total end
    local points = out.points
    local function put(who, at, copper)
        local change = copper - owned[who]
        if change == 0 then return end
        total, owned[who] = total + change, copper
        if at <= out.from then
            out.open = out.open + change
            if people then people[who].open = copper end
        else
            movers[#movers + 1], movers[#movers + 2] = who, copper
            points[#points + 1], points[#points + 2] = math.max(math.min(at, now) - out.from, points[#points - 1] or 0), total
        end
    end
    local names, inside = {}, {} -- inside: the characters that already have a session in the period
    for _, of in ipairs(order) do
        local who, seconds = known(of), Purse.length(of)
        local stop, net = of.start + seconds, 0
        local counts = stop >= out.from and (ses or of.guid) -- as in known
        if counts then
            out.count, out.seconds = out.count + 1, out.seconds + math.min(seconds, stop - out.from)
            for key, day in pairs(of.days) do
                local bar = barOf(key) or of.start >= out.from and out.bars[1] -- the clock went back during it
                if bar then
                    for reason, copper in pairs(day.earned) do net = net + copper book(bar, true, reason, copper, of.guid) end
                    for reason, copper in pairs(day.spent) do net = net - copper book(bar, false, reason, copper, of.guid) end
                end
            end
        end
        if who then
            names[who] = Text.who(of)
            local last, from = of == current and of.to - Reasons.pending() or of.to, of.from
            local over = counts and of.start < out.from -- it began before the period: owned at midnight is what its days since then leave
            if over then from = last - net end
            if counts and (inside[who] or not over) then
                local gap, at = from - owned[who], math.max(of.start, out.from + 1)
                if gap ~= 0 then book(barOf(keyOf(math.min(at, now))) or out.bars[1], gap > 0, "gap", math.abs(gap), who) end
                put(who, at, from)
            else
                put(who, out.from, from)
            end
            inside[who] = inside[who] or counts
            -- What happened inside a session is only seen in a short history, or when it began before the period.
            if over or out.length < History.SHORT then
                local line = Purse.line(of)
                for k = 1, #line, 2 do
                    if of.start + line[k] > out.from then put(who, of.start + line[k], of.from + line[k + 1]) end
                end
            end
            put(who, counts and math.max(stop, out.from + 1) or stop, last)
        end
    end
    out.close = out.open and total
    if not ses then
        local owners = {}
        for who, copper in pairs(owned) do
            owners[#owners + 1] = { name = names[who], copper = copper, who = who }
            people[who].close = copper
        end
        table.sort(owners, function(a, b) return a.copper > b.copper or a.copper == b.copper and a.who < b.who end)
        out.owners = owners
    end
    return out
end

-- The same, read again only when something in it may have changed: the window draws every few seconds, and a year has a thousand sessions.
local kept, asked
function History.of(ses, span)
    local now = Purse.current()
    local key = table.concat({ span, ses and tostring(ses.guid or ses) or "", tostring(MurgoldDB.sessions), #MurgoldDB.sessions, Sessions.deleted,
        tostring(now), tostring(now and now.guid), tostring(now and now.to ~= nil), Purse.booked, math.floor(time() / 60) }, " ")
    if key ~= asked then kept, asked = History.read(ses, span), key end
    return kept
end

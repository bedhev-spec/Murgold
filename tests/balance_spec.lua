-- The numbers of a long time add up: owned at the start, earned, spent, owned now. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, HOUR = T.C, T.same, T.HOUR
local DAY, ME = 24 * HOUR, "Player-1"
local ns, now

local function key(at) return tonumber(date("%Y%m%d", at)) end
-- One hour long, everything earned and spent on its first day
local function session(guid, at, from, up, down, more)
    local one = { rules = 1, guid = guid, who = guid == ME and "Rexxar Mok'Nathal" or "Jaina", start = at, stop = at + HOUR, from = from, to = from + up - down, gold = {}, days = { [key(at)] = { earned = { loot = up }, spent = { repair = down } } } }
    for name, value in pairs(more or {}) do one[name] = value end
    return one
end
-- The addon at a moment, with saved sessions; the session in progress began then and has 100g.
local function at(moment_, ...)
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, nil, nil, {}, nil
    GameTooltip:Hide()
    C.clock = moment_ - C.now
    MurgoldDB = { v = 1, theme = "forever" } -- the places below are the ones of this theme
    T.load(true); ns = T.ns(); now = time()
    T.gold(1000000 - GetMoney()); ns.Purse.current().from, ns.Purse.current().to = 1000000, 1000000
    MurgoldDB.sessions = { ... }
end
local function read(span, all) return ns.History.read(not all and ns.Purse.current() or nil, span) end

local today = time({ year = 2026, month = 12, day = 26, hour = 12 })

-- Whatever happened, a period adds up: owned at its start, earned, spent, owned now. So do its bars and its line
local function coins(change) T.gold(change); C.fire("PLAYER_MONEY") end
local SPANS = { "today", "week", "half", "month", "quarter", "six", "year", "all" }
-- With all characters, each one has what its own page has; so do the bars and the line, put together again
local parted = 0
local function told(list) local parts = {}; for reason, copper in pairs(list) do if copper ~= 0 then parts[#parts + 1] = reason .. " " .. copper end end; table.sort(parts); return table.concat(parts, ", ") end
local function split(of, span, text)
    local held, open, close, earned, spent = {}, 0, 0, 0, 0
    for who, one in pairs(of.people) do
        local newest; for _, other in ipairs(ns.Sessions.list()) do if other.guid == who then newest = newest or other end end
        local page, name = ns.History.read(newest, span), text .. ", " .. who
        same(one.ses == newest or one.ses == ns.Purse.current(), true, name .. ": its newest session"); same(told(one.earned), told(page.earned), name .. ": earned"); same(told(one.spent), told(page.spent), name .. ": spent")
        same(one.open, page.open, name .. ": at the start"); same(one.close, page.close, name .. ": now")
        if one.open then
            same(one.open + ns.Purse.sum(one.earned) - ns.Purse.sum(one.spent), one.close, name)
            held[who], open, close = one.open, open + one.open, close + one.close
        end
        earned, spent, parted = earned + ns.Purse.sum(one.earned), spent + ns.Purse.sum(one.spent), parted + 1
    end
    same(open, of.open or 0, text .. ": all at the start"); same(close, of.close or 0, text .. ": all now"); same(earned, ns.Purse.sum(of.earned)); same(spent, ns.Purse.sum(of.spent))
    for i = 1, #of.points, 2 do held[of.movers[i]] = of.movers[i + 1]; local total = 0; for _, copper in pairs(held) do total = total + copper end; same(total, of.points[i + 1], text .. ": the line, point " .. i) end
    same(#of.movers, #of.points); for who, copper in pairs(held) do same(copper, of.people[who].close, text .. ": the line of " .. who) end
    for i, bar in ipairs(of.bars) do
        local up, down = 0, 0; for _, by in pairs(bar.by or {}) do up, down = up + ns.Purse.sum(by.earned), down + ns.Purse.sum(by.spent) end
        same(up, bar.up, text .. ": bar " .. i); same(down, bar.down, text .. ": bar " .. i)
    end
end
local function adds(why)
    for _, everyone in ipairs({ false, true }) do for _, span in ipairs(SPANS) do
        local of, up, down, at_ = read(span, everyone), 0, 0, 0
        local text = why .. ", " .. span .. (everyone and ", all" or "")
        for _, bar in ipairs(of.bars) do up, down = up + bar.up, down + bar.down end
        same(up, ns.Purse.sum(of.earned), text .. ": earned in the bars"); same(down, ns.Purse.sum(of.spent), text .. ": spent in the bars")
        same(of.open + up - down, of.close, text)
        for i = 1, #of.points, 2 do assert(of.points[i] >= at_ and of.points[i] <= of.length, text .. ": the line goes back"); at_ = of.points[i] end
        same(of.points[#of.points] or of.open, of.close, text .. ": the end of the line")
        if not everyone then same(of.close, ns.Purse.current().to, text .. ": the gold of now") end
        assert(of.seconds >= 0, text)
        if everyone then split(of, span, text) end
    end end
end
-- A session of some hours with gold on each of its days
local function played(guid, start, hours, from, more)
    local one = { rules = 1, guid = guid, who = guid, start = start, stop = start + hours * HOUR, from = from, to = from, gold = {}, days = {} }
    for hour = 0, hours - 1 do
        local up, down = (start + hour) % 977, (start + 3 * hour) % 311
        local day = one.days[key(start + hour * HOUR)] or { earned = { loot = 0 }, spent = { repair = 0 } }
        one.days[key(start + hour * HOUR)] = day
        day.earned.loot, day.spent.repair, one.to = day.earned.loot + up, day.spent.repair + down, one.to + up - down
        one.gold[#one.gold + 1], one.gold[#one.gold + 2] = hour * HOUR + 60, one.to - from
    end
    for name, value in pairs(more or {}) do one[name] = value end
    return one
end
do
    local evening = time({ year = 2026, month = 12, day = 26, hour = 15 })
    local function years(gap) -- every other day for 500 days, some over midnight, gold that changes between them
        local list, mine, hers = {}, 1000000, 2000000
        for back = 500, 2, -2 do
            local one = played(ME, evening - back * DAY - (back % 3) * HOUR, back % 6 == 0 and 14 or 3, mine); list[#list + 1] = one
            mine = one.to + (back % 10 == 0 and gap or back % 14 == 0 and -gap or 0)
            if back % 50 == 0 then one = played("Player-2", evening - (back - 1) * DAY, 2, hers); list[#list + 1] = one; hers = one.to - gap end
        end
        at(evening, unpack(list)); ns.Purse.current().from, ns.Purse.current().to = mine, mine
    end
    years(0); adds("no gap"); same(read("all").earned.gap, nil); same(read("all").spent.gap, nil)
    years(5000); adds("gaps"); local month = read("month"); same(month.earned.gap, 15000, "20 and 10 days ago, and now"); same(month.spent.gap, 10000, "gains and losses apart")
    -- A deleted session: its result is not recorded any more, but nothing else moves
    local before, gone = read("month"), nil; for i, of in ipairs(MurgoldDB.sessions) do if of.guid == ME and of.start > evening - 7 * DAY then gone = gone or i end end
    local lost = MurgoldDB.sessions[gone]; ns.Sessions.delete(lost); adds("deleted"); local after = read("month"); same(after.open, before.open); same(after.close, before.close)
    same((after.earned.gap or 0) - (after.spent.gap or 0), 5000 + lost.to - lost.from)
    -- The first day of a period is inside a session, and the points of its graph are not exact: its days are
    for _, of in ipairs(MurgoldDB.sessions) do for i = 2, #of.gold, 2 do of.gold[i] = 7 end end; adds("points of another amount")
    -- A clock that was ahead, then right again; one that went back during a session
    years(5000); MurgoldDB.sessions[#MurgoldDB.sessions + 1] = played(ME, evening + 40 * DAY, 3, 1234567); adds("a session after today")
    ns.Purse.current().start = evening - 3 * DAY; adds("and one that began before")
    years(0); ns.Purse.current().start = evening + 2 * HOUR; same(ns.Purse.length(ns.Purse.current()), 0, "never below 0"); adds("the clock went back")
    -- A change that waits for its reason is not there yet
    years(0); local now_ = ns.Purse.current(); coins(1 - GetMoney()); C.wait(5); now_.from, now_.to, now_.days = 1, 1, {}; local close = read("month").close
    coins(400); same(now_.to, 401); same(read("month").close, close, "it waits"); C.wait(5); same(read("month").close, close + 400); same(read("month").earned.other, 400); adds("a change")
    -- Hidden by the game: only the session in progress is its own
    now_.guid = nil; local alone = ns.History.read(now_, "all"); same(alone.count, 1); same(alone.open + 400, alone.close); adds("hidden"); now_.guid = ME
end
-- The window asks again at each drawing: read once, until the gold, the period, the minute or the sessions change
do
    at(today, session(ME, today - 3 * DAY, 1000000, 10, 10)); coins(0); C.wait(5); ns.Purse.current().days = {}; local me, of = ns.Purse.current(), ns.History.of
    local first = of(me, "month"); same(of(me, "month"), first); C.wait(60); assert(of(me, "month") ~= first, "a minute later"); first = of(me, "month")
    assert(of(me, "year") ~= first); first = of(me, "month"); assert(of(nil, "month") ~= first); first = of(me, "month")
    coins(5); same(of(me, "month"), first, "it waits"); C.wait(5); assert(of(me, "month") ~= first); first = of(me, "month"); same(first.earned.other, 5, "its reason"); same(first.close, me.to)
    coins(500); coins(-500); C.wait(5); same(of(me, "month").earned.other, 505, "the gold is the same, what came and went is not"); same(of(me, "month").spent.other, 500)
    first = of(me, "month"); ns.Sessions.delete(MurgoldDB.sessions[1]); assert(of(me, "month") ~= first, "a deleted session")
    MurgoldDB.open["Player-3"] = session("Player-3", today - 4 * DAY, 0, 4, 0); first = of(nil, "month"); ns.Sessions.delete(MurgoldDB.open["Player-3"]); assert(of(nil, "month") ~= first, "one that was open")
end

assert(parted > 100, parted)

print("ok")

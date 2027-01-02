-- The character's real gold from login to logout, without any button: earned, spent, by reason, and the line of the graph.
local _, ns = ...
local plain, money, Reasons, Run, Text, L = ns.Read.plain, ns.Prices.money, ns.Reasons, ns.Run, ns.Text, ns.L
local Purse = {}
ns.Purse = Purse

local STEP = 30 -- seconds between two points of the graph
local RELOAD = 600 -- a /reload never takes longer; an older session was left when the addon was turned off
local NAMES = { -- earned, spent
    quest = { L("Quests"), L("Quests") }, loot = { L("Coin looted"), L("Coin looted") }, merchant = { L("Vendor sales"), L("Vendor purchases") },
    auction = { L("AH sales"), L("AH buys and fees") }, repair = { L("Repairs"), L("Repairs") }, mail = { L("Mail"), L("Mail") },
    trainer = { L("Trainer"), L("Trainer") }, flight = { L("Flights"), L("Flights") }, trade = { L("Trades"), L("Trades") }, other = { L("Other"), L("Other") }, gap = { L("Not recorded"), L("Not recorded") }, -- between two sessions: see History
}

local session, player -- the session in progress, and the character's GUID once the game shows it
local gold -- last known gold, nil until the game has it
local new = false -- the session is not in MurgoldDB yet

Purse.booked = 0 -- how many changes have their reason: what was read before is old

local function add(list, reason, copper) list[reason] = (list[reason] or 0) + copper end

function Reasons.book(reason, amount, at, sale)
    if amount == 0 then return end
    local side, copper = amount > 0 and "earned" or "spent", math.abs(amount)
    local key = tonumber(date("%Y%m%d", at))
    session.days[key] = session.days[key] or { earned = {}, spent = {} }
    add(session.days[key][side], reason, copper)
    Purse.booked = Purse.booked + 1
    if sale then
        sale.time, sale.got, sale.guid = at, copper, session.guid -- whose it is, also when its session is deleted
        MurgoldDB.sales[#MurgoldDB.sales + 1] = sale
    end
end

-- Earned and spent by reason. The days are the only record, so nothing can disagree and a session may pass midnight.
function Purse.totals(of)
    local earned, spent = {}, {}
    for _, day in pairs(of.days) do
        for reason, copper in pairs(day.earned) do add(earned, reason, copper) end
        for reason, copper in pairs(day.spent) do add(spent, reason, copper) end
    end
    return earned, spent
end
local function sum(list)
    local total = 0
    for _, copper in pairs(list) do total = total + copper end
    return total
end
Purse.sum = sum

-- What playing brought. Mail and trades may be the player's own gold, from another character.
function Purse.income(of)
    local earned = Purse.totals(of)
    return (earned.quest or 0) + (earned.loot or 0) + (earned.merchant or 0) + (earned.auction or 0)
end

function Purse.current() return session end
-- The line of the graph { t, copper since the login, ... }; that of a finished session is saved as text, see Save.
function Purse.line(of)
    if type(of.line) ~= "string" then return of.gold end
    local points = {}
    for value in of.line:gmatch("[^,]+") do points[#points + 1] = tonumber(value) end
    return points
end
function Purse.length(of) return math.max(0, (of == session and time() or of.stop) - of.start) end -- the clock may go back

-- Was a farm of this character recorded in that time, a finished one or one in progress with loot? Its loot may be sold in a later session.
local function farmed(guid, from, to)
    local active = MurgoldDB.active[guid]
    if active and #active.ev > 0 and Run.span(active, from, to - from) then return true end
    for _, run in ipairs(MurgoldDB.runs) do
        if run.guid == guid and run.start < to and run.stop > from and Run.span(run, from, to - from) then return true end
    end
end
-- No gold and no farm in it: not worth keeping. It is kept when a damaged farm does not tell.
function Purse.empty(of)
    local earned, spent = Purse.totals(of)
    local from, to = of.start + 0, of.stop + 0 -- an error in a damaged session, for the one who asks
    if sum(earned) + sum(spent) ~= 0 then return false end
    local ok, farm = pcall(farmed, of.guid, from, to)
    return ok and not farm
end

-- Does this last session of a character tell another balance than the closed ones? At a login the game may say 0 because it is not ready; after a minute it is true.
function Purse.news(of)
    if not (of.guid and of.to) or of.to == 0 and of.stop - of.start < 60 then return false end
    for i = #MurgoldDB.sessions, 1, -1 do
        local one = MurgoldDB.sessions[i]
        if one.guid == of.guid then return one.to ~= of.to end
    end
    return of.to ~= 0 -- it never had any
end

-- The last session is closed at the next real login: at logout the game does not say if it is only a /reload.
local function close(done)
    done.quiet = Purse.empty(done) or nil -- it has no line in the list, and is kept only for what the character owned that day
    if done.quiet and not Purse.news(done) then return end
    MurgoldDB.sessions[#MurgoldDB.sessions + 1] = done
    if done.quiet then return end
    local earned, spent = Purse.totals(done)
    earned, spent = sum(earned), sum(spent)
    Text.say(L("Last session: %1 in %2 (earned %3, spent %4).", ns.Prices.signed(earned - spent), Text.duration(Purse.length(done)), money(earned, earned - spent), money(spent, earned - spent)))
end

-- The game may hide the character's own GUID at a login inside a dungeon: the session waits for it in memory, and in MurgoldDB.unknown during a /reload.
local function keep()
    player = player or plain(UnitGUID("player"))
    if not (player and new) then return end
    local before = MurgoldDB.open[player]
    session.guid, session.who, new = player, plain(GetUnitName("player", true)), false
    MurgoldDB.open[player] = session
    if before then ns.try(close, before) end -- a damaged one must not stop the new one
end

C_Timer.NewTicker(3, ns.guard(function() if new then keep() end end))

local function onGold(now)
    if not session or not now then return end
    if not gold then
        gold, session.from, session.to = now, session.from or now, now
        return
    end
    local change = now - gold
    if change == 0 then return end
    gold, session.to = now, now
    local t, line = time() - session.start, session.gold
    local copper = now - session.from
    if #line > 0 and t - line[#line - 1] < STEP then line[#line] = copper else line[#line + 1], line[#line + 2] = t, copper end
    Reasons.add(change)
end

local events = CreateFrame("Frame")
local on = {}
function on.PLAYER_ENTERING_WORLD(login, reload)
    local left
    if not session then
        player = plain(UnitGUID("player")) or reload and MurgoldDB.last or nil -- a /reload does not change the character
        session = not login and (MurgoldDB.unknown or player and MurgoldDB.open[player]) or nil
        local whole = session and pcall(Purse.empty, session) and type(session.from) == type(session.to) and (not session.to or type(session.to) == "number")
        if whole and time() - session.stop < RELOAD then -- a damaged one is not taken back
            gold, new, session.quiet = session.to, session == MurgoldDB.unknown, nil
        else
            session = { rules = 1, start = time(), stop = time(), days = {}, gold = {} }
            new, MurgoldDB.last = true, nil -- also for Recorder: not the /reload of a session that goes on, and it may be another character
        end
        left, MurgoldDB.unknown = MurgoldDB.unknown ~= session and MurgoldDB.unknown, nil
    end
    keep()
    if left then pcall(close, left) end -- after the older one. Nobody knows whose it was, but its gold is not lost
    local now = plain(GetMoney())
    if now and now ~= 0 then return onGold(now) end
    -- 0 may only mean that the game is not ready. After a while it is true.
    C_Timer.After(5, ns.guard(function() onGold(plain(GetMoney())) end))
end
function on.PLAYER_MONEY() onGold(plain(GetMoney())) end
function on.PLAYER_LOGOUT()
    if not session then return end
    keep()
    Reasons.flush()
    session.stop, MurgoldDB.last, MurgoldDB.unknown = time(), player, new and session or nil
    session.quiet = Purse.empty(session) or nil
end
for name in pairs(on) do events:RegisterEvent(name) end
events:SetScript("OnEvent", ns.guard(function(_, name, ...) on[name](...) end))

-- Reasons as rows { name, copper, key = the one in the list, reason = the same or "other", quiet = it has no reason }, the largest first, that one last. index: 1 earned, 2 spent.
function Purse.rows(list, index)
    local rows = {}
    for reason, copper in pairs(list) do rows[#rows + 1] = { name = (NAMES[reason] or NAMES.other)[index], copper = copper, key = reason, reason = NAMES[reason] and reason or "other", quiet = reason == "gap" } end
    table.sort(rows, function(a, b)
        if a.quiet ~= b.quiet then return b.quiet end
        return a.copper > b.copper or a.copper == b.copper and a.name < b.name
    end)
    return rows
end

-- The character's real gold from login to logout, without any button: earned, spent, by reason, and the line of the graph.
local _, ns = ...
local plain, money, Reasons = ns.Read.plain, ns.Prices.money, ns.Reasons
local Purse = {}
ns.Purse = Purse

local STEP = 30 -- seconds between two points of the graph
local RELOAD = 600 -- a /reload never takes longer; an older session was left when the addon was turned off
local NAMES = { -- earned, spent
    quest = { "Quêtes", "Quêtes" }, loot = { "Pièces ramassées", "Pièces ramassées" }, merchant = { "Ventes marchand", "Achats marchand" },
    auction = { "Hôtel des ventes", "Hôtel des ventes" }, repair = { "Réparations", "Réparations" }, mail = { "Courrier", "Courrier" },
    trainer = { "Entraîneur", "Entraîneur" }, flight = { "Vols", "Vols" }, trade = { "Échanges", "Échanges" }, other = { "Autre", "Autre" },
}

local session, player -- the session in progress, and the character's GUID once the game shows it
local gold -- last known gold, nil until the game has it
local new = false -- the session is not in MurgoldDB yet

local function add(list, reason, copper) list[reason] = (list[reason] or 0) + copper end

function Reasons.book(reason, amount, at, sale)
    if amount == 0 then return end
    local side, copper = amount > 0 and "earned" or "spent", math.abs(amount)
    local key = tonumber(date("%Y%m%d", at))
    session.days[key] = session.days[key] or { earned = {}, spent = {} }
    add(session.days[key][side], reason, copper)
    if sale then
        sale.time, sale.got = at, copper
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
local function signed(copper) return (copper < 0 and "-" or "+") .. money(math.abs(copper)) end

-- The last session is closed at the next real login: at logout the game does not say if it is only a /reload.
local function close(done)
    local earned, spent = Purse.totals(done)
    earned, spent = sum(earned), sum(spent)
    local seconds = done.stop - done.start
    if seconds < 60 and earned + spent == 0 then return end
    MurgoldDB.sessions[#MurgoldDB.sessions + 1] = done
    ns.say("Dernière session : " .. signed(earned - spent) .. " en " .. ns.duration(seconds) .. " (gagné " .. money(earned) .. ", dépensé " .. money(spent) .. ").")
end

-- The game may hide the character's own GUID at a login inside a dungeon: the session waits in memory for it.
local function keep()
    player = player or plain(UnitGUID("player"))
    if not (player and new) then return end
    local before = MurgoldDB.open[player]
    if before then close(before) end
    session.guid, session.who, new = player, plain(GetUnitName("player", true)), false
    MurgoldDB.open[player] = session
end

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
    if not session then
        player = plain(UnitGUID("player")) or reload and MurgoldDB.last or nil -- a /reload does not change the character
        session = not login and player and MurgoldDB.open[player] or nil
        if session and time() - session.stop < RELOAD then
            gold = session.to
        else
            session = { rules = 1, start = time(), stop = time(), days = {}, gold = {} }
            new = true
        end
    end
    keep()
    local now = plain(GetMoney())
    if now ~= 0 then return onGold(now) end
    -- 0 may only mean that the game is not ready. After a while it is true.
    C_Timer.After(5, function() onGold(plain(GetMoney())) end)
end
function on.PLAYER_MONEY() onGold(plain(GetMoney())) end
function on.PLAYER_LOGOUT()
    if not session then return end
    keep()
    Reasons.flush()
    session.stop, MurgoldDB.last = time(), player
end
for name in pairs(on) do events:RegisterEvent(name) end
events:SetScript("OnEvent", function(_, name, ...) on[name](...) end)

local function side(title, list, index)
    local rows = {}
    for reason, copper in pairs(list) do rows[#rows + 1] = { name = NAMES[reason][index], copper = copper } end
    table.sort(rows, function(a, b) return a.copper > b.copper or a.copper == b.copper and a.name < b.name end)
    for i, row in ipairs(rows) do rows[i] = row.name .. " " .. money(row.copper) end
    ns.say(title .. " " .. money(sum(list)) .. (#rows > 0 and " : " .. table.concat(rows, ", ") or "") .. ".")
end

-- /murgold gold. A change that still waits for its reason is waited for.
function Purse.report(waited)
    if not session then return end
    if not waited and Reasons.waiting() then return C_Timer.After(2.5, function() Purse.report(true) end) end
    local earned, spent = Purse.totals(session)
    ns.say("Session en cours : " .. signed(sum(earned) - sum(spent)) .. " en " .. ns.duration(time() - session.start) .. ".")
    side("Gagné", earned, 1)
    side("Dépensé", spent, 2)
end

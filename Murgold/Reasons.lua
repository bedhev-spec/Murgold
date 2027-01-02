-- Why the gold changed. The game never says it: each change waits for a hint with its exact amount, or takes the window that was open.
local _, ns = ...
local Read = ns.Read
local plain = Read.plain
local Reasons = {} -- Reasons.book(reason, amount, time of day, sale) is set by Purse
ns.Reasons = Reasons

local WAIT = 2 -- the change and its reason come in any order, this close
local SLOW = 10 -- mail and flights are asked for first, then the server answers

local changes, hints = {}, {} -- gold changes with no reason yet; amounts that were announced and not seen yet
local place, left -- last window that moves gold, and when it closed
local turnedIn, paid, looted, flew, corpse, opened = -100, -100, -100, -100, -100, -100 -- a quest, one that gives gold, a loot line with no readable amount, a flight, a loot window, and when it opened
local mine, theirs = 0, 0 -- gold offered in the trade window

-- sale: what the auction house sold. all: every item was repaired at once.
local function hint(reason, amount, life, sale, all)
    if amount then hints[#hints + 1] = { reason = reason, amount = amount, t = GetTime(), life = life or WAIT, sale = sale, all = all } end
end

-- A change waits only 2 seconds, so what comes later never meets it.
local function near(change, t, life) return change.t - t <= (life or WAIT) end

-- One hint has the amount, or several in a row add up to it: the server may pay a whole mailbox at once.
local function exact(change)
    local first, count
    for i = 1, #hints do
        local sum = 0
        for j = i, #hints do
            if not near(change, hints[j].t, hints[j].life) then break end
            sum = sum + hints[j].amount
            if sum == change.amount and (not count or j - i + 1 < count) then first, count = i, j - i + 1 end
        end
    end
    for _ = 1, count or 0 do
        local found = table.remove(hints, first)
        if found.reason == "quest" and found.t == paid then paid = -100 end -- it has its gold: another change is not from it
        Reasons.book(found.reason, found.amount, change.at, found.sale)
    end
    return count ~= nil
end

-- The sales of an addon that sells and repairs at once may come before the repair, in changes of their own: the repair is in the one that takes gold.
local function owes(change, found)
    for _, other in ipairs(change.amount > 0 and changes or {}) do
        if other.place == "merchant" and not other.done and other.amount < 0 and other.t >= found.t and near(other, found.t) and math.abs(other.t - change.t) < .5 then return true end
    end
end

local function infer(change)
    local amount = change.amount
    if change.place == "merchant" then
        -- Junk sold and gear repaired at once come as one change, never one from before the repair.
        for index, found in ipairs(hints) do
            if found.all and not owes(change, found) and change.t >= found.t and near(change, found.t) and (plain(GetRepairAllCost()) or 0) < -found.amount then
                table.remove(hints, index)
                Reasons.book("repair", found.amount, change.at)
                return Reasons.book("merchant", amount - found.amount, change.at)
            end
        end
    end
    local reason = change.repairing and "repair"
        or amount > 0 and near(change, looted) and "loot"
        or change.t >= flew and near(change, flew, SLOW) and (change.place or "flight") == "flight" and "flight"
        or change.place or amount < 0 and near(change, turnedIn) and "quest"
        or change.corpse and not near(change, paid) and "loot" or "other" -- a quest may give another amount than it said
    if amount > 0 and (reason == "trainer" or reason == "flight") then reason = change.corpse and "loot" or "other" end
    Reasons.book(reason, amount, change.at)
end

-- Exact amounts first, for every change that waits: a guess must not take what belongs to the next one.
local function settle(all)
    local now, waiting, kept = GetTime(), {}, {}
    for _, change in ipairs(changes) do change.done = exact(change) end
    for _, change in ipairs(changes) do
        if not change.done then
            if all or now - change.t >= WAIT then infer(change) else waiting[#waiting + 1] = change end
        end
    end
    for _, found in ipairs(hints) do
        if now - found.t <= found.life + WAIT then kept[#kept + 1] = found end
    end
    changes, hints = waiting, kept
end

function Reasons.add(amount)
    local now = GetTime()
    local here = (not left or now - left <= WAIT) and place or nil
    changes[#changes + 1] = { amount = amount, t = now, at = time(), place = here, corpse = amount > 0 and now - corpse <= WAIT, repairing = amount < 0 and plain(InRepairMode()) }
    C_Timer.After(WAIT + 0.1, ns.guard(function() settle() end))
end
-- At logout nothing can wait.
function Reasons.flush() settle(true) end
function Reasons.waiting() return #changes > 0 end
function Reasons.pending() -- their gold
    local sum = 0
    for _, change in ipairs(changes) do sum = sum + change.amount end
    return sum
end

local windows = {}
for kind, reason in pairs({ Merchant = "merchant", MailInfo = "mail", Auctioneer = "auction", TaxiNode = "flight", Trainer = "trainer",
    TalentMaster = "trainer", SpecializationMaster = "trainer", ProfessionRespec = "trainer", PetUntrainer = "trainer" }) do
    local id = Enum.PlayerInteractionType[kind]
    if id then windows[id] = reason end
end

-- The cost of all repairs, when it falls: one item was repaired. Selling a damaged item lowers it too, but gives gold.
local cost
local function onDurability()
    local now = place == "merchant" and not left and plain(GetRepairAllCost()) or nil
    if now and cost and now < cost then hint("repair", now - cost) end
    cost = now
end

local function onTakeMail(index)
    local _, _, _, subject, copper = GetInboxHeaderInfo(index)
    copper = plain(copper)
    local kind, item, _, bid, _, deposit, cut, _, _, _, count = GetInboxInvoiceInfo(index)
    local sold = Read.soldItem(subject)
    if plain(kind) == "seller" then
        item = plain(item)
        if item == "" then item = nil end -- seen in the client: the invoice has every amount, and no name
        return hint("auction", copper, SLOW,
            { item = item or sold, count = plain(count), price = plain(bid), deposit = plain(deposit), cut = plain(cut) })
    end
    -- The invoice may not be there: the subject says it too.
    hint(sold and "auction" or "mail", copper, SLOW, sold and { item = sold })
end

local events = CreateFrame("Frame")
local on = {}
function on.PLAYER_INTERACTION_MANAGER_FRAME_SHOW(kind)
    local reason = windows[plain(kind)]
    if not reason then return end
    place, left = reason, nil
    cost = nil
    onDurability()
    if (cost or 0) > 0 then ns.try(ns.Wear.paid, cost, true) end -- before anything is repaired; 0 at a merchant who does not repair
end
function on.PLAYER_INTERACTION_MANAGER_FRAME_HIDE(kind)
    if place and windows[plain(kind)] == place then left = GetTime() end
end
function on.PLAYER_ENTERING_WORLD() place = nil end
on.UPDATE_INVENTORY_DURABILITY = onDurability
function on.QUEST_TURNED_IN(_, _, copper)
    copper, turnedIn = plain(copper), GetTime()
    if copper ~= 0 then paid = turnedIn end
    hint("quest", copper)
end
function on.CHAT_MSG_MONEY(text)
    local copper, hidden = Read.moneyLine(text)
    if hidden then looted = GetTime() end
    hint("loot", copper)
end
-- The coin line may be missing or give another amount. The last event counts: a loot window may never say that it closed.
local function onCorpse()
    corpse = GetTime()
    opened = corpse
end
on.LOOT_READY, on.LOOT_OPENED = onCorpse, onCorpse
-- The window was open before: gold since then came from it, also when it was read for longer than WAIT.
function on.LOOT_SLOT_CLEARED()
    corpse = GetTime()
    for _, change in ipairs(changes) do change.corpse = change.corpse or change.amount > 0 and change.t >= opened end
end
on.LOOT_CLOSED = on.LOOT_SLOT_CLEARED
local function onOffer() mine, theirs = plain(GetPlayerTradeMoney()) or 0, plain(GetTargetTradeMoney()) or 0 end
function on.TRADE_SHOW() mine, theirs = 0, 0 end
on.PLAYER_TRADE_MONEY, on.TRADE_MONEY_CHANGED = onOffer, onOffer
-- Also after a cancelled trade: then no change of gold comes, and the hint dies.
function on.TRADE_CLOSED() hint("trade", theirs - mine) end
for name in pairs(on) do events:RegisterEvent(name) end
events:SetScript("OnEvent", ns.guard(function(_, name, ...) on[name](...) end))

hooksecurefunc("RepairAllItems", ns.guard(function(guild)
    local all = plain(GetRepairAllCost()) or 0
    if all == 0 then all = cost or 0 end
    cost = nil -- what falls now is this repair, not one item
    ns.try(ns.Wear.paid, all)
    if guild then return end
    -- Asked twice, by a double click or by two addons: paid once.
    for i = #hints, 1, -1 do if hints[i].all and hints[i].amount == -all then table.remove(hints, i) end end
    hint("repair", -all, WAIT, nil, true)
end))
hooksecurefunc("TakeInboxMoney", ns.guard(onTakeMail))
hooksecurefunc("AutoLootMailItem", ns.guard(onTakeMail))
hooksecurefunc("TakeTaxiNode", ns.guard(function() flew = GetTime() end))

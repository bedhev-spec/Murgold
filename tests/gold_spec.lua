-- Gold sessions: login to logout, and the reason of each gold change. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local now, clock, gold, me, chat, frames, timers, hidden = 1000, 1790000000, 500000, "Player-1", {}, {}, {}, {}
local repair, repairing, offer, inbox = 0, false, { 0, 0 }, {}

function issecretvalue(v) return hidden[v] == true end
function CreateFrame()
    local f = { events = {} }
    function f:RegisterEvent(name) self.events[name] = true end
    function f:RegisterUnitEvent(name, unit) assert(unit == "player"); self.events[name] = true end
    function f:SetScript(_, fn) self.run = fn end
    frames[#frames + 1] = f
    return f
end
function CallErrorHandler(why) print(debug.traceback("not expected: " .. tostring(why), 2)); os.exit(1) end -- a guard would hide it from the spec
function geterrorhandler() return CallErrorHandler end; function GetCallstackHeight() return 1 end; function SetErrorCallstackHeight() end
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) chat[#chat + 1] = (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end }
SlashCmdList = {}
C_Timer = { NewTicker = function() end, After = function(seconds, fn) timers[#timers + 1] = { at = now + seconds, fn = fn } end }
function strtrim(text) return text:match("^%s*(.-)%s*$") end
function GetTime() return now end
function time() return clock + math.floor(now) end
function date(format, at) assert(format == "%Y%m%d"); return tostring(20260900 + math.floor((at - 1790000000) / 86400)) end
function GetMoney() return gold end
function UnitGUID() return me end
function GetUnitName() return "Rexxar Mok'Nathal" end
function UnitLevel() return 42 end
function UnitIsDeadOrGhost() return false end
function IsInInstance() return false end
function GetNumLootItems() return 0 end
function GetInstanceInfo() return "Kalimdor", "none", 1, "", 5, 0, false, 1 end
function GetRealZoneText() return "Tanaris" end
function GetRepairAllCost() return repair, repair > 0 end
function InRepairMode() return repairing end
local gear, off = {}, 1 -- [slot] = { link, now, max, cost }, and what a merchant asks of a cost
function GetInventoryItemLink(_, slot) return gear[slot] and gear[slot][1] end
function GetInventoryItemDurability(slot) if gear[slot] then return gear[slot][2], gear[slot][3] end end
C_TooltipInfo = { GetInventoryItem = function(_, slot) local cost = gear[slot][4]; return { repairCost = cost and math.floor(cost * off + .5) } end }
function GetPlayerTradeMoney() return offer[1] end
function GetTargetTradeMoney() return offer[2] end
function GetInboxHeaderInfo(i) return nil, nil, inbox[i].from, inbox[i].subject, inbox[i].copper, inbox[i].cod or 0 end
function GetInboxInvoiceInfo(i) if inbox[i].invoice then return (table.unpack or unpack)(inbox[i].invoice, 1, 11) end end
function RepairAllItems() end
function TakeInboxMoney() end
function AutoLootMailItem() end
function TakeTaxiNode() end
local original = { RepairAllItems = RepairAllItems, TakeInboxMoney = TakeInboxMoney, AutoLootMailItem = AutoLootMailItem, TakeTaxiNode = TakeTaxiNode }
function hooksecurefunc(name, fn) local before = assert(_G[name]); _G[name] = function(...) before(...); fn(...) end end
Enum = { TooltipDataLineType = { SellPrice = 11 }, PlayerInteractionType = { Merchant = 5, TaxiNode = 6, Trainer = 7, TalentMaster = 15, SpecializationMaster = 16, ProfessionRespec = 69, PetUntrainer = 80, MailInfo = 17, Auctioneer = 21, Gossip = 3 } }
YOU_LOOT_MONEY, LOOT_MONEY_SPLIT, AUCTION_SOLD_MAIL_SUBJECT = "Vous ramassez %s", "Votre part du butin est de %s.", "Vente aux enchères réussie : %s"
GOLD_AMOUNT, SILVER_AMOUNT, COPPER_AMOUNT = "%d Or", "%d Argent", "%d Cuivre"
local MERCHANT, TAXI, TRAINER, TALENTS, MAIL, AUCTION, GOSSIP = 5, 6, 7, 15, 17, 21, 3

local function fire(name, ...) for _, f in ipairs(frames) do if f.events[name] then f.run(f, name, ...) end end end
local function wait(seconds)
    local stop = now + seconds
    while true do
        local next_
        for i, timer in ipairs(timers) do if timer.at <= stop and (not next_ or timer.at < timers[next_].at) then next_ = i end end
        if not next_ then break end
        local timer = table.remove(timers, next_)
        now = math.max(now, timer.at)
        timer.fn()
    end
    now = stop
end
local function money(change) gold = gold + change; fire("PLAYER_MONEY") end
local function show(kind) fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", kind) end
local function hide(kind) fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", kind) end
local function said(text) for _, line in ipairs(chat) do if line:find(text, 1, true) then return true end end end
local function same(a, b, why) if a ~= b then error((why or "") .. ": " .. tostring(a) .. " instead of " .. tostring(b), 2) end end

local ns
function GetLocale() return "frFR" end
local function load_(login)
    ns, frames, timers = {}, {}, {}
    for name, fn in pairs(original) do _G[name] = fn end
    for _, name in ipairs({ "LocaleFr", "LocaleDe", "Locale", "Guard", "Save", "Read", "Text", "Sources", "Chances", "Boosts", "Prices", "Offers", "Run", "Path", "Wear", "Buffs", "Loot", "Ending", "Used", "Reasons", "Purse", "Report", "Recorder", "Commands" }) do assert(loadfile("Murgold/" .. name .. ".lua"))("Murgold", ns) end
    fire("ADDON_LOADED", "Murgold"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD", login, not login)
end
local function open() return MurgoldDB.open["Player-1"] end
local function sum(list) local total = 0; for _, copper in pairs(list) do total = total + copper end; return total end
-- What changed since the last call, as "earned / spent" by reason. The reasons must always add up to the change of gold.
local seen = { {}, {} }
local function news()
    wait(3)
    local text, totals = {}, { ns.Purse.totals(open()) }
    same(sum(totals[1]) - sum(totals[2]), gold - open().from, "earned - spent = change of gold")
    for i, sign in ipairs({ "+", "-" }) do
        for reason, copper in pairs(totals[i]) do
            local change = copper - (seen[i][reason] or 0)
            if change ~= 0 then text[#text + 1] = reason .. sign .. change end
        end
    end
    seen = totals
    table.sort(text)
    return table.concat(text, " ")
end

-- A first login
load_(true)
same(open().from, 500000); same(open().who, "Rexxar Mok'Nathal"); same(open().guid, "Player-1"); same(news(), ""); assert(not said("Dernière session"))

-- Quests: before and after the gold, a quest that costs gold, a reward that is not the announced amount
fire("QUEST_TURNED_IN", 1, 900, 1500); wait(1); money(1500); same(news(), "quest+1500")
money(700); wait(1); fire("QUEST_TURNED_IN", 2, 900, 700); same(news(), "quest+700", "the gold first")
fire("QUEST_TURNED_IN", 3, 0, 0); money(-1000); same(news(), "quest-1000", "a quest to pay for")
money(5); wait(1.5); money(800); wait(1); fire("QUEST_TURNED_IN", 6, 0, 800); same(news(), "other+5 quest+800", "each change waits its own 2 seconds"); wait(5)
wait(10); money(1500); same(news(), "other+1500", "an old quest explains nothing")

fire("QUEST_TURNED_IN", 8, 0, 640); wait(20); money(640); same(news(), "other+640", "an announced amount that never came")

-- Loot: the line gives the amount, also together with a quest in one change, or hidden
fire("CHAT_MSG_MONEY", "Vous ramassez 3 Argent, 7 Cuivre"); money(307); same(news(), "loot+307")
money(100); fire("CHAT_MSG_MONEY", "Votre part du butin est de 1 Argent."); same(news(), "loot+100", "a share, after its gold")
fire("CHAT_MSG_MONEY", "Vous ramassez 50 Cuivre"); fire("QUEST_TURNED_IN", 4, 0, 2000); money(2000); money(50); same(news(), "loot+50 quest+2000", "within 2 seconds, in the other order")
fire("CHAT_MSG_MONEY", "Vous ramassez 60 Cuivre"); fire("QUEST_TURNED_IN", 5, 0, 3000); money(3060); same(news(), "loot+60 quest+3000", "one change for both")
for _, part in ipairs({ "3 Argent", "2 Argent" }) do fire("CHAT_MSG_MONEY", "Vous ramassez " .. part) end; fire("QUEST_TURNED_IN", 7, 0, 500); money(500); same(news(), "quest+500", "one amount before a sum of two"); wait(5)
fire("QUEST_TURNED_IN", 7, 0, 500); for _, part in ipairs({ "3 Argent", "2 Argent" }) do fire("CHAT_MSG_MONEY", "Vous ramassez " .. part) end; money(500); same(news(), "quest+500", "in the other order"); wait(5)
local secret = "Vous ramassez 1 Or"; hidden[secret] = true; fire("CHAT_MSG_MONEY", secret); money(10000); same(news(), "loot+10000", "hidden line")
fire("CHAT_MSG_MONEY", secret); money(-40); same(news(), "other-40", "a hidden line explains no loss")
fire("CHAT_MSG_MONEY", "Jaina ramasse 5 Or"); money(5); same(news(), "other+5", "another player's line")

-- Coin of a corpse with no line, or a line with another amount: the loot window explains it, after every other reason
for _, name in ipairs({ "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_CLOSED" }) do fire(name); wait(1); money(41); same(news(), "loot+41", name); wait(5) end
fire("LOOT_READY"); fire("CHAT_MSG_MONEY", "Vous ramassez 30 Cuivre"); money(41); same(news(), "loot+41", "the line gives another amount"); wait(5)
fire("LOOT_READY"); wait(3); money(41); same(news(), "other+41", "a window that never closed explains nothing later")
money(41); wait(1); fire("LOOT_READY"); same(news(), "other+41", "the corpse came after the gold"); wait(5)
fire("LOOT_READY"); money(-41); same(news(), "other-41", "no loss"); wait(5)
fire("LOOT_READY"); fire("QUEST_TURNED_IN", 9, 0, 700); money(700); same(news(), "quest+700", "a quest keeps its gold"); wait(5)
fire("LOOT_READY"); fire("QUEST_TURNED_IN", 9, 0, 700); money(800); same(news(), "other+800", "a quest that gives another amount is no coin of a corpse"); wait(5)
fire("LOOT_READY"); show(MERCHANT); money(80); same(news(), "merchant+80", "a vendor keeps its gold"); hide(MERCHANT); wait(5)

fire("LOOT_READY"); wait(5); money(41); fire("LOOT_SLOT_CLEARED"); same(news(), "loot+41", "taken by hand after a while"); wait(5)
fire("LOOT_READY"); fire("QUEST_TURNED_IN", 9, 0, 700); money(700); money(41); same(news(), "loot+41 quest+700", "a quest and a coin, in two changes"); wait(5)
show(TRAINER); hide(TRAINER); wait(1); fire("LOOT_READY"); money(41); same(news(), "loot+41", "a trainer gives nothing"); wait(5)
money(41); wait(1); fire("LOOT_READY"); fire("LOOT_CLOSED"); same(news(), "other+41", "gold from before the corpse, that closed at once"); wait(5)
fire("QUEST_TURNED_IN", 9, 0, 700); wait(1); fire("QUEST_TURNED_IN", 10, 0, 0); money(700); money(-1000); same(news(), "quest+700 quest-1000", "a quest that pays, then one that costs"); wait(5)
fire("QUEST_TURNED_IN", 9, 0, 0); fire("LOOT_READY"); money(41); same(news(), "loot+41", "a quest without gold gave none"); wait(5)

-- A flight explains nothing from before it
money(-90); wait(1); TakeTaxiNode(1); money(-110); same(news(), "flight-110 other-90"); wait(12)

-- Merchant: sale, purchase, one item repaired, everything repaired, by the guild
repair = 900; show(MERCHANT); money(400); money(-150); same(news(), "merchant+400 merchant-150")
repair = 600; fire("UPDATE_INVENTORY_DURABILITY"); money(-300); same(news(), "repair-300", "one item: the cost fell by the price")
money(-200); wait(1); repair = 400; fire("UPDATE_INVENTORY_DURABILITY"); same(news(), "repair-200", "the gold first")
repairing = true; money(-33); repairing = false; same(news(), "repair-33", "repair cursor"); repairing = true; money(44); repairing = false; same(news(), "merchant+44", "a sale with the repair cursor")
RepairAllItems(); repair = 0; fire("UPDATE_INVENTORY_DURABILITY"); money(-400); same(news(), "repair-400", "everything")
repair = 500; fire("UPDATE_INVENTORY_DURABILITY"); RepairAllItems(true); repair = 0; fire("UPDATE_INVENTORY_DURABILITY"); money(-500); same(news(), "merchant-500", "the guild paid: this is a purchase")
repair = 70; fire("UPDATE_INVENTORY_DURABILITY"); repair = 0; RepairAllItems(); money(-70); same(news(), "repair-70", "the client already says 0")
repair = 300; fire("UPDATE_INVENTORY_DURABILITY"); RepairAllItems(); RepairAllItems(true); repair = 0; fire("UPDATE_INVENTORY_DURABILITY"); money(-300); same(news(), "repair-300", "the guild button after the own one takes nothing back")
-- Junk sold and gear repaired: in two changes, whatever the order, or in one
repair = 300; RepairAllItems(); repair = 0; money(500); wait(0.5); money(-300); same(news(), "merchant+500 repair-300", "two changes")
repair = 300; RepairAllItems(); repair = 0; money(200); same(news(), "merchant+500 repair-300", "one change")
repair = 300; RepairAllItems(); RepairAllItems(); repair = 0; money(-300); money(200); same(news(), "merchant+200 repair-300", "asked twice, paid once")
repair = 300; RepairAllItems(); repair = 100; fire("UPDATE_INVENTORY_DURABILITY"); RepairAllItems(); repair = 0; money(-300); wait(.5); money(-100); same(news(), "repair-400", "two repairs, two amounts")
repair = 300; RepairAllItems(); money(80); same(news(), "merchant+80", "too poor: nothing was repaired"); repair = 0; wait(20)
repair = 300; RepairAllItems(); repair = 0; money(200); money(150); same(news(), "merchant+650 repair-300", "one repair, not two")
hide(MERCHANT); wait(5); money(5); show(MERCHANT); repair = 300; RepairAllItems(); repair = 0; wait(1); money(200); same(news(), "merchant+500 other+5 repair-300", "an earlier change does not lose the repair")
repair = 300; fire("UPDATE_INVENTORY_DURABILITY"); repair = 0; fire("UPDATE_INVENTORY_DURABILITY"); money(800); same(news(), "merchant+800", "a damaged item sold")
repair = 90; fire("UPDATE_INVENTORY_DURABILITY"); money(90); same(news(), "merchant+90", "the cost went up")
hide(MERCHANT); wait(5); repair = 50; show(MERCHANT); money(-40); same(news(), "merchant-40", "a cheaper smith"); repair = 0
money(500); wait(1.9); repair = 300; RepairAllItems(); repair = 0; wait(0.3); money(-300); same(news(), "merchant+500 repair-300", "a sale from before the repair")
-- A change just after the window closed, and long after
money(60); hide(MERCHANT); wait(1); money(70); same(news(), "merchant+130"); wait(5); money(80); same(news(), "other+80")
show(MERCHANT); hide(TRAINER); wait(5); money(10); same(news(), "merchant+10", "another window closed"); show(GOSSIP); hide(GOSSIP)
fire("PLAYER_ENTERING_WORLD", false, false); money(5); same(news(), "other+5", "a loading screen closes every window")

-- Mail: a sale by its invoice, by its subject only, gold from a friend, a lost bid, postage
local function mail(copper, subject, invoice) return { copper = copper, subject = subject, invoice = invoice } end
inbox = { mail(9700, "x", { "seller", "Essence de feu", "Jaina", 10000, 0, 200, 500, nil, nil, nil, 2 }), mail(4000, "Vente aux enchères réussie : Cuir épais"),
    mail(5000, "salut"), mail(800, "Augmenter l'offre pour Cuir épais"), mail(0, "Vente annulée : Cuir épais.") }
show(MAIL); TakeInboxMoney(1); wait(1); money(9700); same(news(), "auction+9700")
local sale = MurgoldDB.sales[1]; same(sale.item, "Essence de feu"); same(sale.count, 2); same(sale.price, 10000); same(sale.deposit, 200); same(sale.cut, 500); same(sale.got, 9700); same(sale.guid, me); same(sale.time, time() - 3)
AutoLootMailItem(2); wait(6); money(4000); same(news(), "auction+4000", "a slow server"); same(MurgoldDB.sales[2].item, "Cuir épais"); same(MurgoldDB.sales[2].got, 4000)
TakeInboxMoney(3); money(5000); same(news(), "mail+5000"); TakeInboxMoney(4); money(800); same(news(), "mail+800", "a lost bid"); TakeInboxMoney(5); money(-30); same(news(), "mail-30", "postage")
-- As the client gave it on 26 December 2026: the invoice has every amount and an empty name
inbox[6] = mail(9729, "Vente aux enchères réussie : Lin", { "seller", "", "", 9820, 20, 400, 491, 0, 0, 0, 20 }); inbox[7] = mail(6290, "x", { "seller", "", nil, 6368, 32, 240, 318, 0, 0, 0, 32 })
TakeInboxMoney(6); money(9729); TakeInboxMoney(7); money(6290); same(news(), "auction+16019"); local unnamed = table.remove(MurgoldDB.sales); same(unnamed.item, nil, "no name at all"); same(unnamed.count, 32)
unnamed = table.remove(MurgoldDB.sales); same(unnamed.item, "Lin", "the subject has the name"); same(unnamed.price + unnamed.deposit - unnamed.cut, unnamed.got); same(unnamed.count, 20)
-- A hidden amount, subject or invoice: no error, and the window explains the gold
secret = "Vente aux enchères réussie : Secret"
inbox[6] = mail(61, secret, { "k1" }); inbox[7] = mail(62, "x", { "seller", "i1", nil, 63, nil, 64, 65, nil, nil, nil, 66 }); inbox[8] = mail(67, "x")
for _, value in ipairs({ secret, "k1", "i1", 63, 64, 65, 66, 67 }) do hidden[value] = true end
for i = 6, 8 do TakeInboxMoney(i) end; money(61); money(67); same(news(), "mail+128"); money(62); same(news(), "auction+62"); TakeInboxMoney(8); hide(MAIL); wait(5); money(67); same(news(), "other+67", "a hidden amount is not used"); show(MAIL)
inbox[9] = mail(68, "x", { "seller" }); hidden.seller = true; TakeInboxMoney(9); money(68); same(news(), "mail+68"); hidden.seller = nil
sale = table.remove(MurgoldDB.sales); same(sale.got, 62); for _, key in ipairs({ "item", "price", "deposit", "cut", "count" }) do same(sale[key], nil, key) end
for _, value in ipairs({ secret, "k1", "i1", 63, 64, 65, 66, 67 }) do hidden[value] = nil end
-- "Open all": one change for several mails, with a mail asked twice
TakeInboxMoney(3); TakeInboxMoney(1); TakeInboxMoney(1); TakeInboxMoney(2); money(13700); same(news(), "auction+13700", "two sales"); same(#MurgoldDB.sales, 4)
wait(20); TakeInboxMoney(1); TakeInboxMoney(3); hide(MAIL); wait(5); money(14700); same(news(), "auction+9700 mail+5000", "a sale and a gift, window closed")
wait(30); show(MAIL); money(9700); same(news(), "mail+9700", "an old request explains nothing"); hide(MAIL); wait(5)

-- Auction house, trainer, talents, flight
show(AUCTION); money(-250); same(news(), "auction-250"); hide(AUCTION)
show(TRAINER); money(-1200); same(news(), "trainer-1200"); money(5); same(news(), "other+5"); hide(TRAINER)
for _, kind in ipairs({ TALENTS, 16, 69, 80 }) do wait(5); show(kind); money(-10000); same(news(), "trainer-10000", "a reset"); hide(kind) end; wait(5)
show(TAXI); TakeTaxiNode(4); hide(TAXI); wait(6); money(-110); same(news(), "flight-110", "after the map closed")
wait(20); money(-90); same(news(), "other-90", "an old flight")
TakeTaxiNode(9); wait(5); show(MERCHANT); money(-250); same(news(), "merchant-250", "a refused flight, then a purchase"); hide(MERCHANT)
wait(20); show(TAXI); TakeTaxiNode(9); hide(TAXI); wait(1); money(90); same(news(), "other+90"); wait(20); fire("QUEST_TURNED_IN", 8, 0, 0); money(60); same(news(), "other+60", "a quest explains only its own amount"); wait(20)

-- Trade: both offers, cancelled, then the next one
offer = { 0, 0 }; fire("TRADE_SHOW"); offer = { 300, 1000 }; fire("TRADE_MONEY_CHANGED"); offer = { 0, 0 }; fire("TRADE_CLOSED"); money(700); same(news(), "trade+700")
fire("TRADE_SHOW"); offer = { 50, 0 }; fire("PLAYER_TRADE_MONEY"); fire("TRADE_CLOSED"); wait(9); fire("TRADE_SHOW"); money(-50); same(news(), "other-50", "cancelled")
offer = { 0, 0 }; fire("TRADE_CLOSED"); money(-50); same(news(), "other-50", "the old offer is forgotten")
fire("TRADE_SHOW"); offer = { 60, 0 }; fire("PLAYER_TRADE_MONEY"); fire("TRADE_CLOSED"); money(-60); same(news(), "trade-60", "given")

-- Nothing readable, nothing changed: no harm
hidden[gold + 5] = true; money(5); same(#open().gold % 2, 0); hidden[gold] = nil; fire("PLAYER_MONEY"); same(news(), "other+5", "counted when readable"); fire("PLAYER_MONEY"); same(news(), "")

-- The graph: the first change of each 30 seconds, with the last amount
local line = open().gold; local n = #line; wait(60); money(10); wait(5); money(-3); wait(40); money(1); wait(40); fire("PLAYER_MONEY")
same(#line, n + 4); same(line[n + 2], gold - 1 - open().from); same(line[n + 4], gold - open().from); same(line[n + 3] - line[n + 1], 45); news()

-- /murgold gold waits for a change that has no reason yet
chat = {}; fire("QUEST_TURNED_IN", 9, 0, 0); money(123); SlashCmdList.MURGOLD(" Gold "); same(#chat, 0); wait(3)
assert(chat[1]:find("Session en cours : +", 1, true) and chat[2]:find("Gagné ", 1, true) and chat[2]:find("Pièces ramassées 1g", 1, true) and chat[2]:find("Ventes marchand", 1, true) and chat[3]:find("Dépensé ", 1, true) and chat[3]:find("Achats marchand", 1, true), table.concat(chat, "\n"))
same(#chat, 3); assert(chat[2]:find("Ventes HV.-Pièces ramassées.-Ventes marchand"), "sorted by amount"); news()

-- /reload: the same session; a change that waited is booked at logout, one made meanwhile is found again
local start = open().start; money(11); fire("PLAYER_LOGOUT"); same(open().stop, time()); same(open().to, gold); now = now + 20; gold = gold + 6; chat = {}; load_(false)
same(open().start, start); same(news(), "other+17"); same(#MurgoldDB.sessions, 0); assert(not said("Dernière session"))
fire("PLAYER_ENTERING_WORLD", false, false); same(open().start, start, "a loading screen"); same(news(), "")
-- /reload with the gold not ready yet: not a loss of everything
fire("PLAYER_LOGOUT"); local real = gold; gold = 0; load_(false); wait(2); gold = real; fire("PLAYER_MONEY"); wait(5); same(news(), "")
-- The addon turned off for a day, then on again, which reloads: a new session
fire("PLAYER_LOGOUT"); local old, count = open(), #MurgoldDB.sessions; now = now + 86400; gold = gold + 999; load_(false); assert(open() ~= old); same(#MurgoldDB.sessions, count + 1); same(open().from, gold)
MurgoldDB.open["Player-1"] = table.remove(MurgoldDB.sessions); old.stop = time(); gold = old.to; load_(false); same(open(), old); same(news(), "")
-- /reload while the game hides the character
fire("PLAYER_LOGOUT"); hidden[me] = true; load_(false); money(8); hidden[me] = nil; same(news(), "other+8"); same(open().start, start)

-- Logout, a night, and a login: the result of the last session, then a new one. What changed offline counts for nobody
local earned, spent = ns.Purse.totals(open()); earned, spent = sum(earned), sum(spent); local change = gold - open().from
fire("PLAYER_LOGOUT"); local stop = time(); now = now + 30000; gold = gold + 777; chat = {}; load_(true)
same(#MurgoldDB.sessions, 1); local last = MurgoldDB.sessions[1]; same(last.stop, stop); same(last.start, start); same(last.to - last.from, change); same(earned - spent, change)
local function text(copper) return (ns.Prices.money(copper):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
assert(said("Dernière session : " .. (change < 0 and "-" or "+") .. text(math.abs(change)) .. " en ") and said("(gagné " .. text(earned) .. ", dépensé " .. text(spent) .. ")"), table.concat(chat, "\n"))
same(open().from, gold); seen = { {}, {} }; same(news(), ""); chat = {}; SlashCmdList.MURGOLD("gold"); assert(said("Gagné 0c.") and said("Dépensé 0c."), table.concat(chat, "\n"))

-- A login with no change and no farm has no line, however long; with a change it has. The first one after gold that came offline is kept, quiet: it alone knows when that gold was there
local function kept(lines, quiet) local count = { 0, 0 }; for _, of in ipairs(MurgoldDB.sessions) do local i = of.quiet and 2 or 1; count[i] = count[i] + 1 end; same(count[1], lines, "with a line"); same(count[2], quiet, "quiet") end
now = now - 3; fire("PLAYER_LOGOUT"); chat = {}; load_(true); kept(1, 1); assert(not said("Dernière session")); same(MurgoldDB.sessions[2].to, gold); money(-5); fire("PLAYER_LOGOUT"); chat = {}; load_(true); kept(2, 1); assert(said("Dernière session : -5c en 0 min"))
for _, seconds in ipairs({ 60, 20000 }) do wait(seconds); fire("PLAYER_LOGOUT"); same(open().quiet, true); chat = {}; load_(true); kept(2, 1); assert(not said("Dernière session")) end
fire("PLAYER_LOGOUT"); local of = open(); load_(false); same(open(), of); same(of.quiet, nil, "a /reload: it goes on")
for _, bad in ipairs({ { stop = "x" }, { start = {} }, { days = 5 } }) do local of = { guid = me, start = 1, stop = 2, days = {} }; for key, value in pairs(bad) do of[key] = value end; assert(not pcall(ns.Purse.empty, of), "a damaged session says so: a /reload does not take it back") end
-- With a farm of this character in it, or one in progress with loot, it is: what it gave may be sold later. Not with a farm before it, after it or of another one. With a damaged one it stays
do
    local function farm(from, to, more) local run = { guid = me, start = from, stop = to, ev = { 1, 1, 0, 5 }, clock = { 0, from }, seconds = (to or from + 100) - from }; for key, value in pairs(more or {}) do run[key] = value end return run end
    for _, case in ipairs({
        { true, function(s) return farm(s + 100, s + 200) end }, { true, function(s) return farm(s - 500, s + 1) end }, { true, function(s) return farm(s + 599, s + 900) end }, { true, function(s) return farm(s - 50, s + 900) end },
        { false, function(s) return farm(s - 500, s) end }, { false, function(s) return farm(s + 700, s + 900) end }, { false, nil, function(s) return farm(s + 700) end }, { false, function(s) return farm(s + 100, s + 200, { guid = "Player-9" }) end }, { true, function(s) return farm(s + 100, s + 200, { start = "x" }) end },
        { true, nil, function(s) return farm(s + 100) end }, { false, nil, function(s) return farm(s + 100, nil, { ev = {} }) end }, { true, nil, function(s) return farm(s + 100, nil, { ev = false }) end },
        -- Paused from before it until after it, or going on in it
        { false, function(s) return farm(s - 500, s + 900, { clock = { 0, s - 500, 100, s + 700 }, seconds = 150 }) end }, { true, function(s) return farm(s - 500, s + 900, { clock = { 0, s - 500, 100, s + 300 }, seconds = 150 }) end }, { true, function(s) return farm(s - 500, s + 900, { clock = false }) end },
        { false, nil, function(s) return farm(s - 500) end }, { true, nil, function(s) return farm(s - 500, nil, { clock = { 0, s - 500, 100, s + 300 }, seconds = 150 }) end }, { false, nil, function(s) return farm(s + 100) end, "Player-9" } }) do
        local s = open().start; wait(600); fire("PLAYER_LOGOUT"); local of, count = open(), #MurgoldDB.sessions
        MurgoldDB.runs, MurgoldDB.active = { case[2] and case[2](s) }, { [case[4] or me] = case[3] and case[3](s) or nil }
        same(ns.Purse.empty(of), not case[1], "case " .. _); MurgoldDB.active = {}; local stays = case[1] and not case[3]; load_(true); same(#MurgoldDB.sessions, count + (stays and 1 or 0), "case " .. _); MurgoldDB.runs = {} -- one in progress at a real login: session_rate_spec
        if stays then same(table.remove(MurgoldDB.sessions), of) end
    end
end

-- Gold not ready at login, then really 0
fire("PLAYER_LOGOUT"); real = gold; gold = 0; load_(true); wait(2); gold = real; fire("PLAYER_MONEY"); same(open().from, real); seen = { {}, {} }; same(news(), "")
fire("PLAYER_LOGOUT"); gold = 0; load_(true); wait(6); same(open().from, 0, "a new character"); seen = { {}, {} }; fire("CHAT_MSG_MONEY", "Vous ramassez 5 Cuivre"); money(5); same(news(), "loot+5")

-- The character hidden at login: the session waits for it, and keeps what it saw
fire("PLAYER_LOGOUT"); local before = open(); hidden[me] = true; load_(true); same(open(), before); money(30); hidden[me] = nil; fire("PLAYER_ENTERING_WORLD", false, false)
assert(open() ~= before); same(MurgoldDB.sessions[#MurgoldDB.sessions], before); seen = { {}, {} }; same(news(), "other+30")

-- Readable only at logout
fire("PLAYER_LOGOUT"); before = open(); hidden[me] = true; load_(true); money(35); hidden[me] = nil; fire("PLAYER_LOGOUT"); assert(open() ~= before); same(open().to - open().from, 35)

-- Hidden from the login until after one /reload or two: one session, not the one of before. After a real logout nobody knows whose it was
for reloads = 1, 2 do
    fire("PLAYER_LOGOUT"); before = open(); hidden[me] = true; load_(true); local began = time(); money(36); wait(60)
    for _ = 1, reloads do fire("PLAYER_LOGOUT"); assert(MurgoldDB.unknown); same(open(), before); load_(false); same(MurgoldDB.unknown, nil); money(4) end
    hidden[me] = nil; fire("PLAYER_ENTERING_WORLD", false, false); assert(open() ~= before); same(open().start, began); same(open().to - open().from, 36 + 4 * reloads); same(MurgoldDB.sessions[#MurgoldDB.sessions], before); fire("PLAYER_LOGOUT"); same(MurgoldDB.unknown, nil); load_(false)
end
fire("PLAYER_LOGOUT"); hidden[me] = true; load_(true); money(37); fire("PLAYER_LOGOUT"); hidden[me] = nil; local lost, many, older = MurgoldDB.unknown, #MurgoldDB.sessions, open(); load_(true); same(MurgoldDB.sessions[many + 1], older); same(MurgoldDB.sessions[many + 2], lost, "in the order of time"); same(open().from, gold); same(MurgoldDB.unknown, nil); same(open(), ns.Purse.current())
do local kept = 0; for i = many + 1, #MurgoldDB.sessions do if MurgoldDB.sessions[i] == lost then kept = kept + 1 end end; same(kept, 1, "without a character, but kept"); same(lost.guid, nil); same(lost.to - lost.from, 37) end
-- The same with the addon turned off for a day in between
fire("PLAYER_LOGOUT"); hidden[me] = true; load_(true); money(38); fire("PLAYER_LOGOUT"); hidden[me] = nil; lost = MurgoldDB.unknown; now = now + 86400; load_(false); same(MurgoldDB.sessions[#MurgoldDB.sessions - 1] == lost or MurgoldDB.sessions[#MurgoldDB.sessions] == lost, true); same(open().from, gold); same(MurgoldDB.unknown, nil); money(3); fire("PLAYER_LOGOUT")

-- Another character has its own session; the first one closes at its own next login
n = #MurgoldDB.sessions; me = "Player-2"; load_(true); same(#MurgoldDB.sessions, n); money(40); wait(3); fire("PLAYER_LOGOUT"); assert(MurgoldDB.open["Player-1"] and MurgoldDB.open["Player-2"]); me = "Player-1"
load_(true); same(#MurgoldDB.sessions, n + 1); same(MurgoldDB.sessions[n + 1].guid, "Player-1")

-- The line of a finished session becomes a text at the next login, once, with the same points. One that is damaged is only lost itself
do
    load_(true); for i = 1, 4 do now = now + 40; money(i * 10 - 25) end; wait(3); local one = open(); local points = table.concat(one.gold, " "); assert(#one.gold == 8, points); now = now + 60; fire("PLAYER_LOGOUT"); load_(true)
    same(MurgoldDB.sessions[#MurgoldDB.sessions], one); same(one.line, nil, "closed just now"); same(table.concat(ns.Purse.line(one), " "), points); fire("PLAYER_LOGOUT"); load_(true)
    for _ = 1, 2 do same(type(one.line), "string"); same(#one.gold, 0, "an older version finds an empty one"); same(table.concat(ns.Purse.line(one), " "), points); load_(false) end
    one.line, one.gold = nil, { 5, {}, 6 }; load_(false); same(#ns.Purse.line(one), 0);
end

-- The clock of the computer is set back during a session: no negative time in the chat
fire("PLAYER_LOGOUT"); load_(true); money(9); clock = clock - 3000; chat = {}; SlashCmdList.MURGOLD("gold"); wait(3); assert(said(" en 0 min"), table.concat(chat, "\n")); fire("PLAYER_LOGOUT"); chat = {}; load_(true); assert(said("Dernière session : +9c en 0 min"), table.concat(chat, "\n")); clock = clock + 3000

-- A session across midnight is split by day
now = (math.floor(now / 86400) + 1) * 86400 - 60; money(100); wait(70); money(200); wait(3)
local days, count = {}, 0; for key, day in pairs(open().days) do count = count + 1; days[#days + 1] = key .. "=" .. sum(day.earned) end
table.sort(days); same(count, 2); assert(days[1]:find("=100$") and days[2]:find("=200$"), table.concat(days, " "))

-- What a farm costs in repairs is what the merchant takes: the game tells it without the discount of the reputation, Repair all shows that discount
do
    load_(true); wait(30); local Wear = ns.Wear
    local function damage(costs) for slot, cost in ipairs(costs) do gear[slot] = { "item" .. slot, 100 - math.floor(cost / 100), 100, cost } end; fire("UPDATE_INVENTORY_DURABILITY") end
    local function fresh(guid) gear = {}; for slot = 1, 3 do gear[slot] = { "item" .. slot, 100, 100, 0 } end; Wear.reset(guid or me) end
    -- How the merchant tells the discount: in the price of each item, or only in the whole bill. bags: what is damaged there
    local function pay(share, told, bags)
        off = told and share or 1; repair = (bags or 0); for slot = 1, 3 do repair = repair + math.floor((gear[slot][4] or 0) * share + .5) end
        RepairAllItems(); repair = 0; for slot = 1, 3 do gear[slot][2], gear[slot][4] = 100, 0 end; off = 1; fire("UPDATE_INVENTORY_DURABILITY")
    end
    local function farm(costs, guid) fresh(guid); for slot, cost in ipairs(costs) do gear[slot][2], gear[slot][4] = 99 - math.floor(cost / 100), cost end; return Wear.read() end
    local COSTS = { 2000, 1827, 1500 } -- 53s 27c, a farm of 26 December 2026: 47s 94c were paid
    same(farm(COSTS), 5327, "before the first repair"); pay(.9, true, 700); same(MurgoldDB.discount[me], .9); same(farm(COSTS), 4794, "as paid")
    pay(1, true); same(farm(COSTS), 5327, "a merchant without a discount"); pay(.9, false); same(farm(COSTS), 4794, "only in the bill"); pay(.9, false, 700); same(MurgoldDB.discount[me], .9, "the bags are in the bill: no answer")
    load_(false); Wear = ns.Wear; same(farm(COSTS), 4794, "after /reload"); same(farm(COSTS, "Player-2"), 5327, "another character")
    -- Many small costs: no copper is lost on the way
    fresh(); local sum = 0; for i = 1, 100 do gear[1][2], gear[1][4] = 100 - i, i * 7; sum = sum + Wear.read() end; same(sum, 630)
    -- No answer: a small bill, damage or an item it has not read, a price that is not there, a hidden character; and a damaged save
    local function never(why) same(MurgoldDB.discount[me], .9, why); fresh() end
    farm({ 9, 8, 7 }); pay(.5, true); never("a few copper"); farm(COSTS); gear[1][2] = 1; pay(.5, true); never("not read yet"); farm(COSTS); gear[1][1] = "other"; pay(.5, true); never("another item")
    farm(COSTS); gear[2][4] = nil; pay(.5, true); never("a price is missing"); farm(COSTS); me, hidden["secret"] = "secret", true; pay(.5, true); me = "Player-1"; never("hidden"); pay(.5, true); never("nothing damaged")
    farm({ 2000, 1900, 205 }); gear[3][4] = nil; pay(1, true); never("without a cheap item it looks like another discount"); farm(COSTS); pay(.9, false, 148); never("a bill between two discounts"); farm(COSTS); pay(1.1, false); never("dearer")
    -- The same farm goes on after its repair; the guild paid; one look at the window is enough, but not at a merchant who does not repair
    MurgoldDB.discount[me] = nil; farm(COSTS); pay(.9, true); gear[1][2], gear[1][4] = 80, 1000; same(Wear.read(), 900, "after the repair")
    MurgoldDB.discount[me] = nil; farm(COSTS); off = .9; RepairAllItems(true); same(MurgoldDB.discount[me], .9, "the guild")
    off = 1; MurgoldDB.discount[me] = nil; farm(COSTS); off, repair = .9, 0; show(MERCHANT); same(MurgoldDB.discount[me], nil, "does not repair"); hide(MERCHANT); off, repair = .9, 4794; show(MERCHANT); same(MurgoldDB.discount[me], .9, "the window"); hide(MERCHANT)
    off, repair = 1, 5327; show(MERCHANT); same(MurgoldDB.discount[me], .9, "a look does not say that there is no discount"); RepairAllItems(); same(MurgoldDB.discount[me], 1, "the repair does"); hide(MERCHANT); off, repair = 1, 0
    for _, bad in ipairs({ "x", 0, 7, -1, 0 / 0 }) do MurgoldDB.discount[me] = bad; same(farm(COSTS), 5327, tostring(bad)) end
    -- Damage outside a farm is read too, for the repair that follows
    MurgoldDB.discount[me] = nil; fresh(); damage(COSTS); pay(.9, true); same(MurgoldDB.discount[me], .9)
    MurgoldDB.discount = "gone"; load_(true); same(type(MurgoldDB.discount), "table")
end

-- Junk sold and all repaired at once by an addon, in whatever pieces the gold comes
fire("PLAYER_LOGOUT"); load_(true); wait(6); show(MERCHANT)
for _, parts in ipairs({ { 3069, -17204, 7890 }, { -6245 }, { 14462, -20707 }, { -20707, 14462 }, { 3069, 3503, -20707, 7890 }, { -17638, 11393 } }) do
    repair = 20707; fire("UPDATE_INVENTORY_DURABILITY"); news(); RepairAllItems(); repair = 0; for _, part in ipairs(parts) do money(part); wait(.1) end; wait(3)
    local got, all = {}, news(); for reason, amount in all:gmatch("(%a+)([+-]%d+)") do got[#got + 1] = reason .. amount end; table.sort(got); same(table.concat(got, " "), "merchant+14462 repair-20707", table.concat(parts, " ") .. ": " .. all)
end
-- Both in one piece, and something bought before or after it: that is no repair. Also when a logout asks for all reasons at once
for _, when in ipairs({ -.5, -.3, 1, 2.05 }) do
    repair = 300; fire("UPDATE_INVENTORY_DURABILITY"); wait(5); news(); if when < 0 then money(-150); wait(-when) end
    RepairAllItems(); repair = 0; money(200); if when > 0 then wait(when); money(-150) elseif when > -.5 then fire("PLAYER_LOGOUT") end; wait(5); local got = {}; local all = news(); for reason, amount in all:gmatch("(%a+)([+-]%d+)") do got[#got + 1] = reason .. amount end; table.sort(got); same(table.concat(got, " "), "merchant+500 merchant-150 repair-300", when .. ": " .. all)
end
-- The gold comes late, and the purchase too late to be the repair
repair = 300; fire("UPDATE_INVENTORY_DURABILITY"); news(); RepairAllItems(); repair = 0; wait(1.8); money(200); wait(.3); money(-150); wait(5)
do local got, all = {}, news(); for reason, amount in all:gmatch("(%a+)([+-]%d+)") do got[#got + 1] = reason .. amount end; table.sort(got); same(table.concat(got, " "), "merchant+500 merchant-150 repair-300", all) end
hide(MERCHANT); wait(5)
-- Beside a result under 1g with copper, the totals show theirs; the amounts by reason do not
for _, one in ipairs({ { 20056, "-56c", "Gagné 2g 00s 00c", "Dépensé 2g 00s 56c", "(gagné 2g 00s 00c, dépensé 2g 00s 56c)" }, { 20100, "-1s", "Gagné 2g 00s", "Dépensé 2g 01s", "(gagné 2g 00s, dépensé 2g 01s)" } }) do
    fire("PLAYER_LOGOUT"); load_(true); wait(6); money(20000); wait(5); money(-one[1]); wait(5); chat = {}; SlashCmdList.MURGOLD("gold"); wait(3)
    assert(said("Session en cours : " .. one[2] .. " en ") and said(one[3] .. " : ") and said(one[4] .. " : ") and said(" 2g 00s."), table.concat(chat, "\n"))
    fire("PLAYER_LOGOUT"); chat = {}; load_(true); assert(said("Dernière session : " .. one[2] .. " en ") and said(one[5]), table.concat(chat, "\n"))
end
print("ok")

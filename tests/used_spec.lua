-- The consumables of a farm: a cast by the player and an item less in the bags, within 2 seconds. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, world = T.C, T.same, T.world
local SECRET = {}
C.hidden[SECRET] = true

-- By id: name, class, its own spell. Two potions share a spell; the hearthstone and the plans have one too.
local ITEMS = { [858] = { "Lesser Healing Potion", 0, 440 }, [2462] = { "Other Potion", 0, 440 }, [3827] = { "Mana Potion", 0, 2023 }, [8544] = { "Bandage", 0, 11 }, [12662] = { "Demonic Rune", 7, 12 },
    [6948] = { "Hearthstone", 15, 8690 }, [7989] = { "Plans", 9, 13 }, [9999] = { "Quest Item", 12, 14 }, [262889] = { "Sealed Commission", 0, 15 }, [2589] = { "Linen Cloth", 7 } }
local bags, absent, hidden, broken, price = {}, {}, {}, nil, {} -- { id, count } by slot; what the client has not loaded; ids whose count is secret; the call that fails; auction prices
local function call(name, fn) return function(...) if broken == name then error("restricted") end return fn(...) end end
local function id(item) return tonumber(item) or tonumber(tostring(item):match("item:(%d+)")) end
C_Container = {
    GetContainerNumSlots = call("slots", function(bag) return bag == 0 and 10 or 0 end),
    GetContainerItemID = call("id", function(_, slot) return bags[slot] and bags[slot][1] end),
    GetContainerItemLink = call("link", function(_, slot) local one = bags[slot]; if one and not absent[one[1]] then return T.link(one[1], ITEMS[one[1]][1]) end end),
}
C_Item.GetItemInfoInstant = call("class", function(item) local one = ITEMS[id(item)]; if one then return id(item), "", "", "", 1, one[2], 0 end end)
C_Item.GetItemSpell = call("spell", function(item) local one = ITEMS[id(item)]; if one[3] and not absent[id(item)] then return "Use", one[3] end end)
C_Item.GetItemInfo = function(item) local one = ITEMS[id(item)]; if one and not absent[id(item)] then return one[1], nil, 1, 1, 1, "", "", 5, "", 1, 25, one[2], 0, 0 end end
C_Item.GetItemCount = call("count", function(item)
    if hidden[id(item)] then return SECRET end
    local sum = 0; for _, one in pairs(bags) do if one[1] == id(item) then sum = sum + one[2] end end return sum
end)
Auctionator.API.v1.GetAuctionPriceByItemLink = function(_, link) return price[id(link)] end

local ns
MurgoldDB = nil; T.load(true); ns = T.ns(); C.wait(5)
local function start(...) bags = { ... }; ns.Recorder.start(); return ns.Recorder.current() end
local function cast(spell) C.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", spell) end
local function change(slot, by) bags[slot][2] = bags[slot][2] + by; if bags[slot][2] == 0 then bags[slot] = nil end; C.fire("BAG_UPDATE_DELAYED") end
local function use(slot) local spell = ITEMS[bags[slot][1]][3]; cast(spell); change(slot, -1) end
local function text(run)
    if run.used == nil then return "none" end
    local list = {}; for i = 1, #run.used, 2 do list[#list + 1] = run.used[i] .. ":" .. id(run.items[run.used[i + 1]].link) end
    return table.concat(list, " ")
end
local function is(run, expected, why) same(text(run), expected, why) end
local function stop()
    C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or"); ns.Recorder.stop(); same(#C.reported, 0, tostring(C.reported[1])); C.wait(5)
    return MurgoldDB.runs[#MurgoldDB.runs]
end

-- A cast then the bags, the bags then a cast: one use, at the time of the cast
local run = start({ 858, 3 }, { 3827, 1 }); is(run, "", "looked, nothing used")
C.wait(60); use(1); is(run, "60:858"); C.wait(60); change(1, -1); is(run, "60:858", "no cast yet"); C.wait(1); cast(440); is(run, "60:858 121:858")
-- The last one of its kind still has its link
C.wait(9); use(2); is(run, "60:858 121:858 130:3827"); same(run.items[2].link, T.link(3827, "Mana Potion")); is(stop(), "60:858 121:858 130:3827")
-- 2 seconds apart is the most, both ways
run = start({ 858, 9 }); cast(440); C.wait(2); change(1, -1); is(run, "0:858"); cast(440); C.wait(3); change(1, -1); is(run, "0:858", "too late")
C.wait(10); change(1, -1); C.wait(3); cast(440); is(run, "0:858", "too early"); C.wait(10); is(stop(), "0:858")

-- Sold, given away or destroyed: no cast. A cast that takes nothing. The spell of something else
run = start({ 858, 9 }, { 6948, 1 }, { 2589, 20 }, { 3827, 2 }); change(1, -3); C.wait(5); cast(8690); C.wait(5); cast(999); change(1, -1); C.wait(5); cast(2023); change(1, -1); C.wait(5); change(3, -5); is(run, ""); is(stop(), "", "looked, nothing used")
-- One cast takes one, also when more go at once or when the game says the cast twice
run = start({ 858, 9 }); cast(440); change(1, -4); is(run, "0:858"); C.fire("BAG_UPDATE_DELAYED"); change(1, -1); is(run, "0:858", "the cast is gone"); change(1, 1); C.wait(5); cast(440); cast(440); change(1, -1); is(run, "0:858 5:858"); C.wait(5)
-- Two quickly one after the other, told by one change of the bags
cast(440); C.wait(1); cast(440); change(1, -2); is(run, "0:858 5:858 10:858 11:858"); stop()
-- Not during a pause
run = start({ 858, 9 }); use(1); C.wait(5); ns.Recorder.flip(); use(1); C.wait(5); is(run, "0:858"); C.wait(1); ns.Recorder.flip(); C.wait(5); is(run, "0:858", "what went meanwhile"); use(1); is(run, "0:858 10:858"); stop()
-- Two items with one spell: the one that went
run = start({ 858, 5 }, { 2462, 5 }); use(2); is(run, "0:2462"); C.wait(5); cast(440); change(1, -1); is(run, "0:2462 5:858"); stop()
-- A stack in two slots, put together or split: the count stays
run = start({ 858, 5 }, { 858, 5 }); cast(440); bags = { { 858, 10 } }; C.fire("BAG_UPDATE_DELAYED"); is(run, ""); stop()

-- Of another class than a potion; what is learned, asked for by a quest, a hearthstone that goes, a commission that is opened
run = start({ 12662, 2 }, { 7989, 2 }, { 9999, 2 }, { 6948, 2 }, { 262889, 2 }, { 8544, 2 }); for i = 1, 6 do use(i); C.wait(5) end; is(run, "0:12662 25:8544"); stop()
-- Looted during the farm, then used
run = start(); bags = { { 858, 1 } }; C.fire("BAG_UPDATE_DELAYED"); C.wait(5); use(1); is(run, "5:858"); bags = { { 858, 2 } }; C.fire("BAG_UPDATE_DELAYED"); C.wait(5); use(1); is(run, "5:858 10:858"); stop()
-- Used before the farm, or after it: nowhere
bags = { { 858, 9 } }; C.fire("BAG_UPDATE_DELAYED"); use(1); run = start({ 858, 8 }); cast(440); is(run, ""); C.wait(5); use(1); run = stop(); use(1); is(run, "5:858"); C.wait(5)
-- The cast before the start, the bags after it
bags = { { 858, 9 } }; cast(440); run = start({ 858, 9 }); change(1, -1); is(run, ""); stop()
run = start({ 858, 9 }); cast(440); stop(); C.now = C.now - 5; run = start({ 858, 9 }); change(1, -1); is(run, "", "a cast of the farm before"); stop()

-- A hidden spell counts nothing. A hidden count is asked again: the drop shows at the next look
run = start({ 858, 9 }); cast(SECRET); change(1, -1); is(run, ""); C.wait(5); hidden[858] = true; cast(440); change(1, -1); is(run, ""); hidden = {}; C.wait(1); C.fire("BAG_UPDATE_DELAYED"); is(run, "5:858"); stop()
-- and it stops no other item from being counted
run = start({ 858, 9 }, { 3827, 9 }); hidden[858] = true; use(2); hidden = {}; is(run, "0:3827"); same(run.items[1].used, true); stop()
-- An item that the client loads later, or its link alone
absent[3827] = true; T.load(false); ns = T.ns(); run = start({ 3827, 9 }); use(1); is(run, "", "not known yet"); C.wait(5); absent = {}; C.fire("BAG_UPDATE_DELAYED"); use(1); is(run, "5:3827"); stop()
local link = C_Container.GetContainerItemLink; C_Container.GetContainerItemLink = function() end; run = start({ 3827, 9 }); use(1); is(run, "", "no link yet"); C.wait(5); C_Container.GetContainerItemLink = link; C.fire("BAG_UPDATE_DELAYED"); use(1); is(run, "5:3827"); stop()
-- What an earlier farm could not tell is asked again
ITEMS[8544][3] = nil; run = start({ 8544, 9 }); stop(); ITEMS[8544][3] = 11; run = start({ 8544, 9 }); use(1); is(run, "0:8544"); stop()
-- Any call that fails: the farm goes on, nothing is told, and it works again afterwards
for _, name in ipairs({ "slots", "id", "link", "class", "spell", "count" }) do
    T.load(false); ns = T.ns(); broken = name; run = start({ 858, 9 }); use(1); C.wait(5); is(run, "", name); broken = nil; C.fire("BAG_UPDATE_DELAYED"); C.wait(5); use(1); is(run, "10:858", name); stop()
end
local all = C_Container; C_Container = nil; run = start(); C.fire("BAG_UPDATE_DELAYED"); C_Container = all; is(stop(), "", "no such call")

-- /reload: the uses stay, and it goes on
run = start({ 858, 9 }); C.wait(10); use(1); C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); run = ns.Recorder.current(); is(run, "10:858"); use(1); same(#run.used, 4); stop()
run = start({ 858, 9 }); is(run, "", "nothing from the farm before"); stop()

-- The gold is the same with and without. The price is there during the farm and fixed at Stop. What was only used is in no list of loot
price[858] = 4000; local version; run = start({ 858, 9 }, { 8544, 2 }); C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or"); local before = ns.Run.totals(run); local v, a, coin = before.vendor, before.ah, before.coin
use(1); C.wait(5); version = ns.Run.version; use(1); assert(ns.Run.version > version, "the window is drawn again"); C.wait(5); use(2); same(run.items[1].ah, 4000); same(run.items[2].ah, nil); same(run.items[2].vendor, 25)
local after = ns.Run.totals(run); same(after.vendor, v); same(after.ah, a); same(after.coin, coin); same(#ns.Finds.items(run), 1, "the coin alone")
price[858] = 5000; run = stop(); same(run.items[1].ah, 5000); same(#ns.Finds.items(run), 1); same(#(ns.Compare.items(run) or {}), 0)
-- Who tells the prices of the farm is chosen by its loot alone. Auctionator knows the potion, TSM the cloth: with and without the potion the same
-- After a login the farm waits for the player: what is used before the answer is not of it
run = start({ 858, 9 }); C.wait(10); use(1); C.fire("PLAYER_LOGOUT"); T.load(true); ns = T.ns(); C.wait(2); run = ns.Recorder.current(); assert(run.paused); use(1); is(run, "10:858", "before the answer"); SlashCmdList.MURGOLD("pause"); same(run.paused, nil); C.wait(5); use(1); same(#run.used, 4); stop()

local function sold(first)
    MurgoldDB.prices = nil; run = start({ 858, 9 }, { 2589, 1 }); if first then use(1) end
    C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(T.link(2589, "Linen Cloth"))); if not first then C.wait(5) use(1) end
    local live = run.source; run = stop(); same(live, run.source); same(#run.used, 2); return run.source, ns.Run.totals(run).ah
end
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "Vous recevez : %s.", "Vous recevez : %sx%d."
price = { [858] = 4000 }; TSM_API = { ToItemString = function(l) return "i:" .. id(l) end, GetCustomPriceValue = function(_, item) return item == "i:2589" and 900 or nil end }; C.addons.TradeSkillMaster = true
for _, first in ipairs({ true, false }) do local source, ah = sold(first); same(source, "tsm", tostring(first)); same(ah, 10000 + 855) end
-- Used, then looted: from then on it counts as loot does, also for that choice
price = { [2589] = 5 }; TSM_API.GetCustomPriceValue = function(_, item) return item == "i:858" and 900 or nil end
run = start({ 858, 9 }); use(1); same(run.items[1].used, true); C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(T.link(858, "Lesser Healing Potion"))); same(run.items[1].used, nil); same(run.source, "tsm"); same(run.items[1].ah, 900); same(#run.items, 1); stop()
-- Looted, then used: it stays loot
run = start({ 858, 9 }); C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(T.link(858, "Lesser Healing Potion"))); C.wait(5); use(1); same(#run.items, 1); same(run.items[1].used, nil); same(run.source, "tsm"); stop()
-- Nobody has a price for the loot: the first addon, also when another one knows the potion
price = {}; run = start({ 858, 9 }); C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(T.link(2589, "Linen Cloth"))); C.wait(5); use(1); same(run.source, nil); same(stop().source, nil)
C.addons.TradeSkillMaster, TSM_API, price = nil, nil, { [858] = 5000 }
run = start({ 858, 9 }, { 8544, 2 }); use(1); C.wait(5); use(1); C.wait(5); use(2); run = stop()
-- The list: worth first, at the full price, then what has none
local list = ns.Used.list(run); same(#list, 2); same(list[1].item, run.items[1]); same(list[1].count, 2); same(list[1].worth, 10000); same(list[2].count, 1); same(list[2].worth, nil)

-- How long a short buff was there: from each use, renewed and not added, until the end of the farm at most. 2459 and 287975 are Swiftness, 15 s; 250935 lasts 30 s; 858 gives none
local function boosts(seconds, used, ...)
    local items = {}; for i, item in ipairs({ ... }) do items[i] = { link = T.link(item, "A") } end
    local out = {}; for i, one in ipairs(ns.Used.list({ used = used, items = items, seconds = seconds })) do out[i] = id(one.item.link) .. ":" .. tostring(one.boost); same(one.times, nil) end
    return table.concat(out, " ")
end
same(boosts(600, { 10, 1 }, 2459), "2459:15"); same(boosts(600, { 10, 1, 100, 1, 200, 1 }, 2459), "2459:45"); same(boosts(600, { 10, 1, 20, 1 }, 2459), "2459:25", "renewed"); same(boosts(600, { 595, 1 }, 2459), "2459:5", "the end of the farm")
same(boosts(600, { 700, 1 }, 2459), "2459:0", "after its end"); same(boosts(600, { 10, 1, 50, 2, 60, 1 }, 2459, 250935), "2459:30 250935:30"); same(boosts(600, { 10, 1 }, 858), "858:nil")
same(boosts(600, { "x", 1, 10, 1 }, 2459), "2459:15", "a damaged time"); same(ns.Used.list({ used = { 1, 1 }, items = { { link = T.link(287975, "A") } }, seconds = 9 })[1].spell, 2379)

-- The setting off: no list. Turned off during a farm: it goes, and does not come back with the setting. Also when nothing happened before Stop
MurgoldDB.noBuffs = true; run = start({ 858, 9 }); is(run, "none"); use(1); is(stop(), "none"); MurgoldDB.noBuffs = nil
run = start({ 858, 9 }); use(1); is(run, "0:858"); MurgoldDB.noBuffs = true; C.wait(5); use(1); is(run, "none"); MurgoldDB.noBuffs = nil; C.wait(5); use(1); is(run, "none"); is(stop(), "none")
run = start({ 858, 9 }); use(1); MurgoldDB.noBuffs = true; is(stop(), "none"); MurgoldDB.noBuffs = nil
-- A farm in progress of 1.0 has no list, and gets none
run = start({ 858, 9 }); run.used = nil; C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); run = ns.Recorder.current(); use(1); is(run, "none"); same(ns.Used.list(stop()), nil)

-- Started by this version, stopped by 1.0, which leaves the list as it is: it goes at the next login
local half = { id = 90, start = 1, stop = 2, seconds = 1, buffs = {}, looked = 1, used = { 1, 1 } }; local good = { id = 91, start = 3, stop = 4, seconds = 1, used = { 1, 1 } }
MurgoldDB.runs = { half, good }; T.load(true); ns = T.ns(); same(half.used, nil); same(#good.used, 2); MurgoldDB.runs = {}

-- A damaged save
local function read(used) local got = ns.Used.list({ used = used, items = { { link = T.link(858, "A"), ah = 7 }, { link = T.link(3827, "B") } } }); if not got then return "none" end; local out = {}; for i, one in ipairs(got) do out[i] = one.count .. "x" .. id(one.item.link) end return table.concat(out, " ") end
same(read(nil), "none"); same(read("x"), "none"); same(read({}), ""); same(read({ 1, 2, 3, 1, 5, 1 }), "2x858 1x3827"); same(read({ 1, 9, 2, "x", 3, 0 / 0, 4, {}, 5, 0, 6, 2, 7 }), "1x3827")
local function mended(used, more) local farm = { used = used }; for key, value in pairs(more or {}) do farm[key] = value end; ns.Run.mend(farm, "Player-1", 1); return farm.used end
same(mended(nil), nil); same(mended("x"), nil); same(mended({ 1, "x" }), nil)
local whole = { items = { { link = T.link(858, "A") } }, from = {}, ev = {} }; local kept = { 1, 1 }; same(mended(kept, whole), kept); same(mended({ 1, "x" }, whole), nil)
same(mended({ 1, 1 }, { items = "x", from = {}, ev = {} }), nil, "its items are gone")
print("ok")

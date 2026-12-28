-- The addons that tell the auction prices: which one a farm takes, and that it never has prices of two. Run from the repository root: python tests/run_tests.py
-- Simulated addons, as their pages and code describe them: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world, link = T.C, T.same, T.has, T.world, T.link
local ns
LOOT_ITEM_SELF, Enum.LootSlotType = "Vous recevez le butin : %s.", { Item = 1, Money = 2 }

-- By id: class, quality, level, bind, vendor price. away: the client has not loaded it
local goods = {}
for id = 1, 40 do goods[id] = { 7, 1, 10, 0, id } end
goods[20] = { 4, 3, 40, 1, 500 } -- bound
goods[21] = { 4, 3, 40, 2, 100 } -- blue armor, that gives a shard
local SHARD = 903; goods[SHARD] = { 7, 3, 40, 0, 0 }
local function idof(item) return tonumber(tostring(item):match("item:(%d+)") or item) end
C_Item.GetItemInfo = function(item) local g = goods[idof(item)]; if g and not g.away then return "Objet", link(idof(item), "Objet"), g[2], g[3], 1, "", "", 1, "", 1, g[5], g[1], 0, g[4] end end

-- Each addon with its prices by id. asked: how many questions it had
local asked, prices, frame, most = {}, {}, {}, 0 -- frame: { time, questions to Auctioneer }, most: in one frame
local function answer(name, item)
    asked[name] = (asked[name] or 0) + 1
    if name == "Auc-Advanced" then frame = frame[1] == C.now and { C.now, frame[2] + 1 } or { C.now, 1 }; most = math.max(most, frame[2]) end
    return prices[name][idof(item)]
end
local MAKE = {
    Auctionator = function() Auctionator = { API = { v1 = { GetAuctionPriceByItemLink = function(_, item) return answer("Auctionator", item) end, GetAuctionPriceByItemID = function(_, id) return answer("Auctionator", id) end, GetAuctionAgeByItemLink = function() return 2 end } },
        Constants = { DisenchantingProbability = { [4] = { [3] = { { 1, 65, 100, 1, SHARD } } } } } } end,
    TradeSkillMaster = function() TSM_API = { ToItemString = function(item) assert(type(item) == "string"); return idof(item) ~= 30 and "i:" .. idof(item) or nil end, GetCustomPriceValue = function(source, text) assert(source == "DBMinBuyout"); return answer("TradeSkillMaster", tostring(text):gsub("^i:", "")) end } end,
    ["Auc-Advanced"] = function() AucAdvanced = { API = { GetMarketValue = function(item) assert(item:find("|Hitem:")); return answer("Auc-Advanced", item), 5 end } } end,
    ForeverProfiteer = function() ForeverProfiteer = { Market = { Current = function(id) assert(type(id) == "number"); return answer("ForeverProfiteer", id), 7, 3 * 86400 + 5 end } } end,
}
local GLOBAL = { Auctionator = "Auctionator", TradeSkillMaster = "TSM_API", ["Auc-Advanced"] = "AucAdvanced", ForeverProfiteer = "ForeverProfiteer" }
local ORDER, KEY = { "Auctionator", "TradeSkillMaster", "Auc-Advanced", "ForeverProfiteer" }, { TradeSkillMaster = "tsm", ["Auc-Advanced"] = "auctioneer", ForeverProfiteer = "profiteer" }
-- Only these addons, each with its prices.
local function addons(list)
    asked, prices, C.addons, most = {}, {}, {}, 0
    for folder, name in pairs(GLOBAL) do _G[name] = nil; if list[folder] then prices[folder], C.addons[folder] = list[folder], true; MAKE[folder]() end end
end

local function login(save) MurgoldDB = save; T.load(true); ns = T.ns(); C.wait(5) end
local function reload() C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(3) end
local function got(...) for _, id in ipairs({ ... }) do C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(link(id, "Objet " .. id))) end end
local function run() return ns.Recorder.current() end
local function start(...) SlashCmdList.MURGOLD("rec"); got(...); C.wait(1); return run() end
local function frames(n) for _ = 1, n do C.wait(.1) end end
local function stop() local farm = run(); C.wait(2); SlashCmdList.MURGOLD("rec"); same(run(), nil); same(MurgoldDB.runs[#MurgoldDB.runs], farm); return farm end
-- The addon of a farm and its prices, in the order of its loot.
local function told(farm) local list = {}; for i, item in ipairs(farm.items) do list[i] = tostring(item.ah or "-") end; return (farm.noAH and "none" or farm.source or "first") .. " " .. table.concat(list, " ") end

-- The first of those that are there, and a farm of Auctionator is saved as before
for i, folder in ipairs(ORDER) do
    local list = {}; for j = i, 4 do list[ORDER[j]] = { [1] = j * 100, [2] = j * 100 + 1 } end
    addons(list); login(); start(1, 2); local want = (KEY[folder] or "first") .. " " .. i * 100 .. " " .. i * 100 + 1; same(told(run()), want, "in progress"); local farm = stop(); frames(5); same(told(farm), want, folder); same(farm.source, KEY[folder]); same(farm.noAH, nil)
    for j = i + 1, 4 do same(asked[ORDER[j]], nil, ORDER[j] .. " is not asked") end
end
addons({}); login(); start(1); same(told(run()), "none -"); same(told(stop()), "none -"); same(ns.Farms.priced(MurgoldDB.runs[1]), false)
-- One that has no price for this loot leaves it to the next one; a bound item does not decide. When nobody has any, the first one
addons({ Auctionator = {}, TradeSkillMaster = {}, ForeverProfiteer = { [2] = 50 } }); login(); start(1, 2); same(told(run()), "profiteer - 50"); same(told(stop()), "profiteer - 50")
addons({ Auctionator = { [20] = 9 }, TradeSkillMaster = { [1] = 5 } }); login(); start(20, 1); same(told(run()), "tsm - 5"); same(told(stop()), "tsm - 5")
addons({ TradeSkillMaster = {}, ForeverProfiteer = {} }); login(); start(1); local farm = stop(); same(told(farm), "tsm -"); same(ns.Farms.priced(farm), true)
-- The one that has told a price stays, also when one before it knows something new
addons({ Auctionator = { [2] = 70 }, TradeSkillMaster = { [1] = 5, [2] = 6, [3] = 7 } }); login(); start(1); same(told(run()), "tsm 5"); asked = {}; got(3, 2); same(told(run()), "tsm 5 7 6"); same(told(stop()), "tsm 5 7 6"); same(asked.Auctionator, nil)
addons({ TradeSkillMaster = { [1] = 5 }, ForeverProfiteer = { [2] = 9 } }); login(); start(1, 2); same(told(run()), "tsm 5 -", "one after it is not asked"); same(asked.ForeverProfiteer, nil); same(told(stop()), "tsm 5 -")
-- TSM has its prices a moment after the login: what it told before stays. When it had told nothing yet, all is asked again with the next loot
addons({ Auctionator = {}, TradeSkillMaster = { [1] = 5, [2] = 6 } }); login(); start(1); local ready = prices.TradeSkillMaster; prices.TradeSkillMaster = {}; reload(); same(told(run()), "tsm 5"); prices.TradeSkillMaster = ready; got(2); same(told(run()), "tsm 5 6"); stop()
addons({ Auctionator = {}, TradeSkillMaster = {} }); login(); start(1); same(told(run()), "first -"); prices.TradeSkillMaster = ready; got(2); same(told(run()), "tsm 5 6"); stop()
-- What it says at Stop is what counts, not what it said before
addons({ Auctionator = {}, TradeSkillMaster = { [1] = 5, [2] = 6 } }); login(); start(1, 2); prices.Auctionator[2], prices.TradeSkillMaster[1] = 80, 9; same(told(stop()), "tsm 9 6"); prices.TradeSkillMaster[1] = nil; same(told(MurgoldDB.runs[1]), "tsm 9 6", "a finished farm keeps its own")
-- Nobody had a price until Stop: asked again there, about what can be sold
addons({ Auctionator = { [20] = 9 }, TradeSkillMaster = {} }); login(); start(20, 1); same(told(run()), "first - -"); prices.TradeSkillMaster[1] = 5; same(told(stop()), "tsm - 5")
addons({ ["Auc-Advanced"] = {}, ForeverProfiteer = {} }); login(); start(1, 2, 3, 4, 5, 6); frames(5); prices.ForeverProfiteer = { 11, 12, 13, 14, 15, 16 }; farm = stop(); same(told(farm), "auctioneer - - - - - -"); frames(1); same(told(farm), "profiteer 11 12 13 14 15 16", "all in one go, once Auctioneer was asked about all")
-- It fails or says nothing, at Stop, after a /reload or both: the farm stays with it. An error keeps what it told, an empty answer at Stop counts
local function broken() return setmetatable({}, { __index = function() error("broken") end }) end
for i, folder in ipairs(ORDER) do for why, answers in pairs({ error = broken, silent = function() return {} end }) do for _, way in ipairs({ "stop", "reload", "both" }) do
    local other, key = ORDER[i % 4 + 1], KEY[folder] or "first"; local mine = { [1] = 5, [2] = 6 }; addons({ [folder] = mine, [other] = {} }); login(); start(1, 2); frames(3); same(told(run()), key .. " 5 6"); local where = table.concat({ folder, why, way }, ", ")
    if way ~= "stop" then prices[folder] = answers(); prices[other][1] = 77; reload(); frames(3); same(told(run()), key .. " 5 6", where) end
    prices[folder], prices[other][2] = way == "reload" and mine or answers(), 78; farm = stop(); frames(3); same(told(farm), key .. ((why == "error" or way == "reload") and " 5 6" or " - -"), where); same(#C.reported, 0, where)
end end end

-- Another addon, or none, after a /reload in the middle of a farm. The same one: the prices stay until Stop
local WAYS = { { { TradeSkillMaster = { [1] = 5 } }, "tsm 5 -" }, { { ForeverProfiteer = { [2] = 9 } }, "profiteer - 9" }, { {}, "none - -" }, { { Auctionator = {} }, "first 30 31", "first - -" }, { { Auctionator = { [1] = 40, [2] = 41 } }, "first 30 31", "first 40 41" } }
for _, way in ipairs(WAYS) do
    addons({ Auctionator = { [1] = 30, [2] = 31 } }); login(); start(1, 2); same(told(run()), "first 30 31"); addons(way[1]); reload(); same(told(run()), way[2]); same(ns.Farms.priced(run()), next(way[1]) ~= nil)
    if not way[3] then for _, item in ipairs(run().items) do same(item.age, item.ah and way[2]:find("^prof") and 3 or nil, "nothing of the other one") end end
    same(told(stop()), way[3] or way[2])
end
addons({ TradeSkillMaster = { [1] = 5 } }); login(); start(1); addons({ Auctionator = { [1] = 40 } }); reload(); same(told(run()), "first 40"); same(run().source, nil)
addons({}); login(); start(1); addons({ TradeSkillMaster = { [1] = 5 } }); reload(); same(told(run()), "tsm 5", "none before"); same(told(stop()), "tsm 5")

-- An item that the client loads after Stop has the price of the addon of its farm. So has one that a roll gives later
addons({ Auctionator = {}, TradeSkillMaster = { [1] = 5, [2] = 6 } }); login(); start(1); goods[2].away = true; got(2); farm = stop(); same(farm.items[2].vendor, nil); prices.Auctionator[2], goods[2].away = 90, nil; C.wait(6); same(told(farm), "tsm 5 6"); same(farm.items[2].vendor, 2)
goods[2].away = true; addons({}); login(); start(2); farm = stop(); addons({ Auctionator = { [2] = 90 } }); goods[2].away = nil; C.wait(6); same(told(farm), "none -"); same(farm.items[1].vendor, 2)
do
    addons({ Auctionator = {}, TradeSkillMaster = { [1] = 5, [21] = 6 } }); login(); start(1); local corpse, blue = "Creature-0-1-1-1-7272-0000000001", link(21, "Objet", "0070dd")
    function IsFishingLoot() return false end; function GetNumLootItems() return 1 end; function GetLootSourceInfo() return corpse, 1 end; function GetLootSlotType() return 1 end; function GetLootSlotInfo() return 1, "x", 1 end; function GetLootSlotLink() return blue end
    C.fire("LOOT_READY", true); C.fire("LOOT_OPENED", true, false); C.fire("LOOT_CLOSED"); farm = stop(); prices.Auctionator[21] = 90; C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(blue)); same(told(farm), "tsm 5 6", "won after Stop")
    addons({ Auctionator = {}, TradeSkillMaster = {} }); login(); start(1); C.fire("LOOT_READY", true); C.fire("LOOT_OPENED", true, false); C.fire("LOOT_CLOSED"); farm = stop(); prices.TradeSkillMaster[21] = 6; C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(blue)); same(told(farm), "first - -", "nor does it take another one"); function GetNumLootItems() return 0 end
end

-- Not the addon itself: another one under its global name, or one that has lost the function. Nobody asks it
for _, folder in ipairs(ORDER) do
    addons({ [folder] = { [1] = 5 } }); C.addons = {}; login(); start(1); same(told(stop()), "none -", folder); same(asked[folder], nil)
    for _, broken in ipairs({ {}, { API = {}, Market = {} }, 5, false }) do addons({ [folder] = {}, ForeverProfiteer = folder ~= "ForeverProfiteer" and { [1] = 8 } or nil }); _G[GLOBAL[folder]] = broken or nil; login(); start(1); same(told(stop()), folder == "ForeverProfiteer" and "none -" or "profiteer 8", folder); C.addons.ForeverProfiteer = folder == "ForeverProfiteer"; C.wait(3); start(1); same(told(stop()), "none -", folder) end
end
-- An error at every question: the farm, Stop, the window and the bar go on, and the next addon is taken. An error at Stop only keeps the prices it told
for _, folder in ipairs(ORDER) do
    addons({ [folder] = {} }); setmetatable(prices[folder], { __index = function() error("broken") end }); login(); C.reported = {}; start(1, 21); ns.open("all"); C.wait(10); assert(has("Tanaris") and has("Stop farm")); MurgoldWindow:Hide(); farm = stop(); frames(5); same(told(farm), (KEY[folder] or "first") .. " - -", folder); assert(MurgoldResult:IsShown()); same(#C.reported, 0, folder)
    if folder ~= "ForeverProfiteer" then prices.ForeverProfiteer, C.addons.ForeverProfiteer = { [1] = 8 }, true; MAKE.ForeverProfiteer(); C.wait(3); start(1); same(told(stop()), "profiteer 8", folder) end
    addons({ [folder] = { [1] = 5 } }); login(); start(1); prices[folder] = setmetatable({}, { __index = function() error("broken") end }); farm = stop(); frames(5); same(told(farm), (KEY[folder] or "first") .. " 5", folder)
end

-- Only a positive number is a price, in whole copper
for _, bad in ipairs({ 0, -5, .4, "12", 0 / 0, math.huge, true, {} }) do addons({ TradeSkillMaster = { [1] = bad, [2] = 12.7 } }); login(); start(1, 2); same(told(stop()), "tsm - 12", tostring(bad)) end
-- What else each one knows. One price for all versions of an item is marked
local BEAR = "|cff1eff00|Hitem:5::::::1205:77:42::::::|h[Objet de l'ours]|h|r"
for _, folder in ipairs(ORDER) do
    addons({ [folder] = { [1] = 5, [5] = 6 } }); login(); start(1); C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(BEAR)); farm = stop(); frames(5); local one, bear = farm.items[1], farm.items[2]; same(told(farm), (KEY[folder] or "first") .. " 5 6")
    same(one.age, ({ Auctionator = 2, ForeverProfiteer = 3 })[folder], folder); same(one.listed, folder == "ForeverProfiteer" and 7 or nil, folder); same(one.base, nil, folder); same(bear.base, (folder == "TradeSkillMaster" or folder == "ForeverProfiteer") and true or nil, folder)
end
-- TSM does not know this link: no question
addons({ TradeSkillMaster = { [30] = 5 } }); login(); start(30); same(told(stop()), "tsm -"); same(asked.TradeSkillMaster, nil)

-- Disenchant: only Auctionator knows the chances, the prices of the materials are of the addon of the farm
local function de() local list = MurgoldDB.runs[1].items[1].de; return list and table.concat(list, " ") end
addons({ Auctionator = { [SHARD] = 1000 }, TradeSkillMaster = { [21] = 5, [SHARD] = 2000 } }); login(); start(21); stop(); same(told(MurgoldDB.runs[1]), "tsm 5"); same(de(), "100 1 903 2000")
addons({ Auctionator = {}, ["Auc-Advanced"] = { [21] = 5, [SHARD] = 3000 } }); login(); start(21); stop(); same(de(), "100 1 903 3000", "by the link of the material")
addons({ Auctionator = {}, TradeSkillMaster = { [21] = 5, [SHARD] = 2000 } }); C.addons.Auctionator = nil; login(); start(21); stop(); same(de(), "", "a stand-in has none")

-- Auctioneer computes each price: never more than three questions in one frame. The others all at once
for _, folder in ipairs(ORDER) do
    local list, ids = {}, {}; for id = 1, 10 do list[id], ids[id] = 100 + id, id end
    addons({ [folder] = list }); login(); start((table.unpack or unpack)(ids)); frames(9); for id = 1, 10 do list[id] = 200 + id end; asked = {}; farm = stop()
    if folder == "Auc-Advanced" then
        same(asked[folder], 3); same(told(farm), "auctioneer 201 202 203 104 105 106 107 108 109 110"); assert(T.chat[#T.chat]:find("farm terminé")); for i = 1, 3 do C.wait(.01); same(asked[folder], math.min(10, 3 + 3 * i)) end
    end
    same(told(farm), (KEY[folder] or "first") .. " 201 202 203 204 205 206 207 208 209 210"); same(ns.Run.totals(farm).ah, 1945, "the totals know"); C.wait(9); same(asked[folder], 10)
end
-- The same whatever the way: a lot of loot at once, a /reload, the setting, a new one that has prices, and Stop. With prices, and with none at all
for _, first in ipairs({ "Auctionator", "ForeverProfiteer" }) do for _, priced in ipairs({ true, false }) do
    local list, ids, want = {}, {}, ""; for id = 1, 19 do ids[id], want = id, want .. (priced and " " .. id + 100 or " -"); if priced then list[id] = id + 100 end end
    addons({ [first] = {}, ["Auc-Advanced"] = list }); login(); start((table.unpack or unpack)(ids)); frames(20); local why = first .. ", " .. tostring(priced); local key = (priced or first == "ForeverProfiteer") and "auctioneer" or "first"
    same(told(run()), key .. want, why); assert(most > 0 and most <= 3, most); reload(); frames(20); same(told(run()), key .. want, why); farm = stop(); frames(20); same(told(farm), key .. want, why); assert(most <= 3, most)
    prices["Auc-Advanced"] = {}; C.wait(3); start((table.unpack or unpack)(ids)); frames(20); prices["Auc-Advanced"] = list; got(30); list[30] = 9; C.wait(1); got(31); list[31] = priced and 9 or nil; got(31); frames(30); assert(most <= 3, most); MurgoldDB.prices = "auctionator"; ns.Recorder.reprice(); frames(9); MurgoldDB.prices = "auctioneer"; ns.Recorder.reprice(); frames(20); same(told(run()):sub(1, 11 + #want - 1), "auctioneer" .. want, why); assert(most <= 3, most); stop(); frames(20); assert(most <= 3, most)
end end
-- The first price is told when this frame has no question left: the next items do not take the farm away from it
addons({ Auctionator = {}, ["Auc-Advanced"] = { [3] = 103, [4] = 104, [5] = 105 } }); login(); start(1, 2, 3, 4, 5); frames(5); same(told(run()), "auctioneer - - 103 104 105"); assert(most <= 3, most); stop()
-- The first in the order with a price for any item takes the farm, however many Auctioneer is asked about first: all in one frame or one in each, with Stop at once or a little later
for _, count in ipairs({ 5, 40 }) do for _, last in ipairs({ false, true }) do for _, way in ipairs({ "once", "each", "stop" }) do for wait = 0, 3 do
    local which = count == 5 and 4 or 20; local ids, list, want = {}, {}, ""; for id = 1, count do ids[id] = id == 20 and 41 or id == 21 and 42 or id; want = want .. (id == which and " 104" or " -") end; list[ids[which]] = 104
    local rest = {}; for id = way == "stop" and 1 or which + 1, count do rest[ids[id]] = 200 + id end; goods[41], goods[42] = goods[1], goods[2]
    addons({ Auctionator = {}, ["Auc-Advanced"] = way == "stop" and {} or list, ForeverProfiteer = last and rest or nil }); login(); local where = table.concat({ count, tostring(last), way, wait }, ", ")
    if way == "each" then start(); for _, id in ipairs(ids) do got(id); C.wait(.01) end elseif way == "once" then SlashCmdList.MURGOLD("rec"); got((table.unpack or unpack)(ids)) else prices.ForeverProfiteer = {}; start((table.unpack or unpack)(ids)); frames(20); prices["Auc-Advanced"], prices.ForeverProfiteer = list, rest end
    for _ = 1, wait do C.wait(.01) end
    if way == "once" then frames(40); same(told(run()), "auctioneer" .. want, where) end
    farm = run(); C.now = C.now + 1; SlashCmdList.MURGOLD("rec"); same(run(), nil); same(MurgoldDB.runs[1], farm, "kept at once"); frames(40); same(told(farm), "auctioneer" .. want, where); assert(most > 0 and most <= 3, most)
end end end end
-- Nobody but the last one: it has the farm when Auctioneer was asked about all. One before Auctioneer that knows a later item takes it
local many = {}; for id = 1, 19 do many[id] = id end
for name, key in pairs({ ForeverProfiteer = "profiteer", TradeSkillMaster = "tsm", Auctionator = "first" }) do addons({ Auctionator = {}, TradeSkillMaster = {}, ["Auc-Advanced"] = { [18] = 1 }, ForeverProfiteer = {} }); prices[name] = { [name == "ForeverProfiteer" and 2 or 19] = 7 }; if key == "profiteer" then prices["Auc-Advanced"] = {} end; login(); start((table.unpack or unpack)(many)); frames(20); farm = stop(); frames(20); same(told(farm):match("^%S+"), key); same(ns.Run.totals(farm).ah > 0, true) end
-- The last one knows only the second item, at Stop. A price that comes in the frames of a choice, for an item that was asked already, counts at Stop
addons({ ["Auc-Advanced"] = {}, ForeverProfiteer = {} }); login(); start((table.unpack or unpack)(many)); frames(20); prices.ForeverProfiteer[2] = 7; farm = stop(); frames(20); same(told(farm):sub(1, 13), "profiteer - 7")
addons({ Auctionator = {}, ["Auc-Advanced"] = {} }); login(); SlashCmdList.MURGOLD("rec"); got((table.unpack or unpack)(many)); prices["Auc-Advanced"][2] = 9; farm = run(); C.now = C.now + 1; SlashCmdList.MURGOLD("rec"); same(run(), nil); frames(20); same(told(farm):sub(1, 14), "auctioneer - 9")
-- The first price of a farm asks again about all its items, also when the addon stays the same
addons({ TradeSkillMaster = {}, ForeverProfiteer = {} }); login(); start(1); prices.TradeSkillMaster = { 5, 6 }; got(2); same(told(run()), "tsm 5 6"); stop()
-- Auctioneer that knows some: all of them have their price after Stop, not only the one that decided
addons({ Auctionator = {}, ["Auc-Advanced"] = {} }); login(); start(1, 2, 3, 4, 5); frames(5); prices["Auc-Advanced"] = { [4] = 104, [5] = 105 }; farm = stop(); frames(9); same(told(farm), "auctioneer - - - 104 105")
-- No question twice to those that answer at once, while Auctioneer is asked: one for a new item, and at Stop as many as without Auctioneer
for id = 101, 200 do goods[id] = goods[1] end
addons({ Auctionator = {}, ["Auc-Advanced"] = {}, ForeverProfiteer = {} }); login(); start(); for id = 101, 199 do got(id) end; frames(50); asked = {}; got(200); frames(5); same(asked.ForeverProfiteer, 1); same(asked["Auc-Advanced"], 1); stop()
do
    local forty, count = {}, {}; for i = 1, 40 do forty[i] = 100 + i end
    for i, slow in ipairs({ false, {} }) do addons({ Auctionator = {}, TradeSkillMaster = {}, ["Auc-Advanced"] = slow or nil, ForeverProfiteer = {} }); login(); start((table.unpack or unpack)(forty)); frames(30); asked = {}; farm = stop(); frames(30); count[i] = asked; same(asked["Auc-Advanced"], slow and 40 or nil) end
    for _, name in ipairs({ "Auctionator", "TradeSkillMaster", "ForeverProfiteer" }) do same(count[2][name], count[1][name], name) end
end
-- Items that come while a choice goes on are asked too, by those before Auctioneer and by those after it
addons({ Auctionator = {}, ["Auc-Advanced"] = {}, ForeverProfiteer = { [6] = 8 } }); login(); start(); got(1, 2, 3, 4, 5, 6); frames(9); same(told(run()), "profiteer - - - - - 8"); stop()
addons({ Auctionator = { [6] = 7 }, ["Auc-Advanced"] = {}, ForeverProfiteer = { [6] = 8 } }); login(); start(); got(1, 2, 3, 4, 5, 6); frames(9); same(told(run()), "first - - - - - 7"); stop()
goods[5].away = true; addons({ Auctionator = {}, ["Auc-Advanced"] = {}, ForeverProfiteer = { [4] = 8 } }); login(); start(); got(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12); C.wait(.01); got(5); goods[5].away = nil; frames(9); same(told(run()), "profiteer - - - 8 - - - - - - - -", "one that comes twice, not loaded, forgets nothing"); stop()
-- An error of the game while it is asked about an item: the farm ends as always
addons({ Auctionator = { 5 }, TradeSkillMaster = {} }); login(); start(1); do local info, count = C_Item.GetItemInfo, #T.chat; run().items[1].vendor = nil; C_Item.GetItemInfo = function() error("broken") end; farm = stop(); C_Item.GetItemInfo = info; assert(#T.chat > count and T.chat[#T.chat]:find("farm terminé")); same(told(farm), "first 5"); C.reported = {} end
-- By hand and back to automatic; and a farm of Auctionator, that is gone after a /reload: its prices stay until the choice is over
addons({ TradeSkillMaster = {}, ["Auc-Advanced"] = { [15] = 9 }, ForeverProfiteer = { [2] = 8 } }); login({ v = 1, runs = {}, prices = "tsm" }); start((table.unpack or unpack)(many)); same(told(run()):sub(1, 5), "tsm -"); MurgoldDB.prices = nil; ns.Recorder.reprice(); frames(20); same(told(run()), "auctioneer" .. (" -"):rep(14) .. " 9 - - - -"); assert(most <= 3, most); stop()
addons({ Auctionator = { 50, 51 }, ["Auc-Advanced"] = { [15] = 9 }, ForeverProfiteer = { [2] = 8 } }); login(); start((table.unpack or unpack)(many)); C.addons.Auctionator = nil; C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); same(told(run()):sub(1, 11), "first 50 51"); frames(30); same(told(run()), "auctioneer" .. (" -"):rep(14) .. " 9 - - - -"); assert(most <= 3, most); stop()
-- A new item in the frames of a choice, or before its prices are read: the farm stays with the one that knew a price
addons({ ["Auc-Advanced"] = { [5] = 9 }, ForeverProfiteer = { [6] = 8, [7] = 8 } }); login(); start(1, 2, 3, 4); frames(3); got(5); got(6); C.wait(.01); got(7); frames(9); same(told(run()), "auctioneer - - - - 9 - -"); stop()
-- A bound item that Auctioneer knows, loaded or not, decides nothing
for _, away in ipairs({ false, true }) do goods[20].away = away; addons({ Auctionator = {}, ["Auc-Advanced"] = { [20] = 9 }, ForeverProfiteer = { [1] = 8 } }); login(); start(20, 1); goods[20].away = nil; farm = stop(); frames(9); same(told(farm), "profiteer - 8", tostring(away)) end
goods[20].away = true; addons({ ["Auc-Advanced"] = { [20] = 9 }, ForeverProfiteer = {} }); login(); start(20); goods[20].away = nil; farm = stop(); frames(9); same(told(farm), "auctioneer -")
-- Another addon by hand prices the materials of all the gear again, also of a bound one
addons({ Auctionator = { [1] = 5, [SHARD] = 1000 }, TradeSkillMaster = { [1] = 6, [SHARD] = 2000 } }); login(); start(20, 1); same(run().items[1].de[4], 1000); MurgoldDB.prices = "tsm"; ns.Recorder.reprice(); same(told(run()), "tsm - 6"); same(run().items[1].de[4], 2000); stop()
-- Gear is a question for the item and one for each material: more than the limit is alone in its frame, and does not wait for ever
for materials = 1, 5 do
    local row, list, gear = { 1, 65 }, {}, {}; for i = 1, materials do local id = 902 + i; for _, v in ipairs({ 100 / materials, 1, id }) do row[#row + 1] = v end; goods[id], list[id] = goods[SHARD], id end
    for id = 43, 46 do goods[id], list[id], gear[#gear + 1] = goods[21], id, id end
    addons({ Auctionator = {}, ["Auc-Advanced"] = list }); Auctionator.Constants.DisenchantingProbability[4][3][1] = row; login(); start((table.unpack or unpack)(gear)); frames(20); asked, most = {}, 0; farm = stop(); frames(20)
    same(told(farm), "auctioneer 43 44 45 46"); same(asked["Auc-Advanced"], 4 * (materials + 1), materials .. " materials"); same(most, materials + 1); for _, item in ipairs(farm.items) do same(#item.de, 4 * materials) end
end
-- Each frame of the reading is drawn: the total has what is known by now
addons({ ["Auc-Advanced"] = {} }); login(); start((table.unpack or unpack)(many)); frames(9); for id = 1, 19 do prices["Auc-Advanced"][id] = 100 end; farm = stop(); for i = 1, 4 do same(ns.Run.totals(farm).ah, 95 * 3 * i + (function() local v = 0; for id = 3 * i + 1, 19 do v = v + id end; return v end)(), "frame " .. i); C.wait(.01) end
-- A roll won after Stop is tried again too
addons({ Auctionator = {}, ["Auc-Advanced"] = { [1] = 5, [21] = 6, [SHARD] = 3000 } }); do
    local blue = link(21, "Objet 21", "0070dd"); goods[SHARD].away = true
    function GetNumLootItems() return 1 end function GetLootSourceInfo() return "Creature-0-1-1-1-7272-0000000003", 1 end function GetLootSlotType() return 1 end function GetLootSlotInfo() return 1, "x", 1 end function GetLootSlotLink() return blue end function IsFishingLoot() return false end
    login(); start(1); C.fire("LOOT_READY", true); C.fire("LOOT_OPENED", true, false); C.fire("LOOT_CLOSED"); farm = stop(); C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(blue)); same(told(farm), "auctioneer 5 6"); same(#farm.items[2].de, 0); goods[SHARD].away = nil; C.wait(6); same(table.concat(farm.items[2].de, " "), "100 1 903 3000")
    function GetNumLootItems() return 0 end
end
-- The age of Profiteer that is no number loses only itself
addons({ ForeverProfiteer = { [1] = 5 } }); ForeverProfiteer.Market.Current = function() return 5, 7, "old" end; login(); start(1); farm = stop(); same(told(farm), "profiteer 5"); same(farm.items[1].listed, 7); same(farm.items[1].age, nil)
-- A material that comes with two counts is one question
addons({ Auctionator = {}, ["Auc-Advanced"] = { [21] = 5, [SHARD] = 3000 } }); Auctionator.Constants.DisenchantingProbability[4][3][1] = { 1, 65, 40, 1, SHARD, 60, 2, SHARD }; login(); start(21); asked = {}; stop(); same(asked["Auc-Advanced"], 2); same(de(), "40 1 903 3000 60 2 903 3000")
-- A material that the client has not loaded is asked again a moment later, and never kept without its price
addons({ Auctionator = {}, ["Auc-Advanced"] = { [21] = 5, [SHARD] = 3000 } }); goods[SHARD].away = true; login(); start(21); local wants, before = {}, C_Item.RequestLoadItemDataByID; C_Item.RequestLoadItemDataByID = function(id) wants[id] = true end; farm = stop(); C_Item.RequestLoadItemDataByID = before; same(wants[SHARD], true, "asked from the client"); same(told(farm), "auctioneer 5"); same(de(), ""); goods[SHARD].away = nil; C.wait(6); same(de(), "100 1 903 3000")
goods[SHARD].away = nil; login(); start(21); same(#run().items[1].de, 4); goods[SHARD].away = true; stop(); same(de(), "100 1 903 3000", "what was known stays"); C.wait(6); same(de(), "100 1 903 3000"); goods[SHARD].away = nil
-- The age of a price of Auctionator and its history: an error in one leaves the other
addons({ Auctionator = { [1] = 5 } }); Auctionator.API.v1.GetAuctionAgeByItemLink = function() error("no age") end
Auctionator.Utilities, Auctionator.Database = { DBKeyFromLink = function(_, call) call({ "1" }) end }, { GetPrice = function() return 5 end, GetPriceHistory = function() return { { minSeen = 7, available = 3 } } end }
login(); start(1); farm = stop(); same(told(farm), "first 5"); same(farm.items[1].age, nil); same(farm.items[1].usual, 7); same(farm.items[1].days, 1); same(farm.items[1].listed, 3)
Auctionator.API.v1.GetAuctionAgeByItemLink = function() return "2" end; login(); start(1); farm = stop(); same(told(farm), "first 5"); same(farm.items[1].age, nil, "only a number is saved")
-- A farm of another version in progress, and no addon: no price stays
addons({}); login(); start(1); run().source, run().noAH, run().items[1].ah = "other", nil, 50; reload(); same(told(run()), "none -"); stop()

-- A farm of an older version is one of Auctionator, or of nobody; a name that this version does not know changes nothing
for _, one in ipairs({ { {}, "Auctionator" }, { { source = "tsm" }, "TSM" }, { { noAH = true } }, { { source = "other" } } }) do local of = ns.Sources.of(T.farm(1, "Tanaris", "world", 9, 3600, one[1])); same(of and of.name, one[2]) end

-- The setting. Automatic is not saved; what it says is true now
local NAMES = { "Automatique", "Auctionator", "TSM", "Auctioneer", "Profiteer" }
local function lit(name) local on = false; for _, kid in ipairs(select(3, C.find(name, 1, MurgoldWindow)).parent.kids) do on = on or kid.kind == "Texture" and kid.shown end; return on end
local function settings() ns.open(); C.press("Réglages") end
local function pick(name) C.press(name); for _, one in ipairs(NAMES) do same(lit(one), one == name, name .. ", " .. one) end end
addons({ Auctionator = {}, TradeSkillMaster = { [1] = 5 }, ["Auc-Advanced"] = { [1] = 6 } }); login(); settings(); assert(has("Prix de l'HV") and lit("Automatique") and has("En ce moment : Auctionator%.")); local before = -1; for _, name in ipairs(NAMES) do local x = T.at(name)[1]; assert(x > before, name); before = x end
for i, key in ipairs({ "auctionator", "tsm", "auctioneer", "profiteer" }) do pick(NAMES[i + 1]); same(MurgoldDB.prices, key); assert(has(({ "En ce moment : Auctionator%.", "En ce moment : TSM%.", "En ce moment : Auctioneer%. Ses prix sont des estimations%.", "Profiteer n'est pas chargé : pas de prix HV%." })[i]), key) end
login(MurgoldDB); settings(); assert(lit("Profiteer"), "after a login"); pick("Automatique"); same(MurgoldDB.prices, nil); C.addons = {}; ns.Window.draw(); assert(has("Aucun addon de prix n'est chargé%."))
MurgoldDB.prices = "gone"; C.addons = { TradeSkillMaster = true }; ns.Window.draw(); assert(has("En ce moment : TSM%.") and lit("Automatique"), "a name of another version: automatic")
local wide = C.box(T.card("Prix de l'HV")); C.click(wide[1] + 20, wide[2] + 20); same(MurgoldDB.prices, "gone", "only its names take a click")
-- It counts at once for the farm in progress; a finished one keeps its own, and its name stands below it
addons({ Auctionator = { [1] = 30, [2] = 31 }, TradeSkillMaster = { [1] = 5 }, ["Auc-Advanced"] = { [1] = 6, [2] = 7 } }); login(); start(1, 2); local old = stop(); C.wait(3); start(1, 2); settings(); same(told(run()), "first 30 31")
pick("TSM"); same(told(run()), "tsm 5 -"); assert(has("En ce moment : TSM%.")); pick("Auctioneer"); same(told(run()), "auctioneer 6 7"); pick("Profiteer"); same(told(run()), "none - -"); same(ns.Farms.priced(run()), false); assert(has("Profiteer n'est pas chargé.*")); C.press("Tous les farms"); assert(has("L'addon de prix n'était pas chargé : or via vendeur seulement%."))
C.press("Réglages"); got(3); same(told(run()), "none - - -", "it never takes another one"); pick("TSM"); same(told(run()), "tsm 5 - -"); C.press("Tous les farms"); assert(has("Prix HV du moment %(TSM%), fixés.*")); farm = stop(); same(told(farm), "tsm 5 - -"); ns.State.farm(farm); assert(has("Prix HV du .* %(TSM%), fixés.*"))
C.press("Réglages"); pick("Automatique"); same(told(farm), "tsm 5 - -"); same(told(old), "first 30 31"); ns.State.farm(old); assert(has("Prix HV du [^(]*, fixés.*"))
-- What Automatic took for the farm in progress, also when it is not the first one
addons({ Auctionator = {}, TradeSkillMaster = { [1] = 5 } }); login(); settings(); assert(has("En ce moment : Auctionator%.")); start(1); C.press("Réglages"); assert(has("En ce moment : TSM%.")); stop()

print("ok")

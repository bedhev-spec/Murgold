-- Sell or disenchant: what is kept at Stop, and the rules. Run from the repository root: python tests/run_tests.py
-- A simulated client, with chances and prices made up for the test: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, world = T.C, T.same, T.world
local ns

-- By id: class, quality, item level, bind, vendor price, auction price
local goods = {}
C_Item.GetItemInfo = function(link)
    local one = goods[tonumber(link:match("item:(%d+)"))]
    if one and not one.away then return "Objet", link, one[2], one[3], 1, "", "", 1, "", 1, one[5], one[1], 0, one[4] end
end
local WEAPON, CLOTH, ARMOR, GREEN, BLUE, PURPLE, FREE, BOUND, WORN = 2, 7, 4, 2, 3, 4, 0, 1, 2
local DUST, ESSENCE, SHARD, CRYSTAL = 901, 902, 903, 904
local prices, api, chances
local function shop()
    prices = { [DUST] = 1000, [ESSENCE] = 10000, [SHARD] = 4000, [CRYSTAL] = 900000 }
    api = {
        GetAuctionPriceByItemLink = function(_, link) return goods[tonumber(link:match("item:(%d+)"))][6] end,
        GetAuctionAgeByItemLink = function() return 1 end,
        GetAuctionPriceByItemID = function(who, id) assert(who == "Murgold"); return prices[id] end,
    }
    local green = { { 1, 20, 80, 1, DUST, 20, 1, ESSENCE }, { 21, 65, 40, 1, DUST, 40, 2, DUST, 15, 1, ESSENCE, 5, 1, SHARD }, { 66, 99, 100, 1, DUST } }
    local blue = { { 11, 55, 100, 1, SHARD }, { 56, 99, 99.5, 1, SHARD, .5, 1, CRYSTAL } }
    chances = { [ARMOR] = { [GREEN] = green, [BLUE] = blue, [PURPLE] = { { 1, 99, 100, 1, CRYSTAL } } }, [WEAPON] = { [GREEN] = green, [BLUE] = blue } }
    Auctionator = { API = { v1 = api } }
end

-- Records a farm with these items, one of each. during: just before Stop.
local function record(list, during)
    goods = list
    world.kind, MurgoldDB = "none", nil; T.load(true); ns = T.ns(); C.wait(5); SlashCmdList.MURGOLD("rec")
    if chances then ns.Chances.of = function(class, quality, level) -- the rows made up here
        local list = {}
        for _, row in ipairs(chances[class][quality]) do if level >= row[1] and level <= row[2] then for i = 3, #row do list[#list + 1] = row[i] end end end
        return list
    end end
    local run = ns.Recorder.current()
    for id = 1, #list do ns.Run.add(run, id, ns.Run.source(run, 8127), ns.Run.item(run, T.link(id, "Objet " .. id)), 1) end
    if during then during(run) end
    C.wait(2); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil)
    return MurgoldDB.runs[1]
end
local function text(list) return list and table.concat(list, " ") end

-- Kept at Stop: each result with the price of its material. The levels that somebody has numbers for, and no others
shop(); chances = nil
local levels = { { GREEN, 1, 4 }, { GREEN, 5, 4 }, { GREEN, 20, 5 }, { GREEN, 21, 6 }, { GREEN, 65, 7 }, { GREEN, 66, 7 }, { GREEN, 100 }, { BLUE, 15, 4 }, { BLUE, 16, 5 }, { BLUE, 20, 5 }, { BLUE, 21, 1 }, { BLUE, 65, 2 }, { BLUE, 66, 2 }, { PURPLE, 39 }, { PURPLE, 40, 3 }, { PURPLE, 60, 1 }, { PURPLE, 61, 2 }, { 5, 60 } }
for _, class in ipairs({ WEAPON, ARMOR }) do
    local list = {}; for i, one in ipairs(levels) do list[i] = { class, one[1], one[2], WORN, 100, 200 } end
    local run = record(list)
    for i, one in ipairs(levels) do same(#run.items[i].de, 4 * (one[3] or 0), class .. ", quality " .. one[1] .. ", level " .. one[2]) end
end
shop()
for _, class in ipairs({ WEAPON, ARMOR }) do
    local run = record({ { class, GREEN, 21, WORN, 100, 200 }, { class, BLUE, 65, WORN, 100, 200 } })
    same(text(run.items[1].de), "40 1 901 1000 40 2 901 1000 15 1 902 10000 5 1 903 4000"); same(text(run.items[2].de), "99.5 1 903 4000 0.5 1 904 900000")
end
-- Not gear, or gray and white gear: nothing. A bound one has its values too
local run = record({ { CLOTH, GREEN, 40, FREE, 100, 200 }, { ARMOR, 1, 40, WORN, 100, 200 }, { ARMOR, 0, 40, FREE, 100 }, { ARMOR, BLUE, 40, BOUND, 100 } })
for i = 1, 3 do same(run.items[i].de, nil, i) end; same(text(run.items[4].de), "100 1 903 4000"); same(run.items[4].unsellable, true); same(run.rules, 1)
-- Prices of the moment of Stop. A material without a price is kept as 0
run = record({ { ARMOR, BLUE, 40, WORN, 100, 200 }, { ARMOR, GREEN, 40, WORN, 100, 200 } }, function(run) for _, item in ipairs(run.items) do assert(ns.Prices.read(item)) end; prices[SHARD], prices[ESSENCE] = 5000, nil end)
same(text(run.items[1].de), "100 1 903 5000"); same(text(run.items[2].de), "40 1 901 1000 40 2 901 1000 15 1 902 0 5 1 903 5000"); shop()
-- An item that the client loads after Stop
goods = {}; local late = { ARMOR, BLUE, 40, WORN, 100, 200, away = true }; run = record({ late }); same(run.items[1].de, nil); late.away = nil; C.wait(6); same(text(run.items[1].de), "100 1 903 4000"); same(run.items[1].ah, 200)

-- An error in the question for a material: no values, and the farm keeps its prices
for why, change in pairs({
    ["no price by number"] = function() api.GetAuctionPriceByItemID = nil end, ["price fails"] = function() api.GetAuctionPriceByItemID = function() error("broken") end end,
}) do
    shop(); change(); run = record({ { ARMOR, BLUE, 40, WORN, 100, 200 } }); same(#run.items[1].de, 0, why); same(run.items[1].ah, 200, why); same(run.items[1].vendor, 100, why); same(ns.Compare.items(run)[1].guess.note, "unknown", why); same(#C.reported, 0, why)
end
-- Chances a little over 100 together, as in farms saved before, are used in proportion
shop(); chances[ARMOR][BLUE] = { { 11, 65, 51, 1, SHARD, 51, 1, DUST } }; run = record({ { ARMOR, BLUE, 40, WORN, 1, 2 } }); same(#run.items[1].de, 8); same(ns.Compare.items(run)[1].guess.mean, 2375); same(ns.Compare.items(run)[1].guess.odds, 100)
-- An error at Stop keeps what was known; without Auctionator nothing of before stays
shop(); run = record({ { ARMOR, BLUE, 40, WORN, 100, 200 } }, function(run) assert(ns.Prices.read(run.items[1])); api.GetAuctionPriceByItemID = nil end); same(text(run.items[1].de), "100 1 903 4000")
shop(); run = record({ { ARMOR, BLUE, 40, WORN, 100, 200 } }, function(run) assert(ns.Prices.read(run.items[1])); Auctionator = nil end); same(#run.items[1].de, 0); same(run.noAH, true); same(select(2, ns.Compare.items(run)), "noAH"); shop()

-- Who can disenchant, of the moment of Stop
for _, known in ipairs({ true, false }) do world.enchanter = known; same(record({ { ARMOR, BLUE, 40, WORN, 100 } }).enchanter, known) end
local SECRET, spell = {}, C_SpellBook.IsSpellKnown; C.hidden[SECRET] = true
for _, answer in ipairs({ function() return SECRET end, function() error("refused") end, function() end }) do C_SpellBook.IsSpellKnown = answer; same(record({ { ARMOR, BLUE, 40, WORN, 100 } }).enchanter, false) end
C_SpellBook.IsSpellKnown = spell; local book = C_SpellBook; C_SpellBook = nil; same(record({ { ARMOR, BLUE, 40, WORN, 100 } }).enchanter, false); C_SpellBook = book

-- The rules. de: chance, count, material, price
local function guess(item, enchanter) item.vendor = item.vendor or 0; return ns.Compare.guess(item, enchanter ~= false) end
local ONE = { 100, 1, SHARD, 1000 } -- 950 after the cut
-- The best sale is what counts: the vendor, or the auction house after its cut
same(guess({ vendor = 951, ah = 1000, de = ONE }).best, "vendor"); same(guess({ vendor = 949, ah = 1000, de = ONE }).best, "ah"); same(guess({ vendor = 950, ah = 1000, de = ONE }).best, "vendor", "the same: the sure one")
same(guess({ vendor = 900, de = ONE }).best, "vendor"); same(guess({ vendor = 100, ah = 5000, atVendor = true, de = ONE }).best, "de", "the auction price is not wanted"); same(guess({ vendor = 100, ah = 5000, atVendor = true, de = ONE }).ah, nil)
-- 20 % better, or not; close only when it is better
for sale, want in pairs({ [791] = "de", [792] = "vendor close", [949] = "vendor close", [950] = "vendor", [951] = "vendor", [0] = "de" }) do local g = guess({ vendor = sale, de = ONE }); same(g.best .. (g.note and " " .. g.note or ""), want, sale) end
for ah, want in pairs({ [833] = "de", [834] = "ah close", [1000] = "ah" }) do local g = guess({ ah = ah, de = ONE }); same(g.best .. (g.note and " " .. g.note or ""), want, ah) end
same(guess({ vendor = 1000, de = { 100, 1, SHARD, 1264 } }).best, "de", "just 20 %")
-- Average, both ends and both sides: 40 % 950, 40 % 1900, 20 % 9500
local MANY = { 40, 1, DUST, 1000, 40, 2, DUST, 1000, 20, 1, ESSENCE, 10000 }
local function sides(sale) local g = guess({ vendor = sale, de = MANY }); return table.concat({ g.mean, text(g.all), g.odds, text(g.less), text(g.more) }, " / ") end
same(sides(949), "3040 / 950 9500 / 100 /  / 950 9500"); same(sides(950), "3040 / 950 9500 / 60 / 950 950 / 1900 9500"); same(sides(1900), "3040 / 950 9500 / 20 / 950 1900 / 9500 9500"); same(sides(9500), "3040 / 950 9500 / 0 / 950 9500 / ")
-- Steps of 5 %, and never sure when it is not
for win, odds in pairs({ [1] = 5, [2] = 5, [7] = 5, [8] = 10, [62] = 60, [63] = 65, [99] = 95 }) do same(guess({ vendor = 1000, de = { 100 - win, 1, DUST, 500, win, 1, SHARD, 90000 } }).odds, odds, win) end
same(guess({ vendor = 1000, de = { 59, 1, DUST, 500, 43, 1, SHARD, 90000 } }).odds, 40, "of 102")
-- One result only: a crystal once in 200 times changes nothing, not even without a price
for _, crystal in ipairs({ 90000000, 0 }) do local g = guess({ vendor = 500, de = { 99.5, 1, SHARD, 1000, .5, 1, CRYSTAL, crystal } }); same(g.sure, true); same(g.mean, 950); same(text(g.all), "950 950"); same(g.odds, 100); same(guess({ vendor = 900, de = { 99.5, 1, SHARD, 1000, .5, 1, CRYSTAL, crystal } }).best, "vendor") end
same(guess({ de = MANY }).sure, false); local two = guess({ de = { 50, 1, DUST, 1000, 50, 1, SHARD, 1002 } }); same(two.sure, false); same(two.mean, 951, "no part of a copper")
-- No value without all its prices, or without chances: selling
for note, de in pairs({ price = { 80, 1, DUST, 1000, 20, 1, ESSENCE, 0 }, unknown = {} }) do local g = guess({ vendor = 5, ah = 100, de = de }); same(g.note, note); same(g.best, "ah"); same(g.mean, nil) end
-- A crystal that is not proven: its value is told, but never as the best; a crystal once in 200 times does not count
for sale, want in pairs({ [100] = "vendor unsure", [900] = "vendor close", [950] = "vendor" }) do local g = guess({ vendor = sale, de = { 100, 1, ns.Chances.NEXUS, 1000 } }); same(g.best .. (g.note and " " .. g.note or ""), want, sale); same(g.mean, 950) end
same(guess({ de = { 99.5, 1, SHARD, 1000, .5, 1, ns.Chances.NEXUS, 1000 } }).best, "de", "a blue with a rare crystal"); same(guess({ vendor = 100, unsellable = true, de = { 100, 1, ns.Chances.NEXUS, 1000 } }, false).note, "bound", "the first reason")
-- Without Enchanting a bound item cannot be sent to who has it: said only when it would have been better
for sale, want in pairs({ [100] = "vendor bound", [900] = "vendor close", [950] = "vendor" }) do local g = guess({ vendor = sale, unsellable = true, de = ONE }, false); same(g.best .. (g.note and " " .. g.note or ""), want, sale); same(g.mean, 950, "its value all the same") end
same(guess({ vendor = 100, de = ONE }, false).best, "de", "one that can be sent"); same(guess({ vendor = 100, unsellable = true, de = ONE }).best, "de", "bound, with Enchanting")

-- The gear of a farm: the auction house, the vendor, then what may be worth a try, each time the best first. Other finds are not in it
world.enchanter = false
run = record({ { ARMOR, BLUE, 40, WORN, 100, 200 }, { ARMOR, BLUE, 40, WORN, 9000, 200 }, { ARMOR, BLUE, 40, WORN, 100, 90000 }, { CLOTH, 1, 40, FREE, 5, 500000 }, { WEAPON, PURPLE, 60, BOUND, 20000 }, { WEAPON, GREEN, 40, WORN, 100, 95000 }, { ARMOR, BLUE, 40, BOUND, 150 }, { ARMOR, BLUE, 40, WORN, 100, 300 } })
local list = {}; for i, one in ipairs(ns.Compare.items(run)) do list[i] = one.index .. one.guess.best end
same(text(list), "6ah 3ah 5vendor 2vendor 7vendor 8de 1de")
-- It adds nothing to any total of the farm
local with = ns.Run.totals(run); local vendor, ah = with.vendor, with.ah; for _, item in ipairs(run.items) do item.de = nil end; ns.Run.changed(run); same(ns.Run.totals(run).vendor, vendor); same(ns.Run.totals(run).ah, ah); same(select(2, ns.Compare.items(run)), "none")
-- Nothing to compare, and why
same(select(2, ns.Compare.items(T.farm(1, "Tanaris", "world", 9, 3600))), "old"); same(select(2, ns.Compare.items(T.farm(1, "Tanaris", "world", 9, 3600, { noAH = true }))), "old"); same(select(2, ns.Compare.items(T.farm(1, "Tanaris", "world", 9, 3600, { enchanter = false }))), "none")
C.wait(5); SlashCmdList.MURGOLD("rec"); same(select(2, ns.Compare.items(ns.Recorder.current())), "open"); C.wait(2); SlashCmdList.MURGOLD("rec")
same(#C.reported, 0)

print("ok")

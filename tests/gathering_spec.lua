-- What the player gathers in a farm of the open world: herbs, ore, hides, fish. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at = T.C, T.same, T.has, T.at
local ns, slots, fishing = nil, {}, false

Enum.LootSlotType = { None = 0, Item = 1, Money = 2 }
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "Vous recevez le butin : %s.", "Vous recevez le butin : %sx%d."
function IsFishingLoot() return fishing end
function GetNumLootItems() return #slots end
function GetLootSourceInfo(slot) return slots[slot].from, slots[slot].count end
function GetLootSlotType() return 1 end
function GetLootSlotInfo(slot) return 1, "", slots[slot].count end
function GetLootSlotLink(slot) return T.link(slots[slot].id, "Objet " .. slots[slot].id) end

-- Vendor and auction price of each, in copper
local goods = { [765] = { 10, 400 }, [2770] = { 5, 200 }, [2835] = { 2, 100 }, [2318] = { 15, 300 }, [6291] = { 1, 50 }, [100] = { 640, 1000 } }
local kinds = { [765] = 9, [2770] = 7, [2835] = 7, [2318] = 6, [6291] = 8 } -- the trade goods, by subclass
local function id(link) return tonumber(link:match("item:(%d+)")) end
C_Item.GetItemInfo = function(link) local one = goods[id(link)]; return "Objet", link, 1, 1, 1, "", "", 20, "", 1, one[1], 7, 0, 0 end
C_Item.GetItemInfoInstant = function(link) return id(link), "", "", "", 1, kinds[id(link)] and 7 or 2, kinds[id(link)] or 6 end
C_TooltipInfo.GetHyperlink = function(link) return link:find("item:") and { lines = { { type = 11, price = goods[id(link)][1] } } } or nil end

local NODE, BEAST = "GameObject-0-1-2-3-1618-", "Creature-0-1-2-3-2956-"
-- One window, its loot lines, and its end
local function loot(guid, ...)
    slots = {}
    for _, one in ipairs({ ... }) do slots[#slots + 1] = { from = guid, id = one[1], count = one[2] } end
    C.fire("LOOT_READY"); C.fire("LOOT_OPENED", true, false)
    for _, one in ipairs({ ... }) do
        local link = T.link(one[1], "Objet " .. one[1])
        C.fire("CHAT_MSG_LOOT", one[2] > 1 and LOOT_ITEM_SELF_MULTIPLE:format(link, one[2]) or LOOT_ITEM_SELF:format(link))
    end
    C.fire("LOOT_CLOSED"); C.wait(5)
end

MurgoldDB = nil; T.load(true); ns = T.ns(); C.wait(5)
Auctionator.API = { v1 = { GetAuctionPriceByItemLink = function(_, link) return goods[id(link)][2] end, GetAuctionAgeByItemLink = function() return 1 end } }
SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); same(run.kind, "world")
loot(NODE .. "A", { 765, 3 }); loot(NODE .. "B", { 2770, 2 }, { 2835, 1 })
loot(BEAST .. "C", { 100, 1 }); loot(BEAST .. "C", { 2318, 2 })
fishing = true; loot(NODE .. "D", { 6291, 4 }); fishing = false
local function cut(price) return math.floor(price * .95) end
local sum = ns.Run.totals(run)
local function of(key) return sum.from[ns.Run.source(run, key)] end
same(of("gather").vendor, 3 * 10 + 2 * 5 + 2, "herbs and ore, vendor"); same(of("gather").ah, 3 * cut(400) + 2 * cut(200) + cut(100), "herbs and ore, auction")
same(of("fish").ah, 4 * cut(50)); same(of(2956).ah, math.max(640, cut(1000)) + 2 * cut(300), "the hide goes to its beast"); same(run.from[ns.Run.source(run, 2956)].looted, 1, "one corpse, skinned")
same(sum.ah, of("gather").ah + of("fish").ah + of(2956).ah); same(sum.vendor, 42 + 4 + 640 + 30)
C.wait(3600); SlashCmdList.MURGOLD("rec"); C.wait(1)
same(select(4, ns.Farms.numbers(run)), sum.ah / run.seconds * 3600, "gold per hour"); assert(has(C.plain(ns.Prices.money(sum.ah)), MurgoldResult), "result")

-- Two parts: the hide is with what was gathered, its beast keeps the rest
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local mine, rest = ns.Gathered.split(run)
local GOT, KILLED = 3 * 380 + 2 * 190 + 95 + 2 * 285 + 4 * 47, 950
same(mine.ah, GOT); same(mine.vendor, 42 + 30 + 4); same(rest.ah, KILLED); same(rest.vendor, 640); same(mine.ah + rest.ah, sum.ah); same(rest.from[ns.Run.source(run, 2956)].ah, KILLED); assert(not rest.from[ns.Run.source(run, "gather")])
local function result(price) assert(C.line("Récolte et coffres " .. price, MurgoldResult), table.concat(C.texts(MurgoldResult), "\n")) end
result(money(GOT))
-- The space under the last line of the result stays the same, with and without that line
local function space(text) local a, b = C.box(select(3, C.find(text, 1, MurgoldResult))), C.box(select(3, C.find("Fermer", 1, MurgoldResult)).parent); return b[2] - a[2] - a[4] / 2 end
local gap = space("Récolte et coffres")

-- The summary: what was gathered first, the best first, then the enemies
local function names(from) -- the lines with a bar, from the top
    local list, y = {}, 0
    C.each(function(w) if w.kind == "FontString" and w.text and C.plain(w.text):find(" × %d+$") then list[#list + 1] = { C.box(w)[2], (C.plain(w.text):gsub(" × %d+$", "")) } end end, MurgoldWindow)
    table.sort(list, function(a, b) return a[1] < b[1] end)
    for i, one in ipairs(list) do list[i] = one[2] end
    return table.concat(list, ", ")
end
ns.open(); C.wait(1); assert(not MurgoldResult:IsShown()); ns.State.farm(run); local TAKEN = "Objet 765, Objet 2318, Objet 2770, Objet 6291, Objet 2835"
same(names():find(TAKEN, 1, true), 1, names()); assert(has("Objet 765 × 3") and has("Objet 6291 × 4")); local title = at("Récolte et coffres"); assert(title[2] < at("Objet 765 × 3")[2] and at("Objet 2835 × 1")[2] < at("Ennemis les plus rentables")[2])
same(at(money(GOT))[2] + at(money(GOT))[4] / 2, title[2] + title[4] / 2, "the total is on the line of the title"); assert(has(money(KILLED)) and not has(money(KILLED + 570)), "the beast without its hide")
-- The loot: two parts with their totals
ns.State.set("tab", "loot"); assert(C.line("Objet 765 × 3")); assert(at("Récolte et coffres")[2] < at("Objet 765")[2] and at("Objet 2835")[2] < at("Ennemis et autres")[2] and at("Ennemis et autres")[2] < at("Objet 100")[2]); assert(has(money(GOT)) and has(money(KILLED)))
-- One counted at the vendor price: both totals follow
C.press("Objet 765"); assert(has(money(GOT - 1140 + 30), MurgoldWindow) and not has(money(GOT), MurgoldWindow)); C.press("Objet 765"); assert(has(money(GOT)))

-- Saved farms: { source, item, count } each, items by their number in goods
local HERB, HIDE, SWORD = 765, 2318, 100
local function saved(list, more)
    local items, index, ev = {}, {}, {}
    local from = { { kind = "gather" }, { kind = "fish" }, { kind = "other" } }; for i = 1, 9 do from[3 + i] = { npc = 9000 + i, looted = i } end
    for _, one in ipairs(list) do
        local key = one[2]
        if key ~= 0 and not index[key] then items[#items + 1] = { link = T.link(key, "Objet " .. key), vendor = goods[key][1], ah = goods[key][2] }; index[key] = #items end
        for _, v in ipairs({ 60, one[1], index[key] or 0, one[3] }) do ev[#ev + 1] = v end
    end
    local one = T.farm(50, "Tanaris", "world", 5, 3600, { from = from, items = items, ev = ev }); for key, value in pairs(more or {}) do one[key] = value end
    MurgoldDB.runs = { one }; ns.State.farm(one); ns.State.set("tab", "sum")
    return one
end
local function tab(name) ns.State.set("tab", name) end
for i = 1, 9 do MurgoldDB.npc[9000 + i] = "Bête " .. i; goods[i] = { 1, i * 100 } end
-- Nothing gathered: the pages of before
saved({ { 4, SWORD, 1 }, { 3, 0, 5 } }); assert(not has("Récolte et coffres") and has("Ennemis les plus rentables") and has("Bête 1 × 1") and has("Autre")); tab("loot"); assert(not has("Récolte et coffres") and not has("Ennemis et autres") and has("Objet 100"))
-- Only gathered, and coins of a chest. The smallest one still has a bar
saved({ { 1, HERB, 100 }, { 1, 0, 7 } }); assert(has("Pièces") and has("Objet 765 × 100") and not has("Ennemis les plus rentables")); local bars = {}; C.each(function(w) if w.kind == "Texture" and w.color and w.color[4] == .32 then bars[#bars + 1] = C.box(w)[3] end end); same(#bars, 2); same(bars[1], 329); same(bars[2], 1)
tab("loot"); assert(has("Récolte et coffres") and has("Pièces") and not has("Ennemis et autres")); saved({}); assert(has("Rien pour l'instant") and has("Ennemis les plus rentables")); tab("loot"); assert(has("Rien pour l'instant") and not has("Récolte et coffres"))
-- An item out of a container was taken back: no part for nothing
saved({ { 1, HERB, 1 }, { 1, HERB, -1 }, { 4, SWORD, 1 } }); assert(not has("Récolte et coffres")); tab("loot"); assert(not has("Récolte et coffres") and not has("Objet 765"))
-- The same item from two sources is one line. Cloth is a trade good too, but an enemy gave it
goods[2589], kinds[2589] = { 3, 90 }, 5
saved({ { 1, HERB, 2 }, { 2, HERB, 3 }, { 4, 2589, 1 } }); assert(has("Objet 765 × 5") and not has("Objet 2589 × 1") and has("Bête 1 × 1"))
-- A hide whose corpse is not known was gathered too
saved({ { 3, HIDE, 1 } }); assert(has("Récolte et coffres") and has("Objet 2318 × 1") and not has("Autre"))
-- The room of the page: eight lines, and the second title takes two. Neither part pushes the other out
local function many(gathered, killed, more) local list = {}; for i = 1, gathered do list[#list + 1] = { 1, i, 1 } end; for i = 1, killed do list[#list + 1] = { 3 + i, 0, i * 10 } end; saved(list, more); local taken, beasts = 0, 0; for name in (names() .. ","):gmatch("(.-),%s?") do if name:find("^Objet") then taken = taken + 1 elseif name:find("^Bête") then beasts = beasts + 1 end end; return taken .. " " .. beasts end
same(many(9, 9), "3 3"); assert(has("Objet 9 × 1") and not has("Objet 6 × 1") and has("Bête 9 × 9") and not has("Bête 6 × 6"), "the best ones"); same(many(9, 1), "5 1"); same(many(1, 9), "1 5"); same(many(9, 0), "8 0"); same(many(0, 9), "0 8")
local priced = {}; for i = 1, 9 do priced[i] = { link = T.link(i, "Objet " .. i), vendor = 1, ah = i > 1 and i * 100 or nil, atVendor = i == 2 or nil } end
same(many(9, 9, { repair = 50 }), "3 3"); same(many(9, 9, { repair = 50, items = priced }), "3 2", "three lines above the graph take the place of one below")
-- Without auction prices: the vendor ones
saved({ { 1, HERB, 3 }, { 4, SWORD, 1 } }, { noAH = true, items = { { link = T.link(HERB, "Objet 765"), vendor = 10 }, { link = T.link(SWORD, "Objet 100"), vendor = 640 } } }); assert(has(money(30)) and has("Vendeur") and not has("HV")); tab("loot"); assert(has(money(30)) and has(money(640)))
-- The client says nothing about an item: the beast keeps its hide, and every page is there
local info = C_Item.GetItemInfoInstant; C_Item.GetItemInfoInstant = function() error("client") end
saved({ { 1, HERB, 1 }, { 4, HIDE, 1 } }); assert(has("Objet 765 × 1") and has("Bête 1 × 1") and not has("Objet 2318 × 1")); tab("loot"); assert(has("Ennemis et autres") and has("Objet 2318"))
C.escape(); SlashCmdList.MURGOLD("rec"); loot(BEAST .. "E", { HIDE, 1 }); SlashCmdList.MURGOLD("rec"); C.wait(1); assert(MurgoldResult:IsShown() and not has("Récolte et coffres", MurgoldResult))
C_Item.GetItemInfoInstant = info
-- The line of the result, and the one of the repairs below it
C.wait(2); SlashCmdList.MURGOLD("rec"); loot(BEAST .. "F", { HIDE, 1 }); ns.Recorder.current().repair = 229; SlashCmdList.MURGOLD("rec"); C.wait(1); result(money(285))
assert(at("Récolte et coffres")[2] < at("Réparations")[2]); assert(math.abs(space("Réparations") - gap) < .01, "the buttons go down with both")
-- An error in the split keeps only its line away
C.wait(2); SlashCmdList.MURGOLD("rec"); loot(BEAST .. "G", { HIDE, 1 }); local split = ns.Gathered.split; ns.Gathered.split = function() error("split") end; SlashCmdList.MURGOLD("rec"); C.wait(1)
assert(MurgoldResult:IsShown() and has("Voir le farm", MurgoldResult) and not has("Récolte et coffres", MurgoldResult)); ns.Gathered.split = split
print("ok")

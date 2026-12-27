-- Price of one item, and money as text.
local _, ns = ...
local Prices = {}
ns.Prices = Prices
local plain = ns.Read.plain

local SELL_LINE = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice or 11
-- Forever changed some resale prices; only the tooltip has the new one.
local function tooltipPrice(link)
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if not ok or type(data) ~= "table" then return end
    for _, line in ipairs(data.lines or {}) do
        local price = plain(line.type) == SELL_LINE and plain(line.price)
        if type(price) == "number" then return price end
    end
end

-- The auction price of an item, by its link or its number: in copper, before the cut, or nil when it is not known. Every price comes from here.
-- It can fail: the caller decides what stays then.
local function auction(item)
    return Auctionator.API.v1[type(item) == "number" and "GetAuctionPriceByItemID" or "GetAuctionPriceByItemLink"]("Murgold", item)
end

-- What Auctionator remembers of an item for 21 days, saved now because it forgets it: item.usual (middle of the daily
-- lowest prices), item.days (how many days that is), item.listed (quantity on the last day), and item.base when the
-- price is the plain item's, not the one of this "of the Bear" version. Not its public API: an error leaves them empty.
local function history(item)
    local keys, used
    Auctionator.Utilities.DBKeyFromLink(item.link, function(found) keys = found end)
    for index, key in ipairs(keys or {}) do
        if Auctionator.Database:GetPrice(key) then
            used, item.base = key, index > 1 or nil
            break
        end
    end
    local days = used and Auctionator.Database:GetPriceHistory(used) or {}
    if #days == 0 then return end
    local lows = {}
    for index, day in ipairs(days) do lows[index] = day.minSeen end
    table.sort(lows)
    local half = #lows / 2
    item.usual = math.floor((lows[math.floor(half + 0.5)] + lows[math.floor(half) + 1]) / 2)
    item.days, item.listed = #days, days[1].available
end

-- What a weapon or an armor could give when disenchanted: { chance in %, count, material, its price or 0, ... }. Empty outside LEVELS: the known lists do not agree there.
-- Not the public API of Auctionator: an error, or chances far from 100 together, give nothing. Some of its rows make 102.
local LEVELS = { [2] = { 5, 65 }, [3] = { 21, 65 } } -- by quality
local function disenchant(class, quality, level)
    local known, list, sum = LEVELS[quality], {}, 0
    if not known or level < known[1] or level > known[2] then return list end
    for _, row in ipairs(Auctionator.Constants.DisenchantingProbability[class][quality]) do
        if level >= row[1] and level <= row[2] then
            for i = 3, #row, 3 do
                local chance, count, material = row[i], row[i + 1], row[i + 2]
                assert(type(chance) == "number" and type(count) == "number") -- a range is no number to count with
                list[#list + 1], list[#list + 2], list[#list + 3], list[#list + 4] = chance, count, material, auction(material) or 0
                sum = sum + chance
            end
        end
    end
    assert(math.abs(sum - 100) < 5)
    return list
end

-- item.unsellable: the auction house cannot have it, so a missing price is normal.
-- Fills item.vendor, item.ah (Auctionator's price, before the cut), item.age, and item.de for a weapon or an armor that is green or better. False while the client has not loaded the item.
function Prices.read(item)
    -- Without Auctionator at Stop the whole farm counts as unpriced (noAH): no price of an earlier session may stay in it.
    if not Auctionator then item.ah, item.de = nil, nil end
    local name, _, quality, level, _, _, _, _, _, _, sell, class, _, bind = C_Item.GetItemInfo(item.link)
    if not name then
        C_Item.RequestLoadItemDataByID(ns.Read.itemID(item.link))
        return false
    end
    item.vendor = tooltipPrice(item.link) or sell or 0
    item.unsellable = quality == 0 or bind == 1 or bind == 4 or class == 12 or nil
    if (class == 2 or class == 4) and quality > 1 then
        local ok, list = pcall(disenchant, class, quality, level)
        item.de = ok and list or item.de or {} -- an error keeps what is known
    end
    -- Gray, bound on pickup or for a quest: nobody can buy it at the auction house.
    if item.unsellable then return true end
    local ok, price = pcall(auction, item.link)
    if not ok then return true end -- without Auctionator, or an error: it keeps what is known
    item.ah, item.age, item.usual, item.days, item.listed, item.base = price, nil, nil, nil, nil, nil
    if not price then return true end
    local fine, age = pcall(Auctionator.API.v1.GetAuctionAgeByItemLink, "Murgold", item.link)
    item.age = fine and age or nil
    pcall(history, item)
    return true
end

local GOLD, SILVER, COPPER = "|cffffd100g|r", "|cffd5d9dfs|r", "|cffe09a5a" .. ns.L("c") .. "|r"
function Prices.money(copper)
    copper = math.floor(copper)
    local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
    local text = {}
    if gold > 0 then text[1] = gold .. GOLD end
    if silver > 0 or gold > 0 then text[#text + 1] = (gold > 0 and "%02d" or "%d"):format(silver) .. SILVER end
    if gold == 0 and (copper % 100 > 0 or silver == 0) then text[#text + 1] = copper % 100 .. COPPER end
    return table.concat(text, " ")
end
function Prices.signed(copper) return (copper < 0 and "-" or copper > 0 and "+" or "") .. Prices.money(math.abs(copper)) end

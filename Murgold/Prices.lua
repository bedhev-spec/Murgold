-- Price of one item, and money as text.
local _, ns = ...
local Prices = {}
ns.Prices = Prices
local Sources, Chances, plain = ns.Sources, ns.Chances, ns.Read.plain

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

-- What a weapon or an armor could give when disenchanted: { chance in %, count, material, its price or 0 when nobody has one, ... }.
local function disenchant(class, quality, level, source)
    local row, list, told = Chances.of(class, quality, level), {}, {}
    for i = 1, #row, 3 do
        local material = row[i + 2]
        if not told[material] then -- it comes back with another count
            local ok, price = Sources.price(source, material)
            assert(ok)
            told[material] = price or 0
        end
        list[#list + 1], list[#list + 2], list[#list + 3], list[#list + 4] = row[i], row[i + 1], material, told[material]
    end
    return list
end

-- Gray, bound on pickup or for a quest: nobody can buy it at the auction house, so a missing price is normal.
local function unsellable(quality, class, bind) return quality == 0 or bind == 1 or bind == 4 or class == 12 or nil end
-- Fills item.unsellable alone, before the choice of who tells the prices.
function Prices.look(item)
    local name, _, quality, _, _, _, _, _, _, _, _, class, _, bind = C_Item.GetItemInfo(item.link)
    if name then item.unsellable = unsellable(quality, class, bind) end
end
-- Fills item.vendor, item.ah (the auction price, before the cut) and what else the addon of this farm knows, and item.de for a weapon or an armor that is green or better. False while the client has not loaded the item.
function Prices.read(item, farm)
    local source = Sources.of(farm)
    local name, _, quality, level, _, _, _, _, _, _, sell, class, _, bind = C_Item.GetItemInfo(item.link)
    if not name then
        C_Item.RequestLoadItemDataByID(ns.Read.itemID(item.link))
        return false
    end
    item.vendor = tooltipPrice(item.link) or sell or 0
    item.unsellable = unsellable(quality, class, bind)
    if (class == 2 or class == 4) and quality > 1 then
        local ok, list = pcall(disenchant, class, quality, level, source)
        item.de = ok and list or item.de or {} -- an error keeps what is known
    end
    if item.unsellable then
        item.ah = nil -- its price was asked before the client had loaded it
        return true
    end
    local ok, price, listed, age = Sources.price(source, item.link)
    if not ok then return true end -- it keeps what is known
    item.ah, item.age, item.usual, item.days, item.listed, item.base = price or nil, age, nil, nil, listed, nil
    if price and source.more then pcall(source.more, item) end
    if type(item.age) ~= "number" then item.age = nil end -- it is saved, and the pages compare it
    return true
end

local GOLD, SILVER, COPPER = "|cffffd100g|r", "|cffb4c7des|r", "|cffe09a5a" .. ns.L("c") .. "|r"
-- result: what the amount is read beside. Under 1g with copper, the amount shows its copper too, or the two contradict each other.
function Prices.money(copper, result)
    copper = math.floor(copper)
    local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
    local text = {}
    if gold > 0 then text[1] = gold .. GOLD end
    if silver > 0 or gold > 0 then text[#text + 1] = (gold > 0 and "%02d" or "%d"):format(silver) .. SILVER end
    if gold == 0 and (copper % 100 > 0 or silver == 0) then text[#text + 1] = copper % 100 .. COPPER
    elseif gold > 0 and result and math.abs(result) < 10000 and result % 100 ~= 0 then text[#text + 1] = ("%02d"):format(copper % 100) .. COPPER end
    return table.concat(text, " ")
end
function Prices.gold(copper) return math.floor(copper / 10000) .. GOLD end -- where there is no room for the silver
function Prices.signed(copper, result)
    copper = copper < 0 and math.ceil(copper) or math.floor(copper) -- less than a copper has no sign
    return (copper < 0 and "-" or copper > 0 and "+" or "") .. Prices.money(math.abs(copper), result)
end

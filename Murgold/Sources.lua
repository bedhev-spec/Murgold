-- The auction prices come from another addon: which one, and what it says. No other file names it. Each of its updates may change something, so an error in it only loses a price.
local _, ns = ...
local Read = ns.Read
local Sources = {}
ns.Sources = Sources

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

local function number(item) return type(item) == "number" and item or Read.itemID(item) end
-- For an addon with one price for all versions of an item: the link of one "of the Bear" has a count of bonuses, the thirteenth number.
local function plain(item) item.base = item.link:find("item:" .. ("[^:]*:"):rep(12) .. "%d") and true or nil end

-- The addons, in the order they are taken. key: its name in the save. call: finds the function that must be there. price: by the link of an item or its number, for one piece and before the cut; then, when it knows, how many are listed and the age in days.
-- more: what else it knows, written in the item.
local LIST = {
    { key = "auctionator", folder = "Auctionator", name = "Auctionator",
        call = function() return Auctionator.API.v1.GetAuctionPriceByItemLink end,
        price = function(item) return Auctionator.API.v1[type(item) == "number" and "GetAuctionPriceByItemID" or "GetAuctionPriceByItemLink"]("Murgold", item) end,
        more = function(item)
            pcall(history, item)
            item.age = Auctionator.API.v1.GetAuctionAgeByItemLink("Murgold", item.link)
        end },
    { key = "tsm", folder = "TradeSkillMaster", name = "TSM", more = plain,
        call = function() return TSM_API.GetCustomPriceValue end,
        price = function(item)
            local text = type(item) == "number" and "i:" .. item or TSM_API.ToItemString(item)
            if text then return TSM_API.GetCustomPriceValue("DBMinBuyout", text) or (TSM_API.GetCustomPriceValue("DBRecent", text)) end -- recent: when nobody lists it now
        end },
    -- Not its market value: on Forever a few absurd listings make that hundreds of times the lowest price.
    { key = "auctioneer", folder = "Auc-Advanced", name = "Auctioneer",
        call = function() return AucAdvanced.GetModule("Simple").GetPrice end,
        price = function(item)
            local _, _, _, _, today, before = AucAdvanced.GetModule("Simple").GetPrice(type(item) == "number" and "item:" .. item or item)
            return today and today > 0 and today or before -- the lowest of today, or the average of the days before
        end },
    { key = "profiteer", folder = "ForeverProfiteer", name = "Profiteer", more = plain,
        call = function() return ForeverProfiteer.Market.Current end,
        price = function(item)
            local price, listed, seconds = ForeverProfiteer.Market.Current(number(item))
            return price, listed, type(seconds) == "number" and math.floor(seconds / 86400) or nil
        end },
}
Sources.list = LIST
local AUCTIONATOR = LIST[1]
local BY = {}
for _, one in ipairs(LIST) do BY[one.key] = one end

-- The addon itself: another one may stand in for it under its global name.
local function there(one)
    if not C_AddOns.IsAddOnLoaded(one.folder) then return false end -- first: the bar asks twice a second, and an error is slow
    local ok, call = pcall(one.call)
    return ok and type(call) == "function"
end
-- The one that the player chose in the settings, or nil: automatic.
function Sources.chosen() return BY[MurgoldDB.prices] end
local function usable()
    local list, chosen = {}, Sources.chosen()
    for _, one in ipairs(LIST) do if (not chosen or one == chosen) and there(one) then list[#list + 1] = one end end
    return list
end
-- The first that can be used now, with the choice of the player, or nil: no auction prices.
function Sources.now() return usable()[1] end

local kind, frame, choice
-- What farms are compared at now: "ah", or "vendor" without anyone to tell auction prices. The only place that decides it: a list never holds both, as a farm always looks better at auction prices.
-- Looked up once in a frame: a list asks for each of its farms.
function Sources.kind()
    local now = GetTime()
    if frame ~= now or choice ~= MurgoldDB.prices then kind, frame, choice = Sources.now() and "ah" or "vendor", now, MurgoldDB.prices end
    return kind
end

-- The one that tells the prices of a farm, or nil. Without a farm, and in the saves of before, Auctionator.
function Sources.of(farm)
    if farm and farm.noAH then return end
    return BY[farm and farm.source or AUCTIONATOR.key]
end

-- False after an error, then the price, or nil when it is not known. Then how many are listed and the age, or nil.
function Sources.price(source, item)
    if not source then return false end
    local ok, price, listed, age = pcall(source.price, item)
    if not ok then return false end
    if type(price) ~= "number" or not (price >= 1 and price < math.huge) then return true end
    return true, math.floor(price), listed, age
end

local function has(list, one) for _, other in ipairs(list) do if one == other then return one end end end
-- The first of list with a price for one of these items, from this one on, that item and its price; without any the first of all.
local function choose(list, items, first)
    for _, one in ipairs(#list > 1 and list or {}) do
        for i = first, #items do
            local price = not items[i].unsellable and not items[i].used and select(2, Sources.price(one, items[i].link))
            if price then return one, items[i], price end
        end
    end
    return list[1]
end

-- Settles who tells the prices of a farm, as things are now, in farm.source (nil for Auctionator) and farm.noAH (nobody). The one that has told prices of this farm stays while it can be used.
-- Two addons do not mean the same by a price: with another one the farm has no price any more. True when all its items must be read again. first: the first item that was not asked yet.
function Sources.settle(farm, first)
    local was, known, list = Sources.of(farm), nil, usable()
    for _, item in ipairs(farm.items) do known = known or item.ah and not item.unsellable and not item.used and was end
    local source, item, price = has(list, known), nil, nil
    if not source then source, item, price = choose(list, farm.items, first) end
    farm.source, farm.noAH = source and source ~= AUCTIONATOR and source.key or nil, not source or nil
    if not source or source ~= was then
        for _, one in ipairs(farm.items) do one.ah, one.age, one.usual, one.days, one.listed, one.base, one.de = nil end
    end
    if item then item.ah = price end -- from now on it is known, also before the items are read
    return source ~= was or item ~= nil
end

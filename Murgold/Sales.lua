-- What the player sold at the auction house, by item. Nothing tells which farm an item came from, so no screen may say it.
local _, ns = ...
local Farms, Purse, Text = ns.Farms, ns.Purse, ns.Text
local Sales = {}
ns.Sales = Sales

local DAY = 86400
local RECENT = 30 -- days: an older sale says nothing about the price of today

-- fn() again only after a new sale or with another key: the window draws at each loot, and a save may have thousands of sales.
local kept = {}
local function once(name, key, fn)
    local was = kept[name]
    local same = was ~= nil
    key[#key + 1] = #MurgoldDB.sales -- a sale is only ever added
    for i = 1, #key do same = same and key[i] == was.key[i] end
    if not same then
        was = { key = key, value = fn() }
        kept[name] = was
    end
    return was.value
end

local function number(value) return type(value) == "number" and value or nil end -- a save may be damaged
-- Adds up the sales whose time is wanted, by name: { name, count, gold after the cut }. One without a name, a count or a price is left out.
local function add(wanted)
    local by = {}
    for _, sale in ipairs(MurgoldDB.sales) do
        local at, count, price = number(sale.time), number(sale.count) or 0, number(sale.price)
        if type(sale.item) == "string" and at and price and count > 0 and wanted(at) then
            local one = by[sale.item] or { name = sale.item, count = 0, gold = 0 }
            by[sale.item] = one
            one.count, one.gold = one.count + count, one.gold + price - (number(sale.cut) or 0)
        end
    end
    return by
end

-- Those of the last days, of all characters, by name.
function Sales.recent()
    local from = (math.floor(time() / DAY) - RECENT) * DAY
    return once("recent", { from }, function() return add(function(at) return at >= from end) end)
end

-- A sale only has a name: a finished farm has the link, the latest one counts.
local names = setmetatable({}, { __index = function(list, link)
    list[link] = Text.item({ link = link }, true)
    return list[link]
end })
local links = Farms.kept(function()
    local list = {}
    local function read(run) for _, item in ipairs(run.items) do list[names[item.link]] = item end end
    for _, run in ipairs(MurgoldDB.runs) do pcall(read, run) end -- a damaged farm gives none
    return list
end, true)

-- One that no farm gave: the link learned from the bags. A damaged one gives none.
local function learned(name)
    local link = MurgoldDB.links[name]
    if type(link) == "string" and link:find("|Hitem:%d+.-|h%[.-%]|h") then return { link = link } end
end

-- Those of these sessions, the newest first as in Sessions.list, from a time on: { name, item or nil, count, gold }, the most gold first.
-- The session of its time tells whose a sale is. sale.guid is not read yet: older sales have none.
function Sales.list(sessions, from)
    local known = links()
    return once("list", { from, #sessions, sessions[1], #MurgoldDB.sessions, known, ns.Links.changes }, function()
        local list, current = {}, Purse.current()
        for _, one in pairs(add(function(at)
            local low, high = 1, #sessions + 1 -- by halves, to the latest one that had started
            while low < high do
                local half = math.floor((low + high) / 2)
                if sessions[half].start <= at then high = half else low = half + 1 end
            end
            local of = sessions[low]
            return at >= from and of ~= nil and (of == current or at <= of.stop)
        end)) do
            one.item = known[one.name] or learned(one.name)
            list[#list + 1] = one
        end
        table.sort(list, function(a, b) return a.gold > b.gold or a.gold == b.gold and a.name < b.name end)
        return list
    end)
end

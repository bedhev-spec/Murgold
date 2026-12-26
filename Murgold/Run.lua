-- One recorded run. No game call here. The event list is the only record of the gold: every total comes from it.
local _, ns = ...
local Run = {}
ns.Run = Run

local CUT = 0.95 -- what the auction house leaves of a sale

-- rules: version of the recording rules, raised when a change makes older runs not comparable.
-- clock: seconds of the run and time of day, at the start and at every login. party: seconds spent at each group size.
function Run.new(who, guid, start, kind, place, instance)
    return { rules = 1, who = who, guid = guid, start = start, seconds = 0, kind = kind, place = place, instance = instance,
        clock = { 0, start }, party = {}, repair = 0,
        zones = {}, items = {}, from = {}, ev = {}, boss = {}, path = {} }
end

-- Index of a loot source: a creature id, or "gather", "fish", "other".
function Run.source(run, key)
    for index, from in ipairs(run.from) do
        if from.npc == key or from.kind == key then return index end
    end
    run.from[#run.from + 1] = type(key) == "number" and { npc = key, looted = 0 } or { kind = key }
    return #run.from
end

function Run.item(run, link)
    for index, item in ipairs(run.items) do
        if item.link == link then return index end
    end
    run.items[#run.items + 1] = { link = link }
    return #run.items
end

-- item: index in run.items, or 0 for coin, whose count is in copper.
function Run.add(run, t, from, item, count)
    local ev = run.ev
    ev[#ev + 1], ev[#ev + 2], ev[#ev + 3], ev[#ev + 4] = math.floor(t), from, item, count
    Run.changed(run)
    return #ev - 2 -- where the source is, for a loot line that came before its window
end

local STEP = 40 -- smallest move worth a point: 0.4 % of the map

-- A point of the route, x and y from 0 to 1. Another map starts another part.
function Run.point(run, t, map, x, y)
    local part = run.path[#run.path]
    if not part or part.map ~= map then
        part = { map = map }
        run.path[#run.path + 1] = part
    end
    local n = #part
    x, y = math.floor(x * 10000 + 0.5), math.floor(y * 10000 + 0.5)
    if n > 0 and (x - part[n - 1]) ^ 2 + (y - part[n]) ^ 2 < STEP ^ 2 then return end
    part[n + 1], part[n + 2], part[n + 3] = math.floor(t), x, y
end

-- What an item brings at the auction house after the cut, or nil: no price, or the player wants the vendor price for this farm.
function Run.auction(item) return item.ah and not item.atVendor and math.floor(item.ah * CUT) or nil end

function Run.value(run, item, count)
    if item == 0 then return count, count end
    local price = run.items[item]
    local vendor = price.vendor or 0
    return vendor * count, math.max(vendor, Run.auction(price) or 0) * count
end

local function part(list, key)
    list[key] = { vendor = 0, ah = 0, count = 0 }
    return list[key]
end

Run.version = 0 -- raised at every change in any farm
local known = setmetatable({}, { __mode = "k" }) -- totals by run, until something changes: the bar asks twice a second
-- To call after any change of a price or of an event made outside Run.add.
function Run.changed(run)
    known[run] = nil
    Run.version = Run.version + 1
end

-- Totals in copper: vendor, ah, coin, and per source from[index] = { vendor, ah } and per item items[index] (0 for coin) = { vendor, ah, count }.
function Run.totals(run)
    if known[run] then return known[run] end
    local sum = { vendor = 0, ah = 0, coin = 0, from = {}, items = {} }
    local ev, units = run.ev, {} -- a price is proportional to the count: read once per item
    for i = 1, #ev, 4 do
        local from, item, count = ev[i + 1], ev[i + 2], ev[i + 3]
        local unit = units[item]
        if not unit then
            unit = { Run.value(run, item, 1) }
            units[item] = unit
        end
        local source, kind = sum.from[from] or part(sum.from, from), sum.items[item] or part(sum.items, item)
        source.vendor, source.ah = source.vendor + unit[1] * count, source.ah + unit[2] * count
        kind.count = kind.count + count
    end
    for item, one in pairs(sum.items) do
        one.vendor, one.ah = units[item][1] * one.count, units[item][2] * one.count
        sum.vendor, sum.ah = sum.vendor + one.vendor, sum.ah + one.ah
    end
    sum.coin = sum.items[0] and sum.items[0].count or 0
    known[run] = sum
    return sum
end

-- Counts an item at the vendor price in this farm, or at the auction price again.
function Run.swap(run, item)
    item.atVendor = not item.atVendor or nil
    Run.changed(run)
end

-- Gold per hour. Under 5 minutes it says nothing: nil.
function Run.rate(gold, seconds) return seconds >= 300 and gold / seconds * 3600 or nil end

-- In a group for longer than alone.
function Run.grouped(run)
    local seconds = -(run.party[1] or 0)
    for size, time in pairs(run.party) do if size > 1 then seconds = seconds + time end end
    return seconds > 0
end

-- The usual gold per hour of a place: the median of the farms there before this one, alone and in a group kept apart. Second value: how many.
function Run.usual(runs, run)
    local rates, grouped = {}, Run.grouped(run)
    for _, other in ipairs(runs) do
        if other ~= run and other.kind == run.kind and other.place == run.place and other.start < run.start and not other.noAH and Run.grouped(other) == grouped then
            rates[#rates + 1] = Run.rate(Run.totals(other).ah, other.seconds)
        end
    end
    if #rates < 3 then return end
    table.sort(rates)
    local half = #rates / 2
    return (rates[math.floor(half + 0.5)] + rates[math.floor(half) + 1]) / 2, #rates
end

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

function Run.value(run, item, count)
    if item == 0 then return count, count end
    local price = run.items[item]
    local vendor = (price.vendor or 0) * count
    return vendor, math.max(vendor, math.floor((price.ah or 0) * CUT) * count)
end

local known = setmetatable({}, { __mode = "k" }) -- totals by run, until something changes: the bar asks twice a second
-- To call after any change of a price or of an event made outside Run.add.
function Run.changed(run) known[run] = nil end

-- Totals in copper: vendor, ah, coin, and per source from[index] = { vendor, ah }.
function Run.totals(run)
    if known[run] then return known[run] end
    local sum = { vendor = 0, ah = 0, coin = 0, from = {} }
    for i = 1, #run.ev, 4 do
        local from, item, count = run.ev[i + 1], run.ev[i + 2], run.ev[i + 3]
        local vendor, ah = Run.value(run, item, count)
        local part = sum.from[from] or { vendor = 0, ah = 0 }
        sum.from[from] = part
        part.vendor, part.ah = part.vendor + vendor, part.ah + ah
        sum.vendor, sum.ah = sum.vendor + vendor, sum.ah + ah
        if item == 0 then sum.coin = sum.coin + count end
    end
    known[run] = sum
    return sum
end

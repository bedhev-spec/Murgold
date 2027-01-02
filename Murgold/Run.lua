-- One recorded run. No game call here. The event list is the only record of the gold: every total comes from it.
local _, ns = ...
local Run = {}
ns.Run = Run

local CUT = 0.95 -- what the auction house leaves of a sale
local SHORT = 300 -- seconds: a shorter farm says nothing per hour
Run.RECENT = 20 -- the farms that make the usual gold of a place

-- rules: version of the recording rules, raised when a change makes older runs not comparable.
-- clock: seconds of the run and time of day, at the start and at every login. party: seconds spent at each group size.
-- level: at the start, nil when the game hides it. The oldest farms have no level and no deaths.
function Run.new(who, guid, start, kind, place, instance, level)
    return { rules = 1, who = who, guid = guid, start = start, seconds = 0, kind = kind, place = place, instance = instance,
        clock = { 0, start }, party = {}, repair = 0, level = level, deaths = 0,
        zones = {}, items = {}, from = {}, ev = {}, boss = {}, path = {}, used = {} }
end

-- Where the player is, for run.at: a dungeon, by its name, or the open world.
function Run.here(kind, place) return kind == "dungeon" and place or "world" end

local INSIDE = { items = "table", from = "table", boss = "table", path = "table", clock = "number", used = "number" } -- what each list holds
-- A farm in progress from a damaged save: a part that is gone or of another type is made new, else the farm cannot be stopped.
function Run.mend(run, guid, now)
    local new = Run.new(nil, guid, now, "world", "")
    local function bad(key)
        if type(run[key]) ~= type(new[key]) then return true end
        for _, one in ipairs(INSIDE[key] and run[key] or {}) do if type(one) ~= INSIDE[key] then return true end end
    end
    -- They point to each other. The totals read them all, and are kept for the bar.
    if bad("items") or bad("from") or bad("ev") or not pcall(Run.totals, run) then run.items, run.from, run.ev, run.used = nil, nil, nil, nil end
    if bad("deaths") then run.deaths, new.deaths = nil, nil end -- none in an older farm
    if bad("used") then run.used, new.used = nil, nil end -- the same
    for key, value in pairs(new) do if bad(key) then run[key] = value end end
    if not (run.seconds >= 0 and run.seconds < math.huge) then run.seconds = 0 end
    if type(run.who) ~= "string" then run.who = nil end
    if type(run.level) ~= "number" then run.level = nil end
    if type(run.buffs) ~= "table" then run.buffs, run.looked = nil, nil end
    run.paused = run.paused and true or nil
    if type(run.at) ~= "string" then run.at = run.away and "world" or Run.here(run.kind, run.place) end -- before 1.3
    run.away = nil
    if type(run.offer) ~= "string" then run.offer = nil end
    local count = 0
    for _ in pairs(run.clock) do count = count + 1 end
    if count % 2 == 1 or count ~= #run.clock then run.clock = { 0, run.start } end -- it holds pairs
    if type(run.looked) ~= "number" or not (run.looked >= 0 and run.looked < math.huge) then run.looked = nil end
    for _, times in ipairs({ run.zones, run.party }) do
        for key, value in pairs(times) do if type(key) ~= "number" or type(value) ~= "number" then times[key] = nil end end
    end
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
Run.past = 0 -- only for a finished one
local known = setmetatable({}, { __mode = "k" }) -- totals by run, until something changes: the bar asks twice a second
-- To call after any change of a price or of an event made outside Run.add.
function Run.changed(run)
    known[run] = nil
    Run.version = Run.version + 1
    if not MurgoldDB or MurgoldDB.active[run.guid or 0] ~= run then Run.past = Run.past + 1 end
end

-- When a farm was recorded in a stretch of time: from and to, in seconds since its start. nil when it was not, also when it only stayed paused. total: the seconds of the farm in progress.
function Run.span(run, start, length, total)
    local first, last
    for i = 1, #run.clock, 2 do
        local from = run.clock[i + 1] - start
        local to = from + (run.clock[i + 2] or total or run.seconds) - run.clock[i]
        if from < length and to > 0 then first, last = first or math.max(0, from), math.min(length, to) end
    end
    return first, last
end

-- Totals in copper: vendor, ah, coin, and per source from[index] = { vendor, ah, gave = { [item] = count } } and per item items[index] (0 for coin) = { vendor, ah, count }.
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
        source.gave = source.gave or {}
        source.gave[item] = (source.gave[item] or 0) + count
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

-- Gold per hour, or nil.
function Run.rate(gold, seconds) return seconds >= SHORT and gold / seconds * 3600 or nil end

-- In a group for longer than alone.
function Run.grouped(run)
    local seconds = -(run.party[1] or 0)
    for size, time in pairs(run.party) do if size > 1 then seconds = seconds + time end end
    return seconds > 0
end

-- kind, here and below: what farms are compared at, "ah" or "vendor", from Sources.kind.
-- Does a finished farm have that price?
function Run.told(run, kind) return kind == "vendor" or not run.noAH end
-- And long enough: the others say nothing about a place.
function Run.counts(run, kind) return run.seconds >= SHORT and Run.told(run, kind) end

-- Farms that can be compared have the same one: the place and its wing, alone and in a group kept apart.
function Run.spot(run)
    local wing = ns.Offers.wing(run)
    return run.kind .. "|" .. (Run.grouped(run) and "group" or "alone") .. "|" .. run.place .. (wing == nil and "" or "|" .. tostring(wing))
end

-- A farm in progress in a dungeon with wings, before its last boss: nobody knows yet which wing it is.
function Run.open(run) return not run.stop and ns.Offers.wing(run) == false end

-- The name of that place, for the screen.
function Run.where(run)
    local wing, boss = ns.Offers.wing(run)
    return ns.Text.place(run.place) .. (wing == nil and "" or ", " .. (wing and (boss or ns.L("unknown boss")) or ns.L("other farms")))
end

local function median(list)
    table.sort(list)
    local half = #list / 2
    return (list[math.floor(half + 0.5)] + list[math.floor(half) + 1]) / 2
end

-- What farms that count give, the newest first: medians of the gold per hour (rate), vendor gold per hour, gold and seconds,
-- and mean, all their gold by all their time. Only the latest: level, gear and prices change. count: how many. Nil without any.
function Run.typical(farms, kind)
    local count = math.min(#farms, Run.RECENT)
    if count == 0 then return end
    local rate, vendor, gold, seconds, all, time = {}, {}, {}, {}, 0, 0
    for i = 1, count do
        local sum, length = Run.totals(farms[i]), farms[i].seconds
        rate[i], vendor[i], gold[i], seconds[i] = Run.rate(sum[kind], length), Run.rate(sum.vendor, length), sum[kind], length
        all, time = all + sum[kind], time + length
    end
    return { count = count, rate = median(rate), vendor = median(vendor), gold = median(gold), seconds = median(seconds), mean = Run.rate(all, time) }
end

-- The usual gold per hour of a place: the median of the latest farms there before this one, from three on. Second value: how many.
function Run.usual(runs, run, kind)
    if Run.open(run) then return end
    local farms, spot = {}, Run.spot(run)
    for i = #runs, 1, -1 do
        local other = runs[i]
        if #farms < Run.RECENT and other ~= run and other.place == run.place and other.start < run.start and Run.counts(other, kind) and Run.spot(other) == spot then farms[#farms + 1] = other end
    end
    if #farms < 3 then return end
    return Run.typical(farms, kind).rate, #farms
end

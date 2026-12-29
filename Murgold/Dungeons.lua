-- The dungeons farmed: one line for each, alone and in a group apart, with what a farm there gives. Nothing is saved: it all comes from the farms.
local _, ns = ...
local Run, Farms, Finds, Sources, Buffs, Used, Boosts, L = ns.Run, ns.Farms, ns.Finds, ns.Sources, ns.Buffs, ns.Used, ns.Boosts, ns.L
local Dungeons = {}
ns.Dungeons = Dungeons

Dungeons.ENOUGH = 3 -- farms, before one place can be compared with another

-- By key (Run.spot): { key, place, grouped, farms = all of them, counted = those that count, both the newest first, usual = Run.typical or nil,
-- few, since = the start of the first one, people = how many characters made the usual }. The farm in progress is not there: its prices are fixed at its end.
local all = Farms.kept(function()
    local by, kind = {}, Sources.kind()
    for i = #MurgoldDB.runs, 1, -1 do
        local run = MurgoldDB.runs[i]
        if run.kind == "dungeon" then
            local key = Run.spot(run)
            local one = by[key] or { key = key, place = Run.where(run), grouped = Run.grouped(run), since = run.start, farms = {}, counted = {} }
            by[key], one.farms[#one.farms + 1] = one, run
            local _, boss = ns.Offers.wing(run)
            if boss and not one.boss then one.place, one.boss = Run.where(run), boss end -- the game may have hidden its name in the newest farm
            one.since = math.min(one.since, run.start) -- a farm of another character may have ended before
            if Run.counts(run, kind) then one.counted[#one.counted + 1] = run end
        end
    end
    for _, one in pairs(by) do
        one.usual, one.few, one.people = Run.typical(one.counted, kind), #one.counted < Dungeons.ENOUGH, 0
        local seen = {}
        for i = 1, one.usual and one.usual.count or 0 do
            local guid = one.counted[i].guid
            if not seen[guid] then seen[guid], one.people = true, one.people + 1 end
        end
    end
    return by
end, true)

function Dungeons.get(key) return key and all()[key] end
-- What a dungeon without any farm that counts still needs.
function Dungeons.need() return Sources.kind() == "ah" and L("It takes a farm of 5 minutes or more, with a price addon.") or L("It takes a farm of 5 minutes or more.") end

-- A farm as if nobody had told auction prices: everything that Finds adds up is then vendor gold.
local function bare(run)
    local items = {}
    for index, item in ipairs(run.items) do items[index] = setmetatable({ ah = false }, { __index = item }) end
    return setmetatable({ items = items }, { __index = run })
end

-- What its latest farms gave together: { items, sources (both as in Finds.together), priced (one farm had auction prices) }.
Dungeons.gave = Farms.kept(function(key)
    local runs, gave, kind = {}, {}, Sources.kind()
    for i = 1, math.min(#all()[key].farms, Run.RECENT) do
        local run = all()[key].farms[i]
        local priced = Farms.priced(run)
        gave.priced = gave.priced or priced
        runs[i] = kind == "vendor" and priced and bare(run) or run
    end
    gave.items, gave.sources = Finds.together(runs)
    return gave
end, true)

local function minutes(seconds) return math.floor(seconds / 60 + .5) end -- as Text.duration shows them

local compared = Farms.kept(function(key)
    local dungeon, looked, ids = all()[key], {}, {}
    local watched, shorts, items = {}, {}, {} -- the same for short buffs of consumables: one use is enough, as nobody has it for half of a farm. items: the consumable, when one was used
    for i = 1, dungeon and math.min(#dungeon.counted, Run.RECENT) or 0 do
        local run = dungeon.counted[i]
        local list = Buffs.read(run)
        if list then
            local time, shortest = {}, math.huge
            for _, one in ipairs(list) do
                if not Boosts.seconds(one.id) then ids[one.id] = true end
                time[one.id], shortest = one.t, math.min(shortest, one.t)
            end
            -- A full list was cut: when its shortest buff was there half of the farm, one that is missing may have been too.
            looked[#looked + 1] = { run = run, time = time, cut = #list >= Buffs.MOST and shortest >= run.seconds / 2 }
        end
        local used = Used.list(run)
        if used then
            local spells = {}
            for _, one in ipairs(list or {}) do -- also one that was used just before the start
                if Boosts.seconds(one.id) then spells[one.id], shorts[one.id] = true, true end
            end
            for _, one in ipairs(used) do
                if one.spell then spells[one.spell], shorts[one.spell], items[one.spell] = true, true, items[one.spell] or one.item end
            end
            watched[#watched + 1] = { run = run, spells = spells, cut = list and #list >= Buffs.MOST } -- a full list may miss one
        end
    end
    local out, more = {}, 0
    local function judge(id, with, without, item)
        if #with >= Dungeons.ENOUGH and #without >= Dungeons.ENOUGH then
            local a, b = Run.typical(with, Sources.kind()), Run.typical(without, Sources.kind())
            local saved = minutes(b.seconds) - minutes(a.seconds)
            if math.abs(b.seconds - a.seconds) * 20 < b.seconds then saved = 0 end -- under 5 %: no difference
            out[#out + 1] = { id = id, item = item, saved = saved, with = a, without = b }
        elseif #with > 0 and #without > 0 then
            more = more + 1
        end
    end
    for id in pairs(ids) do
        local with, without = {}, {}
        for _, one in ipairs(looked) do
            local t = one.time[id]
            if t and t >= one.run.seconds / 2 then with[#with + 1] = one.run
            elseif not one.cut then without[#without + 1] = one.run end
        end
        judge(id, with, without)
    end
    for spell in pairs(shorts) do
        local with, without = {}, {}
        for _, one in ipairs(watched) do
            if one.spells[spell] then with[#with + 1] = one.run elseif not one.cut then without[#without + 1] = one.run end
        end
        judge(spell, with, without, items[spell])
    end
    if #out == 0 then return end
    table.sort(out, function(a, b)
        if a.saved ~= b.saved then return a.saved > b.saved end
        return a.id < b.id
    end)
    out.more = more
    return out
end, true)

-- Did a buff make the farms here faster? nil with nothing to compare, else a list, most time saved first:
-- { id = spell, saved = minutes (0: no difference, under 0: slower), with, without = Run.typical of each side, item = the consumable of a short buff or nil }; .more: buffs with too few farms yet.
function Dungeons.buffs(key) if key and not MurgoldDB.noBuffs then return compared(key) end end

-- In the order of a column: "count", or by gold "gold" or "rate": then those with too few farms come after the others, and those without any amount last, also back to front.
Dungeons.list = Farms.kept(function(sort, back)
    local list = {}
    for _, one in pairs(all()) do list[#list + 1] = one end
    local function rank(one) return sort == "count" and 0 or not one.usual and 2 or one.few and 1 or 0 end
    local function amount(one) return sort == "count" and #one.farms or one.usual and one.usual[sort] or 0 end
    table.sort(list, function(a, b)
        if rank(a) ~= rank(b) then return rank(a) < rank(b) end
        if amount(a) ~= amount(b) then return (amount(a) > amount(b)) ~= (back or false) end
        return a.key < b.key
    end)
    return list
end, true)

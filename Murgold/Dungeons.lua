-- The dungeons farmed: one line for each, alone and in a group apart, with what a farm there gives. Nothing is saved: it all comes from the farms.
local _, ns = ...
local Run, Farms, Finds, Sources, L = ns.Run, ns.Farms, ns.Finds, ns.Sources, ns.L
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

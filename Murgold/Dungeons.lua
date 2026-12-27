-- The dungeons farmed: one line for each, alone and in a group apart, with what a farm there gives. Nothing is saved: it all comes from the farms.
local _, ns = ...
local Run, Farms, Finds = ns.Run, ns.Farms, ns.Finds
local Dungeons = {}
ns.Dungeons = Dungeons

local ENOUGH = 3 -- farms, before one place can be compared with another

-- By key (Run.spot): { key, place, grouped, farms = all of them, counted = those that count, both the newest first, usual = Run.typical or nil,
-- few, since = the start of the first one, people = how many characters made the usual }. The farm in progress is not there: its prices are fixed at its end.
local all = Farms.kept(function()
    local by = {}
    for i = #MurgoldDB.runs, 1, -1 do
        local run = MurgoldDB.runs[i]
        if run.kind == "dungeon" then
            local key = Run.spot(run)
            local one = by[key] or { key = key, place = Run.where(run), grouped = Run.grouped(run), since = run.start, farms = {}, counted = {} }
            by[key], one.farms[#one.farms + 1] = one, run
            local _, boss = ns.Offers.wing(run)
            if boss and not one.boss then one.place, one.boss = Run.where(run), boss end -- the game may have hidden its name in the newest farm
            one.since = math.min(one.since, run.start) -- a farm of another character may have ended before
            if Run.counts(run) then one.counted[#one.counted + 1] = run end
        end
    end
    for _, one in pairs(by) do
        one.usual, one.few, one.people = Run.typical(one.counted), #one.counted < ENOUGH, 0
        local seen = {}
        for i = 1, one.usual and one.usual.count or 0 do
            local guid = one.counted[i].guid
            if not seen[guid] then seen[guid], one.people = true, one.people + 1 end
        end
    end
    return by
end, true)

function Dungeons.get(key) return key and all()[key] end

-- What its latest farms gave together: { items, sources (both as in Finds.together), priced (one farm had auction prices) }.
Dungeons.gave = Farms.kept(function(key)
    local runs, gave = {}, {}
    for i = 1, math.min(#all()[key].farms, Run.RECENT) do
        runs[i] = all()[key].farms[i]
        gave.priced = gave.priced or Farms.priced(runs[i])
    end
    gave.items, gave.sources = Finds.together(runs)
    return gave
end, true)

-- Is there a line for the farm in progress? Without adding anything up: its card asks after each loot.
function Dungeons.has(run)
    if Run.open(run) then return false end
    local key = Run.spot(run)
    for i = #MurgoldDB.runs, 1, -1 do
        local other = MurgoldDB.runs[i]
        if other.place == run.place and Run.spot(other) == key then return true end
    end
    return false
end

-- In the order of a column: "count", or by gold "ah" or "rate": then those with too few farms come after the others, and those without any amount last, also back to front.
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

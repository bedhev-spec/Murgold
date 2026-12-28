-- The enemies of all farms together: what each gave, how many corpses, where. Nothing is saved: it all comes from the farms.
local _, ns = ...
local Run, Farms, Finds, Recorder, Sources = ns.Run, ns.Farms, ns.Finds, ns.Recorder, ns.Sources
local Enemies = {}
ns.Enemies = Enemies
local kept = Farms.kept

local ENOUGH = 10 -- corpses, before an average says something

local function eachFarm(fn)
    for _, run in ipairs(MurgoldDB.runs) do fn(run) end
    local active = Recorder.current()
    if active then fn(active) end
end

-- By creature id: { npc, vendor, gold (as farms are compared now), looted, each (gold of a corpse, or nil), priced (one farm had that price), places = { { name, gold, a farm there } } }
local all = kept(function()
    local by, kind = {}, Sources.kind()
    eachFarm(function(run)
        local from, priced = Run.totals(run).from, kind == "vendor" or Farms.priced(run)
        for index, source in ipairs(run.from) do
            local part = source.npc and from[index]
            if part then
                local one = by[source.npc] or { npc = source.npc, vendor = 0, gold = 0, looted = 0, places = {}, farm = {} }
                by[source.npc] = one
                one.vendor, one.gold, one.looted, one.priced = one.vendor + part.vendor, one.gold + part[kind], one.looted + source.looted, one.priced or priced
                one.places[run.place], one.farm[run.place] = (one.places[run.place] or 0) + part[kind], run
            end
        end
    end)
    for _, one in pairs(by) do
        one.each = one.looted >= ENOUGH and one.gold / one.looted or nil
        local places = {}
        for name, gold in pairs(one.places) do places[#places + 1] = { name, gold, one.farm[name] } end
        table.sort(places, function(a, b) return a[2] > b[2] or a[2] == b[2] and a[1] < b[1] end)
        one.places = places
    end
    return by
end)

function Enemies.get(npc) return all()[npc] end

-- In the order of a column: "gold", "looted" or "each". What has no number is last, also back to front.
Enemies.list = kept(function(sort, back)
    local list = {}
    for _, one in pairs(all()) do list[#list + 1] = one end
    local function key(one) return (one.priced or sort == "looted") and one[sort] or -1 end
    table.sort(list, function(a, b)
        local one, two = key(a), key(b)
        if one == two then return a.npc < b.npc end
        if back and one ~= -1 and two ~= -1 then one, two = two, one end
        return one > two
    end)
    return list
end)

-- What it gave, the best first: { item (nil for coin), count, ah }.
Enemies.items = kept(function(npc)
    local list, kind = {}, Sources.kind()
    eachFarm(function(run)
        local mine
        for index, source in ipairs(run.from) do if source.npc == npc then mine = index end end
        local part = mine and Run.totals(run).from[mine]
        for index, count in pairs(part and part.gave or {}) do
            if count > 0 then -- 0: it came out of a container
                local vendor, ah = Run.value(run, index, count)
                Finds.add(list, run.items[index], count, kind == "ah" and ah or vendor)
            end
        end
    end)
    table.sort(list, Finds.first)
    return list
end)

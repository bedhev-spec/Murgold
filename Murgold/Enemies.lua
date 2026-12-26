-- The enemies of all farms together: what each gave, how many corpses, where. Nothing is saved: it all comes from the farms.
local _, ns = ...
local Run, Farms, Recorder = ns.Run, ns.Farms, ns.Recorder
local Enemies = {}
ns.Enemies = Enemies

local ENOUGH = 10 -- corpses, before an average says something

local function eachFarm(fn)
    for _, run in ipairs(MurgoldDB.runs) do fn(run) end
    local active = Recorder.current()
    if active then fn(active) end
end

-- fn(of) again only after a change in a farm, or another farm in progress: the window draws every ten seconds, and adding up all farms is the longest work here.
local function kept(fn)
    local version, active, key, value
    return function(of)
        local now = Recorder.current()
        if version ~= Run.version or active ~= now or key ~= of then version, active, key, value = Run.version, now, of, fn(of) end
        return value
    end
end

-- By creature id: { npc, vendor, ah, looted, each (gold of a corpse, or nil), priced (one farm had auction prices), places = { { name, ah } } }
local all = kept(function()
    local by = {}
    eachFarm(function(run)
        local from, priced = Run.totals(run).from, Farms.priced(run)
        for index, source in ipairs(run.from) do
            local part = source.npc and from[index]
            if part then
                local one = by[source.npc] or { npc = source.npc, vendor = 0, ah = 0, looted = 0, places = {} }
                by[source.npc] = one
                one.vendor, one.ah, one.looted, one.priced = one.vendor + part.vendor, one.ah + part.ah, one.looted + source.looted, one.priced or priced
                one.places[run.place] = (one.places[run.place] or 0) + part.ah
            end
        end
    end)
    for _, one in pairs(by) do
        one.each = one.looted >= ENOUGH and one.ah / one.looted or nil
        local places = {}
        for name, ah in pairs(one.places) do places[#places + 1] = { name, ah } end
        table.sort(places, function(a, b) return a[2] > b[2] or a[2] == b[2] and a[1] < b[1] end)
        one.places = places
    end
    return by
end)

function Enemies.get(npc) return all()[npc] end

-- In the order of a column: "ah", "looted" or "each". What has no number is last.
Enemies.list = kept(function(sort)
    local list = {}
    for _, one in pairs(all()) do list[#list + 1] = one end
    local function key(one) return (one.priced or sort == "looted") and one[sort] or -1 end
    table.sort(list, function(a, b)
        local one, two = key(a), key(b)
        if one == two then return a.npc < b.npc end
        return one > two
    end)
    return list
end)

-- What it gave, the best first: { item (nil for coin), count, ah }. The same item of two farms is one line, each at the price of its farm.
Enemies.items = kept(function(npc)
    local by, list = {}, {}
    eachFarm(function(run)
        local mine
        for index, source in ipairs(run.from) do if source.npc == npc then mine = index end end
        local part = mine and Run.totals(run).from[mine]
        for index, count in pairs(part and part.gave or {}) do
            if count > 0 then -- 0: it came out of a container
                local item = run.items[index]
                local key, _, ah = item and item.link or 0, Run.value(run, index, count)
                local one = by[key]
                if not one then
                    one = { item = item, count = 0, ah = 0 }
                    by[key], list[#list + 1] = one, one
                end
                one.count, one.ah = one.count + count, one.ah + ah
            end
        end
    end)
    table.sort(list, function(a, b)
        if a.ah ~= b.ah then return a.ah > b.ah end
        if a.count ~= b.count then return a.count > b.count end
        return (a.item and a.item.link or "") < (b.item and b.item.link or "")
    end)
    return list
end)

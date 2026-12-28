-- The farms as the window asks for them: their numbers, a page of them in order, the newest one.
local _, ns = ...
local Run, Recorder, Sources, Read = ns.Run, ns.Recorder, ns.Sources, ns.Read
local Farms = {}
ns.Farms = Farms

-- fn(of, back) again only after a change in a farm, or another farm in progress: the window draws every ten seconds, and adding up all farms is the longest work here.
-- past: fn reads only finished farms, so the loot of the one in progress changes nothing.
function Farms.kept(fn, past)
    local version, active, key, way, value
    return function(of, back)
        local now = Recorder.current()
        local latest = past and Run.past or Run.version
        if version ~= latest or active ~= now or key ~= of or way ~= back then version, active, key, way, value = latest, now, of, back, fn(of, back) end
        return value
    end
end

-- Was there an addon to tell the prices? In progress, only now counts.
function Farms.priced(run)
    if run.stop then return not run.noAH end
    return Sources.now() ~= nil
end
-- Totals, seconds, auction gold and auction gold per hour. Both last ones may be nil.
function Farms.numbers(run)
    local sum, active, seconds = Run.totals(run), Recorder.current()
    seconds = run == active and seconds or run.seconds
    local ah = Farms.priced(run) and sum.ah or nil
    return sum, seconds, ah, ah and Run.rate(ah, seconds)
end

-- The auction gold in two parts: coins with the gray and white items, then what is green or better, and how many pieces that is.
function Farms.parts(run)
    local base, good, count = 0, 0, 0
    for index, one in pairs(Run.totals(run).items) do
        if index == 0 or Read.common(run.items[index].link) then base = base + one.ah else good, count = good + one.ah, count + one.count end
    end
    return base, good, count
end

-- The farms of a kind ("all", "world", "dungeon") in the order of a column, back to front or not, the farm in progress included.
-- By date nothing is added up: the list only needs the numbers of the rows it shows.
function Farms.list(kind, sort, back)
    local list, key, active = {}, {}, Recorder.current()
    local function add(run)
        if kind ~= "all" and run.kind ~= kind then return end
        list[#list + 1] = run
        if sort == "date" then return end
        local _, _, ah, rate = Farms.numbers(run)
        key[run] = sort == "gold" and ah or sort == "rate" and rate or -1
    end
    for _, run in ipairs(MurgoldDB.runs) do add(run) end
    if active then add(active) end
    -- What has no number is last, both ways; the newest first when equal.
    table.sort(list, function(a, b)
        local one, two = key[a], key[b]
        if back and (sort == "date" or one ~= -1 and two ~= -1 and one ~= two) then a, b, one, two = b, a, two, one end
        if one == two then return a.start > b.start end
        return one > two
    end)
    return list
end

-- The other farms that can be compared with this one, the newest first. None while its wing is not known.
function Farms.others(run)
    local list, spot = {}, Run.spot(run)
    if Run.open(run) then return list end
    for i = #MurgoldDB.runs, 1, -1 do
        local other = MurgoldDB.runs[i]
        if other ~= run and other.place == run.place and Run.spot(other) == spot then list[#list + 1] = other end
    end
    return list
end

function Farms.newest(kind)
    local best = Recorder.current()
    if best and (kind == "all" or best.kind == kind) then return best end
    best = nil
    for _, run in ipairs(MurgoldDB.runs) do if (kind == "all" or run.kind == kind) and (not best or run.start > best.start) then best = run end end
    return best
end

function Farms.delete(run)
    for index, one in ipairs(MurgoldDB.runs) do if one == run then table.remove(MurgoldDB.runs, index) break end end
    Run.changed(run)
end

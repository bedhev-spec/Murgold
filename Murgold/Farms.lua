-- The farms as the window asks for them: their numbers, a page of them in order, the newest one.
local _, ns = ...
local Run, Recorder, Sources, Read, L = ns.Run, ns.Recorder, ns.Sources, ns.Read, ns.L
local Farms = {}
ns.Farms = Farms

-- fn(of, back) again only after a change in a farm, a new name of a creature, another farm in progress, or another kind of price: the window draws every ten seconds, and adding up all farms is the longest work here.
-- past: fn reads only finished farms, so the loot of the one in progress changes nothing.
function Farms.kept(fn, past)
    local version, learned, active, key, way, kind, value
    return function(of, back)
        local now, price = Recorder.current(), Sources.kind()
        local latest = past and Run.past or Run.version
        if version ~= latest or learned ~= Read.learned or active ~= now or key ~= of or way ~= back or kind ~= price then
            local names = Read.learned -- fn may learn one itself: then it runs once more
            version, active, key, way, kind, value = latest, now, of, back, price, fn(of, back)
            learned = names
        end
        return value
    end
end

-- Was there an addon to tell the prices? In progress, only now counts.
function Farms.priced(run)
    if run.stop then return not run.noAH end
    return Sources.kind() == "ah" and not run.noAH
end
-- Totals, seconds, then gold and gold per hour as farms are compared now. Both last ones may be nil.
function Farms.numbers(run)
    local sum, active, seconds = Run.totals(run), Recorder.current()
    seconds = run == active and seconds or run.seconds
    local kind = Sources.kind()
    local gold = (kind == "vendor" or Farms.priced(run)) and sum[kind] or nil
    return sum, seconds, gold, gold and Run.rate(gold, seconds)
end
-- That kind of price in words: alone, and per hour.
function Farms.unit() return Sources.kind() == "ah" and L("AH") or L("Vendor") end
function Farms.perHour() return Sources.kind() == "ah" and L("AH per hour") or L("Vendor per hour") end

-- The gold at a kind of price in two parts: coins with the gray and white items, then what is green or better, and how many pieces that is.
function Farms.parts(run, kind)
    local base, good, count = 0, 0, 0
    for index, one in pairs(Run.totals(run).items) do
        if index == 0 or Read.common(run.items[index].link) then base = base + one[kind] else good, count = good + one[kind], count + one.count end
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
        local _, _, gold, rate = Farms.numbers(run)
        key[run] = sort == "gold" and gold or sort == "rate" and rate or -1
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

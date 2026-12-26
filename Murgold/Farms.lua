-- The farms as the window asks for them: their numbers, a page of them in order, the newest one.
local _, ns = ...
local Run, Recorder = ns.Run, ns.Recorder
local Farms = {}
ns.Farms = Farms

-- Was Auctionator there to tell the prices? In progress, only now counts.
function Farms.priced(run)
    if run.stop then return not run.noAH end
    return Auctionator ~= nil
end
-- Totals, seconds, auction gold and auction gold per hour. Both last ones may be nil.
function Farms.numbers(run)
    local sum, active, seconds = Run.totals(run), Recorder.current()
    seconds = run == active and seconds or run.seconds
    local ah = Farms.priced(run) and sum.ah or nil
    return sum, seconds, ah, ah and Run.rate(ah, seconds)
end

-- The farms of a page ("all", "dungeon", "world") in the order of a column, the farm in progress included.
function Farms.list(page, sort)
    local list, active = {}, Recorder.current()
    local function add(run)
        if page ~= "all" and run.kind ~= page then return end
        local sum, seconds, ah, rate = Farms.numbers(run)
        list[#list + 1] = { run = run, sum = sum, seconds = seconds, ah = ah, rate = rate, date = run.start }
    end
    for _, run in ipairs(MurgoldDB.runs) do add(run) end
    if active then add(active) end
    -- What has no number is last; the newest first when equal.
    table.sort(list, function(a, b)
        local one, two = a[sort] or -1, b[sort] or -1
        return one > two or one == two and a.date > b.date
    end)
    return list
end

function Farms.newest(page)
    local best = Recorder.current()
    if best and (page == "all" or best.kind == page) then return best end
    best = nil
    for _, run in ipairs(MurgoldDB.runs) do if (page == "all" or run.kind == page) and (not best or run.start > best.start) then best = run end end
    return best
end

function Farms.delete(run)
    for index, one in ipairs(MurgoldDB.runs) do if one == run then return table.remove(MurgoldDB.runs, index) end end
end

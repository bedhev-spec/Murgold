-- The route of a farm. No game call here. run.path has one part for each stay on a map: { map, t, x, y, ... } while the farm
-- runs, then { map, points = "t,x,y,..." }: a saved route in text takes a third of the memory. x and y are parts of 10000.
local _, ns = ...
local Path = {}
ns.Path = Path

local STEP = 120 -- smallest move worth a point: 1.2 % of the map, 4 to 12 units when it is drawn
local CELL = 120 -- places closer than this are drawn as one, so hours of turning round in circles add no lines
local JUMP = 600 -- farther than a mount goes between two points: a flight, a portal, a hearthstone
Path.NOWHERE = 0 -- the map of a stay without a place, in a dungeon: what falls there is on no map

-- x and y from 0 to 1. Another map starts another part.
function Path.add(run, t, map, x, y)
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

-- The character is in a dungeon since t. Nothing before the first place.
function Path.leave(run, t)
    local part = run.path[#run.path]
    if part and part.map ~= Path.NOWHERE then run.path[#run.path + 1] = { map = Path.NOWHERE, math.floor(t), 0, 0 } end
end

function Path.pack(run)
    for index, part in ipairs(run.path) do run.path[index] = { map = part.map, points = table.concat(part, ",") } end
end

-- The maps of the route, in the order of the first visit. Second value: the latest one.
function Path.maps(run)
    local list, seen, latest = {}, { [Path.NOWHERE] = true }, nil
    for _, part in ipairs(run.path or {}) do
        if part.map ~= Path.NOWHERE then latest = part.map end
        if not seen[part.map] then list[#list + 1] = part.map end
        seen[part.map] = true
    end
    return list, latest
end

local function each(part, fn)
    if part.points then
        for t, x, y in part.points:gmatch("(%d+),(%-?%d+),(%-?%d+)") do fn(tonumber(x), tonumber(y), tonumber(t)) end
    else
        for i = 1, #part, 3 do fn(part[i + 1], part[i + 2], part[i]) end
    end
end

-- The route on one map: its lines { from, to }, the first place, the last one, and the box around all places, { left, top, right, bottom }. A place is { x, y }.
function Path.lines(run, map)
    local lines, spots, first, last = {}, {}, nil, nil
    local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
    for _, part in ipairs(run.path) do
        local before, px, py
        if part.map == map then
            each(part, function(x, y)
                local key = math.floor(x / CELL) * 1000 + math.floor(y / CELL)
                local spot = spots[key] or { x, y, near = {} }
                spots[key] = spot
                local walked = before and (x - px) ^ 2 + (y - py) ^ 2 <= JUMP ^ 2
                if walked and before ~= spot and not before.near[spot] then
                    before.near[spot], spot.near[before] = true, true
                    lines[#lines + 1] = { before, spot }
                end
                before, px, py = spot, x, y
                first = first or { x, y }
                if x < left then left = x end
                if x > right then right = x end
                if y < top then top = y end
                if y > bottom then bottom = y end
            end)
            if px then last = { px, py } end
        end
    end
    return lines, first, last, { left, top, right, bottom }
end

-- Where the character was: a function that gives the map, x and y at a time; quick when the times rise. Before the first point: that point.
function Path.walk(run)
    local list, at = {}, 1
    for _, part in ipairs(run.path or {}) do each(part, function(x, y, t) list[#list + 1] = { t, part.map, x, y } end) end
    return function(t)
        if list[at] and t < list[at][1] then at = 1 end
        while list[at + 1] and list[at + 1][1] <= t do at = at + 1 end
        if list[at] then return unpack(list[at], 2, 4) end
    end
end

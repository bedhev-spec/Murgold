-- The way of a farm in the open world, over its loot: the zones with their time, and the map of one of them.
local _, ns = ...
local State, Path, MapArt, RouteMap, Text, L = ns.State, ns.Path, ns.MapArt, ns.RouteMap, ns.Text, ns.L
local WIDTH, paint = ns.Blocks.WIDTH, ns.Skin.paint
local WayPage = {}
ns.WayPage = WayPage

-- The zone the player chose in this farm. Else the one where the player is, or the one that lasted longest.
local function chosen(run, maps, latest)
    local best, picked = nil, State.zone and State.zone.run == run and State.zone.map
    for _, map in ipairs(maps) do
        if map == picked then return map end
        if not best or (run.zones[map] or 0) > (run.zones[best] or 0) then best = map end
    end
    return run == State.live and latest or best
end

-- Nothing for a farm without a route, else the y below the map.
function WayPage.draw(c)
    local run, y = State.run, 0
    local maps, latest = Path.maps(run)
    local map = chosen(run, maps, latest)
    if not map then return end
    if #maps > 1 then
        local x = 0
        for _, one in ipairs(maps) do
            local seconds = run.zones[one] or 0
            local label = c:text(MapArt.name(one) .. (seconds >= 30 and paint(" " .. Text.duration(seconds), "muted") or ""), x, y + 10, 13, one == map and "title" or "muted")
            local width = math.ceil(label:GetStringWidth())
            if x > 0 and x + width > WIDTH then
                x, y = 0, y + 19
                label:SetPoint("LEFT", c.frame, "TOPLEFT", x, -y - 10)
            end
            if one == map then c:rect(x, y + 18, width, 1, "mark") end
            c:area(x - 2, y + 1, width + 4, 19, function() State.set("zone", { run = run, map = one }) end)
            x = x + width + 11
        end
        y = y + 26
    end
    local live, last = run == State.live, run.path[#run.path].map -- in a dungeon: none of the maps
    return y + c:take("map", RouteMap.new, 0, y):show(run, map, map == run.path[1].map and L("Start") or L("Entry"), map ~= last and L("Exit") or live and L("Here") or L("End"), live)
end

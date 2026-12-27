-- The third tab of a farm: the route and the time per zone in the open world, the bosses in a dungeon.
local _, ns = ...
local Blocks, State, Farms, Finds, Path, MapArt, RouteMap, Text = ns.Blocks, ns.State, ns.Farms, ns.Finds, ns.Path, ns.MapArt, ns.RouteMap, ns.Text
local WIDTH, money = Blocks.WIDTH, ns.Prices.money
local WayPage = {}
ns.WayPage = WayPage

-- The zone the player chose in this farm. Else the one where the player is, or the one that lasted longest.
local function chosen(run, maps)
    local best, picked = nil, State.zone and State.zone.run == run and State.zone.map
    for _, map in ipairs(maps) do
        if map == picked then return map end
        if not best or (run.zones[map] or 0) > (run.zones[best] or 0) then best = map end
    end
    return run == State.live and #maps > 0 and run.path[#run.path].map or best
end

local function route(c, run)
    local maps, y = Path.maps(run), 0
    local map = chosen(run, maps)
    if #maps > 1 then
        local x = 0
        for _, one in ipairs(maps) do
            local label = c:text(MapArt.name(one), x, y + 10, 13, one == map and "title" or "muted")
            local width = math.ceil(label:GetStringWidth())
            if x > 0 and x + width > WIDTH then
                x, y = 0, y + 19
                label:SetPoint("LEFT", c.frame, "TOPLEFT", x, -y - 10)
            end
            if one == map then c:rect(x, y + 18, width, 1, "mark") end
            c:area(x - 2, y + 1, width + 4, 19, function() State.set("zone", { run = run, map = one }) end)
            x = x + width + 7
        end
        y = y + 26
    end
    if map then
        local live, last = run == State.live, run.path[#run.path].map
        y = y + c:take("map", RouteMap.new, 0, y):show(run, map, map == run.path[1].map and "Départ" or "Entrée", map ~= last and "Sortie" or live and "Ici" or "Fin")
    else
        c:text("Pas de trajet noté.", 0, y + 14, 13, "muted")
        y = y + 24
    end
    c:text("Temps par zone", 0, y + 17, 14, "heading")
    y = y + 30
    local times = {}
    for zone, seconds in pairs(run.zones) do if seconds >= 30 then times[#times + 1] = { zone, seconds } end end
    table.sort(times, function(a, b) return a[2] > b[2] or a[2] == b[2] and a[1] < b[1] end)
    for _, one in ipairs(times) do
        c:text(MapArt.name(one[1]), 0, y + 9, 13, "muted")
        c:text(Text.duration(one[2]), WIDTH, y + 9, 13, "part", "RIGHT")
        y = y + 19
    end
    if #times == 0 then c:text("Moins d'une minute", 0, y + 9, 13, "muted") end
    return y + 19
end

local function bosses(c, run)
    if #run.boss == 0 then c:text("Aucun boss tué.", 0, 14, 13, "muted") end
    local priced = Farms.priced(run)
    for index, boss in ipairs(Finds.bosses(run)) do
        local y = (index - 1) * 28
        c:number(Text.clock(boss.t), 0, y + 14, 14, "muted")
        c:text(boss.name, 60, y + 14, 14, "body", "LEFT", WIDTH - 140)
        c:number(#boss.items > 0 and money(priced and boss.ah or boss.vendor) or "—", WIDTH, y + 14, 14, "text", "RIGHT")
        if #boss.items == 0 then c:area(WIDTH - 70, y + 3, 70, 22, nil, "Aucun butin noté pour ce boss.") end
        c:rect(0, y + 28, WIDTH, 1, "rule", 0)
    end
    return math.max(1, #run.boss) * 28 + 1
end

function WayPage.draw(c) return (State.run.kind == "world" and route or bosses)(c, State.run) end

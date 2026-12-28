-- The best farms of one character since a time.
local _, ns = ...
local Run, Farms, Sources = ns.Run, ns.Farms, ns.Sources
local Best = {}
ns.Best = Best

local ENOUGH = 3 -- farms: one lucky farm does not make a dungeon the best
local LONG = 900 -- seconds: a farm of the open world is judged alone, and five good minutes say nothing

-- The dungeon with the best usual gold per hour: { key, place, grouped, run = the newest one, count, rate, few }, and the best single farm of the
-- open world: { run, rate }. Each may be nil. A dungeon with fewer farms than ENOUGH never comes before one that has them.
-- Of finished farms only: adding them up is long, so it is kept until one of them changes.
local best = Farms.kept(function(guid, from)
    local by, kind, dungeon, world = {}, Sources.kind(), nil, nil
    for i = #MurgoldDB.runs, 1, -1 do
        local run = MurgoldDB.runs[i]
        if run.guid == guid and run.stop >= from and Run.counts(run, kind) then
            if run.kind == "dungeon" then
                local key = Run.spot(run)
                by[key] = by[key] or { key = key, farms = {} }
                table.insert(by[key].farms, run)
            elseif run.seconds >= LONG then
                local rate = Run.rate(Run.totals(run)[kind], run.seconds)
                if not world or rate > world.rate then world = { run = run, rate = rate } end
            end
        end
    end
    for _, one in pairs(by) do
        one.run, one.count, one.few, one.rate = one.farms[1], #one.farms, #one.farms < ENOUGH, Run.typical(one.farms, kind).rate
        local better = not dungeon or dungeon.few and not one.few
        if not better and one.few == dungeon.few then better = one.rate > dungeon.rate or one.rate == dungeon.rate and one.key < dungeon.key end
        if better then dungeon = one end
    end
    if dungeon then -- named as on the page of the dungeons
        local one = ns.Dungeons.get(dungeon.key)
        dungeon.place, dungeon.grouped = one.place, one.grouped
    end
    return { dungeon = dungeon, world = world }
end, true)

local NONE = {}
-- guid: nil while the game hides the character.
function Best.of(guid, from) return guid and best(guid, from) or NONE end

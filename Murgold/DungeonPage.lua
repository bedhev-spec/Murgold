-- The detail of one dungeon: what a farm there usually gives, and the latest ones.
local _, ns = ...
local Blocks, State, Dungeons, Farms, Run, Sources, Text, money = ns.Blocks, ns.State, ns.Dungeons, ns.Farms, ns.Run, ns.Sources, ns.Text, ns.Prices.money
local WIDTH, L, P = ns.Blocks.WIDTH, ns.L, ns.P
local DungeonPage = {}
ns.DungeonPage = DungeonPage

-- Alone or in a group, and how many farms.
function DungeonPage.about(of) return (of.grouped and L("In a group") or L("Solo")) .. " · " .. Text.farms(#of.farms) end

-- What the figures rest on: each line with its tooltip.
local function notes(of)
    local usual, list, left = of.usual, {}, #of.farms - #of.counted
    local function add(text, tip) list[#list + 1] = { text, tip } end
    if usual and of.few then
        add(P(usual.count, "%1 farm: too few to compare.", "%1 farms: too few to compare."))
    elseif usual then
        add(L("Usual amounts, from your last %1 farms.", usual.count), L("Median: as many farms above it as below.\nOne lucky find hardly changes it."))
        add(L("On average %1 / h, lucky finds included.", money(usual.mean)), L("All the gold of these farms divided by all their time."))
    end
    if of.people > 1 then add(L("Farms of %1 characters, mixed.", of.people)) end
    if left > 0 then add(P(left, "%1 farm not counted.", "%1 farms not counted."), Sources.kind() == "ah" and L("Under 5 minutes, or the price addon was not loaded.") or L("Under 5 minutes.")) end
    if not usual then add(Dungeons.need()) end
    return list
end

function DungeonPage.figures(c, y)
    local of, atAH = Dungeons.get(State.place), Sources.kind() == "ah"
    local usual = of.usual
    return Blocks.figures(c, y, {
        { Farms.perHour(), usual and money(usual.rate) or "—", "text", usual and atAH and { L("%1 at vendor"), money(usual.vendor) } or nil },
        { atAH and L("AH per farm") or L("Vendor per farm"), usual and money(usual.gold) or "—", "text", usual and not of.few and { L("%1 usually"), Text.duration(usual.seconds) } or nil },
    })
end

local MOST = 6 -- finds, and who gave them
function DungeonPage.draw(c)
    local of, y = Dungeons.get(State.place), 0
    for _, note in ipairs(notes(of)) do
        c:text(note[1], 0, y + 9, 13, "muted")
        if note[2] then c:area(0, y, WIDTH, 18, nil, note[2]) end
        y = y + 18
    end
    local gave, last, rate, top, kind = Dungeons.gave(State.place), math.min(#of.farms, Run.RECENT), {}, 1, Sources.kind()
    local unit = gave.priced and Farms.unit() or L("Vendor")
    y = Blocks.finds(c, y, L("Best finds here"), unit, gave.items, MOST, L("Nothing found"))
    if #gave.sources > 0 then y = Blocks.title(c, y, L("Best gold sources here"), unit) end
    for i = 1, math.min(#gave.sources, MOST) do y = Blocks.source(c, y, gave.sources[i], gave.sources[1].ah > 0 and gave.sources[i].ah / gave.sources[1].ah or 0) end
    y = Blocks.title(c, y, L("Latest farms"), Farms.perHour())
    for i = 1, last do
        local run = of.farms[i]
        rate[i] = Run.counts(run, kind) and Run.rate(Run.totals(run)[kind], run.seconds) or 0
        top = math.max(top, rate[i])
    end
    for i = 1, last do
        local run = of.farms[i]
        y = Blocks.line(c, y, Text.when(run.start), Text.length(run), Run.counts(run, kind) and money(rate[i]) or "—", rate[i] / top, function() State.set("run", run) end)
    end
    return y - 2
end

-- The detail of one dungeon: what a farm there usually gives, and the latest ones.
local _, ns = ...
local Blocks, State, Dungeons, Farms, Run, Sources, Text, money = ns.Blocks, ns.State, ns.Dungeons, ns.Farms, ns.Run, ns.Sources, ns.Text, ns.Prices.money
local Read, Skin = ns.Read, ns.Skin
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

local BUFFS = 5 -- the lines before "Show more"
-- Which buffs stay out: those with the least difference, faster or slower.
local function least(found)
    local out = {}
    for _ = 1, #found - BUFFS do
        local last
        for _, one in ipairs(found) do
            if not out[one] and (not last or math.abs(one.saved) <= math.abs(last.saved)) then last = one end
        end
        out[last] = true
    end
    return out
end

-- A line for each buff that can be compared, with the tooltip of the spell. Returns the y below.
local function buffs(c, y)
    local found = Dungeons.buffs(State.place)
    if not found then return y end
    c:area(0, y + 10, WIDTH, 24, nil, Blocks.HIDDEN)
    y = Blocks.title(c, y, L("Did a buff make you faster?"), L("Usual time"))
    local whole = State.whole == State.place
    local out = whole and {} or least(found)
    for _, one in ipairs(found) do if not out[one] then
        local item, name, icon = one.item, Read.spell(one.id)
        if item then name, icon = Text.item(item, true), Read.icon(item.link) end
        local saved, with, without = one.saved, one.with, one.without
        c:icon(icon, 0, y + 2, 30, Skin.color.line)
        local label = c:text(saved > 0 and L("%1 min faster", saved) or saved < 0 and L("%1 min slower", -saved) or L("no difference"),
            WIDTH, y + 9, 14, saved > 0 and "up" or saved < 0 and "down" or "muted", "RIGHT")
        c:text(name, 39, y + 9, 13, "body", "LEFT", WIDTH - 47 - math.ceil(label:GetStringWidth()))
        c:text(L("%1 with it (%2) · %3 without (%4)", Text.duration(with.seconds), with.count, Text.duration(without.seconds), without.count), 39, y + 25, 12, "muted", "LEFT", WIDTH - 39)
        c:area(0, y, WIDTH, 37, nil, (item and L("With it: used at least once, also just before the farm.") .. "\n" or "")
            .. L("Gold per hour with it: %1\nWithout it: %2\nOnly a hint: your level and gear\nalso change with time.", money(with.rate), money(without.rate)), item and item.link or "spell:" .. one.id)
        y = y + 38
        c:rect(0, y - 1, WIDTH, 1, "rule")
    end end
    if #found > BUFFS then
        local width = math.ceil(c:text(whole and L("Show less") or L("Show %1 more", #found - BUFFS), 0, y + 11, 12, "body"):GetStringWidth())
        c:glyph("down", width + 6, y + 7, 8, "caption", whole)
        c:area(0, y + 1, width + 18, 20, function() State.unfold(not whole and State.place or nil) end)
        y = y + 22
    end
    if found.more > 0 then
        c:text(P(found.more, "%1 more buff: it takes 3 farms with it and 3 without.", "%1 more buffs: it takes 3 farms with it and 3 without."), 0, y + 11, 12, "muted")
        y = y + 20
    end
    return y
end

local MOST = 6 -- finds, and who gave them
function DungeonPage.draw(c)
    local of, y = Dungeons.get(State.place), 0
    for _, note in ipairs(notes(of)) do
        c:text(note[1], 0, y + 9, 13, "muted")
        if note[2] then c:area(0, y, WIDTH, 18, nil, note[2]) end
        y = y + 18
    end
    y = buffs(c, y)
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
        y = Blocks.line(c, y, Text.when(run.start), Text.length(run), Run.counts(run, kind) and money(rate[i]) or "—", rate[i] / top, function() if State.calm() then State.set("run", run) end end)
    end
    return y - 2
end

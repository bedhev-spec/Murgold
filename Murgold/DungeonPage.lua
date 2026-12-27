-- The detail of one dungeon: what a farm there usually gives, and the latest ones.
local _, ns = ...
local Blocks, State, Dungeons, Run, Text, money = ns.Blocks, ns.State, ns.Dungeons, ns.Run, ns.Text, ns.Prices.money
local WIDTH = ns.Blocks.WIDTH
local DungeonPage = {}
ns.DungeonPage = DungeonPage

local function farms(count) return count .. (count > 1 and " farms" or " farm") end

-- Alone or in a group, and how many farms.
function DungeonPage.about(of) return (of.grouped and "En groupe" or "Seul") .. " · " .. farms(#of.farms) end

-- What the figures rest on: each line with its tooltip.
local function notes(of)
    local usual, list, left = of.usual, {}, #of.farms - #of.counted
    local function add(text, tip) list[#list + 1] = { text, tip } end
    if usual and of.few then
        add(farms(usual.count) .. " : trop peu pour comparer.")
    elseif usual then
        add("D'habitude, sur tes " .. usual.count .. " derniers farms.", "Médiane : autant de farms au-dessus qu'en dessous.\nUn coup de chance ne la change presque pas.")
        add("En moyenne " .. money(usual.mean) .. " / h, coups de chance compris.", "Tout l'or de ces farms divisé par tout leur temps.")
    end
    if of.people > 1 then add("Farms de " .. of.people .. " personnages, mélangés.") end
    if left > 0 then add(farms(left) .. (left > 1 and " non comptés." or " non compté."), "Moins de 5 minutes, ou Auctionator n'était pas chargé.") end
    if not usual then add("Il faut un farm de 5 minutes ou plus, avec Auctionator.") end
    return list
end

-- What is shown large, and small in the card. Only when there are enough farms to compare.
function DungeonPage.graph()
    local of = Dungeons.get(State.place)
    return { name = of.place, about = DungeonPage.about(of), title = "Farm par farm",
        key = Blocks.key({ { "ah", "HV par heure", true }, { "text", "Habituel" } }),
        draw = function(c, x, y, big) return ns.DungeonGraph.draw(c, x, y, of, big) end }
end

function DungeonPage.figures(c, y)
    local usual = Dungeons.get(State.place).usual
    return Blocks.figures(c, y, {
        { "HV par heure", usual and money(usual.rate) or "—", "text", usual and { money(usual.vendor), "via vendeur" } },
        { "HV par farm", usual and money(usual.ah) or "—", "text", usual and { Text.duration(usual.seconds), "d'habitude" } },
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
    if not of.few then y = Blocks.graph(c, y, DungeonPage.graph()) end
    local gave, last, rate, top = Dungeons.gave(State.place), math.min(#of.farms, Run.RECENT), {}, 1
    local unit = gave.priced and "HV" or "Vendeur"
    y = Blocks.finds(c, y, "Meilleures trouvailles ici", unit, gave.items, MOST, "Rien trouvé")
    if #gave.sources > 0 then y = Blocks.title(c, y, "Qui rapporte ici", unit) end
    for i = 1, math.min(#gave.sources, MOST) do y = Blocks.source(c, y, gave.sources[i], gave.sources[1].ah > 0 and gave.sources[i].ah / gave.sources[1].ah or 0) end
    y = Blocks.title(c, y, "Derniers farms", "HV par heure")
    for i = 1, last do
        local run = of.farms[i]
        rate[i] = Run.counts(run) and Run.rate(Run.totals(run).ah, run.seconds) or 0
        top = math.max(top, rate[i])
    end
    for i = 1, last do
        local run = of.farms[i]
        y = Blocks.line(c, y, Text.when(run.start), Text.duration(run.seconds), Run.counts(run) and money(rate[i]) or "—", rate[i] / top, function() State.set("run", run) end)
    end
    return y - 2
end

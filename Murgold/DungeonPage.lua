-- The detail of one dungeon: what a farm there usually gives, and the latest ones.
local _, ns = ...
local Blocks, State, Dungeons, Run, Text, money = ns.Blocks, ns.State, ns.Dungeons, ns.Run, ns.Text, ns.Prices.money
local paint, WIDTH = ns.Skin.paint, ns.Blocks.WIDTH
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

-- What is shown large, and small in the card.
function DungeonPage.graph()
    local of = Dungeons.get(State.place)
    return { name = of.place, about = DungeonPage.about(of), title = "Farm par farm",
        key = Blocks.key({ { "ah", "HV par heure", true }, not of.few and { "text", "Habituel" } or nil }),
        draw = function(c, x, y, big) return ns.DungeonGraph.draw(c, x, y, of, big) end }
end

function DungeonPage.draw(c)
    local of = Dungeons.get(State.place)
    local usual = of.usual
    local y = Blocks.figures(c, {
        { "HV par heure", usual and money(usual.rate) or "—", "text", usual and { money(usual.vendor) .. " " .. paint("via vendeur", "muted") } },
        { "HV par farm", usual and money(usual.ah) or "—", "text", usual and { Text.duration(usual.seconds) .. " " .. paint("d'habitude", "muted") } },
    })
    for _, note in ipairs(notes(of)) do
        c:text(note[1], 0, y + 9, 13, "muted")
        if note[2] then c:area(0, y, WIDTH, 18, nil, note[2]) end
        y = y + 18
    end
    if usual then y = Blocks.graph(c, y, DungeonPage.graph()) end
    c:text("Derniers farms", 0, y + 18, 14, "heading")
    c:text("HV par heure", WIDTH, y + 18, 12, "muted", "RIGHT")
    y = y + 30
    for i = 1, math.min(#of.farms, Run.RECENT) do
        local run = of.farms[i]
        local rate = Run.counts(run) and Run.rate(Run.totals(run).ah, run.seconds)
        Blocks.row(c, y + 9, Text.when(run.start) .. " " .. paint("· " .. Text.duration(run.seconds), "muted"), rate and money(rate) or "—", 13)
        c:area(0, y, WIDTH, 18, function() State.set("run", run) end)
        y = y + 20
    end
    return y - 2
end

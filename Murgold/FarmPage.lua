-- The detail of one farm: summary, loot, its graph.
local _, ns = ...
local Blocks, WayPage, State, Plot, Graph, Farms, Finds, Run, Read, Text, money = ns.Blocks, ns.WayPage, ns.State, ns.Plot, ns.Graph, ns.Farms, ns.Finds, ns.Run, ns.Read, ns.Text, ns.Prices.money
local paint, WIDTH = ns.Skin.paint, ns.Blocks.WIDTH
local FarmPage = {}
ns.FarmPage = FarmPage

local NO_AH = "Auctionator n'était pas chargé : pas de prix HV."

-- Its title, its key and how to draw it, small or large.
function FarmPage.graph()
    local run, _, seconds = State.run, Farms.numbers(State.run)
    local parts = { { "vendor", "Vendeur" } }
    if Farms.priced(run) then table.insert(parts, 1, { "ah", "HV" }) end
    if #run.boss > 0 and not State.big then parts[#parts + 1] = { nil, "Boss", "boss" } end
    return { title = "Or au cours du farm", key = Blocks.key(parts), name = run.place, about = Text.when(run.start) .. " · " .. Text.duration(seconds),
        draw = function(c, x, y, big) return Graph.run(c, x, y, run, seconds, Farms.priced(run), big and Plot.BIG or Plot.SMALL) end }
end

-- Under the numbers: what the auction total does not say by itself.
local function notes(run)
    local missing, chosen = 0, 0
    for _, item in ipairs(run.items) do
        if item.atVendor then chosen = chosen + 1 elseif item.vendor and not item.ah and not item.unsellable then missing = missing + 1 end
    end
    local list = {}
    local function add(count, text) if count > 0 then list[#list + 1] = count .. (count > 1 and " objets " or " objet ") .. text end end
    if Farms.priced(run) then add(missing, "sans prix HV, au prix vendeur") end
    add(chosen, "au prix vendeur, à ta demande")
    return list
end

-- The best first, no more than count.
local function best(list, count)
    table.sort(list, function(a, b) return a.ah > b.ah or a.ah == b.ah and a.name < b.name end)
    for i = #list, count + 1, -1 do list[i] = nil end
    return list
end

function FarmPage.sum(c)
    local run = State.run
    local sum, _, ah, rate = Farms.numbers(run)
    local usual, count = Run.usual(MurgoldDB.runs, run)
    local perHour, why = Blocks.average(rate)
    if not ah then perHour, why = "—", NO_AH end
    local first = { "Or estimé avec HV", ah and money(ah) or "—", "text", { perHour, "par heure", why } }
    if usual then
        first[5] = { money(usual), "habituel ici",
            "Médiane de tes " .. count .. " farms précédents ici, " .. (Run.grouped(run) and "en groupe" or "seul") .. "." }
    end
    local y = Blocks.figures(c, { first, { "Or via vendeur", money(sum.vendor), "text", { money(sum.coin), "en pièces", nil, "dont" } } })
    local about = notes(run)
    for _, text in ipairs(about) do
        c:text(text, 0, y + 9, 13, "muted")
        y = y + 18
    end
    local extra = (usual and 1 or 0) + #about -- lines that take the place of the last enemies
    if run.repair > 0 then
        Blocks.repairs(c, y + 9, run)
        y, extra = y + 18, extra + 1
    end
    y = Blocks.graph(c, y, FarmPage.graph())
    local enemies, taken, mine, rest = {}, {}, ns.Gathered.split(run)
    for item, part in pairs(mine.items) do
        taken[#taken + 1] = { name = item == 0 and paint("Pièces", "coin") or Text.item(run.items[item]) .. " " .. paint("× " .. part.count, "muted"), ah = part.ah }
    end
    for index, part in pairs(rest.from) do
        local from = run.from[index]
        enemies[#enemies + 1] = { name = from.npc and Read.npcName(from.npc) .. " " .. paint("× " .. from.looted, "muted") or "Autre", ah = part.ah,
            click = from.npc and function() State.set("mob", from.npc) end }
    end
    local room = 8 - math.max(0, extra - 2)
    if #taken > 0 then
        if #enemies > 0 then room = room - 2 end -- its title takes the place of two lines
        best(taken, math.max(math.ceil(room / 2), room - #enemies))
        y, room = Blocks.bars(c, y, "Récolte et coffres", money(ah and mine.ah or mine.vendor), taken), room - #taken
        if #enemies == 0 then return y end
        y = y + 4
    end
    return Blocks.bars(c, y, "Ennemis les plus rentables", ah and "HV" or "Vendeur", best(enemies, room))
end

-- Where an item sells best, first. A price far above the usual one of several days: a warning, nobody may pay it.
local function advice(item, count)
    local each, own, ah = count > 1 and " l'unité" or "", item.vendor or 0, Run.auction(item)
    local vendor = "vendeur " .. money(own)
    if not ah then return vendor .. each .. (item.unsellable and "" or item.atVendor and ", HV ignoré" or ", pas de prix HV") end
    if own >= ah then return vendor .. each .. ", mieux qu'à l'HV (" .. money(ah) .. ")" end
    local text = "HV " .. money(ah)
    if (item.age or 0) > 7 then text = text .. each .. paint(", prix de " .. item.age .. " j", "old")
    elseif item.usual and (item.days or 0) >= 3 and item.ah > item.usual * 1.5 and ah >= 1000 then text = text .. paint(", d'habitude " .. money(Run.auction({ ah = item.usual })), "old")
    else text = text .. each end
    return text .. (own > 0 and " · " .. vendor or "")
end

-- The items of one part of the loot, from y. Returns the y below.
local function rows(c, y, part)
    local run, list = State.run, Finds.items(State.run, part)
    for _, one in ipairs(list) do
        local item = one.item
        local click = item and item.ah and function()
            Run.swap(run, item)
            State.changed()
        end
        if item then c:area(0, y, WIDTH, 40, click, click and (item.atVendor and "Compté au prix vendeur. Clique pour revenir au prix HV." or "Clique pour compter cet objet au prix vendeur."), item.link) end
        y = Blocks.item(c, y, one, list[1].ah > 0 and one.ah / list[1].ah or 0, item and advice(item, one.count))
    end
    return y
end

local LINES = 10 -- of enemies and bosses together; a boss is never left out
local function sources(c, y)
    local list, left = Finds.sources(State.run), LINES
    if #list == 0 then return y end
    y = Blocks.title(c, y, "Qui a rapporté", Farms.priced(State.run) and "HV" or "Vendeur")
    for _, one in ipairs(list) do if one.boss then left = left - 1 end end
    for _, one in ipairs(list) do
        if not one.boss then left = left - 1 end
        if one.boss or left >= 0 then y = Blocks.source(c, y, one, list[1].ah > 0 and one.ah / list[1].ah or 0) end
    end
    return y + 4
end

function FarmPage.loot(c)
    local mine, rest = ns.Gathered.split(State.run)
    local y, ah, taken, killed = sources(c, State.run.kind == "world" and WayPage.draw(c) or -4), Farms.priced(State.run), next(mine.items), next(rest.items)
    local function part(y, text, of, alone) return rows(c, Blocks.title(c, y, text, nil, not alone and money(ah and of.ah or of.vendor)), of) end
    if taken then y = part(y, "Récolte et coffres", mine) + 4 end
    if killed then y = part(y, taken and "Ennemis et autres" or "Tout le butin", rest, not taken) end
    if not taken and not killed then
        c:text("Rien pour l'instant", 0, y + 18, 13, "muted")
        y = y + 28
    end
    return y
end

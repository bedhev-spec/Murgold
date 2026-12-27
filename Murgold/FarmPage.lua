-- The detail of one farm: summary, loot, its graph.
local _, ns = ...
local Blocks, State, Plot, Graph, Farms, Run, Read, Text, money = ns.Blocks, ns.State, ns.Plot, ns.Graph, ns.Farms, ns.Run, ns.Read, ns.Text, ns.Prices.money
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

-- The lines of one part of the loot, from y. Returns the y below.
local function rows(c, y, part)
    local run, list = State.run, {}
    for index, one in pairs(part.items) do list[#list + 1] = { index = index, part = one } end
    table.sort(list, function(a, b) return a.part.ah > b.part.ah or a.part.ah == b.part.ah and a.index < b.index end)
    for _, one in ipairs(list) do
        local item, part = run.items[one.index], one.part
        if not item then
            Blocks.row(c, y + 14, paint("Pièces", "coin"), money(part.ah), 14)
            y = y + 29
        else
            Blocks.row(c, y + 14, Text.item(item) .. (part.count > 1 and " × " .. part.count or ""), money(part.ah), 14)
            local price = item.unsellable and "pas de vente HV" or "pas de prix HV"
            if item.ah then
                local text = item.atVendor and "HV ignoré" or "HV " .. money(Run.auction(item))
                if not item.atVendor and (item.age or 0) > 7 then text = text .. paint(", prix de " .. item.age .. " j", "old") end
                price = text
                c:area(0, y, WIDTH, 43, function()
                    Run.swap(run, item)
                    State.changed()
                end, item.atVendor and "Compté au prix vendeur. Clique pour revenir au prix HV." or "Clique pour compter cet objet au prix vendeur.")
            end
            c:text(price .. " · vendeur " .. money(item.vendor or 0), 0, y + 32, 12, "muted")
            y = y + 44
        end
        c:rect(0, y - 1, WIDTH, 1, "rule", 0)
    end
    if #list == 0 then c:text("Rien pour l'instant", 0, 14, 13, "muted") end
    return y
end

function FarmPage.loot(c)
    local mine, rest = ns.Gathered.split(State.run)
    if not next(mine.items) then return rows(c, 0, rest) end
    local ah = Farms.priced(State.run)
    local function titled(y, text, part)
        c:text(text, 0, y + 14, 14, "heading")
        c:number(money(ah and part.ah or part.vendor), WIDTH, y + 14, 14, "part", "RIGHT")
        return rows(c, y + 28, part)
    end
    local y = titled(0, "Récolte et coffres", mine)
    return next(rest.items) and titled(y + 12, "Ennemis et autres", rest) or y
end

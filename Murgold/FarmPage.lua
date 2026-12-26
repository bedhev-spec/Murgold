-- The detail of one farm: summary, loot, its graph.
local _, ns = ...
local Blocks, State, Graph, Farms, Run, Read, Text, money = ns.Blocks, ns.State, ns.Graph, ns.Farms, ns.Run, ns.Read, ns.Text, ns.Prices.money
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
        draw = function(c, x, y, big) return Graph.run(c, x, y, run, seconds, Farms.priced(run), big) end }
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

local KINDS = { gather = "Récolte et coffres", fish = "Pêche", other = "Autre" }
function FarmPage.sum(c)
    local run = State.run
    local sum, _, ah, rate = Farms.numbers(run)
    local usual, count = Run.usual(MurgoldDB.runs, run)
    local perHour, why = Blocks.average(rate)
    if not ah then perHour, why = "—", NO_AH end
    local first = { "Or estimé avec HV", ah and money(ah) or "—", "text", { perHour .. " " .. paint("par heure", "muted"), why } }
    if usual then
        first[5] = { money(usual) .. " " .. paint("habituel ici", "muted"),
            "Médiane de tes " .. count .. " farms précédents ici, " .. (Run.grouped(run) and "en groupe" or "seul") .. "." }
    end
    local y = Blocks.figures(c, { first, { "Or via vendeur", money(sum.vendor), "text", { paint("dont ", "muted") .. money(sum.coin) .. paint(" en pièces", "muted") } } })
    local about = notes(run)
    for _, text in ipairs(about) do
        c:text(text, 0, y + 9, 13, "muted")
        y = y + 18
    end
    y = Blocks.graph(c, y, FarmPage.graph())
    c:text("Ennemis les plus rentables", 0, y + 18, 14, "title")
    c:text(ah and "HV" or "Vendeur", WIDTH, y + 18, 12, "muted", "RIGHT")
    y = y + 30
    local best = {}
    for index, part in pairs(sum.from) do
        local from = run.from[index]
        best[#best + 1] = { name = from.npc and Read.npcName(from.npc) .. " " .. paint("× " .. from.looted, "muted") or KINDS[from.kind] or KINDS.other, ah = part.ah }
    end
    table.sort(best, function(a, b) return a.ah > b.ah or a.ah == b.ah and a.name < b.name end)
    if #best == 0 then c:text("Rien pour l'instant", 0, y + 10, 13, "muted") end
    for i = 1, math.min(#best, usual and #about > 1 and 7 or 8) do
        Blocks.row(c, y + 9, best[i].name, money(best[i].ah), 13, best[1].ah > 0 and best[i].ah / best[1].ah or 0)
        y = y + 20
    end
    return y - 2
end

function FarmPage.loot(c)
    local run, y, list = State.run, 0, {}
    for index, part in pairs(Run.totals(run).items) do
        if part.count > 0 then list[#list + 1] = { index = index, part = part } end -- 0: it came out of a container
    end
    table.sort(list, function(a, b) return a.part.ah > b.part.ah or a.part.ah == b.part.ah and a.index < b.index end)
    for _, one in ipairs(list) do
        local item, part = run.items[one.index], one.part
        if not item then
            Blocks.row(c, y + 14, paint("Pièces", "title"), money(part.ah), 14)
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

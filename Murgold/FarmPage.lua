-- The detail of one farm: summary with its graph, loot.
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

-- Its amounts, and under them what they do not say by themselves.
function FarmPage.figures(c, y)
    local run = State.run
    local sum, _, ah, rate = Farms.numbers(run)
    local usual, count = Run.usual(MurgoldDB.runs, run)
    local perHour, why = Blocks.average(rate)
    if not ah then perHour, why = "—", NO_AH end
    local first, last = { "Or estimé avec HV", ah and money(ah) or "—", "text", { perHour, "par heure", why } }, nil
    for _, other in ipairs(Farms.others(run)) do if other.start < run.start and Run.counts(other) then last = last or other end end
    if usual then
        first[5] = { money(usual), "habituel ici",
            "Médiane de tes " .. count .. " farms précédents ici, " .. (Run.grouped(run) and "en groupe" or "seul") .. "." }
    elseif last then
        first[5] = { money(Run.rate(Run.totals(last).ah, last.seconds)), "/ h la dernière fois" }
    end
    y = Blocks.figures(c, y, { first, { "Or via vendeur", money(sum.vendor), "text", sum.coin > 0 and { money(sum.coin), "en pièces", nil, "dont" } or nil } })
    for _, text in ipairs(notes(run)) do
        c:text(text, 0, y + 9, 13, "muted")
        y = y + 18
    end
    if run.repair > 0 then
        Blocks.repairs(c, y + 9, run, (ah or sum.vendor) - run.repair)
        y = y + 18
    end
    local state, deaths = { run.level and "Niveau " .. run.level }, run.deaths or 0
    if deaths > 0 then state[#state + 1] = deaths .. (deaths > 1 and " morts" or " mort") end
    if #state > 0 then
        c:text(table.concat(state, " · "), 0, y + 9, 13, "muted")
        y = y + 18
    end
    return y
end

local WHO = { gather = "Récolte ou coffre", fish = "Pêche" }
local LEFT = 80 -- where the words of a moment start

-- One moment of the farm, as in Finds.story: when, the picture of the best find, who gave it, what it was, the gold.
local function moment(c, y, one, share)
    local boss, finds = one.boss, {}
    for _, find in ipairs(boss and boss.items or { one }) do if find.item then finds[#finds + 1] = find end end
    local best, from = finds[1], boss and boss.from and State.run.from[next(boss.from)] or one.from or {}
    c:rect(LEFT - 5, y, math.max(1, (WIDTH - LEFT + 5) * share), 31, "ah", 0, .28)
    c:text(Text.duration(one.t), 0, y + 16, 12, "muted")
    local gold, x = c:number(one.ah ~= 0 and money(one.ah) or "—", WIDTH - 5, y + 9, 14, "text", "RIGHT"), LEFT
    if best then Blocks.picture(c, best.item, 44, y, 31) else c:badge(45, y + 2, 28, boss.rare) end
    if boss and best then
        c:badge(x - 2, y - 1, 18, boss.rare)
        x = x + 18
    end
    Blocks.named(c, boss and boss.name or from.npc and Read.npcName(from.npc) or WHO[from.kind] or "Autre", boss and boss.rare and "rare" or nil, x, y + 9, 13, WIDTH - 13 - math.ceil(gold:GetStringWidth()) - x, boss and "title")
    if best then
        local name, count = Blocks.words(best)
        local more = #finds > 1 and "et " .. #finds - 1 .. (#finds > 2 and " autres" or " autre")
        Blocks.named(c, name, count and more and count .. " " .. more or count or more or nil, LEFT, y + 23, 12, WIDTH - 5 - LEFT)
    else
        c:text(one.ah ~= 0 and "Seulement des pièces" or "Pas ouvert, ou rien dessus", LEFT, y + 23, 12, "muted")
    end
    local click = from.npc and function() State.set("mob", from.npc) end
    if click or best then c:area(0, y, WIDTH, 32, click, nil, best and best.item.link) end
    return y + 33
end

-- A farm with a boss or a rare in order of time, with as many other finds as there is room down to low: at least one, or three without a boss. The gold of the lines adds up to the farm.
local function story(c, y, low, bosses)
    local run = State.run
    local list, rest = Finds.story(run, math.max(#run.boss > 0 and 1 or 3, math.min(5, math.floor((low - y - 50) / 33) - #run.boss)), bosses)
    local top = 1
    for _, one in ipairs(list) do top = math.max(top, one.ah) end
    y = Blocks.title(c, y, "Ton farm, dans l'ordre", Farms.priced(run) and "HV" or "Vendeur") - 2
    for _, one in ipairs(list) do y = moment(c, y, one, one.ah / top) end
    if rest > 0 then
        c:text("Pièces et petits objets", LEFT, y + 10, 13, "muted")
        c:number(money(rest), WIDTH - 5, y + 10, 14, "muted", "RIGHT")
        y = y + 18
    end
    return y - 2
end

-- A farm without a boss or a rare: its best finds, three to six, down to low.
local function best(c, y, low)
    local run = State.run
    return Blocks.finds(c, y, "Meilleures trouvailles", Farms.priced(run) and "HV" or "Vendeur", Finds.items(run), math.max(3, math.min(6, math.floor((low - y - 30) / 27))), run.stop and "Rien trouvé")
end

-- The end of the page: this farm among the others of its place, down to low. For the first one an empty place that says what comes.
local function here(c, y, low, others)
    local run = State.run
    y = Blocks.title(c, y, "Tes farms ici" .. (#others > 0 and paint(" · " .. #others + 1, "muted") or ""), #others > 0 and "HV par heure")
    if #others == 0 then
        local height, _, seconds = math.max(64, low - y - 2), Farms.numbers(run)
        c:dashes(0, y, WIDTH, height)
        local open = Run.open(run)
        c:text(open and "Aile encore inconnue" or "Premier farm ici", WIDTH / 2, y + height / 2 - 9, 14, "body", "CENTER")
        c:text(open and "Son dernier boss dira laquelle." or not Run.rate(0, seconds) and "Trop court pour comparer : il faut 5 minutes." or Farms.priced(run) and "Le prochain sera comparé à celui-ci." or "Sans prix HV, il ne sera pas comparé.", WIDTH / 2, y + height / 2 + 11, 13, "muted", "CENTER")
        return y + height
    end
    local list, rate, top = { run }, {}, 1
    for i = 1, math.min(#others, math.max(2, math.floor((low - y) / 20) - 1)) do list[#list + 1] = others[i] end
    table.sort(list, function(a, b) return a.start > b.start end)
    for _, one in ipairs(list) do
        rate[one] = select(4, Farms.numbers(one))
        top = math.max(top, rate[one] or 0)
    end
    for _, one in ipairs(list) do
        local mine, when = one == run, Text.when(one.start)
        local more = " · " .. (mine and "ce farm" or one.guid ~= run.guid and Text.who(one) or Text.length(one)) -- no room for both
        Blocks.row(c, y + 9, mine and paint(when .. more, "title") or when .. paint(more, "muted"), rate[one] and money(rate[one]) or "—", 13, (rate[one] or 0) / top, mine and .55 or .22)
        if not mine then c:area(0, y, WIDTH, 18, function() State.set("run", one) end) end
        y = y + 20
    end
    return y - 2
end

-- room: how high the page is without scrolling.
function FarmPage.sum(c, room)
    local run, others = State.run, Farms.others(State.run)
    local y, below = Blocks.graph(c, 0, FarmPage.graph()), #others > 0 and 34 + 20 * math.min(#others + 1, 3) or 96
    local bosses = Finds.bosses(run)
    return here(c, (#bosses > 0 and story or best)(c, y, room - below, bosses), room, others)
end

-- Where an item sells best, first. A price far above the usual one of several days: a warning, nobody may pay it. No room for the vendor price then.
local function advice(item, count)
    local each, own, ah = count > 1 and " l'unité" or "", item.vendor or 0, Run.auction(item)
    local vendor = "vendeur " .. money(own)
    if not ah then return vendor .. each .. (item.unsellable and "" or item.atVendor and ", HV ignoré" or ", pas de prix HV") end
    if own >= ah then return vendor .. each .. ", mieux qu'à l'HV (" .. money(ah) .. ")" end
    local text = "HV " .. money(ah) .. each
    if (item.age or 0) > 7 then text = text .. paint(", prix de " .. item.age .. " j", "old")
    elseif item.usual and (item.days or 0) >= 3 and item.ah > item.usual * 1.5 and ah >= 1000 then return text .. paint(", d'habitude " .. money(Run.auction({ ah = item.usual })), "old") end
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

local LINES = 10 -- of enemies and bosses together; a boss or a rare is never left out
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

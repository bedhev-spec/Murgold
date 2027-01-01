-- The detail of one farm: summary with its graph, loot.
local _, ns = ...
local Buffs, Used, Skin = ns.Buffs, ns.Used, ns.Skin
local Blocks, WayPage, State, Plot, Graph, Farms, Finds, Run, Read, Text, money = ns.Blocks, ns.WayPage, ns.State, ns.Plot, ns.Graph, ns.Farms, ns.Finds, ns.Run, ns.Read, ns.Text, ns.Prices.money
local paint, Sources, WIDTH, L, P = ns.Skin.paint, ns.Sources, ns.Blocks.WIDTH, ns.L, ns.P
local FarmPage = {}
ns.FarmPage = FarmPage

local NO_AH = L("The price addon was not loaded: no AH prices.")

-- Its title, its key and how to draw it, small or large.
function FarmPage.graph()
    local run, _, seconds = State.run, Farms.numbers(State.run)
    local parts = { { "vendor", L("Vendor") } }
    if Farms.priced(run) then table.insert(parts, 1, { "ah", L("AH") }) end
    return { title = L("Gold during the farm"), key = Blocks.key(parts), name = Text.place(run.place), about = Text.when(run.start) .. " · " .. Text.duration(seconds),
        draw = function(c, x, y, big) return Graph.run(c, x, y, run, seconds, Farms.priced(run), big and Plot.BIG or Plot.SMALL) end }
end

-- Under the numbers: what the auction total does not say by itself.
local function notes(run)
    local missing, chosen = 0, 0
    for _, one in ipairs(Finds.items(run)) do
        local item = one.item or {}
        if item.atVendor then chosen = chosen + 1 elseif item.vendor and not item.ah and not item.unsellable then missing = missing + 1 end
    end
    local list = {}
    if missing > 0 and Farms.priced(run) then list[1] = P(missing, "%1 item without AH price, at vendor price", "%1 items without AH price, at vendor price") end
    if chosen > 0 then list[#list + 1] = P(chosen, "%1 item at vendor price, your choice", "%1 items at vendor price, your choice") end
    return list
end

local SMALL, STEP = 22, 26 -- a small picture, and from one to the next

-- The name of a row of small pictures. Returns where they start: under each other in both rows, after the longer name.
local function row(c, y, name)
    c:text(name, 0, y + 13, 13, "muted")
    return math.ceil(math.max(Plot.width(L("Buffs"), 13, "muted"), Plot.width(L("Consu."), 13, "muted"))) + 8
end

-- The buffs of a finished farm, a picture for each: the tooltip of the game, and below it the part of the farm.
local function buffs(c, y, run)
    local list = run.stop and not MurgoldDB.noBuffs and Buffs.read(run)
    if not list or #list == 0 then return y end
    local x = row(c, y, L("Buffs"))
    c:area(0, y + 2, x - 8, SMALL, nil, Blocks.HIDDEN)
    for i = 1, math.min(#list, Buffs.MOST) do
        local one = list[i]
        local _, icon = Read.spell(one.id)
        c:icon(icon, x, y + 2, SMALL, Skin.color.line)
        c:area(x, y + 2, SMALL, SMALL, nil, L("%1 % of the farm", math.floor(math.min(1, one.t / run.seconds) * 100 + .5)), "spell:" .. one.id)
        x = x + STEP
    end
    return y + 28
end

-- What was used up, a picture with its number for each, the most valuable first, as many as there is room for. At the right what it is worth at the auction house: only told, never taken off the gold.
local function used(c, y, run, width)
    local list = not MurgoldDB.noBuffs and Used.list(run)
    if not list or #list == 0 then return y end
    local sum, count, missing = nil, 0, 0
    for _, one in ipairs(list) do
        count = count + one.count
        if one.worth then sum = (sum or 0) + one.worth else missing = missing + 1 end
    end
    local x = row(c, y, L("Consu."))
    c:area(0, y + 2, x - 8, SMALL, nil, L("Consumables"))
    local right = width - math.ceil(c:number(sum and money(sum) or "—", width, y + 13, 14, "text", "RIGHT"):GetStringWidth()) - 4
    right = right - math.ceil(c:text(L("worth"), right, y + 13, 13, "muted", "RIGHT"):GetStringWidth())
    local tip = { P(count, "%1 consumable used", "%1 consumables used") }
    if missing > 0 then tip[2] = P(missing, "%1 item without AH price", "%1 items without AH price") end
    tip[#tip + 1] = L("Based on the last AH scan.")
    tip[#tip + 1] = L("Never counted in the gold of this farm.")
    c:area(right, y + 2, width - right, SMALL, nil, table.concat(tip, "\n"))
    local room, most = right - 12 - x, #list
    if most * STEP - STEP + SMALL > room then most = math.max(0, math.floor((room - math.ceil(Plot.width("+" .. #list, 13, "muted"))) / STEP)) end
    for i = 1, most do
        local one = list[i]
        local tip = { L("%1 used", one.count) }
        if one.boost and run.stop then tip[2] = L("Its buff: %1 at most", one.boost < 60 and L("%1 s", math.ceil(one.boost)) or Text.duration(math.ceil(one.boost / 60) * 60)) end
        if one.worth then tip[#tip + 1] = L("worth") .. " " .. money(one.worth) end
        c:icon(Read.icon(one.item.link), x, y + 2, SMALL, Skin.color.line)
        if one.count > 1 then c:count(one.count, x + SMALL - 1, y + 1 + SMALL) end
        c:area(x, y + 2, SMALL, SMALL, nil, table.concat(tip, "\n"), one.item.link)
        x = x + STEP
    end
    if most < #list then
        local names = {}
        for i = most + 1, #list do names[#names + 1] = Text.item(list[i].item) .. " × " .. list[i].count end
        c:area(x, y + 2, math.ceil(c:text("+" .. #list - most, x, y + 13, 13, "muted"):GetStringWidth()), SMALL, nil, table.concat(names, "\n"))
    end
    return y + 28
end

-- Its amounts, first the one that farms are compared at, and under them what they do not say by themselves. width: the room for them, less in a frame.
function FarmPage.figures(c, y, width)
    local run, kind = State.run, Sources.kind()
    local sum, _, gold, rate = Farms.numbers(run)
    local usual, count = Run.usual(MurgoldDB.runs, run, kind)
    local perHour, why = Blocks.average(rate)
    if not gold then perHour, why = "—", NO_AH end
    local priced, last = Farms.priced(run), nil
    local ah, vendor = { L("Estimated gold (AH)"), priced and money(sum.ah) or "—", "text" }, { L("Gold at vendor"), money(sum.vendor), "text" }
    local first = kind == "ah" and ah or vendor
    first[4] = { L("%1 per hour"), perHour, why }
    for _, other in ipairs(Farms.others(run)) do if other.start < run.start and Run.counts(other, kind) then last = last or other end end
    if usual then
        first[5] = { L("%1 usual here"), money(usual),
            Run.grouped(run) and L("Median of your %1 previous farms here, in a group.", count) or L("Median of your %1 previous farms here, solo.", count) }
    elseif last then
        first[5] = { L("%1 / h last time"), money(Run.rate(Run.totals(last)[kind], last.seconds)) }
    end
    if sum.coin > 0 then vendor[#vendor + 1] = { L("incl. %1 in coin"), money(sum.coin) } end
    y = Blocks.figures(c, y, { first, first == ah and vendor or priced and ah or nil })
    for _, text in ipairs(notes(run)) do
        c:text(text, 0, y + 9, 13, "muted")
        y = y + 18
    end
    if run.repair > 0 then
        Blocks.repairs(c, y + 9, run, (gold or sum.vendor) - run.repair)
        y = y + 18
    end
    local state, deaths = { run.level and L("Level %1", run.level) }, run.deaths or 0
    if deaths > 0 then state[#state + 1] = P(deaths, "%1 death", "%1 deaths") end
    if #state > 0 then
        c:text(table.concat(state, " · "), 0, y + 9, 13, "muted")
        y = y + 18
    end
    return used(c, buffs(c, y, run), run, width)
end

local WHO = { gather = L("Gathering or chest"), fish = L("Fishing") }
local ART = 46 -- where the picture of a moment starts: 5 px free after "59 min" in the widest font
local LEFT = ART + 36 -- and its words
local RATE = WIDTH - 99 -- where an amount ends that has its gold per hour at its right, or more to the left when that one is long

-- One moment of the farm, as in Finds.story: when, the picture of the best find, who gave it, what it was, the gold.
local function moment(c, y, one, share)
    local boss, finds = one.boss, {}
    for _, find in ipairs(boss and boss.items or { one }) do if find.item then finds[#finds + 1] = find end end
    local best, from = finds[1], boss or one.from or {}
    c:rect(LEFT - 5, y, math.max(1, (WIDTH - LEFT + 5) * share), 31, "ah", 0, .28)
    c:text(Text.duration(one.t, true), 0, y + 16, 12, "muted")
    local gold, x = c:number(one.ah ~= 0 and money(one.ah) or "—", WIDTH - 5, y + 9, 14, "text", "RIGHT"), LEFT
    if best then Blocks.picture(c, best.item, ART, y, 31) else c:badge(ART + 1, y + 2, 28, boss.rare) end
    if boss and best then
        c:badge(x - 2, y, 18, boss.rare)
        x = x + 18
    end
    Blocks.named(c, boss and boss.name or from.npc and Read.npcName(from.npc) or WHO[from.kind] or L("Other"), boss and boss.rare and L("rare") or nil, x, y + 9, 13, WIDTH - 13 - math.ceil(gold:GetStringWidth()) - x, boss and "title")
    if best then
        local name, count = Blocks.words(best)
        local more = #finds > 1 and P(#finds - 1, "and %1 other", "and %1 others")
        Blocks.named(c, name, count and more and count .. " " .. more or count or more or nil, LEFT, y + 23, 12, WIDTH - 5 - LEFT)
    else
        c:text(one.ah ~= 0 and L("Coin only") or L("Not looted, or empty"), LEFT, y + 23, 12, "muted")
    end
    local click = from.npc and function() State.set("mob", from.npc) end
    if click or best then c:area(0, y, WIDTH, 32, click, nil, best and best.item.link) end
    return y + 33
end

-- A farm with a boss or a rare in order of time, with as many other finds as there is room down to low: at least one, or three without a boss. The gold of the lines adds up to the farm.
local function story(c, y, low, bosses)
    local run = State.run
    local list, rest = Finds.story(run, math.max(#run.boss > 0 and 1 or 3, math.min(5, math.floor((low - y - Blocks.TITLE - 20) / 33) - #run.boss)), bosses)
    local top = 1
    for _, one in ipairs(list) do top = math.max(top, one.ah) end
    y = Blocks.title(c, y, L("Your farm, in order"), Farms.priced(run) and L("AH") or L("Vendor"))
    for _, one in ipairs(list) do y = moment(c, y, one, one.ah / top) end
    if rest > 0 then
        c:text(L("Coin and small items"), 0, y + 10, 13, "strong")
        c:number(money(rest), WIDTH - 5, y + 10, 14, "muted", "RIGHT")
        y = y + 18
    end
    return y - 2
end

-- A farm without a boss or a rare: its best finds, three to six, down to low.
local function best(c, y, low)
    local run = State.run
    return Blocks.finds(c, y, L("Best finds"), Farms.priced(run) and L("AH") or L("Vendor"), Finds.items(run), math.max(3, math.min(6, math.floor((low - y - Blocks.TITLE) / 27))), run.stop and L("Nothing found"))
end

-- The end of the page: this farm among the others of its place, down to low. For the first one an empty place that says what comes.
local function here(c, y, low, others)
    local run = State.run
    y = Blocks.title(c, y, L("Your farms here") .. (#others > 0 and paint(" · " .. #others + 1, "muted") or ""), #others > 0 and Farms.perHour())
    if #others == 0 then
        local height, _, seconds, gold = math.max(64, low - y - 2), Farms.numbers(run)
        c:dashes(0, y, WIDTH, height)
        local open = Run.open(run)
        c:text(open and L("Wing not known yet") or L("First farm here"), WIDTH / 2, y + height / 2 - 9, 14, "body", "CENTER")
        c:text(open and L("Its last boss will tell which one.") or not Run.rate(0, seconds) and L("Too short to compare: 5 minutes needed.") or gold and L("The next one will be compared with it.") or L("Without AH prices, it will not be compared."), WIDTH / 2, y + height / 2 + 11, 13, "muted", "CENTER")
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
        local more = " · " .. (mine and L("this farm") or one.guid ~= run.guid and Text.who(one) or Text.length(one)) -- no room for both
        Blocks.row(c, y + 9, mine and paint(when .. more, "title") or when .. paint(more, "muted"), rate[one] and money(rate[one]) or "—", (rate[one] or 0) / top, mine and .55 or .22)
        if not mine then c:area(0, y, WIDTH, 18, function() State.set("run", one) end) end
        y = y + 20
    end
    return y - 2
end

-- What the first amount of the page is made of: a bar in two colours, and a line for each part. Nothing without that amount.
local function parts(c, y)
    local run = State.run
    local _, seconds, gold = Farms.numbers(run)
    if (gold or 0) <= 0 then return y end
    local base, good, count = Farms.parts(run, Sources.kind())
    local cut = good <= 0 and WIDTH or base <= 0 and 0 or math.max(1, math.min(WIDTH - 3, math.floor((WIDTH - 2) * (base / gold) + .5)))
    local gap = cut > 0 and 2 or 0
    c:rect(0, y + 4, cut, 8, "ah", 1)
    c:rect(cut + gap, y + 4, WIDTH - cut - gap, 8, "gain", 1)
    y = y + 16
    local x, list = WIDTH, { { "ah", L("Coins, gray and white"), base }, { "gain", L("Green or better") .. (count > 0 and paint(" × " .. count, "muted") or ""), good } }
    for i, part in ipairs(list) do
        local rate, middle = Run.rate(part[3], seconds), y + 10 + (i - 1) * 19
        if rate then
            local right = WIDTH - math.ceil(c:text(L("/ h"), WIDTH, middle, 13, "muted", "RIGHT"):GetStringWidth()) - 4
            x = math.min(x, RATE, right - math.ceil(c:number(money(rate), right, middle, 14, "body", "RIGHT"):GetStringWidth()) - 8)
        end
    end
    for _, part in ipairs(list) do -- one column, clear of the longest gold per hour
        c:rect(0, y + 5, 9, 9, part[1], 1)
        c:text(part[2], 14, y + 10, 13, "body")
        c:number(money(part[3]), x, y + 10, 14, "text", "RIGHT")
        y = y + 19
    end
    return y
end

-- room: how high the page is without scrolling.
function FarmPage.sum(c, room)
    local run, others = State.run, Farms.others(State.run)
    local y, below = Blocks.graph(c, parts(c, 0), FarmPage.graph()), #others > 0 and Blocks.TITLE + 4 + 20 * math.min(#others + 1, 3) or Blocks.TITLE + 66
    local bosses = Finds.bosses(run)
    return here(c, (#bosses > 0 and story or best)(c, y, room - below, bosses), room, others)
end

-- Where an item sells best, first. A price far above the usual one of several days: a warning, nobody may pay it. No room for the vendor price then.
-- sold: what the player got for it lately says more than both.
local function advice(item, count, sold)
    local own, ah = item.vendor or 0, Run.auction(item)
    local function each(copper) return count > 1 and L("%1 each", money(copper)) or money(copper) end
    if not ah then return L(item.unsellable and "vendor %1" or item.atVendor and "vendor %1, AH ignored" or "vendor %1, no AH price", each(own)) end
    if own >= ah then return L("vendor %1, better than AH (%2)", each(own), money(ah)) end
    local text = L("AH %1", each(ah))
    if sold then
        local real = sold.gold / sold.count
        return text .. " · " .. paint(P(sold.count, "you sold 1 at %2", "you sold %1 at %2", money(real)), real >= ah and "up" or real < ah * .9 and "old" or "muted")
    end
    if (item.age or 0) > 7 then text = text .. paint(", " .. L("price %1 days old", item.age), "old")
    elseif item.usual and (item.days or 0) >= 3 and item.ah > item.usual * 1.5 and ah >= 1000 then return text .. paint(", " .. L("usually %1", money(Run.auction({ ah = item.usual }))), "old") end
    return text .. (own > 0 and " · " .. L("vendor %1", money(own)) or "")
end

-- A click moves the item to its new place in the list: the second click of a double click must not change the one that came under the mouse.
local clicked, at = nil, 0
local function swap(run, item)
    if item ~= clicked and GetTime() - at < .5 then return end
    clicked, at = item, GetTime()
    Run.swap(run, item)
    State.changed()
end

-- The items of one part of the loot, from y. Returns the y below.
local function rows(c, y, part)
    local run, list, sold = State.run, Finds.items(State.run, part), ns.Sales.recent()
    for _, one in ipairs(list) do
        local item = one.item
        local click = item and item.ah and function() swap(run, item) end
        if item then c:area(0, y, WIDTH, 40, click, click and (item.atVendor and L("Counted at vendor price.\nClick to go back to the AH price.") or L("Click to count this item at vendor price.")), item.link).same = item end -- pressed twice quickly: back again
        y = Blocks.item(c, y, one, list[1].ah > 0 and one.ah / list[1].ah or 0, item and advice(item, one.count, sold[Text.item(item, true)]))
    end
    return y
end

local LINES = 10 -- of enemies and bosses together; a boss or a rare is never left out
local function sources(c, y)
    local list, left = Finds.sources(State.run), LINES
    if #list == 0 then return y end
    y = Blocks.title(c, y, L("Where the gold came from"), Farms.priced(State.run) and L("AH") or L("Vendor"))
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
    if taken then y = part(y, L("Gathering and chests"), mine) + 4 end
    if killed then y = part(y, taken and L("Enemies and others") or L("All loot"), rest, not taken) end
    if not taken and not killed then
        c:text(L("Nothing yet"), 0, y + 18, 13, "muted")
        y = y + 28
    end
    return y
end

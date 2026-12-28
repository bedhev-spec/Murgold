-- Sell or disenchant? The tab of a farm, and the page with the chances over the list and the detail. Compare has the rules.
local _, ns = ...
local Blocks, Compare, Plot, Skin, State, Text, L = ns.Blocks, ns.Compare, ns.Plot, ns.Skin, ns.State, ns.Text, ns.L
local WIDTH = Blocks.WIDTH
local ComparePage = {}
ns.ComparePage = ComparePage

-- To the nearest silver: with its copper a guess would look certain.
local function money(copper) return ns.Prices.money(copper < 100 and copper or math.floor(copper / 100 + .5) * 100) end
local function range(side)
    local low, high = money(side[1]), money(side[2])
    return low == high and low or L("%1 to %2", low, high)
end
-- Whole silver too, but not under 10: there the copper is a good part of the price.
local function sale(copper) return copper and copper > 0 and ns.Prices.money(copper < 1000 and copper or copper - copper % 100) or "—" end

-- What it is, before any amount. size: of its text.
local function warning(c, x, y, width, size, text)
    c:rect(x, y, width, 52, "guess", 0, .12)
    c:dashes(x, y, width, 52, "guess")
    c:text("?", x + 21, y + 26, 25, "guess", "CENTER")
    c:text(L("Disenchanting is a bet"), x + 41, y + 17, size + 2, "guess")
    c:text(text, x + 41, y + 36, size, "body")
    return y + 52
end

-- The three amounts of one item: auction house, vendor, and the guess of a disenchant. A dash is never the best one.
local KINDS = { "ah", "vendor", "de" }
local function sides(g, bet) return { sale(g.ah), sale(g.vendor), bet and "~" .. bet or "—" } end
local function isBest(g, i, text) return g.best == KINDS[i] and text ~= "—" end

-- On the page: each ends at its place in ends. The best one is lit: a full block for a sale, dashes for a bet.
local function amounts(c, y, size, ends, g, bet)
    for i, text in ipairs(sides(g, bet)) do
        local best, guess = isBest(g, i, text), i == 3
        local label = c:number(text, ends[i], y, size, not best and "muted" or guess and "guess" or "text", "RIGHT")
        if best then
            local width = math.ceil(label:GetStringWidth()) + 12
            local x = ends[i] + 6 - width
            c:rect(x, y - 11, width, 22, guess and "guess" or "gain", 0, guess and .14 or .55)
            if guess then c:dashes(x, y - 11, width, 22, "guess") end
        end
    end
end

local CARD, BETWEEN = 72, 7 -- an item of the tab, and the room under it
local IN, GAP, APART = 7, 4, 5 -- in a card: from its edges, between two cells, between a word and its amount
local ROOM = WIDTH - 2 * IN - 2 * GAP -- of the three cells together
local function place(label, side, x, y, frame) label:ClearAllPoints(); label:SetPoint(side, frame, "TOPLEFT", x, -y) end

-- A card for each item: its name over three cells. The cells are in line over all cards, so their texts are written first and placed last.
local function cards(c, y, list)
    local words, rows, need = { L("AH"), L("Vendor"), L("Dez.") }, {}, { 0, 0, 0 } -- need: of each column
    for n, one in ipairs(list) do
        local g, top = one.guess, y + (n - 1) * (CARD + BETWEEN)
        local row = { g = g, top = top, texts = sides(g, g.mean and range(g.all)) }
        c:rect(0, top, WIDTH, CARD, "well", -2, .6)
        c:outline(0, top, WIDTH, CARD, "line", -1)
        Blocks.picture(c, one.item, IN, top + 6, 27)
        local name, count = Blocks.words(one)
        Blocks.named(c, name, count, 42, top + 20, 13, WIDTH - 42 - IN)
        for i, text in ipairs(row.texts) do
            local best, guess = isBest(g, i, text), i == 3
            row[i] = { c:text(words[i], 0, top + 52.5, 11, guess and "guess" or best and "text" or "column"),
                c:number(text, 0, top + 52.5, 13, not best and "body" or guess and "guess" or "text", "RIGHT") }
        end
        for i = 1, 3 do need[i] = math.max(need[i], 2 * IN + APART + math.ceil(row[i][1]:GetStringWidth()) + math.ceil(row[i][2]:GetStringWidth())) end
        c:area(0, top, WIDTH, CARD, nil, nil, one.item.link)
        rows[n] = row
    end
    local wide = math.max(ROOM / 3, need[3]) -- the guess: a range may be long, and then the two others give way
    local left = (ROOM - wide) / 2
    -- Still alike unless one of them lacks room that the other can spare: "Händler" is longer than "AH".
    left = math.min(math.max(left, need[1]), math.max(ROOM - wide - need[2], math.min(need[1], left)))
    local widths = { left, ROOM - wide - left, wide }
    local over = (need[1] + need[2] + need[3] - ROOM) / 3 -- all three too long: each gives up as much of its APART
    if over > 0 then widths = { need[1] - over, need[2] - over, need[3] - over } end
    for _, row in ipairs(rows) do
        local x, top = IN, row.top + 40
        for i, text in ipairs(row.texts) do
            local width, best, guess = widths[i], isBest(row.g, i, text), i == 3
            c:rect(x, top, width, 25, "side", -1, .7)
            if best then c:rect(x, top, width, 25, guess and "guess" or "gain", 0, guess and .14 or .55) end
            if best and guess then c:dashes(x, top, width, 25, "guess") end
            place(row[i][1], "LEFT", x + IN, top + 12.5, c.frame)
            place(row[i][2], "RIGHT", x + width - IN, top + 12.5, c.frame)
            x = x + width + GAP
        end
    end
    return y + #list * (CARD + BETWEEN) - BETWEEN + 1
end

local WHY = { open = L("Farm in progress: compare after Stop farm."), old = L("Recorded before this page existed."),
    none = L("No weapon or armor to compare in this farm.") }
function ComparePage.tab(c)
    local list, why = Compare.items(State.run)
    if not list then
        c:text(WHY[why], 0, 18, 13, "muted")
        return 28
    end
    local under = warning(c, 0, 4, WIDTH, 12, L("Not guaranteed: you can get the material worth less."))
    local more = math.ceil(c:text(L("See the chances"), 0, under + 18, 12, "body"):GetStringWidth())
    c:glyph("grow", more + 6, under + 11, 13, "caption")
    c:area(0, under + 6, more + 21, 24, State.compare)
    return cards(c, under + 34, list)
end

-- The page: columns from the left of its lines, which start at LEFT and are WIDE.
local LEFT, WIDE, CHANCES = 20, Plot.BIG.width, 710
local PAGE = { 432, 546, 680 }
local ROW = 50
ComparePage.TOP = 165 -- of the lines
local KEY = Blocks.key({ { "loss", L("less than selling"), true, .8 }, { "gain", L("more"), true } })

function ComparePage.head(c)
    local run = State.run
    local title = c:text(Text.place(run.place), LEFT, 31, 25, "page")
    c:text(L("Sell or disenchant?") .. " · " .. Text.when(run.start), LEFT + 14 + title:GetStringWidth(), 33, 14, "caption")
    warning(c, LEFT, 76, WIDE, 14, L("The result is never guaranteed: you can get the material that is worth less. Never counted in your gold."))
    c:text(L("Item"), LEFT, 150, 13, "column")
    for i, text in ipairs({ L("Auction house"), L("Vendor"), L("Disenchant?") }) do c:text(text, LEFT + PAGE[i], 150, 13, i == 3 and "guess" or "column", "RIGHT") end
    KEY(c, LEFT + WIDE, 150)
end

-- How often it brings less than a sale and how often more, as one bar with the amounts.
local function chances(c, y, g)
    local width, x = WIDE - CHANCES, CHANCES
    local less = width * (100 - g.odds) / 100
    if less > 0 then c:rect(x, y - 13, less - 1, 8, "loss", 0, .8) end
    c:rect(x + less, y - 13, width - less, 8, "gain", 0)
    if g.sure then return c:text(L("Should give one shard, about %1", money(g.mean)), x, y + 6, 12, "body") end
    if less > 0 then c:text(Skin.paint(L("%1%", 100 - g.odds), "down") .. "  " .. range(g.less), x, y + 6, 12, "body") end
    c:text(Skin.paint(L("%1%", g.odds), "up") .. "  " .. range(g.more), x + width, y + 6, 12, "body", "RIGHT")
end

local NOTES = { unknown = L("Its chances are not known"), price = L("A material has no AH price"), close = L("Too close to risk it"), bound = L("Bound, and this character has no Enchanting"), unsure = L("An epic may not give its crystal") }
-- The lines, in a part that scrolls. Returns how high they are.
function ComparePage.rows(c, list)
    local y = 0
    for _, one in ipairs(list) do
        local g, middle = one.guess, y + ROW / 2
        c:rect(0, y, WIDE, 1, "rule")
        Blocks.picture(c, one.item, 0, middle - 16, 32)
        local name, count = Blocks.words(one)
        Blocks.named(c, name, count, 43, middle, 14, 300)
        amounts(c, middle, 14, PAGE, g, g.mean and money(g.mean))
        if g.best == "de" then chances(c, middle, g) elseif g.note then c:text(NOTES[g.note], CHANCES, middle, 13, "muted") end
        c:area(0, y, WIDE, ROW, nil, nil, one.item.link)
        y = y + ROW
    end
    c:rect(0, y, WIDE, 1, "rule")
    return y + 1
end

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

-- The chances come from Auctionator only, whatever addon tells the prices: says so in place of text when it is not there and could not tell any.
local function about(list, text)
    if not State.run.source or ns.Sources.hasChances() then return text end
    for _, one in ipairs(list) do if one.guess.note ~= "unknown" then return text end end
    return L("No chances known: they come from Auctionator.")
end

-- The three amounts of one item, each ending at its place in ends. The best one is lit: a full block for a sale, dashes for a bet.
local KINDS = { "ah", "vendor", "de" }
local function amounts(c, y, size, ends, g, bet)
    for i, text in ipairs({ sale(g.ah), sale(g.vendor), bet and "~" .. bet or "—" }) do
        local best, guess = g.best == KINDS[i] and text ~= "—", i == 3
        local label = c:number(text, ends[i], y, size, not best and "muted" or guess and "guess" or "text", "RIGHT")
        if best then
            local width = math.ceil(label:GetStringWidth()) + 12
            local x = ends[i] + 6 - width
            c:rect(x, y - 11, width, 22, guess and "guess" or "gain", 0, guess and .14 or .55)
            if guess then c:dashes(x, y - 11, width, 22, "guess") end
        end
    end
end

local WHY = { open = L("Farm in progress: compare after Stop farm."), old = L("Recorded before this page existed."),
    noAH = L("The price addon was not loaded: no AH prices."), none = L("No weapon or armor to compare in this farm.") }
local TAB = { 160, 250, WIDTH - 6 }
function ComparePage.tab(c)
    local list, why = Compare.items(State.run)
    if not list then
        c:text(WHY[why], 0, 18, 13, "muted")
        return 28
    end
    local y = warning(c, 0, 4, WIDTH, 12, about(list, L("Not guaranteed: you can get the material worth less."))) + 18
    local more = math.ceil(c:text(L("See the chances"), 0, y, 12, "body"):GetStringWidth())
    c:glyph("grow", more + 6, y - 7, 13, "caption")
    c:area(0, y - 12, more + 21, 24, State.compare)
    for i, text in ipairs({ L("AH"), L("Vendor"), L("Disenchant?") }) do c:text(text, TAB[i], y, 12, i == 3 and "guess" or "column", "RIGHT") end
    y = y + 12
    for _, one in ipairs(list) do
        local g = one.guess
        c:rect(0, y, WIDTH, 1, "rule")
        Blocks.picture(c, one.item, 0, y + 9, 31)
        local name, count = Blocks.words(one)
        Blocks.named(c, name, count, 41, y + 13, 13, WIDTH - 41)
        amounts(c, y + 35, 13, TAB, g, g.mean and range(g.all))
        c:area(0, y, WIDTH, 50, nil, nil, one.item.link)
        y = y + 50
    end
    return y
end

-- The page: columns from the left of its lines, which start at LEFT and are WIDE.
local LEFT, WIDE, CHANCES = 20, Plot.BIG.width, 710
local PAGE = { 432, 546, 680 }
local ROW = 50
ComparePage.TOP = 165 -- of the lines
local KEY = Blocks.key({ { "loss", L("less than selling"), true, .8 }, { "gain", L("more"), true } })

-- list: of Compare.items.
function ComparePage.head(c, list)
    local run = State.run
    local title = c:text(Text.place(run.place), LEFT, 31, 25, "page")
    c:text(L("Sell or disenchant?") .. " · " .. Text.when(run.start), LEFT + 14 + title:GetStringWidth(), 33, 14, "caption")
    warning(c, LEFT, 76, WIDE, 14, about(list, L("The result is never guaranteed: you can get the material that is worth less. Never counted in your gold.")))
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

local NOTES = { unknown = L("Its chances are not known"), price = L("A material has no AH price"), close = L("Too close to risk it"), bound = L("Bound, and this character has no Enchanting") }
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

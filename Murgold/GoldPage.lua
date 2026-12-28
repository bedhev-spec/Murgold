-- The page of the character that is played: what it owns, where its gold comes from and goes, its best farms, and its gold over time.
local _, ns = ...
local Skin, Canvas, Graph, Blocks, State, Purse, History, Best, MapArt, PlaceArt, Text = ns.Skin, ns.Canvas, ns.Graph, ns.Blocks, ns.State, ns.Purse, ns.History, ns.Best, ns.MapArt, ns.PlaceArt, ns.Text
local money, signed, L = ns.Prices.money, ns.Prices.signed, ns.L
local GoldPage = {}
ns.GoldPage = GoldPage

local LEFT, GAP, WIDTH = 14, 12, 686 + Skin.SIDE - 28
local CARD = math.floor((WIDTH - 2 * GAP) / 3) -- three side by side
local INSIDE = CARD - 24 -- of what is in one
local RIGHT = LEFT + WIDTH
local STATEMENT, REASONS, CHART = 74, 150, 398 -- where each line of cards begins
local ROWS, ROW = 192, 33 -- room for the reasons of a side, and the most that one takes
local CELL = 91 -- height of a best farm
local SIZE = { width = WIDTH - 28, left = 0, right = 0, bottom = 22, marks = 4, font = 12, height = 164, still = true, ground = "well", wash = .1 }

local ICONS = "Interface\\Icons\\"
local PICTURES = {
    auction = "INV_Hammer_20", merchant = "INV_Misc_Bag_10", loot = "INV_Misc_Coin_01", quest = "INV_Misc_Note_01", mail = "INV_Letter_15", trade = "INV_Misc_Gift_01", trainer = "INV_Misc_Book_09",
    repair = "INV_Misc_Gear_01", flight = "Ability_Mount_Wyvern_01", other = "INV_Misc_Coin_17", gap = "INV_Misc_QuestionMark",
}

local page, canvas
local bars = false -- the graph: earned and spent, in place of the gold

-- The period the player chose; an unknown one, from another version, is the first choice.
local function period()
    for _, one in ipairs(History.PERIODS) do if one[1] == MurgoldDB.period then return one[1] end end
    return "month"
end

local function choose(change)
    return function()
        change()
        State.changed()
    end
end

local function heading(c, x, y, text, more)
    c:text(text, x + 14, y + 19, 15, "heading")
    if more then c:text(more, x + CARD - 14, y + 20, 12, "muted", "RIGHT") end
end

-- What it had, earned, spent, and has now. known: the game told the gold.
local function statement(c, of, known)
    local y, high, wide = STATEMENT, 64, WIDTH - CARD - GAP
    local net, up, down = known and of.close - of.open, Purse.sum(of.earned), Purse.sum(of.spent)
    Skin.art.box(c, LEFT, y, wide, high)
    for i, one in ipairs({ { L("On %1", (date("%Y", of.from) == date("%Y") and Text.day or Text.date)(of.from)), known and money(of.open) }, { L("Earned"), signed(up), "up" }, { L("Spent"), down > 0 and signed(-down) or money(0), "down" } }) do
        local x = LEFT + (i - 1) * wide / 3
        if i > 1 then c:rect(x, y + 12, 1, high - 24, "line", -3) end
        c:text(one[1], x + 16, y + 18, 13, "caption")
        c:number(one[2] or "—", x + 16, y + 42, 21, one[3] or "text")
    end
    local x = RIGHT - CARD
    Skin.art.box(c, x, y, CARD, high)
    c:rect(x, y, CARD, high, "rich", -5, .13)
    c:outline(x, y, CARD, high, "rich", -3, .75)
    c:icon(ICONS .. "INV_Misc_Coin_17", x + 13, y + 13, 38, Skin.color.line)
    c:text(L("Gold now"), x + 64, y + 17, 13, "caption")
    c:number(known and money(of.close) or "—", x + 64, y + 42, 28, "text")
    c:text(L("Result"), x + CARD - 14, y + 17, 13, "caption", "RIGHT")
    c:number(known and signed(net) or "—", x + CARD - 14, y + 42, 18, known and (net < 0 and "down" or "up") or "text", "RIGHT")
end

-- One side of the reasons. rows: as in Purse.rows. top: the largest amount of both sides, so a longer bar is always more gold. step: of a row.
local function reasons(c, x, title, rows, total, tint, top, step)
    Skin.art.box(c, x, REASONS, CARD, 236)
    heading(c, x, REASONS, title)
    local y, high = REASONS + 40, step - 5
    if #rows == 0 then c:text(L("Nothing"), x + 14, y + 10, 13, "muted") end
    for _, one in ipairs(rows) do
        local share, middle, at, wide = one.copper / total, y + high / 2, x + 18 + high, INSIDE - high - 6
        c:rect(at, y, wide, high, "well", -2)
        c:rect(at, y, math.max(3, wide * one.copper / top), high, one.quiet and "muted" or tint, 0, one.quiet and .25 or .4)
        c:icon(ICONS .. PICTURES[one.reason], x + 12, y, high, Skin.color.line)
        c:text(one.name, at + 8, middle, step > 28 and 14 or 13, "text")
        c:text(L("%1%", share < .01 and "< 1" or math.floor(share * 100 + .5)), at + wide - 6, middle, 12, "body", "RIGHT")
        c:number(money(one.copper), at + wide - 50, middle, 14, "text", "RIGHT")
        if one.quiet then c:area(x + 12, y, INSIDE, high, nil, L("Gold that changed while Murgold was off, or in a deleted session.")) end
        y = y + step
    end
end

local function newPicture(frame)
    local picture = frame:CreateTexture(nil, "ARTWORK", nil, -1)
    picture:SetVertexColor(.85, .85, .85)
    return picture
end
local function newShade(frame)
    local shade, c = frame:CreateTexture(nil, "ARTWORK", nil, 2), Skin.color.well
    shade:SetColorTexture(1, 1, 1)
    shade:SetGradient("HORIZONTAL", CreateColor(c[1], c[2], c[3], 1), CreateColor(c[1], c[2], c[3], .3))
    return shade
end
local tiles, zone = {}, nil -- of the map that is painted
local function newTile()
    local tile = page:CreateTexture(nil, "ARTWORK")
    tile:SetVertexColor(.7, .7, .7)
    return tile
end

-- The place of a farm behind its cell: the picture of the dungeon, or the middle of the map of the zone. Both are higher than the cell. Returns if there is one.
local function dungeon(c, x, y, run)
    local file = run and PlaceArt.file(run)
    if not file then return end
    local picture, part = c:take("picture", newPicture, x, y), 2 * CELL / INSIDE -- it is twice as wide as high
    local top = (1 - part) * .35
    picture:SetSize(INSIDE, CELL)
    picture:SetTexture(file)
    picture:SetTexCoord(0, 1, top, top + part)
    return true
end
local function map(x, y, run)
    local id = run and PlaceArt.zone(run)
    local key = id and MapArt.key(id) or ""
    if zone and zone.key == key then return zone.found end
    zone = { key = key } -- first: an error is told once
    local part = CELL / INSIDE * 1.5 -- the maps are 3 by 2
    for _, tile in ipairs(tiles) do tile:Hide() end -- an error must not leave the map of another zone
    local found = MapArt.paint(page, tiles, id, x, y, INSIDE, -1, newTile, { 0, (1 - part) / 2, 1, part }, "ARTWORK") ~= nil
    zone.found = found
    if id and not found then zone = nil end -- the client may have it later
    return found
end

-- One of the best farms, or why there is none. drawn: there is a picture behind it.
local function cell(c, y, title, one, none, drawn)
    local x = RIGHT - CARD + 12
    c:rect(x, y, INSIDE, CELL, "well", -2)
    c:text(title, x + 12, y + 17, 13, "caption")
    if not one then return c:text(none, x + 12, y + 50, 13, "muted", "LEFT", INSIDE - 24) end
    if drawn then c:take("shade", newShade, x, y):SetSize(INSIDE, CELL) end
    c:outline(x, y, INSIDE, CELL, "rich", 3, .6)
    local gold = c:number(money(one.rate), x + INSIDE - 12, y + 42, 18, "text", "RIGHT")
    c:text(one.name, x + 12, y + 42, 17, "name", "LEFT", INSIDE - 36 - math.ceil(gold:GetStringWidth()))
    c:text(one.about, x + 12, y + 68, 13, "body")
    c:text(L("AH per hour") .. "  ›", x + INSIDE - 12, y + 68, 12, "body", "RIGHT")
    c:area(x, y, INSIDE, CELL, one.click, one.tip)
end

local function farms(c, guid, from)
    local x, y, found = RIGHT - CARD, REASONS, Best.of(guid, from)
    Skin.art.box(c, x, y, CARD, 236)
    heading(c, x, y, L("Best farms"), L("estimated at AH prices"))
    local one, run = found.dungeon, found.world and found.world.run
    cell(c, y + 41, L("Best dungeon"), one and { rate = one.rate, name = one.place, click = function() State.set("place", one.key) end,
        about = (one.grouped and L("In a group") or L("Solo")) .. " · " .. Text.farms(one.count) .. (one.few and " · " .. L("too few to say") or ""),
        tip = L("This character, over this period. The page of the dungeon counts all your characters, and its latest farms.") }, guid and L("No dungeon farm in this period.") or "—", dungeon(c, x + 12, y + 41, one and one.run))
    cell(c, y + 138, L("Best single farm in the open world"), run and { rate = found.world.rate, name = Text.place(run.place), about = Text.day(run.start) .. " · " .. Text.duration(run.seconds),
        click = function() State.farm(run) end }, guid and L("No farm of 15 minutes or more in this period.") or "—", map(x + 12, y + 138, run))
end

local function graph(c, of, known, hidden)
    local y, right = CHART, RIGHT - 14
    Skin.art.box(c, LEFT, y, WIDTH, 204)
    Blocks.choices(c, LEFT + 12, y + 20, { { L("Gold over time"), not bars, choose(function() bars = false end) }, { L("Earned and spent"), bars, choose(function() bars = true end) } })
    if hidden then c:text(L("The game hides this character here: only this session is counted."), right, y + 20, 12, "caption", "RIGHT")
    elseif bars then Blocks.key({ { "gain", L("Earned"), true }, { "loss", L("Spent"), true }, { "text", L("Result") } })(c, right, y + 20)
    else c:text(of.whole and L("Recorded since %1", Text.date(of.from)) or L("%1 to today", Text.date(of.from)), right, y + 20, 12, "muted", "RIGHT") end
    if bars then return Graph.bars(c, LEFT + 14, y + 34, of, SIZE) end
    if known then return Graph.gold(c, LEFT + 14, y + 34, of, SIZE) end
    c:text(L("The game has not shown your gold yet."), LEFT + WIDTH / 2, y + 100, 13, "muted", "CENTER")
end

local function paint(c)
    local ses = Purse.current()
    if not ses then return c:text(L("The game has not shown your gold yet."), LEFT + 6, 31, 13, "muted") end
    local span, list = period(), {}
    local of, known = History.of(ses, span), ses.to ~= nil
    for i, one in ipairs(History.PERIODS) do list[i] = { one[2], one[1] == span, choose(function() MurgoldDB.period = one[1] end) } end
    Blocks.choices(c, RIGHT, 31, list, true)
    local x = LEFT + 6 + math.ceil(c:text(Text.who(ses), LEFT + 6, 31, 25, "page"):GetStringWidth()) + 16
    c:glyph("ring", x, 23, 16, "record")
    c:glyph("dot", x + 4, 27, 8, "record")
    c:text(L("Session in progress · %1", Text.duration(Purse.length(ses))), x + 24, 32, 13, "caption")
    statement(c, of, known)
    local came, went, top = Purse.rows(of.earned, 1), Purse.rows(of.spent, 2), 1
    for _, side in ipairs({ came, went }) do for _, one in ipairs(side) do top = math.max(top, one.copper) end end
    local step = math.min(ROW, math.floor(ROWS / math.max(#came, #went, 1)))
    reasons(c, LEFT, L("Where it comes from"), came, Purse.sum(of.earned), "gain", top, step)
    reasons(c, LEFT + CARD + GAP, L("Where it goes"), went, Purse.sum(of.spent), "loss", top, step)
    ns.Skin.try(farms, c, ses.guid, History.since(span) - 43200) -- also farms older than the first session. A damaged one must not keep the graph away
    graph(c, of, known, not ses.guid)
end

function GoldPage.build(frame) page, canvas = frame, Canvas.new(frame) end
function GoldPage.draw()
    local on = State.page == "gold"
    page:SetShown(on)
    if on then canvas:draw(paint) end
end

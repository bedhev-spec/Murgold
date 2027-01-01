-- The page of the character that is played: what it owns, where its gold comes from and goes, its best farms, and its gold over time.
local _, ns = ...
local Skin, Canvas, Graph, Blocks, State, Purse, History, Farms, Best, PlaceArt, Text = ns.Skin, ns.Canvas, ns.Graph, ns.Blocks, ns.State, ns.Purse, ns.History, ns.Farms, ns.Best, ns.PlaceArt, ns.Text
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
local OWNED, FIRST, PART = 260, 156, 162 -- statement: the frame of the gold of now; in the other one, where the first amount begins and how wide each is
local SIZE = { width = WIDTH - 28, left = 0, right = 0, bottom = 22, marks = 4, font = 12, height = 164, still = true, ground = "well", wash = .1 }

local ICONS = "Interface\\Icons\\"
local PICTURES = {
    auction = "INV_Hammer_20", merchant = "INV_Misc_Bag_10", loot = "INV_Misc_Coin_01", quest = "INV_Misc_Note_01", mail = "INV_Letter_15", trade = "INV_Misc_Gift_01", trainer = "INV_Misc_Book_09",
    repair = "INV_Misc_Gear_01", flight = "Ability_Mount_Wyvern_01", other = "INV_Misc_Coin_17", gap = "INV_Misc_QuestionMark",
}

local page, canvas, periods -- periods: the list of them, over the page
local bars = false -- the graph: earned and spent, in place of the gold

-- The period the player chose; an unknown one, from another version, is the month.
local function period()
    for _, one in ipairs(History.PERIODS) do if one[1] == MurgoldDB.period then return one[1] end end
    return "month"
end

local function choose(change)
    return function()
        change()
        State.set("page", "gold")
    end
end

local function heading(c, x, y, text, more)
    c:text(text, x + 14, y + 19, 15, "heading")
    if more then c:text(more, x + CARD - 14, y + 20, 12, "muted", "RIGHT") end
end

-- The period, the gold at its start, earned, spent and their result; then the gold of now, whatever the period. known: the game told the gold.
local function statement(c, of, known, span)
    local y, high = STATEMENT, 64
    local up, down = Purse.sum(of.earned), Purse.sum(of.spent)
    local net = up - down
    local function tint(copper) return copper > 0 and "up" or copper < 0 and "down" or "text" end
    Skin.art.box(c, LEFT, y, WIDTH - OWNED - GAP, high)
    c:text(ns.Periods.name(span), LEFT + 14, y + 21, 17, "name")
    c:text(span == "today" and Text.date(of.from) or L("Since %1", Text.date(of.from)), LEFT + 14, y + 44, 11, "caption")
    local amounts, widest = {}, 0
    for i, one in ipairs({ { L("Gold at the start"), known and money(of.open, net) or "—", "text" }, { L("Earned"), signed(up, net), tint(up) },
        { L("Spent"), signed(-down, net), tint(-down) }, { L("Result"), signed(net), tint(net) } }) do
        local x = LEFT + FIRST + (i - 1) * PART
        c:rect(x, y + 12, 1, high - 24, "line", -3)
        c:text(one[1], x + 14, y + 18, 13, "caption")
        amounts[i] = { c:number(one[2], x + 14, y + 42, 21, one[3]), one[3] }
        widest = math.max(widest, amounts[i][1]:GetStringWidth())
    end
    if widest > PART - 17 then for _, one in ipairs(amounts) do Skin.dress(one[1], 17, one[2]) end end -- all at one size
    local x = RIGHT - OWNED
    Skin.art.box(c, x, y, OWNED, high)
    c:rect(x, y, OWNED, high, "rich", -5, .13)
    c:outline(x, y, OWNED, high, "rich", -3, .75)
    c:icon(ICONS .. "INV_Misc_Coin_17", x + 13, y + 13, 38, Skin.color.line)
    c:text(L("Gold now"), x + 64, y + 17, 13, "caption")
    local now = c:number(known and money(of.close, net) or "—", x + 64, y + 42, 28, "text")
    for _, size in ipairs({ 26, 21 }) do if now:GetStringWidth() > OWNED - 78 then Skin.dress(now, size, "text") end end -- sizes of Modern.fonts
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
        c:text(one.name, at + 8 + Skin.art.lead(one.name), middle, step > 28 and 14 or 13, "text")
        c:text(L("%1%", share < .01 and "< 1" or math.floor(share * 100 + .5)), at + wide - 6, middle, 12, "body", "RIGHT")
        c:number(money(one.copper), at + wide - 50, middle, 14, "text", "RIGHT")
        if one.quiet then c:area(x + 12, y, INSIDE, high, nil, L("Gold that changed while Murgold was off,\nor in a deleted session.")) end
        y = y + step
    end
end

local dungeon, world = PlaceArt.strip(INSIDE, CELL), PlaceArt.strip(INSIDE, CELL) -- behind the two best farms

-- One of the best farms, or why there is none.
local function cell(c, y, title, one, none)
    local x = RIGHT - CARD + 12
    c:rect(x, y, INSIDE, CELL, "well", -2)
    c:text(title, x + 12, y + 17, 13, "caption")
    if not one then
        c:text(none, x + 12, y + 45, 13, "muted", "LEFT", INSIDE - 24)
        if none ~= "—" and ns.Sources.kind() == "ah" then c:text(L("Only farms with AH prices count."), x + 12, y + 66, 13, "muted", "LEFT", INSIDE - 24) end
        return
    end
    c:outline(x, y, INSIDE, CELL, "rich", 3, .6)
    local gold = c:number(money(one.rate), x + INSIDE - 12, y + 42, 18, "text", "RIGHT")
    c:text(one.name, x + 12, y + 42, 17, "name", "LEFT", INSIDE - 36 - math.ceil(gold:GetStringWidth()))
    local unit = c:text(Farms.perHour() .. "  ›", x + INSIDE - 12, y + 68, 12, "body", "RIGHT")
    c:text(one.about, x + 12, y + 68, 13, "body", "LEFT", INSIDE - 36 - math.ceil(unit:GetStringWidth()))
    c:area(x, y, INSIDE, CELL, function() if State.calm() then one.click() end end, one.tip)
end

local function farms(c, guid, from)
    local x, y, found = RIGHT - CARD, REASONS, Best.of(guid, from)
    Skin.art.box(c, x, y, CARD, 236)
    heading(c, x, y, L("Best farms"), ns.Sources.kind() == "ah" and L("estimated at AH prices") or L("at vendor prices"))
    local one, run = found.dungeon, found.world and found.world.run
    dungeon(c, x + 12, y + 41, one and one.run)
    world(c, x + 12, y + 138, run)
    cell(c, y + 41, L("Best dungeon"), one and { rate = one.rate, name = one.place, click = function() State.set("place", one.key) end,
        about = (one.grouped and L("In a group") or L("Solo")) .. " · " .. (one.few and L("too few farms") or Text.farms(one.count)),
        tip = L("This character, over this period.\nThe page of the dungeon counts all your characters,\nand its latest farms.") }, guid and L("No farm of 5+ minutes in this period.") or "—")
    cell(c, y + 138, L("Best single farm in the open world"), run and { rate = found.world.rate, name = Text.place(run.place), about = Text.day(run.start) .. " · " .. Text.duration(run.seconds),
        click = function() State.farm(run) end }, guid and L("No farm of 15+ minutes in this period.") or "—")
end

local function graph(c, of, known, hidden, span)
    local y, right = CHART, RIGHT - 14
    Skin.art.box(c, LEFT, y, WIDTH, 204)
    Blocks.choices(c, LEFT + 12, y + 20, { { L("Gold over time"), not bars, choose(function() bars = false end) }, { L("Earned and spent"), bars, choose(function() bars = true end) } })
    if hidden then c:text(L("The game hides this character here: only this session is counted."), right, y + 20, 12, "caption", "RIGHT")
    elseif bars then Blocks.key({ { "gain", L("Earned"), true }, { "loss", L("Spent"), true }, { "text", L("Result") } })(c, right, y + 20)
    else c:text(of.whole and L("Recorded since %1", Text.date(of.from)) or span == "today" and Text.date(of.from) or L("%1 to today", Text.date(of.from)), right, y + 20, 12, "muted", "RIGHT") end
    if bars then return Graph.bars(c, LEFT + 14, y + 34, of, SIZE) end
    if known then return Graph.gold(c, LEFT + 14, y + 34, of, SIZE) end
    c:text(L("The game has not shown your gold yet."), LEFT + WIDTH / 2, y + 100, 13, "muted", "CENTER")
end

local TOP, HIGH = 17, 28 -- of the button of the period

local function paint(c)
    local ses = Purse.current()
    if not ses then return c:text(L("The game has not shown your gold yet."), LEFT + 6, 31, 13, "muted") end
    local span = period()
    local of, known = History.of(ses, span), ses.to ~= nil
    ns.Periods.button(c, RIGHT, TOP, HIGH, span)
    local x = LEFT + 6 + math.ceil(c:text(Text.who(ses), LEFT + 6, 31, 25, "page"):GetStringWidth()) + 16
    c:record(x, 23)
    c:text(L("Session in progress · %1", Text.duration(Purse.length(ses))), x + 24, 32, 13, "caption")
    statement(c, of, known, span)
    local came, went, top = Purse.rows(of.earned, 1), Purse.rows(of.spent, 2), 1
    for _, side in ipairs({ came, went }) do for _, one in ipairs(side) do top = math.max(top, one.copper) end end
    local step = math.min(ROW, math.floor(ROWS / math.max(#came, #went, 1)))
    reasons(c, LEFT, L("Where it comes from"), came, Purse.sum(of.earned), "gain", top, step)
    reasons(c, LEFT + CARD + GAP, L("Where it goes"), went, Purse.sum(of.spent), "loss", top, step)
    local day = date("*t", History.since(span))
    ns.Skin.try(farms, c, ses.guid, time({ year = day.year, month = day.month, day = day.day, hour = 0 })) -- also farms older than the first session. A damaged one must not keep the graph away
    graph(c, of, known, not ses.guid, span)
end

function GoldPage.build(frame)
    page, canvas = frame, Canvas.new(frame)
    periods = ns.Periods.over(frame)
end
function GoldPage.draw()
    local on = State.page == "gold"
    page:SetShown(on)
    if on then ns.Skin.try(canvas.draw, canvas, paint) end -- an error there must not keep the list away: its button already covers the page
    periods(on and State.menu, RIGHT, TOP + HIGH + 4, period(), function(span) MurgoldDB.period = span end)
end

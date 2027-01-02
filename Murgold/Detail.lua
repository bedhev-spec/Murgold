-- The right side of the window: the card with its title, its tabs and the page shown, from FarmPage, ComparePage, SessionPage, EnemyPage or DungeonPage.
local _, ns = ...
local Skin, Controls, Canvas, Plot, State, FarmPage, SessionPage, EnemyPage = ns.Skin, ns.Controls, ns.Canvas, ns.Plot, ns.State, ns.FarmPage, ns.SessionPage, ns.EnemyPage
local Farms, Enemies, Purse, Recorder, Text, Read, money = ns.Farms, ns.Enemies, ns.Purse, ns.Recorder, ns.Text, ns.Read, ns.Prices.money
local ComparePage, DungeonPage, Dungeons, PlaceArt, L = ns.ComparePage, ns.DungeonPage, ns.Dungeons, ns.PlaceArt, ns.L
local Detail = {}
ns.Detail = Detail

local WIDTH, COLUMN = ns.Blocks.WIDTH, ns.Blocks.COLUMN
local INSET = 10 -- of the amounts, in a frame
local LOW = 588 -- of the part that scrolls
local TABS, NO_TABS = 38, 16 -- the top of the amounts, that stay, below the one of the tabs; or below the line about what has one page: an enemy, a dungeon, all characters, a session of the one being played
local PERIOD = 24 -- height of the button of the period, between the title and the tabs
local FARM_PAGES = { sum = FarmPage.sum, loot = FarmPage.loot, compare = ComparePage.tab }

local pane, view, head, sums, body, bin, gate, dot, periods -- periods: the list of them, over the side
local seen = setmetatable({}, { __mode = "k" }) -- the farms whose tab "Disenchanting" was open since the login
-- Is an item of this farm better disenchanted? Asked again only after a change: the detail is drawn at each loot.
local worth = Farms.kept(function(run)
    local ok, list = Skin.try(ns.Compare.items, run) -- told once, and the page is there
    for _, one in ipairs(ok and list or {}) do if one.guess.best == "de" then return true end end
    return false
end, true)
local at -- sizes of the theme
local tabs = {}
local RUN_TABS, SESSION_TABS = { { "sum", L("Summary") }, { "loot", L("Loot") }, { "compare", L("Disenchanting") } }, { { "one", L("This session") }, { "days", L("All sessions") } }

-- parent: the whole right side.
function Detail.build(parent)
    at = Skin.art.page
    pane = CreateFrame("Frame", nil, parent)
    pane:SetPoint("TOPLEFT", at.side[1], -5)
    pane:SetPoint("BOTTOMRIGHT", at.side[2], 5)
    Skin.art.card(pane)
    Skin.try(PlaceArt.build, pane)

    head = Canvas.new(CreateFrame("Frame", nil, pane))
    head.frame:SetPoint("TOPLEFT", at.side[3], 0)
    head.frame:SetSize(WIDTH, 240)
    sums = Canvas.new(CreateFrame("Frame", nil, pane))
    sums.frame:SetSize(WIDTH, 240)
    bin = Controls.square(pane, "bin", "delete", State.confirm)
    bin:SetPoint("TOPRIGHT", pane, "TOPLEFT", at.side[3] + WIDTH, -at.bin)
    Controls.hint(bin, L("Delete"))
    gate = Controls.square(pane, "places", "caption", State.spot)
    gate:SetPoint("RIGHT", bin, "LEFT", -6, 0)
    Controls.hint(gate, L("All your farms here"))
    for _, set in ipairs({ { "tab", RUN_TABS }, { "sesTab", SESSION_TABS } }) do
        local x = 0
        for _, one_ in ipairs(set[2]) do
            local b = Controls.tab(pane, one_[2], function() State.set(set[1], one_[1]) end)
            b:SetPoint("TOPLEFT", at.side[3] + x, -at.tabs)
            x = x + b:GetWidth() + 4
            if one_[1] == "compare" then
                dot = Skin.mark(b, "worth")
                dot:SetPoint("TOPRIGHT", 3, 3)
                dot:Hide()
            end
            tabs[#tabs + 1] = { b = b, field = set[1], value = one_[1] }
        end
    end
    view = Controls.scroll(pane, WIDTH, 100)
    body = Canvas.new(view.child)
    periods = ns.Periods.over(pane)
end

local shown -- what the pane showed last: another one starts at its top
function Detail.draw()
    local onEnemies, onPlaces, onSessions = State.page == "mobs", State.dungeons(), State.page == "ses"
    local alone = onEnemies or onPlaces or onSessions and State.all -- one page: no tabs, nothing to delete
    local own = onSessions and State.own()
    local of
    if onEnemies then of = State.mob and Enemies.get(State.mob) elseif onPlaces then of = Dungeons.get(State.place) elseif onSessions then of = (State.history or not State.long()) and State.ses or nil else of = State.run end
    pane:SetShown(of ~= nil)
    if not of then return end -- only when the list is empty, and it says so
    local onDays = onSessions and State.long()
    periods(onDays and State.menu, at.side[3] + WIDTH, at.about + PERIOD / 2 + 4, State.span, function(span) State.span = span end)
    local page = onEnemies and EnemyPage.draw or onPlaces and DungeonPage.draw or onDays and SessionPage.days or onSessions and SessionPage.one or FARM_PAGES[State.tab]
    local compare = page == ComparePage.tab
    local loot = compare or page == FarmPage.loot -- without the amounts, and with a line at the bottom
    local figures = onEnemies and EnemyPage.figures or onPlaces and DungeonPage.figures or onSessions and SessionPage.figures or FarmPage.figures
    local live = of == Recorder.current() or of == Purse.current()
    gate:SetShown(not alone and not onSessions and of.kind == "dungeon" and (not live or #Farms.others(of) > 0)) -- a finished farm has a line
    local ok, art = Skin.try(PlaceArt.show, onEnemies and of.places[1][3] or onPlaces and of.farms[1] or not onSessions and of or nil)
    local framed = not loot and not (ok and art)
    local inset = framed and INSET or 0
    local second = COLUMN + inset -- where the second amount starts
    local function words(c)
        local title = onDays and SessionPage.whose() or onEnemies and Read.npcName(of.npc) or onSessions and Text.who(of) or Text.place(of.place)
        c:text(title, 0, at.name, 20, "page", "LEFT", WIDTH - (gate:IsShown() and 69 or 36))
        if at.line then c:rect(0, at.line, WIDTH, 1, "line") end
        if onEnemies then
            local count = c:text(ns.P(of.looted, "%1 corpse looted", "%1 corpses looted"), 0, at.about, 13, "body")
            local place = #of.places == 1 and Text.place(of.places[1][1])
            if place then -- a long name starts more to the left
                local x = math.max(math.ceil(count:GetStringWidth()) + 10, math.min(second, WIDTH - math.ceil(Plot.width(place, 13))))
                c:text(place, x, at.about, 13, "body", "LEFT", WIDTH - x)
            end
            return
        end
        if onPlaces then
            c:text(L("Since %1", Text.date(of.since)), second, at.about, 13, "body")
            return c:text(DungeonPage.about(of), 0, at.about, 13, "body")
        end
        if onDays then
            c:text(L("Period"), 0, at.about, 13, "body")
            ns.Periods.button(c, WIDTH, at.about - PERIOD / 2, PERIOD, State.span)
            if alone then return end
        else
            local left, right
            if onSessions then
                left = L("%1 to %2", Text.when(of.start), live and L("now") or Text.hour(of.stop)) .. " · " .. Text.duration(Purse.length(of))
            else
                local _, seconds = Farms.numbers(of)
                left = (of.kind == "world" and L("Open world") or L("Dungeon")) .. " · " .. Text.duration(seconds) .. " · " .. Text.who(of)
                right = Text.when(of.start)
            end
            local label = (live or right) and c:text(live and (of.paused and L("Paused") or L("In progress")) or right, WIDTH, at.about, 13, "body", "RIGHT")
            local width = label and math.ceil(label:GetStringWidth()) or 0
            if live then c:record(WIDTH - width - 23, at.about - 8, of.paused) end
            c:text(left, 0, at.about, 13, "body", "LEFT", WIDTH - width - (live and 27 or 24))
        end
        if not own then c:rect(0, at.tabs + 30, WIDTH, 1, "line") end
        if compare then
            c:text(L("Never counted in the gold of this farm."), 0, LOW - 10, 13, "muted")
        elseif loot then
            local sum, priced = ns.Run.totals(of), Farms.priced(of)
            c:text(priced and L("Total, 5% AH cut deducted") or L("Total at vendor"), 0, LOW - 10, 13, "muted")
            c:number(money(priced and sum.ah or sum.vendor), WIDTH, LOW - 10, 14, "part", "RIGHT")
        end
    end
    local top = (alone or own) and at.about + NO_TABS or at.tabs + TABS
    Skin.try(head.draw, head, words) -- an error in one part keeps none of the others away
    local from, low = top - 1, top + 76 -- of the frame; where the picture ends, here for amounts that raise an error
    sums.frame:SetPoint("TOPLEFT", at.side[3] + inset, 0)
    sums.frame:SetWidth(WIDTH - 2 * inset)
    sums.frame:SetShown(not loot)
    if not loot then
        Skin.try(sums.draw, sums, function(c)
            low = figures(c, framed and top + 5 or top, WIDTH - 2 * inset) + 6
            if not framed then c:rect(0, low - 1, WIDTH, 1, "line") end
        end)
        top = low + 6
    end
    Skin.try(PlaceArt.fit, loot and at.tabs + 31 or low, framed and { from, low - from } or nil)
    for _, one in ipairs(tabs) do
        local mine = not alone and not own and (one.field == "sesTab") == onSessions and (one.value ~= "compare" or State.compares())
        one.b:SetShown(mine)
        if mine then one.b:Select(State[one.field] == one.value) end
    end
    if compare and of.stop then seen[of] = true end -- during the farm that tab had nothing to show
    dot.still = seen[of]
    dot:SetShown(not alone and not onSessions and State.compares() and worth(of))
    dot.play()
    bin:SetShown(not live and not onDays and not alone)
    view:SetPoint("TOPLEFT", at.side[3], -top)
    view:Size(LOW - top - (loot and 27 or 0))
    local tall = 0
    Skin.try(body.draw, body, function(c) tall = page(c, LOW - top - (loot and 27 or 0)) end)
    view:Fit(tall)
    local now = tostring(onEnemies and of.npc or onPlaces and of.key or alone or of) .. tostring(page)
    if now ~= shown then view:Top() end
    shown = now
end
-- After an error in the rest: what is there is of the page before.
function Detail.clear() if pane then pane:Hide() end end

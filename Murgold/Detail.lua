-- The right side of the window: the card with its title, its tabs and the page shown, from FarmPage, SessionPage, EnemyPage or DungeonPage.
local _, ns = ...
local Skin, Controls, Canvas, Plot, State, FarmPage, SessionPage, EnemyPage = ns.Skin, ns.Controls, ns.Canvas, ns.Plot, ns.State, ns.FarmPage, ns.SessionPage, ns.EnemyPage
local Farms, Enemies, Purse, Recorder, Text, Read, money = ns.Farms, ns.Enemies, ns.Purse, ns.Recorder, ns.Text, ns.Read, ns.Prices.money
local DungeonPage, Dungeons, Run, PlaceArt = ns.DungeonPage, ns.Dungeons, ns.Run, ns.PlaceArt
local Detail = {}
ns.Detail = Detail

local WIDTH, COLUMN = ns.Blocks.WIDTH, ns.Blocks.COLUMN
local INSET = 10 -- of the amounts, in a frame
local LOW = 588 -- of the part that scrolls
local TABS, NO_TABS = 38, 16 -- the top of the amounts, that stay, below the one of the tabs; or below the line about an enemy, a dungeon or all characters, that have one page
local FARM_PAGES = { sum = FarmPage.sum, loot = FarmPage.loot }

local pane, view, head, sums, body, bin, gate, empty
local at -- sizes of the theme
local tabs = {}
local RUN_TABS, SESSION_TABS = { { "sum", "Résumé" }, { "loot", "Butin" } }, { { "one", "Cette session" }, { "days", "Toutes ses sessions" } }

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
    Controls.tip(bin, function(tip) tip:SetText("Supprimer", unpack(Skin.color.tip)) end)
    gate = Controls.square(pane, "places", "caption", function() State.set("place", Run.spot(State.run)) end)
    gate:SetPoint("RIGHT", bin, "LEFT", -6, 0)
    Controls.tip(gate, function(tip) tip:SetText("Tous tes farms ici", unpack(Skin.color.tip)) end)
    for _, set in ipairs({ { "tab", RUN_TABS }, { "sesTab", SESSION_TABS } }) do
        local x = 0
        for _, one_ in ipairs(set[2]) do
            local b = Controls.tab(pane, one_[2], function() State.set(set[1], one_[1]) end)
            b:SetPoint("TOPLEFT", at.side[3] + x, -at.tabs)
            x = x + b:GetWidth() + 4
            tabs[#tabs + 1] = { b = b, field = set[1], value = one_[1] }
        end
    end
    view = Controls.scroll(pane, WIDTH, 100)
    body = Canvas.new(view.child)
    empty = Skin.label(parent, 14, "muted")
    empty:SetPoint("CENTER", 0, 60)
end

-- The periods as small buttons, the last one ends where the page ends.
local function periods(c)
    c:text("Période", 0, at.about, 13, "body")
    local x, y, height = WIDTH, at.about - 11, 21
    for i = #ns.History.SPANS, 1, -1 do
        local span, name = unpack(ns.History.SPANS[i])
        local on, width = State.span == span, math.ceil(Plot.width(name, 13)) + 14
        x = x - width
        if on then c:rect(x, y, width, height, "mark", 0, .2) end
        for _, side in ipairs({ { x, y, width, 1 }, { x, y + height - 1, width, 1 }, { x, y, 1, height }, { x + width - 1, y, 1, height } }) do
            c:rect(side[1], side[2], side[3], side[4], on and "mark" or "muted", 1, on and .9 or .45)
        end
        c:text(name, x + width / 2, at.about, 13, on and "title" or "body", "CENTER")
        c:area(x, y, width, height, function() State.set("span", span) end)
        x = x - 5
    end
end

local NONE = { mobs = "Choisis un ennemi dans la liste.", places = "Choisis un donjon dans la liste." }
local shown -- what the pane showed last: another one starts at its top
function Detail.draw()
    local onEnemies, onPlaces, onSessions = State.page == "mobs", State.page == "places", State.page == "ses"
    local alone = onEnemies or onPlaces or onSessions and State.all -- one page: no tabs, nothing to delete
    local of
    if onEnemies then of = State.mob and Enemies.get(State.mob) elseif onPlaces then of = Dungeons.get(State.place) elseif onSessions then of = State.ses else of = State.run end
    pane:SetShown(of ~= nil)
    empty:SetShown(not of)
    empty:SetText(NONE[State.page] or "Choisis un farm dans la liste.")
    if not of then return end
    local onDays = onSessions and State.long()
    local page = onEnemies and EnemyPage.draw or onPlaces and DungeonPage.draw or onDays and SessionPage.days or onSessions and SessionPage.one or FARM_PAGES[State.tab]
    local loot = page == FarmPage.loot
    local figures = onEnemies and EnemyPage.figures or onPlaces and DungeonPage.figures or onSessions and SessionPage.figures or not loot and FarmPage.figures
    local live = of == Recorder.current() or of == Purse.current()
    gate:SetShown(not alone and not onSessions and of.kind == "dungeon" and (not live or Dungeons.has(of))) -- a finished farm has a line
    local ok, art = Skin.try(PlaceArt.show, onEnemies and of.places[1][3] or onPlaces and of.farms[1] or not onSessions and of or nil)
    local framed = figures and not (ok and art)
    local inset = framed and INSET or 0
    local second = COLUMN + inset -- where the second amount starts
    local function words(c)
        local title = onDays and SessionPage.whose() or onEnemies and Read.npcName(of.npc) or onSessions and Text.who(of) or of.place
        c:text(title, 0, at.name, 20, "page", "LEFT", WIDTH - (gate:IsShown() and 69 or 36))
        if at.line then c:rect(0, at.line, WIDTH, 1, "line") end
        if onEnemies then
            if #of.places == 1 then c:text(of.places[1][1], second, at.about, 13, "body", "LEFT", WIDTH - second) end
            return c:text(of.looted .. (of.looted > 1 and " cadavres fouillés" or " cadavre fouillé"), 0, at.about, 13, "body")
        end
        if onPlaces then
            c:text("Depuis le " .. Text.date(of.since), second, at.about, 13, "body")
            return c:text(DungeonPage.about(of), 0, at.about, 13, "body")
        end
        if onDays then
            periods(c)
            if alone then return end
        else
            local left, right
            if onSessions then
                left = Text.when(of.start) .. " à " .. (live and "maintenant" or Text.hour(of.stop)) .. " · " .. Text.duration(Purse.length(of))
            else
                local _, seconds = Farms.numbers(of)
                left = (of.kind == "world" and "Monde ouvert" or "Donjon") .. " · " .. Text.duration(seconds) .. " · " .. Text.who(of)
                right = Text.when(of.start)
            end
            local label = (live or right) and c:text(live and "En cours" or right, WIDTH, at.about, 13, "body", "RIGHT")
            local width = label and math.ceil(label:GetStringWidth()) or 0
            if live then c:glyph("dot", WIDTH - width - 16, at.about - 4.5, 9, "record") end
            c:text(left, 0, at.about, 13, "body", "LEFT", WIDTH - width - 24)
        end
        c:rect(0, at.tabs + 30, WIDTH, 1, "line")
        if loot then
            local sum, _, ah = Farms.numbers(of)
            c:text(ah and "Total, taxe HV de 5 % déduite" or "Total au vendeur", 0, LOW - 10, 13, "muted")
            c:number(money(ah or sum.vendor), WIDTH, LOW - 10, 14, "part", "RIGHT")
        end
    end
    local top = alone and at.about + NO_TABS or at.tabs + TABS
    head:draw(words)
    local from, low = top - 1, at.tabs + 31 -- of the frame; where the picture has faded out, here without amounts
    sums.frame:SetPoint("TOPLEFT", at.side[3] + inset, 0)
    sums:draw(function(c)
        if not figures then return end
        top = figures(c, framed and top + 5 or top)
        low = top + 8
    end)
    Skin.try(PlaceArt.fit, low, framed and { from, top + 6 - from } or nil)
    if framed then top = top + 12 end
    for _, one in ipairs(tabs) do
        local mine = not alone and (one.field == "sesTab") == onSessions
        one.b:SetShown(mine)
        if mine then one.b:Select(State[one.field] == one.value) end
    end
    bin:SetShown(not live and not onDays and not alone)
    view:SetPoint("TOPLEFT", at.side[3], -top)
    view:Size(LOW - top - (loot and 27 or 0))
    local tall
    body:draw(function(c) tall = page(c, LOW - top - (loot and 27 or 0)) end)
    view:Fit(tall)
    local now = tostring(onEnemies and of.npc or onPlaces and of.key or alone or of) .. tostring(page)
    if now ~= shown then view:Top() end
    shown = now
end

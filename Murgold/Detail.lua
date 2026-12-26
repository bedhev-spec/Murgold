-- The right side of the window: the card with its title, its tabs and the page shown, from FarmPage, WayPage, SessionPage or EnemyPage.
local _, ns = ...
local Skin, Controls, Canvas, State, FarmPage, WayPage, SessionPage, EnemyPage = ns.Skin, ns.Controls, ns.Canvas, ns.State, ns.FarmPage, ns.WayPage, ns.SessionPage, ns.EnemyPage
local Farms, Enemies, Purse, Recorder, Text, Read, money = ns.Farms, ns.Enemies, ns.Purse, ns.Recorder, ns.Text, ns.Read, ns.Prices.money
local Detail = {}
ns.Detail = Detail

local WIDTH = ns.Blocks.WIDTH
local TOP, LOW = 122, 588 -- of the part that scrolls
local NO_TABS = 83 -- its top for an enemy, that has one page
local FARM_PAGES = { sum = FarmPage.sum, loot = FarmPage.loot, way = WayPage.draw }

local pane, view, head, body, bin, empty
local tabs = {}
local RUN_TABS, SESSION_TABS = { { "sum", "Résumé" }, { "loot", "Butin" }, { "way", "Trajet", "world" }, { "way", "Boss", "dungeon" } }, { { "one", "Session" }, { "days", "Dans le temps" } }

-- parent: the whole right side.
function Detail.build(parent)
    pane = CreateFrame("Frame", nil, parent)
    pane:SetPoint("TOPLEFT", 11, -5)
    pane:SetPoint("BOTTOMRIGHT", -8, 5)
    local function art(atlas, level)
        local piece = pane:CreateTexture(nil, "BACKGROUND", nil, level)
        piece:SetAtlas(atlas)
        return piece
    end
    -- The client's card in three pieces, its grain covered with the brown stone of the list.
    local middle = art("Legacy-Challenge-Cards-tiled-vertical-Disable", 1)
    middle:SetPoint("TOPLEFT", 0, -10)
    middle:SetPoint("BOTTOMRIGHT", 0, 10)
    for _, edge in ipairs({ "top", "bottom" }) do
        local atlas = "Legacy-Challenge-Cards-tiled-" .. edge .. "-Disable"
        local piece = art(atlas, 2)
        piece:SetPoint(edge:upper() .. "LEFT")
        piece:SetPoint(edge:upper() .. "RIGHT")
        piece:SetHeight(C_Texture.GetAtlasInfo(atlas).height)
    end
    local stone = pane:CreateTexture(nil, "BACKGROUND", nil, 3)
    Skin.stone(stone)
    stone:SetVertexColor(.92, .7, .55)
    stone:SetPoint("TOPLEFT", 5, -5)
    stone:SetPoint("BOTTOMRIGHT", -5, 5)
    -- The ribbon fades out on its right: its left half, and the same half mirrored.
    local ribbon = "Legacy-Challenge-Cards-Ribbon-Blue"
    local size = C_Texture.GetAtlasInfo(ribbon)
    local u, v = 2 / size.width, 2 / size.height -- its empty edge
    local one, two = art(ribbon, 4), art(ribbon, 4)
    one:SetTexCoord(u, .5, v, 1 - v)
    two:SetTexCoord(.5, u, v, 1 - v)
    one:SetPoint("TOPLEFT", 3, -4)
    one:SetPoint("BOTTOMRIGHT", pane, "TOP", 0, -50)
    two:SetPoint("TOPRIGHT", -3, -4)
    two:SetPoint("BOTTOMLEFT", pane, "TOP", 0, -50)

    head = Canvas.new(CreateFrame("Frame", nil, pane))
    head.frame:SetPoint("TOPLEFT", 15, 0)
    head.frame:SetSize(WIDTH, 120)
    bin = Controls.square(pane, "bin", "delete", State.confirm)
    bin:SetPoint("TOPRIGHT", -13, -12)
    Controls.tip(bin, function(tip) tip:SetText("Supprimer", unpack(Skin.color.tip)) end)
    for _, set in ipairs({ { "tab", RUN_TABS }, { "sesTab", SESSION_TABS } }) do
        local x = 0
        for _, one_ in ipairs(set[2]) do
            local b = Controls.tab(pane, one_[2], function() State.set(set[1], one_[1]) end)
            b:SetPoint("TOPLEFT", 15 + x, -84)
            if one_[3] ~= "world" then x = x + b:GetWidth() end -- the next one takes the same place
            tabs[#tabs + 1] = { b = b, field = set[1], value = one_[1], kind = one_[3] }
        end
    end
    view = Controls.scroll(pane, WIDTH, 100)
    body = Canvas.new(view.child)
    empty = Skin.label(parent, 14, "muted")
    empty:SetPoint("CENTER", 0, 60)
end

local shown -- what the pane showed last: another one starts at its top
function Detail.draw()
    local onEnemies, onSessions = State.page == "mobs", State.page == "ses"
    local of
    if onEnemies then of = State.mob and Enemies.get(State.mob) elseif onSessions then of = State.ses else of = State.run end
    pane:SetShown(of ~= nil)
    empty:SetShown(not of)
    empty:SetText(onEnemies and "Choisis un ennemi dans la liste." or "Choisis un farm dans la liste.")
    if not of then return end
    local onDays = onSessions and State.sesTab == "days"
    local page = onEnemies and EnemyPage.draw or onSessions and SessionPage[State.sesTab] or FARM_PAGES[State.tab]
    local loot = page == FarmPage.loot
    local live = of == Recorder.current() or of == Purse.current()
    head:draw(function(c)
        local title = onDays and "30 derniers jours" or onEnemies and Read.npcName(of.npc) or onSessions and Text.who(of) or of.place
        c:text(title, 0, 26, 20, "title", "LEFT", WIDTH - 36)
        if onEnemies then return c:text(of.looted .. (of.looted > 1 and " cadavres fouillés" or " cadavre fouillé"), 0, 67, 13, "body") end
        if onDays then
            -- The character of the chosen session, or all of them.
            local x = 0
            for _, one in ipairs({ { true, "Tous" }, { false, Text.who(of) } }) do
                local label = c:text(one[2], x, 67, 13, State.all == one[1] and "title" or "muted")
                local width = math.ceil(label:GetStringWidth())
                if State.all == one[1] then c:rect(x, 75, width, 1, "title") end
                c:area(x - 2, 58, width + 4, 19, function() State.set("all", one[1]) end)
                x = x + width + 7
            end
        else
            local left, right
            if onSessions then
                left = Text.when(of.start) .. " à " .. (live and "maintenant" or Text.hour(of.stop)) .. " · " .. Text.duration(Purse.length(of))
            else
                local _, seconds = Farms.numbers(of)
                left = (of.kind == "world" and "Monde ouvert" or "Donjon") .. " · " .. Text.duration(seconds) .. " · " .. Text.who(of)
                right = Text.when(of.start)
            end
            local label = (live or right) and c:text(live and "En cours" or right, WIDTH, 67, 13, "body", "RIGHT")
            local width = label and math.ceil(label:GetStringWidth()) or 0
            if live then c:glyph("dot", WIDTH - width - 16, 62.5, 9, "record") end
            c:text(left, 0, 67, 13, "body", "LEFT", WIDTH - width - 24)
        end
        c:rect(0, 114, WIDTH, 1, "line")
        if loot then
            local sum, _, ah = Farms.numbers(of)
            c:text(ah and "Total, taxe HV de 5 % déduite" or "Total au vendeur", 0, LOW - 10, 13, "muted")
            c:number(money(ah or sum.vendor), WIDTH, LOW - 10, 14, "body", "RIGHT")
        end
    end)
    for _, one in ipairs(tabs) do
        local mine = not onEnemies and (one.field == "sesTab") == onSessions and (not one.kind or one.kind == of.kind)
        one.b:SetShown(mine)
        if mine then one.b:Select(State[one.field] == one.value) end
    end
    bin:SetShown(not live and not onDays and not onEnemies)
    local top = onEnemies and NO_TABS or TOP
    view:SetPoint("TOPLEFT", 15, -top)
    view:Size(LOW - top - (loot and 27 or 0))
    local tall
    body:draw(function(c) tall = page(c) end)
    view:Fit(tall)
    local now = tostring(onEnemies and of.npc or of) .. tostring(page)
    if now ~= shown then view:Top() end
    shown = now
end

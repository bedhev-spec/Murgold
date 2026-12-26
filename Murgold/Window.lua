-- The window itself: frame, parts, opening, Escape. Each part draws itself: Menu, List, Detail, Large, Question.
local _, ns = ...
local Read, Reasons, Skin, Controls, State, Farms, Enemies, Sessions, Recorder, Text = ns.Read, ns.Reasons, ns.Skin, ns.Controls, ns.State, ns.Farms, ns.Enemies, ns.Sessions, ns.Recorder, ns.Text
local Menu, List, Detail, Large, Question = ns.Menu, ns.List, ns.Detail, ns.Large, ns.Question
local Window = {}
ns.Window = Window

local WIDTH, HEIGHT = 1260, 670
local LEFT, MIDDLE, RIGHT, FOOT = 184, 686, 378, 30 -- widths of the three parts, height of the bottom line
local LIVE = 2 -- seconds between two looks at what is in progress
local CALM = 10 -- seconds between two drawings when only the time passed

local win, foot

local function footText()
    if State.page == "ses" then return "Or réel du personnage, de la connexion à la déconnexion." end
    if State.page == "mobs" then return "Chaque farm garde les prix HV de son jour. Taxe de 5 % déduite." end
    if not State.run then return "" end
    if not Farms.priced(State.run) then return "Auctionator n'était pas chargé : or via vendeur seulement." end
    return (State.run == State.live and "Prix HV du moment, fixés à Stop farm" or "Prix HV du " .. Text.day(State.run.stop) .. ", fixés à la fin de ce farm") .. ". Taxe de 5 % déduite."
end

function Window.draw()
    if not (win and win:IsShown()) then return end
    State.follow()
    State.ses = State.ses or Sessions.list()[1]
    if State.page == "ses" and State.sesTab == "days" and State.ses then State.days, State.earned, State.spent = Sessions.days(not State.all and State.ses or nil) end
    if State.page == "mobs" and not (State.mob and Enemies.get(State.mob)) then
        local best = Enemies.list(State.mobSort)[1]
        State.mob = best and best.npc
    end
    Menu.draw()
    if not State.big then -- the large graph hides them
        List.draw()
        Detail.draw()
    end
    foot:SetText(footText())
    Large.draw()
    Question.draw()
end
State.changed = Window.draw

local function part(x, width)
    local frame = CreateFrame("Frame", nil, win)
    frame:SetPoint("TOPLEFT", 6 + x, -24)
    frame:SetSize(width, HEIGHT - 24 - 6 - FOOT)
    return frame
end
local function band(frame) -- behind the title of a page
    local head = Skin.fill(frame:CreateTexture(nil, "BACKGROUND", nil, 2), "head")
    head:SetPoint("TOPLEFT")
    head:SetPoint("TOPRIGHT")
    head:SetHeight(62)
end
local function build()
    win = CreateFrame("Frame", "MurgoldWindow", UIParent)
    win:Hide()
    win:SetSize(WIDTH, HEIGHT)
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:EnableMouse(true)
    local stone, dim = win:CreateTexture(nil, "BACKGROUND", nil, 0), win:CreateTexture(nil, "BACKGROUND", nil, 1)
    Skin.stone(stone)
    dim:SetColorTexture(0, 0, 0, .45)
    for _, piece in ipairs({ stone, dim }) do
        piece:SetPoint("TOPLEFT", 2, -21)
        piece:SetPoint("BOTTOMRIGHT", -2, 2)
    end
    Menu.build(part(0, LEFT))
    local middle = part(LEFT, MIDDLE)
    List.build(middle)
    band(middle)
    local right = part(LEFT + MIDDLE, RIGHT)
    Skin.fill(right:CreateTexture(nil, "BACKGROUND"), "ground"):SetAllPoints(right)
    Detail.build(right)

    local wide = part(LEFT, MIDDLE + RIGHT)
    wide:SetFrameLevel(win:GetFrameLevel() + 30)
    Large.build(wide)
    band(wide)

    local bottom = Skin.fill(win:CreateTexture(nil, "BORDER"), "head")
    bottom:SetPoint("BOTTOMLEFT", 6, 6)
    bottom:SetPoint("BOTTOMRIGHT", -6, 6)
    bottom:SetHeight(FOOT)
    local edge = Skin.fill(win:CreateTexture(nil, "ARTWORK"), "line")
    edge:SetPoint("TOPLEFT", bottom)
    edge:SetPoint("TOPRIGHT", bottom)
    edge:SetHeight(1)
    foot = Skin.label(win, 12, "muted")
    foot:SetPoint("LEFT", bottom, 20, 0)

    -- The game's portrait frame, over everything but the question.
    local front = CreateFrame("Frame", nil, win)
    front:SetAllPoints(win)
    front:SetFrameLevel(win:GetFrameLevel() + 50)
    front:EnableMouse(false)
    NineSliceUtil.ApplyLayoutByName(front, "PortraitFrameTemplate")
    local between = CreateFrame("Frame", nil, win) -- under the large graph
    between:SetFrameLevel(win:GetFrameLevel() + 20)
    for _, x in ipairs({ LEFT, LEFT + MIDDLE }) do
        local divider = between:CreateTexture(nil, "BACKGROUND")
        divider:SetAtlas("Legacy-Tree-Frame-divider-Vertical")
        divider:SetWidth(12)
        divider:SetPoint("TOP", win, "TOPLEFT", 6 + x, -24)
        divider:SetPoint("BOTTOM", win, "BOTTOMLEFT", 6 + x, 6 + FOOT)
    end
    local top = CreateFrame("Frame", nil, win) -- over the frame's art: title, badge, close. Dragging it moves the window.
    top:SetFrameLevel(win:GetFrameLevel() + 51)
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    top:SetHeight(22)
    local strip = top:CreateTexture(nil, "BACKGROUND")
    strip:SetColorTexture(.129, .075, .043)
    strip:SetPoint("TOPLEFT", 56, -3)
    strip:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", -5, -18)
    local title = Skin.label(top, 13)
    title:SetPoint("CENTER", win, "TOP", 0, -12)
    title:SetText("Murgold")
    local badge = top:CreateTexture(nil, "ARTWORK")
    badge:SetTexture("Interface\\AddOns\\Murgold\\Media\\Icon")
    badge:SetSize(60, 60)
    badge:SetPoint("CENTER", win, "TOPLEFT", 25, -23)
    Controls.movable(win, "window", { "CENTER", "CENTER", 0, 0 }, top)
    local close = CreateFrame("Button", nil, top)
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", 1, 0)
    close:SetNormalAtlas("RedButton-Exit")
    close:SetPushedAtlas("RedButton-exit-pressed")
    close:SetHighlightAtlas("RedButton-Highlight", "ADD")
    close:SetScript("OnClick", function()
        State.ask, State.big = false, false
        win:Hide()
    end)
    Question.build(win)

    -- Escape hides the window: first it closes the question or the large graph. Alt-Z hides it too, but then it is still "shown".
    win:SetScript("OnHide", function()
        if win:IsShown() or not (State.ask or State.big) then return end
        State.ask, State.big = false, false
        win:Show()
        Window.draw()
    end)
    UISpecialFrames[#UISpecialFrames + 1] = "MurgoldWindow"
end

-- What /murgold, the minimap button and the options page open.
function ns.open()
    if not win then build() end
    win:SetScale(math.min(1, UIParent:GetWidth() / (WIDTH + 30), UIParent:GetHeight() / (HEIGHT + 30)))
    if not win:IsShown() then State.resume() end
    win:Show()
    win:Raise()
    Window.draw()
end

-- What can change without a click: the farm in progress, the gold and its reason, the time.
local function pulse()
    local run = Recorder.current()
    return table.concat({ run and tostring(run) .. #run.ev .. ":" .. #run.boss or "", tostring(Read.plain(GetMoney())), tostring(Reasons.waiting()), math.floor(GetTime() / CALM) }, " ")
end
local last
C_Timer.NewTicker(LIVE, function()
    if not (win and win:IsVisible()) then return end
    local now = pulse()
    if now == last then return end
    last = now
    Window.draw()
end)

-- The window itself: frame, parts, opening, Escape. Each part draws itself: Menu, List, Detail, Large, SettingsPage, Question.
local _, ns = ...
local Read, Reasons, Skin, Controls, State, Farms, Enemies, Sessions, Recorder, Text = ns.Read, ns.Reasons, ns.Skin, ns.Controls, ns.State, ns.Farms, ns.Enemies, ns.Sessions, ns.Recorder, ns.Text
local Dungeons = ns.Dungeons
local Menu, Search, List, Detail, Large, SettingsPage, Question = ns.Menu, ns.Search, ns.List, ns.Detail, ns.Large, ns.SettingsPage, ns.Question
local Window = {}
ns.Window = Window

local WIDTH, HEIGHT = 1260, 670
local LEFT, MIDDLE, RIGHT, FOOT = 184, 686, 378, 30 -- widths of the three parts, height of the bottom line
local LIVE = 2 -- seconds between two looks at what is in progress
local CALM = 10 -- seconds between two drawings when only the time passed

local win, foot

local function footText()
    if State.page == "ses" and State.all then return "Or réel de tous tes personnages, ensemble." end
    if State.page == "ses" then return "Or réel du personnage, de la connexion à la déconnexion." end
    if State.page == "opts" then return "Les mêmes réglages pour tous tes personnages." end
    if State.page == "mobs" then return "Chaque farm garde les prix HV de son jour. Taxe de 5 % déduite." end
    if State.page == "places" then return "D'après tes " .. ns.Run.RECENT .. " derniers farms de chaque donjon. Taxe HV de 5 % déduite." end
    if not State.run then return "" end
    if not Farms.priced(State.run) then return "Auctionator n'était pas chargé : or via vendeur seulement." end
    return (State.run == State.live and "Prix HV du moment, fixés à Stop farm" or "Prix HV du " .. Text.day(State.run.stop) .. ", fixés à la fin de ce farm") .. ". Taxe de 5 % déduite."
end

function Window.draw()
    if not (win and win:IsShown()) then return end
    State.follow()
    -- First these two: an error in a page must not keep "Stop farm" away, nor leave the question over it.
    Menu.draw()
    Question.draw()
    Search.draw()
    State.ses = State.ses or State.firstSession()
    State.all = State.all and Sessions.several() -- the last session of the others was deleted
    if State.page == "ses" and State.long() and State.ses then State.history = ns.History.read(not State.all and State.ses or nil, State.span) end
    if State.page == "mobs" and not (State.mob and Enemies.get(State.mob)) then
        local best = State.mobs()[1]
        State.mob = best and best.npc
    end
    if State.page == "places" and not Dungeons.get(State.place) then
        local best = State.firstPlace()
        State.place = best and best.key
    end
    if State.page == "places" and State.big and not (State.place and Dungeons.get(State.place).usual) then State.big = false end -- its last farm that counts is gone
    if not State.big and State.page ~= "opts" then -- the large graph and the settings hide them
        List.draw()
        Detail.draw()
    end
    foot:SetText(footText())
    Large.draw()
    SettingsPage.draw()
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
    local line = Skin.fill(frame:CreateTexture(nil, "BACKGROUND", nil, 3), "headLine")
    line:SetPoint("BOTTOMLEFT", head)
    line:SetPoint("BOTTOMRIGHT", head)
    line:SetHeight(1)
end
local function build()
    win = CreateFrame("Frame", "MurgoldWindow", UIParent)
    win:Hide()
    win:SetSize(WIDTH, HEIGHT)
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:EnableMouse(true)
    Menu.build(part(0, LEFT))
    local middle = part(LEFT, MIDDLE)
    List.build(middle)
    band(middle)
    local right = part(LEFT + MIDDLE, RIGHT)
    Skin.fill(right:CreateTexture(nil, "BACKGROUND"), "side"):SetAllPoints(right)
    Detail.build(right)

    for _, page in ipairs({ Large, SettingsPage }) do -- over the list and the detail
        local wide = part(LEFT, MIDDLE + RIGHT)
        wide:Hide()
        wide:SetFrameLevel(win:GetFrameLevel() + 30)
        wide:EnableMouse(true) -- nothing below takes a click
        wide:EnableMouseWheel(true)
        wide:SetScript("OnMouseWheel", function() end)
        Skin.fill(wide:CreateTexture(nil, "BACKGROUND"), "wide"):SetAllPoints(wide)
        page.build(wide)
        band(wide)
    end

    local bottom = Skin.fill(win:CreateTexture(nil, "BORDER"), "foot")
    bottom:SetPoint("BOTTOMLEFT", 6, 6)
    bottom:SetPoint("BOTTOMRIGHT", -6, 6)
    bottom:SetHeight(FOOT)
    local edge = Skin.fill(win:CreateTexture(nil, "ARTWORK"), "footLine")
    edge:SetPoint("TOPLEFT", bottom)
    edge:SetPoint("TOPRIGHT", bottom)
    edge:SetHeight(1)
    foot = Skin.label(win, 12, "muted")
    foot:SetPoint("LEFT", bottom, 20, 0)

    -- The frame, over everything but the question.
    local front = CreateFrame("Frame", nil, win)
    front:SetAllPoints(win)
    front:SetFrameLevel(win:GetFrameLevel() + 50)
    front:EnableMouse(false)
    local between = CreateFrame("Frame", nil, win) -- under the large graph
    between:SetFrameLevel(win:GetFrameLevel() + 20)
    for _, x in ipairs({ LEFT, LEFT + MIDDLE }) do
        local divider = between:CreateTexture(nil, "BACKGROUND")
        Skin.art.divider(divider)
        divider:SetPoint("TOP", win, "TOPLEFT", 6 + x, -24)
        divider:SetPoint("BOTTOM", win, "BOTTOMLEFT", 6 + x, 6 + FOOT)
    end
    local top = CreateFrame("Frame", nil, win) -- over the frame's art: title, badge, close. Dragging it moves the window.
    top:SetFrameLevel(win:GetFrameLevel() + 51)
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    top:SetHeight(22)
    Skin.art.window(win, front, top)
    local title = Skin.label(top, 13, "page")
    title:SetPoint("CENTER", win, "TOP", 0, -12)
    title:SetText("Murgold")
    local badge = top:CreateTexture(nil, "ARTWORK")
    badge:SetTexture("Interface\\AddOns\\Murgold\\Media\\Icon")
    local size, x, y = unpack(Skin.art.badge)
    badge:SetSize(size, size)
    badge:SetPoint("CENTER", win, "TOPLEFT", x, y)
    Controls.movable(win, "window", { "CENTER", "CENTER", 0, 0 }, top)
    local close = CreateFrame("Button", nil, top)
    Skin.art.close(close)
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

-- What /murgold and the minimap button open, on the page it had; the options page opens it on the settings.
function ns.open(page)
    if not win then build() end
    win:SetScale(math.min(1, UIParent:GetWidth() / (WIDTH + 30), UIParent:GetHeight() / (HEIGHT + 30)))
    if not win:IsShown() then State.resume() end
    win:Show()
    win:Raise()
    if page then State.set("page", page) else Window.draw() end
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

-- The window itself: frame, parts, opening, Escape. Each part draws itself: Menu, List, Detail, Large, GoldPage, SettingsPage, Question, Welcome.
local _, ns = ...
local Read, Reasons, Skin, Controls, State, Farms, Recorder, Text, L = ns.Read, ns.Reasons, ns.Skin, ns.Controls, ns.State, ns.Farms, ns.Recorder, ns.Text, ns.L
local Menu, Search, List, Detail, Large, GoldPage, SettingsPage, Question, Welcome = ns.Menu, ns.Search, ns.List, ns.Detail, ns.Large, ns.GoldPage, ns.SettingsPage, ns.Question, ns.Welcome
local Window = {}
ns.Window = Window

local LEFT, MIDDLE, RIGHT = 184, Skin.MIDDLE, Skin.SIDE -- widths of the three parts
local WIDTH = LEFT + MIDDLE + RIGHT + 12
local BODY, FOOT = 610, 30 -- height of the parts and of the bottom line; the one of the head is in the theme
local LIVE = 2 -- seconds between two looks at what is in progress
local CALM = 10 -- seconds between two drawings when only the time passed

local win, foot

local function footText()
    local atAH = ns.Sources.kind() == "ah"
    if State.page == "gold" then return atAH and L("The real gold of the character you play. Best farms: AH prices, 5% cut deducted.") or L("The real gold of the character you play. Best farms: vendor prices.") end
    if State.page == "ses" and State.all then return L("The real gold of all your characters, together.") end
    if State.page == "ses" then return L("The character's real gold, from login to logout.") end
    if State.page == "opts" then return L("The same settings for all your characters.") end
    if State.page == "mobs" then return atAH and L("Each farm keeps the AH prices of its day. 5% cut deducted.") or L("The price addon is not loaded: gold at vendor prices.") end
    if State.dungeons() then return atAH and L("From your last %1 farms in each dungeon. 5% AH cut deducted.", ns.Run.RECENT) or L("From your last %1 farms in each dungeon, at vendor prices.", ns.Run.RECENT) end
    if not State.run then return "" end
    if not Farms.priced(State.run) then return atAH and L("The price addon was not loaded: gold at vendor only.") or L("The price addon is not loaded: farms are compared at vendor prices.") end
    local other = State.run.source and ns.Sources.of(State.run) -- not Auctionator
    if State.run == State.live then return other and L("Current AH prices (%1), fixed at Stop farm. 5% cut deducted.", other.name) or L("Current AH prices, fixed at Stop farm. 5% cut deducted.") end
    if other then return L("AH prices from %1 (%2), fixed at the end of this farm. 5% cut deducted.", Text.day(State.run.stop), other.name) end
    return L("AH prices from %1, fixed at the end of this farm. 5% cut deducted.", Text.day(State.run.stop))
end

-- What can change without a click: the farm in progress, a name or a price in any farm, the kind of price, the colorblind mode of the game, the gold and its reason, the time.
local function pulse()
    local run = Recorder.current()
    return table.concat({ run and tostring(run) .. #run.ev .. ":" .. #run.boss .. tostring(run.paused) or "", ns.Run.version, ns.Sources.kind(), tostring(Read.colorblind()), tostring(Read.plain(GetMoney())), tostring(Reasons.waiting()), math.floor(GetTime() / CALM) }, " ")
end
local last -- at the last drawing

function Window.draw()
    if not (win and win:IsShown()) then return end
    Skin.try(function() last = pulse() end)
    Skin.try(Skin.follow)
    -- Each on its own: after an error in one, the others are still right, "Stop farm" first.
    Skin.try(State.follow)
    Skin.try(Menu.draw)
    Skin.try(Question.draw)
    Skin.try(Search.draw)
    Skin.try(State.settle)
    if not State.big and State.page ~= "opts" and State.page ~= "gold" then -- the large graph and the wide pages hide them
        Skin.try(List.draw)
        if not Skin.try(Detail.draw) then Detail.clear() end
    end
    Skin.try(function() foot:SetText(footText()) end)
    Skin.try(Large.draw)
    Skin.try(GoldPage.draw)
    Skin.try(SettingsPage.draw)
    Skin.try(Welcome.draw)
end
State.changed = Window.draw

local function height() return Skin.art.top + BODY + FOOT + 6 end
local function part(x, width)
    local frame = CreateFrame("Frame", nil, win)
    frame:SetPoint("TOPLEFT", 6 + x, -Skin.art.top)
    frame:SetSize(width, BODY)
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
    win:SetSize(WIDTH, height())
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:EnableMouse(true)
    -- Before any art: after an error in it the window still has its place, and closes.
    local top = CreateFrame("Frame", nil, win) -- over the frame's art: title, badge, close. Dragging it moves the window.
    top:SetFrameLevel(win:GetFrameLevel() + 51)
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    top:SetHeight(Skin.art.top - 2)
    Controls.movable(win, "window", { "CENTER", "CENTER", 0, 0 }, top)
    UISpecialFrames[#UISpecialFrames + 1] = "MurgoldWindow"
    Skin.try(Menu.build, part(0, LEFT))
    local middle = part(LEFT, MIDDLE)
    Skin.try(List.build, middle)
    band(middle)
    local right = part(LEFT + MIDDLE, RIGHT)
    Skin.fill(right:CreateTexture(nil, "BACKGROUND"), "side"):SetAllPoints(right)
    Skin.try(Detail.build, right)

    for _, page in ipairs({ Large, GoldPage, SettingsPage }) do -- over the list and the detail
        local wide = part(LEFT, MIDDLE + RIGHT)
        wide:Hide()
        wide:SetFrameLevel(win:GetFrameLevel() + 30)
        wide:EnableMouse(true) -- nothing below takes a click
        wide:EnableMouseWheel(true)
        wide:SetScript("OnMouseWheel", ns.guard(function() end))
        Skin.fill(wide:CreateTexture(nil, "BACKGROUND"), "wide"):SetAllPoints(wide)
        Skin.try(page.build, wide)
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
        Skin.try(Skin.art.divider, divider)
        divider:SetPoint("TOP", win, "TOPLEFT", 6 + x, -Skin.art.top)
        divider:SetPoint("BOTTOM", win, "BOTTOMLEFT", 6 + x, 6 + FOOT)
    end
    Skin.try(Skin.art.window, win, front, top)
    local badge = top:CreateTexture(nil, "ARTWORK")
    badge:SetTexture("Interface\\AddOns\\Murgold\\Media\\Icon")
    local size, x, y = unpack(Skin.art.badge)
    badge:SetSize(size, size)
    badge:SetPoint("CENTER", win, "TOPLEFT", x, y)
    local letters, point, to, right, up = unpack(Skin.art.title)
    local title = Skin.label(top, letters, "page")
    title:SetPoint(point, win, to, right, up)
    title:SetText("Murgold")
    local close = CreateFrame("Button", nil, top)
    close:SetSize(30, 30) -- the theme gives it its place and its look; this one is for when it cannot
    close:SetPoint("TOPRIGHT", win, -6, -6)
    Skin.try(Skin.art.close, close)
    Controls.click(close, function() -- what is below it may be the farm bar with its Stop
        State.ask, State.hello, State.big, State.menu = false, false, false, false
        win:Hide()
    end)
    Skin.try(Question.build, win)
    Skin.try(Welcome.build, win)

    -- Escape hides the window: first it closes the question, the welcome, the large graph or the list of periods. Alt-Z hides it too, but then it is still "shown".
    win:SetScript("OnHide", ns.guard(function()
        if win:IsShown() or not (State.ask or State.hello or State.big or State.menu) then return end
        State.ask, State.hello, State.big, State.menu = false, false, false, false
        win:Show()
        Window.draw()
    end))
end

-- What /murgold and the minimap button open, on the page it had; the options page opens it on the settings.
function ns.open(page)
    if not win then build() end
    win:SetScale(math.min(1, UIParent:GetWidth() / (WIDTH + 30), UIParent:GetHeight() / (height() + 30)))
    if not win:IsShown() then Skin.try(State.resume) end -- an error in a list must not keep the window away
    win:Show()
    win:Raise()
    if page then State.set("page", page) else Window.draw() end
    Skin.try(Welcome.open) -- last: nothing in it can keep the window away
end

C_Timer.NewTicker(LIVE, ns.guard(function()
    if win and win:IsVisible() and pulse() ~= last then Window.draw() end
end))

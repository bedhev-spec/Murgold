-- The page of the player's choices, over the list and the detail: a card for each one, in sections, and the version. At the right, what opens Murgold and starts a farm.
local _, ns = ...
local Read, Sources, Skin, Controls, Canvas, Blocks, State, Nodes, L = ns.Read, ns.Sources, ns.Skin, ns.Controls, ns.Canvas, ns.Blocks, ns.State, ns.Nodes, ns.L
local SettingsPage = {}
ns.SettingsPage = SettingsPage

local WIDTH, PAD = 646, 14 -- of a card, and around what is in it
local SIDE = Skin.SIDE
local WORDS = SIDE - 49 -- of the shortcuts in it

local function aboutNodes()
    if Nodes.rival() then return L("Blackthornes_Farmer already sets the interact key: Murgold shows nothing.") end
    return L("From a few yards away. Keeps the game's interact key on while checked.")
end
-- Who tells the prices now: of the farm in progress, or of the next one. Its name comes apart: it is bold.
local function aboutPrices()
    local run, chosen = ns.Recorder.current(), Sources.chosen()
    local now = run and run.items[1] and Sources.of(run) or Sources.now()
    if now then return L("Now:"), now.name end
    return chosen and L("%1 is not loaded: no AH prices.", chosen.name) or L("No price addon is loaded.")
end
-- field: where MurgoldDB keeps the choice, nil for a new player. on: what it is there when the box is checked, true or nil.
-- about: the line below the name. done: what to do after a choice. choices: names side by side in place of a box, the first one is nil in the save.
local THEME = { name = L("Theme"), field = "theme", about = L("Flat and dark, or like the game's windows."), choices = { { name = "Murgold" }, { name = "Forever", key = "forever" } } }
local PRICES = { name = L("Auction prices"), field = "prices", about = aboutPrices, done = function() ns.Recorder.reprice() end, choices = { { name = L("Automatic") }, unpack(Sources.list) } }
local GAME = { L("In game"), { name = L("Offer to start a farm at a dungeon entrance"), field = "quiet", about = L("When solo: a small panel, once per visit.") },
    { name = L("Show a picture over herbs and ore"), field = "nodes", on = true, about = aboutNodes, done = Nodes.sync } }
local SECTIONS = {
    { L("Appearance"), THEME, { name = L("Show the minimap button"), field = "noMinimap", about = L("Without it, /murgold still opens the window."), done = function() ns.Launcher.show() end } },
    { L("Farms"), PRICES, { name = L("Compare selling and disenchanting"), field = "noCompare", about = L("Adds the tab Disenchanting to each farm. Disenchanting is a bet: its result is never guaranteed.") } },
    GAME,
}
local SHORTCUTS = {
    { L("Commands"), { "/murgold", L("Opens the window") }, { "/murgold rec", L("Starts or stops a farm") }, { "/murgold gold", L("Shows the current session") } },
    { L("Minimap button"), { L("Click"), L("Opens the window") }, { L("Shift+click"), L("Starts or stops a farm") }, { L("Drag"), L("Moves it") } },
}
local page, version, side, reload, refused

local function choose(one, value)
    MurgoldDB[one.field], refused = value, false
    if one.done then one.done() end
    State.changed()
end

-- y: the middle of the line, from the top.
local function label(frame, size, tint, x, y)
    local text = Skin.label(frame, size, tint)
    text:SetPoint("LEFT", frame, "TOPLEFT", x, -y)
    return text
end

-- The choices of a card side by side, the chosen one lit.
local function switch(card, one)
    local all = CreateFrame("Frame", nil, card)
    all:SetPoint("LEFT", card.title, "RIGHT", 14, 0)
    local dress, x = Skin.art.switch(all), 2
    one.buttons = {}
    for index, choice in ipairs(one.choices) do
        local b = CreateFrame("Button", nil, all)
        b.value = choice.key
        b.text = Skin.label(b, 14, "tabOn")
        b.text:SetPoint("CENTER")
        b.text:SetText(choice.name)
        b:SetSize(math.ceil(b.text:GetStringWidth()) + 28, 24)
        b:SetPoint("TOPLEFT", x, -2)
        b:SetScript("OnClick", function() choose(one, b.value) end)
        b.paint = dress(b)
        x = x + b:GetWidth() + 1
        one.buttons[index] = b
    end
    all:SetSize(x + 1, 28)
end

-- The button that applies another theme.
local function reloadButton(card)
    reload = Controls.second(card, 110, 28, L("Reload"), function()
        refused = InCombatLockdown()
        if refused then return State.changed() end
        ReloadUI()
    end)
    reload:SetPoint("LEFT", card.about, "RIGHT", 14, 0)
end

local function newCard(parent, one)
    local card = CreateFrame("Button", nil, parent)
    local high = one.choices -- its buttons are higher than a line
    card:SetSize(WIDTH, high and 78 or 56)
    Skin.art.option(card)(false)
    card.title, card.about = label(card, 14, "option", PAD, high and 23 or 19), label(card, 13, "muted", PAD, high and 55 or 38)
    card.title:SetText(one.name)
    if high then
        card:EnableMouse(false) -- only its names take a click
        switch(card, one)
        if one == THEME then reloadButton(card) end
        return card
    end
    local box = CreateFrame("Frame", nil, card)
    box:SetSize(18, 18)
    box:SetPoint("RIGHT", -PAD - 2, 0)
    card.check = Skin.art.check(box)
    card:SetScript("OnClick", function() choose(one, not MurgoldDB[one.field] or nil) end)
    return card
end

-- frame: as large as the list and the detail.
function SettingsPage.build(frame)
    page = frame
    local title = label(frame, 25, "page", 20, 31)
    title:SetText(L("Settings"))
    version = Skin.label(frame, 14, "caption")
    version:SetPoint("LEFT", title, "RIGHT", 14, -2)
    local last
    for _, section in ipairs(SECTIONS) do
        section.frame = CreateFrame("Frame", nil, frame)
        section.frame:SetAllPoints(frame)
        local band = CreateFrame("Frame", nil, section.frame)
        band:SetSize(WIDTH, 22)
        if last then band:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -12) else band:SetPoint("TOPLEFT", 20, -76) end
        Skin.art.section(band)
        label(band, 13, "section", 9, 11):SetText(section[1])
        last = band
        for index = 2, #section do
            local card = newCard(section.frame, section[index])
            card:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -8)
            section[index].card, last = card, card
        end
    end

    local right = CreateFrame("Frame", nil, frame)
    right:SetPoint("TOPRIGHT")
    right:SetPoint("BOTTOMRIGHT")
    right:SetWidth(SIDE)
    Skin.fill(right:CreateTexture(nil, "BACKGROUND"), "side"):SetAllPoints(right)
    local edge = right:CreateTexture(nil, "BORDER")
    Skin.art.divider(edge)
    edge:SetPoint("TOP", right, "TOPLEFT")
    edge:SetPoint("BOTTOM", right, "BOTTOMLEFT")
    local pane = CreateFrame("Frame", nil, right)
    pane:SetPoint("TOPLEFT", 11, -5)
    pane:SetPoint("BOTTOMRIGHT", -8, 5)
    Skin.art.card(pane)
    side = Canvas.new(CreateFrame("Frame", nil, pane))
    side.frame:SetPoint("TOPLEFT", 15, 0)
    side.frame:SetPoint("BOTTOMRIGHT")
end

local function drawCard(one, usable, about, strong)
    local card = one.card
    card.about:SetText(about)
    if strong and not card.strong then
        card.strong = Skin.label(card, 13, "heading")
        card.strong:SetPoint("LEFT", card.about, "RIGHT", 5, 0)
    end
    if card.strong then card.strong:SetText(strong or "") end
    if not card.check then return end
    card:EnableMouse(usable)
    card.check(not MurgoldDB[one.field] == not one.on, usable)
    Skin.dress(card.title, 14, usable and "option" or "muted")
end

local function shortcuts(c)
    local at = Skin.art.page
    c:text(L("Shortcuts"), 0, at.name, 20, "page")
    local y = at.about + 12
    for index = 1, MurgoldDB.noMinimap and 1 or 2 do
        local part = SHORTCUTS[index]
        c:text(part[1], 0, y, 14, "heading")
        for row = 2, #part do
            y = y + 27
            c:text(part[row][1], 0, y, 13, "text")
            c:text(part[row][2], WORDS, y, 13, "muted", "RIGHT")
            c:rect(0, y + 13, WORDS, 1, "rule")
        end
        y = y + 42
    end
end

function SettingsPage.draw()
    local on = State.page == "opts"
    page:SetShown(on)
    if not on then return end
    if MurgoldDB.nodes then Nodes.sync() end -- what Blackthornes_Farmer does may have changed: the page says what is true now
    version:SetText("Version " .. (C_AddOns.GetAddOnMetadata("Murgold", "Version") or "?"))
    GAME.frame:SetShown(not Read.gamepad()) -- with a gamepad the question is never asked and the picture never shown
    for _, section in ipairs(SECTIONS) do
        for index = 2, #section do
            local one = section[index]
            local usable = one.field ~= "nodes" or not Nodes.rival()
            if type(one.about) == "function" then drawCard(one, usable, one.about()) else drawCard(one, usable, one.about) end
        end
    end
    for _, b in ipairs(THEME.buttons) do b.paint(MurgoldDB.theme == b.value) end
    for _, b in ipairs(PRICES.buttons) do b.paint((Sources.chosen() or {}).key == b.value) end
    local other = MurgoldDB.theme ~= Skin.theme
    refused = refused and InCombatLockdown()
    if other then THEME.card.about:SetText(refused and L("Not possible in combat. Try again afterwards.") or L("Reload the interface to change the theme.")) end
    reload:SetShown(other)
    side:draw(shortcuts)
end

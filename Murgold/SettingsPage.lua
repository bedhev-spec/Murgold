-- The page of the player's choices, over the list and the detail: a card for each one, in sections on two tabs, the version, and a tab with the change log. At the right, what opens Murgold and starts a farm.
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
-- Who tells the prices now: of the farm in progress, or of the next one. Its name comes apart: it is bold. Third value: the colour when there is nobody.
local function aboutPrices()
    local run, chosen = ns.Recorder.current(), Sources.chosen()
    local now = run and run.items[1] and Sources.of(run) or Sources.now()
    if now then return L("Now:"), now.name end
    return chosen and L("%1 not found: no AH prices. Choose Automatic or install it.", chosen.name) or L("No price addon is loaded. We recommend Auctionator."), nil, "old"
end
-- field: where MurgoldDB keeps the choice, nil for a new player. on: what it is there when the box is checked, true or nil.
-- about: the line below the name. done: what to do after a choice. choices: names side by side in place of a box, the first one is nil in the save.
-- needs: a field that, when set, leaves this choice without effect. only: one that must be set for this choice to have an effect.
local function aboutOffer() return MurgoldDB.noAutoStart and L("When solo: a small panel, once per visit.") or L("Not needed: solo farms start by themselves.") end
local THEME = { name = L("Theme"), field = "theme", about = L("Flat and dark, or like the game's windows."), choices = { { name = "Murgold" }, { name = "Forever", key = "forever" } } }
local PRICES = { name = L("Auction prices"), field = "prices", about = aboutPrices, done = function() ns.Recorder.reprice() end, choices = { { name = L("Automatic") }, unpack(Sources.list) } }
local function small() ns.MiniBar.refresh() end
-- pad: false for what a gamepad never gets: the question is never asked and the picture never shown.
-- tab: of a section, as State.optTab.
local SECTIONS = {
    { L("Appearance"), tab = "cards", THEME, { name = L("Show the minimap button"), field = "noMinimap", about = L("Without it, /murgold still opens the window."), done = function() ns.Launcher.show() end },
        { name = L("Show a picture over herbs and ore"), field = "nodes", on = true, pad = false, about = aboutNodes, done = Nodes.sync } },
    { L("Session widget"), tab = "cards", { name = L("Show the widget when no farm is recorded"), field = "noMini", about = L("Your balance and gold per hour. A farm always has its own bar."), done = small },
        { name = L("Show the armor on it"), field = "miniArmor", on = true, needs = "noMini", about = L("Your most worn item, from green to red."), done = small },
        { name = L("Show the free bag slots on it"), field = "miniBags", on = true, needs = "noMini", about = L("Green when empty, red when nearly full."), done = small } },
    { L("Start and stop"), tab = "farms", { name = L("Start a dungeon farm automatically when solo"), field = "noAutoStart", about = L("When you enter without a group. If you leave without loot, it is not kept.") },
        { name = L("Offer to start a farm at a dungeon entrance"), field = "quiet", only = "noAutoStart", pad = false, about = aboutOffer },
        { name = L("When solo, stop once the final boss is looted"), field = "autoStop", on = true, about = L("If Murgold knows that boss. Other bosses still alive? Loot it last.") } },
    { L("Prices and notes"), tab = "farms", PRICES, { name = L("Compare selling and disenchanting"), field = "noCompare", about = L("Adds the tab Disenchanting to farms with AH prices. Its result is never guaranteed.") },
        { name = L("Note my buffs and consumables during a farm"), field = "noBuffs", about = L("A dungeon then says if a buff made you faster.") } },
}
local SHORTCUTS = {
    { L("Commands"), { "/murgold", L("Opens the window") }, { "/murgold rec", L("Starts or stops a farm") }, { "/murgold pause", L("Pauses or resumes a farm") }, { "/murgold gold", L("Shows the current session") } },
    { L("Minimap button"), { L("Click"), L("Opens the window") }, { L("Shift+click"), L("Starts or stops a farm") }, { L("Drag"), L("Moves it") } },
}
local page, view, version, side, reload, refused, log, open -- open: the tab that was drawn last
local tabs, texts = {}, {} -- texts: of the change log, each one below the one before
local HIGH = 504 -- of the cards that show; the rest scrolls

local function choose(one, value)
    if not State.calm() then return end -- the second click of a double click on the welcome, that was over the cards
    MurgoldDB[one.field], refused = value, false
    if one.done then one.done() end
    State.set("page", "opts")
end

-- y: the middle of the line, from the top.
local function label(frame, size, tint, x, y)
    local text = Skin.label(frame, size, tint)
    text:SetPoint("LEFT", frame, "TOPLEFT", x, -y)
    return text
end

-- The choices of a card, beside its name. chosen: as the save has it.
local function drawChoices(one, chosen)
    one.canvas:draw(function(c)
        local list = {}
        for index, choice in ipairs(one.choices) do list[index] = { choice.name, choice.key == chosen, function() choose(one, choice.key) end } end
        one.canvas.frame:SetWidth(Blocks.choices(c, 0, 14, list, true))
    end)
end

-- The button that applies another theme.
local function reloadButton(card)
    reload = Controls.second(card, 110, 28, L("Reload"), function()
        refused = InCombatLockdown()
        if refused then return State.set("page", "opts") end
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
        one.canvas = Canvas.new(CreateFrame("Frame", nil, card))
        one.canvas.frame:SetPoint("LEFT", card.title, "RIGHT", 14, 0)
        one.canvas.frame:SetSize(1, 28)
        if one == THEME then reloadButton(card) end
        return card
    end
    card.about:SetWidth(WIDTH - 2 * PAD - 32) -- a long text is cut before the box
    card.about:SetJustifyH("LEFT")
    local box = CreateFrame("Frame", nil, card)
    box:SetSize(18, 18)
    box:SetPoint("RIGHT", -PAD - 2, 0)
    card.check = Skin.art.check(box)
    card:SetScript("OnClick", function() choose(one, not MurgoldDB[one.field] or nil) end)
    return card
end

-- A band with a name, at the top.
local function newBand(parent, name)
    local band = CreateFrame("Frame", nil, parent)
    band:SetSize(WIDTH, 22)
    band:SetPoint("TOPLEFT", 0, -4)
    Skin.art.section(band)
    label(band, 13, "section", 9, 11):SetText(name)
    return band
end

-- The change log: a band for each version, a title for each part, a dash before each line. The texts hang on each other, so a line that wraps moves what follows.
local function buildLog(parent)
    log = CreateFrame("Frame", nil, parent)
    log:SetAllPoints(parent)
    local last, at -- at: how far the last one is from the left
    local function add(text, size, tint, x, gap)
        local one = Skin.label(log, size, tint)
        one:SetPoint("TOPLEFT", last, "BOTTOMLEFT", x - at, -gap)
        one:SetWidth(WIDTH - x - 9)
        one:SetJustifyH("LEFT")
        one:SetWordWrap(true)
        one:SetText(text)
        one.gap, last, at = gap, one, x
        texts[#texts + 1] = one
    end
    for _, entry in ipairs(ns.Changelog) do
        local band = newBand(log, "Version " .. entry.version)
        if last then band:SetPoint("TOPLEFT", last, "BOTTOMLEFT", -at, -16) end
        last, at = band, 0
        for index, part in ipairs(entry) do
            add(part[1], 14, "heading", 9, index > 1 and 14 or 8)
            for i = 2, #part do
                add(part[i], 13, "body", 23, 6)
                local dash = Skin.label(log, 13, "body")
                dash:SetPoint("TOPRIGHT", last, "TOPLEFT", -6, 0)
                dash:SetText("-")
            end
        end
    end
end

-- frame: as large as the list and the detail.
function SettingsPage.build(frame)
    page = frame
    local title = label(frame, 25, "page", 20, 31)
    title:SetText(L("Settings"))
    version = Skin.label(frame, 14, "caption")
    version:SetPoint("LEFT", title, "RIGHT", 14, -2)
    view = Controls.scroll(frame, WIDTH, HIGH)
    view:SetPoint("TOPLEFT", 20, -72)
    for _, section in ipairs(SECTIONS) do
        section.frame = CreateFrame("Frame", nil, view.child)
        section.frame:SetAllPoints(view.child)
        section.band = newBand(section.frame, section[1])
        for index = 2, #section do section[index].card = newCard(section.frame, section[index]) end
    end
    buildLog(view.child)
    local x = 20 + WIDTH -- the tabs end where the cards do, over them
    for _, one in ipairs({ { "log", L("Change log") }, { "farms", "Farms" }, { "cards", L("General") } }) do
        local tab = Controls.tab(frame, one[2], function() State.set("optTab", one[1]) end)
        x = x - tab:GetWidth()
        tab:SetPoint("TOPLEFT", x, -32) -- on the line below the title
        x, tabs[one[1]] = x - 4, tab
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

local function drawCard(one, usable, about, strong, tint)
    local card = one.card
    card.about:SetText(about)
    Skin.dress(card.about, 13, tint or "muted")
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

-- Puts what shows of the open tab one below the other. Returns its height, with the room below the last one.
local function arrange()
    local tall = 4
    log:SetShown(open == "log")
    for _, section in ipairs(SECTIONS) do
        section.frame:SetShown(section.tab == open)
        if section.tab == open then
            if tall > 4 then tall = tall + 12 end
            section.band:SetPoint("TOPLEFT", 0, -tall)
            tall = tall + 22
            for index = 2, #section do
                local one = section[index]
                one.card:SetShown(one.pad ~= false or not Read.gamepad())
                if one.card:IsShown() then
                    one.card:SetPoint("TOPLEFT", 0, -tall - 8)
                    tall = tall + 8 + one.card:GetHeight()
                end
            end
        end
    end
    if open ~= "log" then return tall + 12 end
    for _, one in ipairs(texts) do tall = tall + one.gap + one:GetStringHeight() end
    return math.ceil(tall) + #ns.Changelog * (22 + 16)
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
    if on and (not page:IsShown() or open ~= State.optTab) then view:Top() end -- opened, or another tab: from its top. A click on a card does not move it
    page:SetShown(on)
    if not on then return end
    if MurgoldDB.nodes then Nodes.sync() end -- what Blackthornes_Farmer does may have changed: the page says what is true now
    version:SetText("Version " .. (C_AddOns.GetAddOnMetadata("Murgold", "Version") or "?"))
    for key, tab in pairs(tabs) do tab:Select(key == State.optTab) end
    open = State.optTab
    view:Fit(arrange())
    for _, section in ipairs(SECTIONS) do
        for index = 2, #section do
            local one = section[index]
            local usable = (one.field ~= "nodes" or not Nodes.rival()) and not (one.needs and MurgoldDB[one.needs]) and not (one.only and not MurgoldDB[one.only])
            if type(one.about) == "function" then drawCard(one, usable, one.about()) else drawCard(one, usable, one.about) end
        end
    end
    drawChoices(THEME, MurgoldDB.theme)
    drawChoices(PRICES, (Sources.chosen() or {}).key)
    local other = MurgoldDB.theme ~= Skin.theme
    refused = refused and InCombatLockdown()
    if other then THEME.card.about:SetText(refused and L("Not possible in combat. Try again afterwards.") or L("Reload the interface to change the theme.")) end
    reload:SetShown(other)
    side:draw(shortcuts)
end

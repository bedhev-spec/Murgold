-- The page of the player's choices, over the list and the detail: a card for each one, in two sections, and the version. At the right, what opens Murgold and starts a farm.
local _, ns = ...
local Read, Skin, Controls, Canvas, Blocks, State, Nodes = ns.Read, ns.Skin, ns.Controls, ns.Canvas, ns.Blocks, ns.State, ns.Nodes
local SettingsPage = {}
ns.SettingsPage = SettingsPage

local WIDTH, PAD = 646, 14 -- of a card, and around what is in it
local SIDE = 378 -- as wide as the detail

local function aboutNodes()
    if Nodes.rival() then return { "Blackthornes_Farmer change déjà ces réglages du jeu :", "Murgold ne montre rien, pour ne pas le gêner." } end
    return { "Au-dessus du plus proche, à quelques mètres. Tant que c'est coché, Murgold allume", "la touche d'interaction du jeu et ses icônes, et la fait chercher plus loin, tout autour", "de toi. Tes réglages reviennent ensuite." }
end
-- field: where MurgoldDB keeps the choice, nil for a new player. on: what it is there when the box is checked, true or nil.
-- about: the lines below the name, 3 at most. done: what to do after a choice.
local THEME = { name = "Thème", field = "theme", about = { "Plat et sombre, ou comme les fenêtres du jeu." } }
local SECTIONS = {
    { "Apparence", THEME, { name = "Afficher le bouton de la minicarte", field = "noMinimap", about = { "Sans lui, la fenêtre s'ouvre toujours avec /murgold." }, done = function() ns.Launcher.show() end } },
    { "En jeu", { name = "Proposer un farm à l'entrée d'un donjon", field = "quiet", about = { "En solo : un petit panneau, une fois par visite." } },
        { name = "Montrer une image sur les plantes et les minerais", field = "nodes", on = true, about = aboutNodes, done = Nodes.sync } },
}
local SHORTCUTS = {
    { "Commandes", { "/murgold", "Ouvre la fenêtre" }, { "/murgold rec", "Commence ou arrête un farm" }, { "/murgold gold", "Affiche la session en cours" } },
    { "Bouton de la minicarte", { "Clic", "Ouvre la fenêtre" }, { "Maj+clic", "Commence ou arrête un farm" }, { "Glisser", "Le déplace" } },
}
local page, version, side, reload, refused
local themes = {}

local function choose(one, value)
    MurgoldDB[one.field], refused = value, false
    State.changed()
    if one.done then one.done() end
end

-- y: the middle of the line, from the top.
local function label(frame, size, tint, x, y)
    local text = Skin.label(frame, size, tint)
    text:SetPoint("LEFT", frame, "TOPLEFT", x, -y)
    return text
end

-- The two themes side by side, the chosen one lit, and the button that applies another one.
local function themeChoice(card)
    local both = CreateFrame("Frame", nil, card)
    both:SetPoint("LEFT", card.title, "RIGHT", 14, 0)
    local dress, x = Skin.art.switch(both), 2
    for index, name in ipairs({ "Murgold", "Forever" }) do
        local b = CreateFrame("Button", nil, both)
        b.value = index == 2 and "forever" or nil
        b.text = Skin.label(b, 14, "tabOn")
        b.text:SetPoint("CENTER")
        b.text:SetText(name)
        b:SetSize(math.ceil(b.text:GetStringWidth()) + 28, 24)
        b:SetPoint("TOPLEFT", x, -2)
        b:SetScript("OnClick", function() choose(THEME, b.value) end)
        b.paint = dress(b)
        x = x + b:GetWidth() + 1
        themes[index] = b
    end
    both:SetSize(x + 1, 28)
    reload = Controls.second(card, 110, 28, "Recharger", function()
        refused = InCombatLockdown()
        if refused then return State.changed() end
        ReloadUI()
    end)
    reload:SetPoint("LEFT", card.lines[1], "RIGHT", 14, 0)
end

local function newCard(parent, one)
    local card = CreateFrame("Button", nil, parent)
    card:SetSize(WIDTH, 78)
    Skin.art.option(card)(false)
    local first, step = 19, 19
    if one == THEME then first, step = 23, 32 end -- its buttons are higher than a line
    card.title, card.lines = label(card, 14, "option", PAD, first), {}
    card.title:SetText(one.name)
    for line = 1, 3 do card.lines[line] = label(card, 13, "muted", PAD, first + line * step) end
    if one == THEME then
        card:EnableMouse(false) -- only its two names take a click
        themeChoice(card)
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
    title:SetText("Réglages")
    version = Skin.label(frame, 14, "caption")
    version:SetPoint("LEFT", title, "RIGHT", 14, -2)
    local last
    for _, section in ipairs(SECTIONS) do
        section.frame = CreateFrame("Frame", nil, frame)
        section.frame:SetAllPoints(frame)
        local band = CreateFrame("Frame", nil, section.frame)
        band:SetSize(WIDTH, 22)
        if last then band:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -26) else band:SetPoint("TOPLEFT", 20, -82) end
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

local function drawCard(one, about, usable)
    local card = one.card
    for line, text in ipairs(card.lines) do text:SetText(about[line] or "") end
    if not card.check then return end
    card:SetHeight(37 + 19 * #about)
    card:EnableMouse(usable)
    card.check(not MurgoldDB[one.field] == not one.on, usable)
    Skin.dress(card.title, 14, usable and "option" or "muted")
end

local function shortcuts(c)
    local at = Skin.art.page
    c:text("Raccourcis", 0, at.name, 20, "page")
    local y = at.about + 12
    for index = 1, MurgoldDB.noMinimap and 1 or 2 do
        local part = SHORTCUTS[index]
        c:text(part[1], 0, y, 14, "heading")
        for row = 2, #part do
            y = y + 27
            c:text(part[row][1], 0, y, 13, "text")
            c:text(part[row][2], Blocks.WIDTH, y, 13, "muted", "RIGHT")
            c:rect(0, y + 13, Blocks.WIDTH, 1, "rule")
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
    SECTIONS[2].frame:SetShown(not Read.gamepad()) -- with a gamepad the question is never asked and the picture never shown
    for _, section in ipairs(SECTIONS) do
        for index = 2, #section do
            local one = section[index]
            drawCard(one, type(one.about) == "function" and one.about() or one.about, one.field ~= "nodes" or not Nodes.rival())
        end
    end
    for _, b in ipairs(themes) do b.paint(MurgoldDB.theme == b.value) end
    local other = MurgoldDB.theme ~= Skin.theme
    refused = refused and InCombatLockdown()
    if other then THEME.card.lines[1]:SetText(refused and "Impossible en combat. Réessaie après." or "Recharge l'interface pour changer de thème.") end
    reload:SetShown(other)
    side:draw(shortcuts)
end

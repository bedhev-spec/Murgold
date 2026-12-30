-- The first time the widget shows: what it is, its two options, keep it or hide it. Both are in the middle of the screen until an answer, once for all characters: MurgoldDB.miniSeen.
local _, ns = ...
local plain, Skin, Controls, Prompt, Slot, State, L = ns.Read.plain, ns.Skin, ns.Controls, ns.Prompt, ns.Slot, ns.State, ns.L
local Intro = {}
ns.Intro = Intro

local WIDTH, EDGE, GAP = 390, 18, 20 -- GAP: to the widget
local WIDE = WIDTH - 2 * EDGE
local WORDS = 28 -- from the left of what stands before a text to that text
local panel, shine -- made when they are first wanted; false after an error
local since -- when the panel came
-- Else the second click of a double click on what was there before, such as the result of a farm, is a choice.
local function calm() return GetTime() - since >= .5 end

local function words(top)
    local text = Skin.label(panel, 14, "ask")
    text:SetWidth(WIDE - WORDS)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(true)
    text:SetSpacing(3)
    if top then text:SetPoint("TOPLEFT", EDGE + WORDS, -top) end
    return text
end

-- A box for one of the options of the widget, as on the page of the settings.
local function option(name, field, changed)
    local one = CreateFrame("Button", nil, panel)
    one:SetSize(WIDE, 22)
    local box = CreateFrame("Frame", nil, one)
    box:SetSize(18, 18)
    box:SetPoint("LEFT")
    local check, text = Skin.art.check(box), Skin.label(one, 14, "ask")
    text:SetPoint("LEFT", WORDS, 0)
    text:SetText(name)
    one:SetScript("OnClick", function()
        if not calm() then return end
        MurgoldDB[field] = not MurgoldDB[field] or nil
        changed()
        State.changed()
    end)
    function one.look() check(MurgoldDB[field] ~= nil, true) end
    return one
end

local function build(bar, changed)
    local function answer(hide)
        return function()
            if not calm() then return end
            MurgoldDB.miniSeen = true
            if hide then MurgoldDB.noMini = true end
            if Intro.hide(not hide) then Skin.arrive(bar) end -- first: whatever fails next, it is gone and stays away
            changed()
            State.changed()
        end
    end
    panel = Prompt.new(bar, { L("Keep it"), answer(false) }, { L("Hide it"), answer(true) }, EDGE, { WIDE - 120, 112, 36 })
    panel:Hide()
    panel:SetFrameLevel(bar:GetFrameLevel() + 10) -- over the light around the widget
    Slot.handle(panel) -- dragging it moves the widget
    Prompt.brand(panel, WIDTH, EDGE, L("The Murgold widget"))

    panel.start = words(70)
    local dot = CreateFrame("Frame", nil, panel)
    dot:SetSize(16, 16)
    dot:SetPoint("TOPLEFT", EDGE, -70)
    Skin.glyph(Skin.target(dot, "record"), "ring", "caption") -- as on the widget
    panel.gold = words()
    panel.gold:SetPoint("TOPLEFT", panel.start, "BOTTOMLEFT", 0, -10)
    panel.gold:SetText(L("Shows your gold since login, and your gold per hour after 5 minutes. Drag it anywhere."))
    local coin = Skin.label(panel, 14, "coin")
    coin:SetPoint("TOP", panel.gold, "TOPLEFT", 8 - WORDS, 0)
    coin:SetText("g")
    local line = Skin.fill(panel:CreateTexture(nil, "ARTWORK"), "line")
    line:SetSize(WIDE, 1)
    line:SetPoint("TOPLEFT", panel.gold, "BOTTOMLEFT", -WORDS, -14)
    panel.armor = option(L("Show the armor on it"), "miniArmor", changed)
    panel.armor:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -10)
    panel.bags = option(L("Show the free bag slots on it"), "miniBags", changed)
    panel.bags:SetPoint("TOPLEFT", panel.armor, "BOTTOMLEFT", 0, -6)

    local tick = CreateFrame("Frame", nil, panel.yes)
    tick:SetSize(18, 18)
    tick:SetPoint("RIGHT", panel.yes.text, "LEFT", -5, 0)
    for _, stroke in ipairs(Skin.tick(tick)) do Skin.fill(stroke, "onMain") end
    panel.yes.text:SetPoint("CENTER", 11, 0)
    Controls.tip(panel.yes, function(tip) tip:SetText(L("You can hide it later in Murgold > Settings."), unpack(Skin.color.tip)) end)
    Controls.tip(panel.no, function(tip) tip:SetText(L("You can show it again in Murgold > Settings."), unpack(Skin.color.tip)) end)
end

-- Under the widget, or above it when there is no room.
local function look(bar)
    panel.start:SetText(MurgoldDB.noMinimap and L("Starts a farm.") or L("Starts a farm. Shift+click on the minimap button still works."))
    panel.armor.look()
    panel.bags.look()
    local high = math.ceil(70 + panel.start:GetStringHeight() + 10 + panel.gold:GetStringHeight() + 14 + 1 + 10 + 22 + 6 + 22 + 14 + 36 + 16)
    panel:SetSize(WIDTH, high)
    if not panel:IsShown() then Slot.center(WIDTH, Slot.HEIGHT + GAP + high) end -- before the look at the room below
    local above = (plain(bar:GetBottom()) or high + GAP) < high + GAP
    if panel.above ~= above then
        panel.above = above
        panel:ClearAllPoints()
        panel:SetPoint(above and "BOTTOMLEFT" or "TOPLEFT", bar, above and "TOPLEFT" or "BOTTOMLEFT", 0, above and GAP or -GAP)
    end
    if panel:IsShown() then return end
    since = GetTime()
    panel:Show()
end

function Intro.open() return panel and panel:IsShown() or false end
-- How wide the widget is with it.
function Intro.room() return Intro.open() and WIDTH or 0 end

-- Whether the widget can be there: until an answer not in a fight, as this panel comes with it, over the character.
-- Intro.after: set by a later file that has something to present first. True while the widget waits for it.
function Intro.calm() return MurgoldDB.miniSeen or panel == false or not (Intro.after and Intro.after()) and plain(InCombatLockdown()) == false end

-- The stars on the widget. Without them the panel is still there.
local function light(bar)
    if shine == nil then
        local ok, made = Skin.try(ns.Shine.new, bar)
        shine = ok and made or false
    end
    if shine then shine:Show() end
end

-- Also when the widget goes: at once, as what fades can still be clicked. stay: see Slot.home. True when the widget moved.
function Intro.hide(stay)
    if panel then panel:Hide() end
    if shine then shine:Hide() end
    return Slot.home(stay)
end

-- At each look at the widget while it shows. changed: called after a choice.
function Intro.refresh(bar, changed)
    if panel == false then return end
    if not MurgoldDB.miniSeen and (panel or Skin.try(build, bar, changed)) and Skin.try(look, bar) then return light(bar) end
    Intro.hide()
    if not MurgoldDB.miniSeen then panel = false end
end

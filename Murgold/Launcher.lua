-- Two ways in: the minimap button, that the player can hide (MurgoldDB.noMinimap), and the page in the game's Options > AddOns, that opens the settings.
local _, ns = ...
local Controls, plain, L = ns.Controls, ns.Read.plain, ns.L
local Launcher = {}
ns.Launcher = Launcher
local MEDIA = "Interface\\AddOns\\Murgold\\Media\\"

local function minimapButton()
    local b = CreateFrame("Button", "MurgoldMinimapButton", Minimap)
    b:SetSize(32, 32)
    b:SetFrameStrata("MEDIUM")
    b:RegisterForDrag("LeftButton")
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(b)
    icon:SetTexture(MEDIA .. "Minimap")
    local function shade(tint) return function() icon:SetVertexColor(tint, tint, tint) end end
    local function place()
        local angle = math.rad(tonumber(MurgoldDB.minimap) or 200) -- WhoWho's button starts at 225
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * Minimap:GetWidth() / 2, math.sin(angle) * Minimap:GetHeight() / 2)
    end
    local function follow()
        local x, y = GetCursorPosition()
        local scale, cx, cy = Minimap:GetEffectiveScale(), Minimap:GetCenter()
        if not cx then return end
        MurgoldDB.minimap = math.deg(math.atan2(y / scale - cy, x / scale - cx))
        place()
    end
    Controls.click(b, function() if IsShiftKeyDown() then ns.Recorder.toggle() else ns.open() end end)
    b:SetScript("OnMouseDown", ns.guard(shade(.72)))
    b:SetScript("OnMouseUp", ns.guard(shade(1)))
    b:SetScript("OnDragStart", ns.guard(function() b:SetScript("OnUpdate", ns.guard(follow)) end))
    local function drop() b:SetScript("OnUpdate", nil) end
    b:SetScript("OnDragStop", ns.guard(drop))
    b:SetScript("OnHide", ns.guard(drop)) -- the interface was hidden during the drag
    b:SetScript("OnEnter", ns.guard(function()
        icon:SetVertexColor(.9, .9, .9)
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:SetText("Murgold")
        GameTooltip:AddLine(L("Click to open"), .7, .7, .7)
        GameTooltip:AddLine(L("Shift+click to start or stop a farm"), .7, .7, .7)
        GameTooltip:AddLine(L("Drag to move"), .7, .7, .7)
        GameTooltip:Show()
    end))
    b:SetScript("OnLeave", ns.guard(function()
        icon:SetVertexColor(1, 1, 1)
        GameTooltip:Hide()
    end))
    Minimap:HookScript("OnSizeChanged", ns.guard(place))
    place()
    function Launcher.show() b:SetShown(not MurgoldDB.noMinimap) end -- again after a choice in the settings
    Launcher.show()
end

-- Not in combat, and not with unapplied settings: closing would then ask to discard them.
local function closeOptions()
    local panel = SettingsPanel
    if not panel or plain(InCombatLockdown()) ~= false or not plain(panel:IsShown()) then return end
    if panel.HasUnappliedSettings and plain(panel:HasUnappliedSettings()) ~= false then return end
    pcall(panel.Close, panel, true)
end

local function optionsPage()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local page = CreateFrame("Frame", nil, UIParent)
    page:Hide()
    local above = page:CreateTexture(nil, "ARTWORK")
    above:SetSize(128, 128)
    above:SetPoint("TOP", page, "CENTER", 0, 180)
    above:SetTexture(MEDIA .. "Icon")
    local function line(font, gap, text)
        local label = page:CreateFontString(nil, "OVERLAY", font)
        label:SetPoint("TOP", above, "BOTTOM", 0, -gap)
        label:SetText(text)
        above = label
        return label
    end
    line("GameFontNormalHuge", 8, "Murgold")
    line("GameFontHighlightMedium", 6, L("Your farms, and what they bring in"))
    line("GameFontHighlightMedium", 4, "Version " .. (C_AddOns.GetAddOnMetadata("Murgold", "Version") or "?")):SetTextColor(.6, .6, .6)
    local button = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    button:SetSize(220, 40)
    button:SetPoint("TOP", above, "BOTTOM", 0, -40)
    button:SetText(L("Open the settings"))
    Controls.click(button, function() ns.open("opts") closeOptions() end) -- the window opens over it
    local note = line("GameFontHighlightMedium", 40, "")
    -- With the gamepad interface a click on such a page hung the client in another addon: a sentence replaces the button.
    page:SetScript("OnShow", ns.guard(function()
        local pad = ns.Read.gamepad() or false
        button:SetShown(not pad)
        note:SetText(MurgoldDB.noMinimap and L("Open Murgold with /murgold.") or L("Open Murgold with its minimap button."))
        note:SetShown(pad)
    end))
    Settings.RegisterAddOnCategory((Settings.RegisterCanvasLayoutCategory(page, "Murgold")))
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", ns.guard(function()
    minimapButton()
    optionsPage()
end))

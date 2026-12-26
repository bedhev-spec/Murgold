-- Two ways in: the minimap button, and the page in the game's Options > AddOns. Both call ns.open().
local _, ns = ...
local plain = ns.Read.plain
local Launcher = {}
ns.Launcher = Launcher
local THEMES = { { "Forever" }, { "Modern", "modern" } } -- as shown, and as saved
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
        local angle = math.rad(MurgoldDB.minimap or 200) -- WhoWho's button starts at 225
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
    b:SetScript("OnClick", function() ns.open() end)
    b:SetScript("OnMouseDown", shade(.72))
    b:SetScript("OnMouseUp", shade(1))
    b:SetScript("OnDragStart", function() b:SetScript("OnUpdate", follow) end)
    local function drop() b:SetScript("OnUpdate", nil) end
    b:SetScript("OnDragStop", drop)
    b:SetScript("OnHide", drop) -- the interface was hidden during the drag
    b:SetScript("OnEnter", function()
        icon:SetVertexColor(.9, .9, .9)
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:SetText("Murgold")
        GameTooltip:AddLine("Clic pour ouvrir", .7, .7, .7)
        GameTooltip:AddLine("Glisser pour déplacer", .7, .7, .7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        icon:SetVertexColor(1, 1, 1)
        GameTooltip:Hide()
    end)
    Minimap:HookScript("OnSizeChanged", place)
    place()
end

-- Not in combat, and not with unapplied settings: closing would then ask to discard them.
local function closeOptions()
    local panel = SettingsPanel
    if not panel or plain(InCombatLockdown()) ~= false or not plain(panel:IsShown()) then return end
    if panel.HasUnappliedSettings and plain(panel:HasUnappliedSettings()) ~= false then return end
    pcall(panel.Close, panel, true)
end

-- "Thème :" and its two choices, on one line. Returns what shows it: the choice, and what to type when it is not the look in use.
-- The game does not let an addon reload the interface, even from a click.
local function themeLine(page, above)
    local all, radios = {}, {}
    local function words(text)
        local label = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightMedium")
        label:SetText(text)
        all[#all + 1] = label
        return label
    end
    local title, reload = words("Thème :"), words("Tape /reload pour changer de thème.")
    title:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -20)
    reload:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
    reload:SetTextColor(1, .82, 0)
    local function show(on)
        for _, part in ipairs(all) do part:SetShown(on) end
        for index, one in ipairs(THEMES) do radios[index]:SetChecked(one[2] == MurgoldDB.theme) end
        reload:SetShown(on and MurgoldDB.theme ~= ns.Skin.theme)
    end
    local last = title
    for index, one in ipairs(THEMES) do
        local radio, name = CreateFrame("CheckButton", nil, page, "UIRadioButtonTemplate"), words(one[1])
        radio:SetSize(20, 20)
        radio:SetPoint("LEFT", last, "RIGHT", index == 1 and 12 or 20, 0)
        name:SetPoint("LEFT", radio, "RIGHT", 5, 0)
        radio:SetHitRectInsets(0, -name:GetStringWidth() - 5, 0, 0) -- the words too
        radio:SetScript("OnClick", function()
            MurgoldDB.theme = one[2]
            show(true)
        end)
        radios[index], all[#all + 1], last = radio, radio, name
    end
    return show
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
    line("GameFontHighlightMedium", 6, "Tes farms, et ce qu'ils rapportent")
    line("GameFontHighlightMedium", 4, "Version " .. (C_AddOns.GetAddOnMetadata("Murgold", "Version") or "?")):SetTextColor(.6, .6, .6)
    local button = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    button:SetSize(220, 40)
    button:SetPoint("TOP", above, "BOTTOM", 0, -40)
    button:SetText("Ouvrir Murgold")
    button:SetScript("OnClick", function() ns.open() closeOptions() end)
    local ask = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    ask:SetSize(26, 26)
    local about = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightMedium")
    about:SetPoint("TOP", button, "BOTTOM", 15, -28)
    about:SetText("À l'entrée d'un donjon, en solo, proposer un farm")
    ask:SetPoint("RIGHT", about, "LEFT", -4, 0)
    ask:SetHitRectInsets(0, -about:GetStringWidth() - 4, 0, 0) -- the words too
    ask:SetScript("OnClick", function() MurgoldDB.quiet = not ask:GetChecked() or nil end)
    local theme = themeLine(page, about)
    local note = line("GameFontHighlightMedium", 40, "Ouvre Murgold avec son bouton sur la minicarte.")
    -- With the gamepad interface a click on such a page hung the client in another addon: a sentence replaces all there is to click.
    page:SetScript("OnShow", function()
        local pad = ns.Read.gamepad() or false
        button:SetShown(not pad)
        ask:SetShown(not pad)
        about:SetShown(not pad)
        ask:SetChecked(not MurgoldDB.quiet)
        theme(not pad)
        note:SetShown(pad)
    end)
    Settings.RegisterAddOnCategory((Settings.RegisterCanvasLayoutCategory(page, "Murgold")))
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    minimapButton()
    optionsPage()
end)

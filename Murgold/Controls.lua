-- What reacts to the mouse, in the client's own art: buttons, tabs, scroll views, tooltips, dragging.
local _, ns = ...
local Skin = ns.Skin
local Controls = {}
ns.Controls = Controls

-- Dragged by handle, the frame itself by default. Its place is kept in MurgoldDB[key].
function Controls.movable(frame, key, first, handle)
    handle = handle or frame
    local at = MurgoldDB[key] or first
    frame:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    local moving
    local function drop()
        if not moving then return end
        moving = false
        frame:StopMovingOrSizing()
        local point, _, screen, x, y = frame:GetPoint(1)
        MurgoldDB[key] = { point, screen, x, y }
    end
    handle:SetScript("OnDragStart", function()
        moving = true
        frame:StartMoving()
    end)
    handle:SetScript("OnDragStop", drop)
    handle:SetScript("OnHide", drop) -- hidden in the middle of a drag, by Escape or a macro
end

-- Tooltip under the mouse. fill(GameTooltip) writes it; nothing is shown when it returns false. Returns what writes it again.
function Controls.tip(frame, fill)
    local function show()
        GameTooltip:SetOwner(frame, "ANCHOR_BOTTOM")
        if fill(GameTooltip) ~= false then GameTooltip:Show() else GameTooltip:Hide() end
    end
    frame:HookScript("OnEnter", show)
    local function hide() if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end end
    frame:HookScript("OnLeave", hide)
    frame:HookScript("OnHide", hide)
    return show
end

-- paint(state) with "normal", "hover", "pressed" or "disabled".
local function states(b, paint)
    b:SetScript("OnMouseDown", function() if b:IsEnabled() then paint("pressed") end end)
    b:SetScript("OnMouseUp", function() if b:IsEnabled() then paint(b.over and "hover" or "normal") end end)
    b:SetScript("OnEnter", function()
        b.over = true
        if b:IsEnabled() then paint("hover") end
    end)
    b:SetScript("OnLeave", function()
        b.over = false
        if b:IsEnabled() then paint("normal") end
    end)
    b:SetScript("OnEnable", function() paint(b.over and "hover" or "normal") end)
    b:SetScript("OnDisable", function() -- a disabled button may not be told that the mouse left
        b.over = false
        paint("disabled")
    end)
    b:SetScript("OnHide", function() -- nor a hidden one
        b.over = false
        if b:IsEnabled() then paint("normal") end
    end)
    paint("normal")
end

local function button(parent, width, height, caption, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    b.text = Skin.label(b, 14)
    b.text:SetPoint("CENTER")
    b.text:SetText(caption)
    b:SetScript("OnClick", click)
    return b
end

-- The big red button. Its ends keep the shape of their art, 114x128 and 292x128, so on a narrow button the right one is cut.
function Controls.red(parent, width, height, caption, click)
    local b = button(parent, width, height, caption, click)
    local left, middle, right = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND")
    local scale = height / 128
    local start, full = math.floor(114 * scale), 292 * scale
    local rest = math.min(full, width - start)
    left:SetPoint("TOPLEFT")
    left:SetSize(start, height)
    right:SetPoint("TOPRIGHT")
    right:SetSize(rest, height)
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
    middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    middle:SetShown(width - start > rest)
    local light = b:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints(b)
    light:SetAtlas("128-RedButton-Highlight")
    light:SetBlendMode("ADD")
    states(b, function(state)
        state = state == "pressed" and "-Pressed" or ""
        left:SetAtlas("128-RedButton-Left" .. state)
        middle:SetAtlas("_128-RedButton-Center" .. state)
        right:SetAtlas("128-RedButton-Right" .. state)
        right:SetTexCoord(1 - rest / full, 1, 0, 1) -- again: SetAtlas shows the whole piece
    end)
    return b
end

function Controls.dark(parent, width, height, caption, click)
    local b = button(parent, width, height, caption, click)
    local plate = b:CreateTexture(nil, "BACKGROUND")
    plate:SetAllPoints(b)
    states(b, function(state)
        Skin.slice(plate, "common-button-tertiary-" .. state, 14, 11)
        b.text:SetAlpha(state == "disabled" and .45 or 1)
    end)
    return b
end

-- The plate of a menu entry and of a list row: b:Select(true) lights it.
function Controls.plate(parent, width, height, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    local plate, glow = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "HIGHLIGHT")
    plate:SetAllPoints(b)
    glow:SetAllPoints(b)
    Skin.slice(glow, "Legacy-Challenge-Left-Sub-Tab-selected", 14, 10)
    glow:SetBlendMode("ADD")
    glow:SetAlpha(.35)
    function b:Select(on)
        if self.on == on then return end
        self.on = on
        Skin.slice(plate, "Legacy-Challenge-Left-Sub-Tab" .. (on and "-selected" or ""), 14, 10)
        glow:SetShown(not on)
    end
    b:Select(false)
    b:SetScript("OnClick", click)
    return b
end

-- A small square with one of the addon's icons.
function Controls.square(parent, glyph, tint, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(27, 27)
    local plate, icon = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "ARTWORK")
    plate:SetPoint("TOPLEFT", -5, 5) -- the art has an empty edge
    plate:SetPoint("BOTTOMRIGHT", 5, -5)
    icon:SetSize(15, 15)
    icon:SetPoint("CENTER")
    Skin.glyph(icon, glyph, tint)
    states(b, function(state) plate:SetAtlas("common-button-square-gray-" .. (state == "pressed" and "down" or "up")) end)
    b:SetScript("OnClick", click)
    return b
end

-- The game's small tabs. b:Select(true) for the open one. The width follows the text.
function Controls.tab(parent, caption, click)
    local b = CreateFrame("Button", nil, parent)
    b.text = Skin.label(b, 14)
    b.text:SetText(caption)
    b:SetSize(math.ceil(b.text:GetStringWidth()) + 34, 30)
    b.text:SetPoint("BOTTOM", 0, 7)
    local left, middle, right = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND")
    left:SetPoint("BOTTOMLEFT")
    right:SetPoint("BOTTOMRIGHT")
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
    middle:SetPoint("TOPRIGHT", right, "TOPLEFT")
    function b:Select(on)
        self.on = on
        local kind = on and "Options_Tab_Active_" or "Options_Tab_"
        left:SetAtlas(kind .. "Left", true)
        middle:SetAtlas(kind .. "Middle", true)
        right:SetAtlas(kind .. "Right", true)
        self.text:SetTextColor(unpack(Skin.color[on and "text" or "title"]))
    end
    b:SetScript("OnEnter", function() b.text:SetTextColor(unpack(Skin.color.text)) end)
    b:SetScript("OnLeave", function() b:Select(b.on) end)
    b:SetScript("OnClick", click)
    b:Select(false)
    return b
end

-- A view of width x height on a taller child: view.child, view:Fit(height of the content).
function Controls.scroll(parent, width, height)
    local view, bar = CreateFrame("ScrollFrame", nil, parent), CreateFrame("Slider", nil, parent)
    view.child = CreateFrame("Frame", nil, view)
    view.child:SetSize(width, height)
    view:SetScrollChild(view.child)
    bar:SetWidth(6)
    bar:SetPoint("TOPLEFT", view, "TOPRIGHT", 5, 0)
    bar:SetPoint("BOTTOMLEFT", view, "BOTTOMRIGHT", 5, 0)
    bar:SetOrientation("VERTICAL")
    Skin.fill(bar:CreateTexture(nil, "BACKGROUND"), "rule"):SetAllPoints(bar)
    bar:SetThumbTexture(Skin.white)
    local thumb = bar:GetThumbTexture()
    thumb:SetVertexColor(unpack(Skin.color.thumb))
    bar:SetScript("OnValueChanged", function(_, value) view:SetVerticalScroll(value) end)
    view:EnableMouseWheel(true)
    view:SetScript("OnMouseWheel", function(_, way) bar:SetValue(bar:GetValue() - way * 44) end)
    function view:Size(tall)
        height = tall
        self:SetSize(width, tall)
    end
    function view:Fit(content)
        local room = math.max(0, content - height)
        self.child:SetHeight(math.max(content, 1))
        thumb:SetSize(6, math.max(24, height * height / math.max(content, height)))
        bar:SetMinMaxValues(0, room) -- also brings the value back inside
        bar:SetShown(room > 0)
        if room == 0 then self:SetVerticalScroll(0) end
    end
    function view:Top() bar:SetValue(0) end
    bar:SetMinMaxValues(0, 0)
    bar:SetValue(0)
    view:Size(height)
    return view
end

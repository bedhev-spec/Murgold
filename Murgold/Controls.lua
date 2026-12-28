-- What reacts to the mouse: buttons, tabs, scroll views, tooltips, dragging. The theme draws them.
local _, ns = ...
local Skin = ns.Skin
local Controls = {}
ns.Controls = Controls

-- Dragged by handle, the frame itself by default. Its place is kept in MurgoldDB[key].
function Controls.movable(frame, key, first, handle)
    handle = handle or frame
    local function put(at)
        frame:ClearAllPoints() -- the client may have put a frame with a name where another character left it
        frame:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    end
    if MurgoldDB[key] and not pcall(put, MurgoldDB[key]) then MurgoldDB[key] = nil end -- a damaged one must not keep the bar and its Stop away
    if not MurgoldDB[key] then put(first) end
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
    paint("normal") -- first: when it fails, nothing below calls it again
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
end

-- The theme draws the button, which works without it too. Returns false after an error.
local function look(b, kind, ...)
    return Skin.try(function(...) states(b, Skin.art[kind](b, ...)) end, ...)
end

-- kind: "main", "danger" or "second", as the theme draws it.
local function button(kind, tint)
    return function(parent, width, height, caption, click)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(width, height)
        b.text = Skin.label(b, 14, tint)
        b.text:SetPoint("CENTER")
        b.text:SetText(caption)
        b:SetScript("OnClick", click)
        if not look(b, kind, width, height) then b.text:SetTextColor(unpack(Skin.color.text)) end -- its own colour is for its own ground
        return b
    end
end
Controls.main, Controls.danger, Controls.second = button("main", "onMain"), button("danger", "onDanger"), button("second", "onSecond")

-- kind: "plate", a menu entry, or "row", of a list. b:Select(true) lights it.
function Controls.plate(kind, parent, width, height, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    local paint = Skin.art[kind](b)
    function b:Select(on)
        if self.on == on then return end
        self.on = on
        paint(on)
    end
    b:Select(false)
    b:SetScript("OnClick", click)
    return b
end

-- A small square with one of the addon's icons.
function Controls.square(parent, glyph, tint, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(27, 27)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(15, 15)
    icon:SetPoint("CENTER")
    b.icon = icon
    Skin.glyph(icon, glyph, tint)
    look(b, "square", glyph)
    b:SetScript("OnClick", click)
    return b
end

-- Turns a page: flat, as the few choices side by side. sign: "‹" or "›".
function Controls.arrow(parent, sign, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(28, 28)
    local line, ground = b:CreateTexture(nil, "BACKGROUND", nil, 0), b:CreateTexture(nil, "BACKGROUND", nil, 1)
    line:SetAllPoints(b)
    ground:SetPoint("TOPLEFT", 1, -1)
    ground:SetPoint("BOTTOMRIGHT", -1, 1)
    Skin.fill(ground, "well")
    b.text = Skin.label(b, 25, "title")
    b.text:SetPoint("CENTER", 0, 2)
    b.text:SetText(sign)
    states(b, function(state)
        Skin.fill(line, state == "hover" and "rich" or "frame")
        b.text:SetAlpha(state == "disabled" and .3 or 1)
    end)
    b:SetScript("OnClick", click)
    return b
end

-- b:Select(true) for the open one. The width follows the text, at its widest: the open one may be bolder.
function Controls.tab(parent, caption, click)
    local b = CreateFrame("Button", nil, parent)
    b.text = Skin.label(b, 14, "tabOn")
    b.text:SetText(caption)
    b:SetSize(math.ceil(b.text:GetStringWidth()) + 34, 30)
    b.text:SetPoint("BOTTOM", 0, 7)
    local paint = Skin.art.tab(b)
    function b:Select(on)
        self.on = on
        paint(on, self.over)
    end
    local function over(on)
        return function()
            b.over = on
            b:Select(b.on)
        end
    end
    b:SetScript("OnEnter", over(true))
    b:SetScript("OnLeave", over(false))
    b:SetScript("OnHide", over(false)) -- a hidden one may not be told that the mouse left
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
    Skin.fill(bar:CreateTexture(nil, "BACKGROUND"), "track"):SetAllPoints(bar)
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

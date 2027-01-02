-- What reacts to the mouse: buttons, tabs, scroll views, tooltips, dragging. The theme draws them.
local _, ns = ...
local Skin = ns.Skin
local Controls = {}
ns.Controls = Controls

-- Dragged by handle, the frame itself by default. Its place is kept in MurgoldDB[key]. first: where it stands until then, or nil for one more handle: another one may be dragging it.
function Controls.movable(frame, key, first, handle)
    handle = handle or frame
    local function put(at)
        frame:ClearAllPoints() -- the client may have put a frame with a name where another character left it
        frame:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    end
    if first then
        if MurgoldDB[key] and not pcall(put, MurgoldDB[key]) then MurgoldDB[key] = nil end -- a damaged one must not keep the bar and its Stop away
        if not MurgoldDB[key] then put(first) end
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
    end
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
    handle:SetScript("OnDragStart", ns.guard(function()
        moving = true
        frame:StartMoving()
    end))
    handle:SetScript("OnDragStop", ns.guard(drop))
    handle:HookScript("OnHide", ns.guard(drop)) -- hidden in the middle of a drag, by Escape or a macro
end

-- A click, but not the second one of a double click when something else came under the mouse with the first.
-- What a drawing uses again has in pressed what it was when the button went down, or in same what it still is.
local at, left, low, last = -1, 0, 0, nil
function Controls.click(b, act)
    b:SetScript("OnClick", ns.guard(function(...)
        local x, y = GetCursorPosition()
        local now = b.same or b.pressed or b
        if now ~= last and GetTime() - at < .5 and math.abs(x - left) < 8 and math.abs(y - low) < 8 then return end
        at, left, low, last = GetTime(), x, y, now
        act(...)
    end))
end

-- What changes under the mouse: over() when it comes, rest() when it leaves or the frame hides. A hidden one may not be told that the mouse left.
function Controls.hover(frame, over, rest)
    frame:HookScript("OnEnter", ns.guard(over))
    frame:HookScript("OnLeave", ns.guard(rest))
    frame:HookScript("OnHide", ns.guard(rest))
end

-- Tooltip under the mouse. fill(GameTooltip) writes it; nothing is shown when it returns false. Returns what writes it again.
function Controls.tip(frame, fill)
    local function show()
        GameTooltip:SetOwner(frame, "ANCHOR_BOTTOM")
        if fill(GameTooltip) ~= false then GameTooltip:Show() else GameTooltip:Hide() end
    end
    Controls.hover(frame, show, function() if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end end)
    return show
end

-- A tooltip that never changes: a title and a text below it, or one sentence, without text.
function Controls.hint(frame, title, text)
    Controls.tip(frame, function(tip)
        if text then
            tip:SetText(title)
            tip:AddLine(text, unpack(Skin.color.tip))
        else
            tip:SetText(title, unpack(Skin.color.tip))
        end
    end)
end

-- paint(state) with "normal", "hover", "pressed" or "disabled".
local function states(b, paint)
    paint("normal") -- first: when it fails, nothing below calls it again
    b:SetScript("OnMouseDown", ns.guard(function() if b:IsEnabled() then paint("pressed") end end))
    b:SetScript("OnMouseUp", ns.guard(function() if b:IsEnabled() then paint(b.over and "hover" or "normal") end end))
    b:SetScript("OnEnter", ns.guard(function()
        b.over = true
        if b:IsEnabled() then paint("hover") end
    end))
    b:SetScript("OnLeave", ns.guard(function()
        b.over = false
        if b:IsEnabled() then paint("normal") end
    end))
    b:SetScript("OnEnable", ns.guard(function() paint(b.over and "hover" or "normal") end))
    b:SetScript("OnDisable", ns.guard(function() -- a disabled button may not be told that the mouse left
        b.over = false
        paint("disabled")
    end))
    b:SetScript("OnHide", ns.guard(function() -- nor a hidden one
        b.over = false
        if b:IsEnabled() then paint("normal") end
    end))
end

-- The theme draws the button, which works without it too. Returns false after an error.
local function look(b, kind, ...)
    return Skin.try(function(...) states(b, Skin.art[kind](b, ...)) end, ...)
end

-- kind: "main", "danger", "second", or "lone" for one that is not beside a main one, as the theme draws it.
local function button(kind, tint)
    return function(parent, width, height, caption, click)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(width, height)
        b.text = Skin.label(b, 14, tint)
        b.text:SetPoint("CENTER")
        b.text:SetText(caption)
        Controls.click(b, click)
        if not look(b, kind, width, height) then b.text:SetTextColor(unpack(Skin.color.text)) end -- its own colour is for its own ground
        return b
    end
end
Controls.main, Controls.danger, Controls.second = button("main", "onMain"), button("danger", "onDanger"), button("second", "onSecond")
Controls.lone = button("lone", "onMain")

-- A tooltip that is open and says something else now. frame.about: what Controls.tip returned.
function Controls.retell(frame)
    if GameTooltip:IsOwned(frame) and GameTooltip:IsShown() then frame.about() end
end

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
    Controls.click(b, click)
    return b
end

-- A small square with one of the addon's icons.
function Controls.square(parent, glyph, tint, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(27, 27)
    b.icon = Skin.icon(b, glyph, 15, tint)
    b.icon:SetPoint("CENTER")
    look(b, "square", glyph)
    Controls.click(b, click)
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
    Controls.click(b, click)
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
    Controls.hover(b, over(true), over(false))
    Controls.click(b, click)
    b:Select(false)
    return b
end

-- The scrollbar of the game beside a view: arrows, a thumb that keeps the point it was taken by, a page for each click on its track.
local STEP = 44 -- of the wheel
local function native(bar, view)
    bar:SetPoint("TOPLEFT", view, "TOPRIGHT", 4.5, 0) -- its arrows are 17 wide around its 8
    bar:SetPoint("BOTTOMLEFT", view, "BOTTOMRIGHT", 4.5, 0)
    bar:SetFrameLevel(view:GetFrameLevel() + 5) -- over the rows, under the question and the large page
    ScrollUtil.InitScrollFrameWithScrollBar(view, bar)
    view:SetPanExtent(STEP)
    bar:SetHideIfUnscrollable(true)
    bar.Track:SetHitRectInsets(-4, -4, 0, 0)
    bar:HookScript("OnHide", ns.guard(bar.UnregisterUpdate)) -- hidden in the middle of a drag
    Skin.try(Skin.art.scrollBar, bar) -- the theme's look: after an error, the game's
end

-- A view of width x height on a taller child: view.child, view:Fit(height of the content).
function Controls.scroll(parent, width, height)
    local view, room = CreateFrame("ScrollFrame", nil, parent), 0
    view.child = CreateFrame("Frame", nil, view)
    view.child:SetSize(width, height)
    view:SetScrollChild(view.child)
    view:EnableMouseWheel(true)
    -- Without the game's bar, or after an error in it, the wheel still works.
    local made, bar = Skin.try(CreateFrame, "EventFrame", nil, parent, "MinimalScrollBar")
    if not (made and Skin.try(native, bar, view)) then
        if made then bar:Hide() end
        bar = nil
        view:SetScript("OnVerticalScroll", nil)
        view:SetScript("OnScrollRangeChanged", nil)
        view:SetScript("OnMouseWheel", ns.guard(function(_, way) view:SetVerticalScroll(math.max(0, math.min(room, view:GetVerticalScroll() - way * STEP))) end))
    end
    function view:Size(tall)
        height = tall
        self:SetSize(width, tall)
    end
    function view:Fit(content)
        room = math.max(0, content - height)
        self.child:SetHeight(math.max(content, 1))
        -- The game tells a new range later, and only when it changes.
        if bar then bar:SetVisibleExtentPercentage(room > 0 and height / content or 1) end
        if self:GetVerticalScroll() > room then self:SetVerticalScroll(room) end -- the frame does not do it
    end
    function view:Top() self:SetVerticalScroll(0) end
    view:Size(height)
    return view
end

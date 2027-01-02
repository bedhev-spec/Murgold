-- A small fake of the game's frames, for window_spec: anchors, sizes, scripts, mouse. A method a real kind does not have is an error.
local client = { now = 1000, clock = 1790000000, frames = {}, tickers = {}, timers = {}, made = 0, hidden = {} }
local C = client
unpack = unpack or table.unpack -- the game has Lua 5.1
math.log10 = math.log10 or function(n) return math.log(n) / math.log(10) end

local kinds = { Region = {}, Texture = {}, FontString = {}, Line = {}, Frame = {}, Button = {}, Slider = {}, ScrollFrame = {}, EditBox = {}, GameTooltip = {}, Anim = {}, EventFrame = {} }
local base = { Texture = "Region", FontString = "Region", Line = "Region", Frame = "Region", Button = "Frame", Slider = "Frame", ScrollFrame = "Frame", EditBox = "Frame", GameTooltip = "Frame", EventFrame = "Frame" }
for kind, methods in pairs(kinds) do
    local up = base[kind]
    setmetatable(methods, { __index = up and kinds[up] or function(_, name) error("no method " .. tostring(name) .. " on a " .. kind, 3) end })
end
local metas = {}
for kind, methods in pairs(kinds) do
    metas[kind] = { __index = function(w, name)
        if type(name) == "string" and name:match("^%u") then return methods[name] end -- fields of the addon start with a small letter
    end }
end

local function new(kind, parent, layer, level)
    C.made = C.made + 1
    local w = setmetatable({ kind = kind, parent = parent, kids = {}, points = {}, scripts = {}, events = {}, shown = true, alpha = 1, layer = layer, sub = level or 0, order = C.made }, metas[kind])
    if parent then parent.kids[#parent.kids + 1] = w end
    if base[kind] == "Frame" or kind == "Frame" then
        w.level, w.enabled = parent and parent.level and parent.level + 1 or 0, true
        C.frames[#C.frames + 1] = w
    end
    return w
end

-- Position: { left, top, width, height }, down from the top left corner of the screen
local AT = { TOPLEFT = { 0, 0 }, TOP = { .5, 0 }, TOPRIGHT = { 1, 0 }, LEFT = { 0, .5 }, CENTER = { .5, .5 }, RIGHT = { 1, .5 }, BOTTOMLEFT = { 0, 1 }, BOTTOM = { .5, 1 }, BOTTOMRIGHT = { 1, 1 } }
local function plainText(text) -- a picture inside a text has no letters
    text = tostring(text or "")
    return text:find("|", 1, true) and (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t ?", "")) or text
end
C.plain = plainText
-- With C.letters (tests/letters.lua) a letter is as wide as in the font, else as wide as most are.
local sums = {} -- by kind of letters and text: the same ones are measured again and again
local function length(w, line)
    local letters, sum = C.letters, 0
    if not letters then return #line:gsub("[\128-\191]", "") * w.font * (w.number and .43 or .5) end
    local file = w.file or ""
    letters = file:find("SemiBold") and letters.bold or file:find("NotoSans") and letters.regular or file:find("Gelasio") and letters.serif or w.number and letters.number or letters.client
    local known = sums[letters] or {}
    sums[letters] = known
    if not known[line] then
        for letter in line:gmatch("[%z\1-\127\194-\244][\128-\191]*") do sum = sum + (letters[letter] or error("no width in tests/letters.lua: " .. letter)) end
        known[line] = sum
    end
    return known[line] / 1000 * w.font
end
local function measure(w)
    local wide, lines = 0, 0
    for line in (plainText(w.text) .. "\n"):gmatch("(.-)\n") do
        wide, lines = math.max(wide, length(w, line)), lines + 1
        if w.wrap and C.letters and w.w and w.w > 0 then
            local row = ""
            for word in line:gmatch("%S+") do
                local longer = row == "" and word or row .. " " .. word
                if row ~= "" and length(w, longer) > w.w then lines, row = lines + 1, word else row = longer end
            end
        end
    end
    if w.wrap and not C.letters and w.w and w.w > 0 and wide > w.w then lines = math.ceil(wide / w.w) end
    return wide, lines * w.font * 1.2 + (lines - 1) * (w.spacing or 0)
end
function C.wide(w) return w.wrap and 0 or (measure(w)) end -- what its text needs; a text over several lines has room
local function place(w)
    if w == UIParent then return { 0, 0, 1920, 1080 } end
    if w.scrollOf then
        local b = C.box(w.scrollOf)
        return { b[1], b[2] - (w.scrollOf.offset or 0), w.w, w.h }
    end
    local width, height = w.w, w.h
    if w.kind == "FontString" then
        local tw, th = measure(w)
        width, height = width and width > 0 and width or tw, th
    end
    local spots = { {}, {} }
    for name, p in pairs(w.points) do
        local rel, a, b = C.box(p.rel), AT[name], AT[p.to]
        for axis = 1, 2 do
            local at = rel[axis] + rel[axis + 2] * b[axis] + (axis == 1 and p.x or -p.y)
            spots[axis][a[axis]] = at
        end
    end
    local out = {}
    for axis, size in ipairs({ width or 0, height or 0 }) do
        local s = spots[axis]
        if s[0] and s[1] then out[axis], out[axis + 2] = s[0], s[1] - s[0]
        else
            out[axis + 2] = size
            out[axis] = s[0] or s[1] and s[1] - size or s[.5] and s[.5] - size / 2 or error("no place for a " .. w.kind .. " " .. plainText(w.text), 0)
        end
    end
    return out
end

-- C.boxes = {} while nothing moves: each box is then worked out once.
function C.box(w)
    local boxes = C.boxes
    if not boxes then return place(w) end
    boxes[w] = boxes[w] or place(w)
    return boxes[w]
end

local R = kinds.Region
function R:SetPoint(name, rel, to, x, y)
    assert(AT[name], name)
    if type(rel) == "number" then rel, to, x, y = nil, nil, rel, to end
    if type(to) == "number" then to, x, y = nil, to, x end
    self.points[name] = { rel = rel or self.parent, to = to or name, x = x or 0, y = y or 0 }
end
function R:SetAllPoints(rel) self.points = {}; self:SetPoint("TOPLEFT", rel); self:SetPoint("BOTTOMRIGHT", rel) end
function R:ClearAllPoints() self.points = {} end
function R:GetPoint() local name, p = next(self.points); return name, p.rel, p.to, p.x, p.y end
function R:SetSize(w, h) assert(w and h); self.w, self.h = w, h end
function R:SetWidth(w) self.w = w end
function R:SetHeight(h) self.h = h end
-- A size that was set is known before the frame has a place.
function R:GetWidth() return self.level and self.w or C.box(self)[3] end
function R:GetHeight() return self.level and self.h or C.box(self)[4] end
function R:GetLeft() return C.box(self)[1] end
function R:GetTop() return 1080 - C.box(self)[2] end
function R:GetBottom() local b = C.box(self); return 1080 - b[2] - b[4] end
function R:GetEffectiveScale() return 1 end
-- As the game: offsets of the top, bottom, left and right edges, up and right are positive.
function R:IsMouseOver(top, bottom, left, right) local b, m = C.box(self), C.mouse; return m ~= nil and m[1] >= b[1] + (left or 0) and m[1] <= b[1] + b[3] + (right or 0) and m[2] >= b[2] - (top or 0) and m[2] <= b[2] + b[4] - (bottom or 0) end
function R:SetAlpha(a) self.alpha = a end
function R:IsShown() return self.shown end
function R:IsVisible() local w = self; while w do if not w.shown then return false end w = w.parent end return true end
local function tell(w, name)
    if w.anim and name == "OnHide" then w.anim.playing = false end -- the game stops what is not seen
    if w.scripts and w.scripts[name] then w.scripts[name](w) end
    for _, kid in ipairs(w.kids) do if kid.shown and kid.level then tell(kid, name) end end
end
function R:SetShown(on)
    assert(type(on) == "boolean", "SetShown wants true or false")
    if self.shown == on then return end
    local was = self:IsVisible()
    self.shown = on
    if self.level and was ~= self:IsVisible() then tell(self, on and "OnShow" or "OnHide") end
end
function R:Show() self:SetShown(true) end
function R:Hide() self:SetShown(false) end
function R:SetParent(parent)
    for i, kid in ipairs(self.parent.kids) do if kid == self then table.remove(self.parent.kids, i) break end end
    self.parent = parent; parent.kids[#parent.kids + 1] = self
end

local T = kinds.Texture
function T:SetTexture(file) self.file, self.atlas, self.color = file, nil, nil end
function T:GetTextureFilePath() return self.file end
function T:SetAtlas(name, sized)
    self.atlas, self.file, self.color, self.coord = assert(name), nil, nil, nil
    if sized then self.w, self.h = C.atlas(name).width, C.atlas(name).height end
end
function T:SetColorTexture(r, g, b, a) assert(r and g and b); self.color, self.atlas, self.file = { r, g, b, a or 1 }, nil, nil end
function T:SetVertexColor(r, g, b, a) assert(r and g and b); self.tint = { r, g, b, a or 1 } end
function T:SetTexCoord(...) assert(select("#", ...) == 4); self.coord = { ... } end
function T:SetDrawLayer(layer, sub) assert(sub >= -8 and sub <= 7); self.layer, self.sub = layer, sub end
function T:SetTextureSliceMargins(...) self.slice = { ... } end
function T:ClearTextureSlice() self.slice = nil end
function T:SetGradient(way, from, to) assert((way == "HORIZONTAL" or way == "VERTICAL") and from.r and to.r and self.color, "colours over a colour"); self.gradient = { from, to } end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a or 1 } end
function T:SetBlendMode(mode) self.blend = mode end
function T:SetHorizTile() end
function T:AddMaskTexture(mask) assert(mask.kind == "Texture" and mask.parent == self.parent); self.mask = mask end
function T:SetVertTile() end
function T:SetSnapToPixelGrid(on) self.snap = on end
function T:SetTexelSnappingBias(n) self.bias = n end
local function group(w) w.anim = setmetatable({ plays = 0, owner = w }, metas.Anim); return w.anim end
T.CreateAnimationGroup = group
local A = kinds.Anim
function A:CreateAnimation(kind) assert(kind == "Alpha" or kind == "Translation"); local one = setmetatable({ kind = kind }, metas.Anim); if kind == "Alpha" then self.fade = one end; self.steps = self.steps or {}; self.steps[#self.steps + 1] = one; return one end
function A:SetStartDelay(seconds) assert(seconds >= 0); self.before = seconds end
function A:SetEndDelay(seconds) assert(seconds >= 0); self.after = seconds end
function A:SetOrder(n) self.order = n end
function A:SetOffset(x, y) self.offset = { x, y } end
function A:SetSmoothing(way) assert(way == "IN" or way == "OUT") end
function A:SetScript(name, fn) assert(name == "OnFinished"); self.finished = fn end
function A:SetFromAlpha(a) self.from = a end
function A:SetToAlpha(a) self.to = a end
function A:SetDuration(seconds) self.seconds = seconds end
function A:SetLooping(way) self.looping = way end
function A:Play()
    self.playing, self.plays = true, self.plays + 1
    local run = self.plays
    if self.finished then C.timers[#C.timers + 1] = { at = C.now + self.fade.seconds, fade = true, fn = function() -- a frame that is hidden meanwhile stops it, and it never finishes
        if self.playing and self.plays == run and self.owner:IsVisible() then self.playing = false; self.finished() end
    end } end
end
function A:Stop() self.playing = false end
function A:IsPlaying() return self.playing or false end

local F = kinds.FontString
function F:GetFont() return self.file or self.number and "ARIALN" or "FRIZQT__", self.font, "" end
function F:SetFont(file, size)
    if C.broken and tostring(file):find("%.ttf$") then return C.broken() end -- a file that the client cannot read
    C.fonts[file .. " " .. size] = true
    self.file, self.font, self.stale = assert(file), assert(size), self.text -- the client draws a text again only when it changes
    return true
end
function F:SetShadowOffset(x, y) self.shadow = { x, y } end
function F:SetShadowColor(r, g, b, a) assert(r and g and b); self.shade, self.dark = a or 1, { r, g, b } end
function F:SetText(text)
    text = text and tostring(text) or ""
    if text ~= self.text or text == "" then self.stale = nil end
    self.text = text
end
function F:GetText() return self.text end
function F:SetTextColor(r, g, b) assert(r and g and b); self.tint = { r, g, b, 1 } end
function F:SetSpacing(n) self.spacing = n end
function F:SetWordWrap(on) self.wrap = on end
function F:SetJustifyH(side) self.justify = side end
function F:GetStringWidth() local wide = measure(self); return self.w and self.w > 0 and math.min(wide, self.w) or wide end -- never wider than it was made
function F:GetStringHeight() return select(2, measure(self)) end

local L = kinds.Line
function L:SetStartPoint(to, rel, x, y) self.from = { to, rel, x, y } end
function L:SetEndPoint(to, rel, x, y) self.till = { to, rel, x, y } end
function L:SetThickness(n) self.thick = n end
function L:SetColorTexture(r, g, b, a) self.color = { r, g, b, a or 1 } end

local W = kinds.Frame
W.CreateAnimationGroup = group
function W:CreateTexture(name, layer, template, sub) assert(not name and not template); return new("Texture", self, layer or "ARTWORK", sub) end
function W:CreateMaskTexture() return new("Texture", self, "ARTWORK") end
function W:CreateLine(name, layer) assert(not name); return new("Line", self, layer or "ARTWORK") end
function W:CreateFontString(name, layer, font)
    assert(not name)
    local w = new("FontString", self, layer or "OVERLAY")
    local words = { GameFontNormal = 12, GameFontNormalHuge = 20, GameFontHighlightMedium = 14 }
    assert(words[font] or font == "NumberFont_Shadow_Med" or font == "NumberFontNormalSmall", font)
    w.number, w.font, w.text = not words[font], words[font] or 12, ""
    w.outlined = font == "NumberFontNormalSmall" -- the counts on the pictures of the bags
    return w
end
function W:RegisterEvent(name) self.events[name] = true end
function W:UnregisterAllEvents() self.events = {} end
function W:RegisterUnitEvent(name, unit) assert(unit == "player"); self.events[name] = true end
function W:UnregisterEvent(name) self.events[name] = nil end
function W:SetScript(name, fn) self.scripts[name] = fn end
function W:HookScript(name, fn)
    local before = self.scripts[name]
    self.scripts[name] = before and function(...) before(...); fn(...) end or fn
end
function W:SetFrameStrata(name) self.strata = name end
function W:SetFrameLevel(level)
    for _, kid in ipairs(self.kids) do if kid.level then kid:SetFrameLevel(kid.level + level - self.level) end end
    self.level = level
end
function W:GetFrameLevel() return self.level end
function W:SetScale(scale) assert(scale > 0); self.scale = scale end
function W:SetClampedToScreen(on) self.clamped = on end
for name in ("SetToplevel Raise SetMovable RegisterForDrag StartMoving EnableMouseWheel"):gmatch("%a+") do W[name] = function() end end
function W:SetClampRectInsets(left, right, top, bottom) assert(left and right and top and bottom); self.clamp = { left, right, top, bottom } end
function W:EnableMouse(on) self.mouse = on end
function W:SetMouseClickEnabled(on) self.clicks = on end
function W:StopMovingOrSizing() if self.moved then self.points = { [self.moved[1]] = { rel = UIParent, to = self.moved[2], x = self.moved[3], y = self.moved[4] } } end end
function W:SetBackdrop(b) assert(self.template == "BackdropTemplate", "no backdrop without its template"); self.backdrop = b end
function W:SetBackdropColor(...) self.ground = { ... } end
function W:SetBackdropBorderColor(...) self.edge = { ... } end

local B = kinds.Button
function B:SetEnabled(on)
    if self.enabled == on then return end
    self.enabled = on
    local fn = self.scripts[on and "OnEnable" or "OnDisable"]
    if fn then fn(self) end
end
function B:IsEnabled() return self.enabled end
function B:SetNormalAtlas(name) self.normal = name end
function B:SetPushedAtlas() end
function B:SetHighlightAtlas() end

-- A text field. One at a time has the keys: C.focus.
local E = kinds.EditBox
for name in ("SetAutoFocus SetMaxLetters SetTextInsets"):gmatch("%a+") do E[name] = function() end end
function E:SetFontObject(font) assert(font == "GameFontNormal"); self.font = 12 end
E.GetFont, E.SetFont, E.SetShadowOffset, E.SetShadowColor, E.SetTextColor = F.GetFont, F.SetFont, F.SetShadowOffset, F.SetShadowColor, F.SetTextColor
function E:GetText() return self.text or "" end
function E:SetText(text)
    self.text, self.stale = text, nil
    if self.scripts.OnTextChanged and self:IsVisible() then self.scripts.OnTextChanged(self) end -- a hidden one may stay silent
end
function E:HasFocus() return C.focus == self end
function E:SetFocus()
    if C.focus == self then return end
    if C.focus then C.focus:ClearFocus() end
    C.focus = self
    self.scripts.OnEditFocusGained(self)
end
function E:ClearFocus()
    if C.focus ~= self then return end
    C.focus = nil
    self.scripts.OnEditFocusLost(self)
end

local S = kinds.Slider
function S:SetOrientation() end
function S:SetThumbTexture(file) self.thumb = new("Texture", self, "OVERLAY"); self.thumb.file, self.thumb.w, self.thumb.h = file, 6, 24; self.thumb.points = { TOP = { rel = self, to = "TOP", x = 0, y = 0 } } end
function S:GetThumbTexture() return self.thumb end
function S:SetMinMaxValues(low, high) self.low, self.high = low, high; if self.value then self:SetValue(self.value) end end
function S:GetValue() return self.value end
function S:SetValue(v)
    v = math.max(self.low, math.min(self.high, v))
    if v == self.value then return end
    self.value = v
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v) end
end
local V = kinds.ScrollFrame
function V:SetScrollChild(kid) kid.scrollOf, self.child_ = self, kid end
function V:GetVerticalScroll() return self.offset or 0 end
-- The range follows the layout, a frame later: see C.layout.
function V:GetVerticalScrollRange() return self.range or 0 end
function V:SetVerticalScroll(v)
    v = math.floor(v * 1000 + .5) / 1000
    if v == (self.offset or 0) then return end
    self.offset = v
    if self.scripts.OnVerticalScroll then self.scripts.OnVerticalScroll(self, v) end
end
-- What the client does before it draws: a scroll view whose range changed is told.
function C.layout()
    for _, view in ipairs(C.frames) do
        if view.kind == "ScrollFrame" and view.child_ then
            local range = math.max(0, view.child_.h - view.h)
            if range ~= (view.range or 0) then
                view.range = range
                if view.scripts.OnScrollRangeChanged then view.scripts.OnScrollRangeChanged(view, 0, range) end
            end
        end
    end
end
-- A turn of the wheel: -1 goes down.
function C.wheel(view, way) C.layout(); view.scripts.OnMouseWheel(view, way) end
function W:SetHitRectInsets(left, right, top, bottom) assert(left and right and top and bottom); self.insets = { left, right, top, bottom } end

-- MinimalScrollBar with ScrollBarMixin, and ScrollUtil.InitScrollFrameWithScrollBar, as in Blizzard_SharedXML on the branch forever:
-- only what Murgold uses or what the player can do to it.
local E_ = kinds.EventFrame
local function saturate(v) return math.max(0, math.min(1, v)) end
local function scrollable(bar) return bar.visible_ > 1e-6 and bar.visible_ < 1 - 1e-6 end
local function cursor() return 1080 - C.mouse[2] end
function E_:Update()
    local track, thumb = self.Track, self.Track.Thumb
    local long = track:GetHeight_()
    local high = math.min(long, math.max(23, long * self.visible_))
    thumb:SetHeight(high)
    thumb:SetPoint("TOP", track, "TOP", 0, -(long - high) * self.pct_)
    thumb:SetShown(scrollable(self) and math.max(23, long * self.visible_) <= long)
    self.Back.enabled, self.Forward.enabled = scrollable(self) and self.pct_ > 0, scrollable(self) and self.pct_ < 1
    if self.hide_ then self:SetShown(scrollable(self)) end
end
function E_:SetScrollPercentage(pct)
    self.pct_ = saturate(pct)
    self:Update()
    if self.onScroll_ then self.onScroll_[2](self.onScroll_[1], self.pct_) end
end
function E_:GetScrollPercentage() return self.pct_ end
function E_:SetVisibleExtentPercentage(v) self.visible_ = saturate(v); self:Update() end
function E_:SetPanExtentPercentage(v) self.pan_ = saturate(v) end
function E_:SetHideIfUnscrollable(hide) self.hide_ = hide; self:Update() end
function E_:RegisterCallback(event, fn, owner) assert(event == "OnScroll"); self.onScroll_ = { owner, fn } end
function E_:ScrollStepInDirection(way) self:SetScrollPercentage(self.pct_ + self.pan_ * way) end
function E_:UnregisterUpdate() self:SetScript("OnUpdate", nil) end
-- Held: again after .5 s, then every .1 s.
local function held(bar, again)
    local elapsed, delay = 0, .5
    again()
    bar:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + (dt or 0)
        if elapsed > delay then elapsed, delay = 0, .1; again() end
    end)
end
local function newBar(bar)
    bar.w, bar.h, bar.pct_, bar.visible_, bar.pan_ = 8, 560, 0, 0, .1
    local track = new("Frame", bar)
    track.w, track.mouse = 8, true
    track:SetPoint("TOP", bar, "TOP", 0, -19)
    track:SetPoint("BOTTOM", bar, "BOTTOM", 0, 19)
    function track:GetHeight_()
        local placed, box = pcall(C.box, self)
        return placed and box[4] or 0 -- as the client, before the view has a place
    end
    local thumb = new("Button", track)
    thumb.w, thumb.h, thumb.insets = 8, 23, { -4, -4, -4, -4 }
    thumb:SetPoint("TOP", track)
    thumb.shown = false
    bar.Track, track.Thumb = track, thumb
    local function release(_, button) if button == "LeftButton" then bar:UnregisterUpdate() end end
    for key, atlas in pairs({ Begin = "minimal-scrollbar-track-top", Middle = "!minimal-scrollbar-track-middle", End = "minimal-scrollbar-track-bottom" }) do
        track[key] = new("Texture", track, "ARTWORK"); track[key]:SetAtlas(atlas)
        thumb[key] = new("Texture", thumb, "ARTWORK")
    end
    -- ButtonStateBehaviorMixin: the atlases of the thumb are set again at each change of state
    local function art() for _, key in ipairs({ "Begin", "Middle", "End" }) do thumb[key]:SetAtlas("minimal-scrollbar-thumb-" .. key .. (thumb.down and "-down" or thumb.over and "-over" or "")) end end
    art()
    thumb.scripts.OnEnter = function() thumb.over = true; art() end
    thumb.scripts.OnLeave = function() thumb.over = false; art() end
    for key, way in pairs({ Back = -1, Forward = 1 }) do
        local arrow = new("Button", bar)
        arrow.w, arrow.h, arrow.enabled = 17, 11, false
        arrow:SetPoint(way < 0 and "TOP" or "BOTTOM", bar)
        arrow.Texture = new("Texture", arrow, "ARTWORK"); arrow.Texture:SetAtlas("minimal-scrollbar-arrow-" .. key)
        arrow.scripts.OnMouseDown = function(self) if self.enabled then held(bar, function() bar:ScrollStepInDirection(way) end) end end
        arrow.scripts.OnMouseUp = release
        bar[key] = arrow
    end
    local function beyond(way) local b = C.box(thumb); if way < 0 then return cursor() > 1080 - b[2] end return cursor() < 1080 - b[2] - b[4] end
    track.scripts.OnMouseDown = function(_, button)
        if button ~= "LeftButton" or not scrollable(bar) then return end
        local way = beyond(-1) and -1 or beyond(1) and 1
        if not way then return end
        held(bar, function()
            local span = 1 / bar.visible_ - 1
            if beyond(way) and span > 0 then bar:SetScrollPercentage(bar.pct_ + way * .95 / span) end
        end)
    end
    track.scripts.OnMouseUp = release
    thumb.scripts.OnMouseDown = function(_, button)
        if button ~= "LeftButton" then return end
        thumb.down = true; art()
        local room = track:GetHeight_() - thumb.h
        local low, high = cursor() - (1 - bar.pct_) * room, cursor() + bar.pct_ * room
        bar:SetScript("OnUpdate", function() bar:SetScrollPercentage(1 - (math.max(low, math.min(high, cursor())) - low) / (high - low)) end)
    end
    thumb.scripts.OnMouseUp = function(self, button) thumb.down = false; art(); release(self, button) end
end
ScrollUtil = { InitScrollFrameWithScrollBar = function(view, bar)
    local function scrolled(self, offset)
        local range = self:GetVerticalScrollRange()
        bar:SetScrollPercentage(range > 0 and offset / range or 0)
    end
    view:SetScript("OnVerticalScroll", scrolled)
    view.SetPanExtent = function(self, extent) self.panExtent = extent end
    view:SetPanExtent(30)
    view:SetScript("OnScrollRangeChanged", function(self, _, range)
        scrolled(self, self:GetVerticalScroll())
        bar:SetVisibleExtentPercentage(self.h > 0 and self.h / (range + self.h) or 0)
        bar:SetPanExtentPercentage(range > 0 and saturate(self.panExtent / range) or 0)
    end)
    view:SetScript("OnMouseWheel", function(_, way) bar:ScrollStepInDirection(-way) end)
    bar:RegisterCallback("OnScroll", function(owner, pct) owner:SetVerticalScroll(pct * owner:GetVerticalScrollRange()) end, view)
end }

local G = kinds.GameTooltip
function G:SetOwner(w) self.owner, self.lines = w, {} end
function G:IsOwned(w) return self.owner == w and self.shown end
function G:ClearLines() self.lines = {} end
function G:SetText(text, r, g, b) assert(text and (not r or g and b)); self.lines = { text } end
-- As the game: without an owner it does not show, and hiding takes the owner away. C.unknown[link] = true: it knows nothing of the link, hides and says false.
C.unknown = {}
function G:Hide() R.Hide(self); self.owner = nil end
function G:Show() if self.owner then R.Show(self) end end
function G:SetHyperlink(link)
    if C.unknown[link] then self:Hide() return false end
    local spell = link:match("^spell:(%d+)$")
    self.lines = { "[" .. (spell and "spell " .. spell or assert(link:match("|h%[(.-)%]|h"))) .. "]" }
    self.item = self.lines[1]
    return true
end
-- The game has loaded the item under the mouse: it asks the owner to write the tooltip again, or does it alone.
function C.loaded()
    local again = GameTooltip.owner and rawget(GameTooltip.owner, "UpdateTooltip")
    if again then return again(GameTooltip.owner) end
    GameTooltip.lines = { GameTooltip.item }
end
function G:AddLine(text) self.lines[#self.lines + 1] = assert(text) end
function G:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. " = " .. plainText(assert(b)) end

local ART = { ["Legacy-Challenge-Cards-tiled-top-Disable"] = { width = 300, height = 116 }, ["Legacy-Challenge-Cards-tiled-bottom-Disable"] = { width = 300, height = 40 },
    ["Legacy-Challenge-Cards-Ribbon-Blue"] = { width = 380, height = 48 } }
function C.atlas(name)
    if name:match("^Options_Tab_") then return { width = name:match("Middle") and 10 or 20, height = name:match("Active") and 28 or 24 } end
    return ART[name] or { width = 40, height = 40 }
end

C.reported = {}
-- What the game is told of. The guards of the addon hide an error from the spec: one that it does not expect ends it here. C.expects = true where something is broken on purpose.
function CallErrorHandler(why)
    C.reported[#C.reported + 1] = why
    if not C.expects then print(debug.traceback("not expected: " .. tostring(why), 2)); os.exit(1) end
end
-- The handler, and the height in the stack of the function that its report is about
function geterrorhandler() return CallErrorHandler end
function GetCallstackHeight() local high = 0; while debug.getinfo(high + 2, "l") do high = high + 1 end; return high end
function SetErrorCallstackHeight(high) C.height = high end
UIParent = new("Frame")
UIParent.level = 0
Minimap = new("Frame")
Minimap:SetSize(200, 200)
Minimap:SetPoint("TOPRIGHT", UIParent)
GameTooltip = new("GameTooltip")
GameTooltip.shown, GameTooltip.lines = false, {}
UISpecialFrames = {}
-- The options of the game: a panel that is closed, and the pages that addons gave
SettingsPanel, C.pages = new("Frame"), {}
SettingsPanel.shown = false
function SettingsPanel:Close() self:Hide() end
function SettingsPanel:HasUnappliedSettings() return false end
Settings = { RegisterCanvasLayoutCategory = function(page, name) return { page = page, name = name } end, RegisterAddOnCategory = function(category) C.pages[#C.pages + 1] = category end }
C_AddOns = { GetAddOnMetadata = function(name, field) return name == "Murgold" and field == "Version" and "0.2.0" or nil end,
    IsAddOnLoaded = function(folder) return C.addons[folder] or false end }
C.addons = { Auctionator = true }
C_Texture = { GetAtlasInfo = function(name) return C.atlas(name) end }
NineSliceUtil = { ApplyLayoutByName = function(frame, name) assert(name == "PortraitFrameTemplate"); frame.nine = name end }
function CreateFrame(kind, name, parent, template)
    local bar = template == "MinimalScrollBar"
    if bar then assert(kind == "EventFrame" and not C.noScrollBar, "no such template: " .. template) end
    local w = new(kind, parent)
    if bar then newBar(w) end
    w.template = template
    if template == "UIPanelButtonTemplate" then function w:SetText(text) self.caption = assert(text) end end
    if name then _G[name] = w end
    return w
end
C_Timer = { NewTicker = function(seconds, fn) C.tickers[#C.tickers + 1] = { every = seconds, fn = fn } end, After = function(seconds, fn) C.timers[#C.timers + 1] = { at = C.now + seconds, fn = fn } end }
function GetTime() return C.now end
function GetLocale() return C.locale or "frFR" end -- the texts of the specs are French
function IsShiftKeyDown() return C.shift or false end
function time(of) return of and os.time(of) or C.clock + math.floor(C.now) end
function date(form, at) return os.date(form, math.floor(at or time())) end
function GetCursorPosition() return C.mouse[1], 1080 - C.mouse[2] end
function issecretvalue(v) return C.hidden[v] == true end
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5 -- four bags and the reagent bag
C_InputInterfaceStyle = { GetCurrentStyle = function() return C.style or 0 end } -- 1: a gamepad
function strtrim(text) return text:match("^%s*(.-)%s*$") end
function hooksecurefunc(name, fn)
    local before = _G[name]
    _G[name] = function(...) before(...); fn(...) end
end

-- The game closes its special windows with Escape, but also by itself: in Blizzard_Game, EventImplementation.lua at these events, and Game.lua when the interface comes back. Alt-Z does it before it hides the interface too: Bindings_Camelot.xml.
function CloseAllWindows()
    local found
    for _, name in ipairs(UISpecialFrames) do if _G[name] and _G[name]:IsShown() then _G[name]:Hide(); found = true end end
    return found
end
local CLOSES = { PLAYER_ENTERING_WORLD = true, PLAYER_DEAD = true, PLAYER_CONTROL_LOST = true }
function UIParent:SetShown(on)
    local was = self.shown
    if was and not on then CloseAllWindows() end
    R.SetShown(self, on)
    if on and not was then CloseAllWindows() end
end
function C.fire(name, ...)
    if CLOSES[name] then CloseAllWindows() end
    for _, f in ipairs(C.frames) do if f.events[name] then f.scripts.OnEvent(f, name, ...) end end
end
-- The client is about to draw once.
C.fonts = {} -- each file and size that was asked for
function C.frame(dt)
    local list = {}
    for _, f in ipairs(C.frames) do if f.scripts.OnUpdate and f:IsVisible() then list[#list + 1] = f end end
    for _, f in ipairs(list) do f.scripts.OnUpdate(f, dt) end
end
function C.wait(seconds)
    C.now = C.now + seconds
    local due = C.timers
    C.timers = {}
    for _, timer in ipairs(due) do if timer.at <= C.now then timer.fn() else C.timers[#C.timers + 1] = timer end end
    for _, ticker in ipairs(C.tickers) do ticker.fn() end
    if seconds < 1 then return end -- a whole second is long enough for a fade that began in it
    due, C.timers = C.timers, {}
    for _, timer in ipairs(due) do if timer.fade then timer.fn() else C.timers[#C.timers + 1] = timer end end
end
-- Escape, as UIParent does it: hides every special frame that is shown.
local pressed -- what the key did
function ToggleGameMenu() -- first it brings back an interface that was hidden, and that closes the windows too
    if not UIParent.shown then UIParent:Show() pressed = true else pressed = CloseAllWindows() end
end
function C.escape() ToggleGameMenu() return pressed end

-- Types in the field that has the keys, one letter after the other.
function C.type(text) for letter in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do C.focus:SetText(C.focus:GetText() .. letter) end end
-- "Escape" or "Enter" in it.
function C.key(name) C.focus.scripts["On" .. name .. "Pressed"](C.focus) end

-- What the player sees: fn(w, box) for every visible part. A text cut by its scroll view is not seen.
function C.each(fn, w)
    w = w or UIParent
    for _, kid in ipairs(w.kids) do
        if kid.shown then
            fn(kid)
            C.each(fn, kid)
        end
    end
end
function C.texts(w)
    local list = {}
    C.each(function(one) if one.kind == "FontString" and one.text ~= "" then list[#list + 1] = plainText(one.text) end end, w)
    return list
end
-- Frames that take the mouse at a place, the top one first.
local STRATA = { MEDIUM = 1, HIGH = 2, DIALOG = 3 }
local function strata(w) while w do if w.strata then return STRATA[w.strata] end w = w.parent end return 0 end
function C.under(x, y)
    local list = {}
    C.each(function(w)
        if w.level and w.mouse ~= false and (w.kind == "Button" or w.kind == "EditBox" or w.mouse) then
            local b, inside, up = C.box(w), true, w.parent
            if x < b[1] or x > b[1] + b[3] or y < b[2] or y > b[2] + b[4] then inside = false end
            while up do -- a scroll view cuts what is outside
                if up.kind == "ScrollFrame" then
                    local v = C.box(up)
                    if y < v[2] or y > v[2] + v[4] then inside = false end
                end
                up = up.parent
            end
            if inside then list[#list + 1] = w end
        end
    end)
    table.sort(list, function(a, b)
        local one, two = strata(a), strata(b)
        if one ~= two then return one > two end
        return a.level > b.level or a.level == b.level and a.order > b.order
    end)
    return list
end
-- Moves the mouse there; returns the frame on top.
function C.move(x, y)
    C.layout() -- a frame passed before the player does anything
    C.mouse = { x, y }
    local top = C.under(x, y)[1]
    if top ~= C.over then
        if C.over and C.over.scripts.OnLeave then C.over.scripts.OnLeave(C.over) end
        C.over = top
        if top and top.scripts.OnEnter then top.scripts.OnEnter(top) end
    end
    if top and top.scripts.OnUpdate then top.scripts.OnUpdate(top, 0) end
    return top
end
function C.click(x, y)
    local top = C.move(x, y)
    if not top then error("nothing to click at " .. x .. ", " .. y, 2) end
    C.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
    if top.kind == "EditBox" then top:SetFocus() end
    if top.scripts.OnMouseDown then top.scripts.OnMouseDown(top, "LeftButton") end
    if top.scripts.OnMouseUp then top.scripts.OnMouseUp(top, "LeftButton") end
    if top.enabled and top.scripts.OnClick then top.scripts.OnClick(top) end
    return top
end
-- A line made of several texts side by side, 4 px apart: its middle, or nothing.
function C.line(text, w)
    local all, x, y = {}, nil, nil
    C.each(function(one) if one.kind == "FontString" and one.text and one.text ~= "" then all[#all + 1] = { plainText(one.text), C.box(one) } end end, w)
    for _, first in ipairs(all) do
        local words, last = first[1], first
        repeat
            local after
            for _, one in ipairs(all) do
                local a, b = last[2], one[2]
                if math.abs(a[1] + a[3] + 4 - b[1]) < .01 and math.abs(a[2] + a[4] / 2 - b[2] - b[4] / 2) < .01 then after = one end
            end
            if after then words, last = words .. " " .. after[1], after end
        until not after
        if last ~= first and (words == text or words:find("^" .. text .. "$")) then x, y = (first[2][1] + last[2][1] + last[2][3]) / 2, first[2][2] + first[2][4] / 2 end
    end
    return x, y
end
-- The middle of a text the player sees; index: which one when there are several. A pattern after "^" or before "$" works.
function C.find(text, index, w)
    local left, whole = index or 1, "^" .. text .. "$"
    local function look(of)
        for _, one in ipairs(of.kids) do
            if one.shown then
                if one.kind == "FontString" then
                    local plain = plainText(one.text)
                    if plain == text or plain:find(whole) then left = left - 1; if left == 0 then return one end end
                end
                local found = look(one); if found then return found end
            end
        end
    end
    local at = look(w or UIParent)
    if not at then return end
    local b = C.box(at)
    return b[1] + b[3] / 2, b[2] + b[4] / 2, at
end
function C.press(text, index)
    local x, y = C.find(text, index)
    if not x then error("no text " .. text, 2) end
    return C.click(x, y)
end

return client

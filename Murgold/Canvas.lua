-- A frame that is drawn again as a whole: texts, rectangles, lines and click areas are used again in the same order.
-- Nothing is hidden before it is known to be too much, so a button under the mouse keeps its click.
local _, ns = ...
local Read, Skin, Controls = ns.Read, ns.Skin, ns.Controls
local Canvas = {}
Canvas.__index = Canvas
ns.Canvas = Canvas

function Canvas.new(frame) return setmetatable({ frame = frame, pools = {} }, Canvas) end

function Canvas:draw(paint)
    for _, pool in pairs(self.pools) do pool.used = 0 end
    local ok, why = ns.try(paint, self)
    for _, pool in pairs(self.pools) do
        for i = pool.used + 1, #pool do
            pool[i]:Hide()
            pool[i].click, pool[i].pressed, pool[i].info, pool[i].same = nil -- they would keep a deleted farm in memory
        end
    end
    if not ok then error(why, 0) end -- now: what was left over belongs to the page before, and a click on it would change that one
end

-- The next thing of a kind, made by make(frame) when all are used. x, y: from the top left corner, down.
function Canvas:take(kind, make, x, y)
    local pool = self.pools[kind]
    if not pool then
        pool = { used = 0 }
        self.pools[kind] = pool
    end
    pool.used = pool.used + 1
    local thing = pool[pool.used]
    if not thing then
        thing = make(self.frame)
        pool[pool.used] = thing
    end
    if x then
        thing:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y) -- its only point: the old one is replaced
    end
    thing:Show()
    return thing
end

-- y: the middle of the line. side "RIGHT" or "CENTER": x is that side of the text. width cuts a long text.
local function write(self, kind, make, text, x, y, size, name, side, width)
    local label = self:take(kind, make)
    side = side or "LEFT"
    Skin.dress(label, size, name)
    label:SetWidth(width or 0)
    label:SetJustifyH(side)
    label:SetText(text)
    label:ClearAllPoints()
    label:SetPoint(side, self.frame, "TOPLEFT", x, -y)
    return label
end
local function newText(frame) return Skin.label(frame, 13) end
function Canvas:text(...) return write(self, "text", newText, ...) end
local function newNumber(frame) return Skin.number(frame, 13) end
function Canvas:number(...) return write(self, "number", newNumber, ...) end -- an amount alone

local function newRect(frame) return frame:CreateTexture(nil, "ARTWORK") end
-- level: -8 to 7, the order over other rectangles; -1 is the ground of a graph.
function Canvas:rect(x, y, width, height, name, level, alpha)
    if width <= 0 or height <= 0 then return end
    local rect = self:take("rect", newRect, x, y)
    rect:SetDrawLayer("ARTWORK", level or 0)
    rect:SetSize(width, height)
    Skin.fill(rect, name, alpha)
end
-- A thin line around.
function Canvas:outline(x, y, width, height, name, level, alpha)
    self:rect(x, y, width, 1, name, level, alpha)
    self:rect(x, y + height - 1, width, 1, name, level, alpha)
    self:rect(x, y, 1, height, name, level, alpha)
    self:rect(x + width - 1, y, 1, height, name, level, alpha)
end

-- A field: a ground at this level and a thin line around it, two levels above. ground, line: their colours. groundAlpha, lineAlpha: how solid each is, or nil.
function Canvas:box(x, y, width, height, ground, line, level, groundAlpha, lineAlpha)
    self:rect(x, y, width, height, ground, level, groundAlpha)
    self:outline(x, y, width, height, line, level + 2, lineAlpha)
end

local function newGlyph(frame) return frame:CreateTexture(nil, "OVERLAY") end
function Canvas:glyph(name, x, y, size, tint, upsideDown)
    local icon = self:take("glyph", newGlyph, x, y)
    icon:SetSize(size, size)
    Skin.glyph(icon, name, tint, upsideDown)
    return icon
end

-- What is not sure: the sign of a warning, then the text, or the amount that ends at x (side "RIGHT"), in this colour. As text.
function Canvas:unsure(text, x, y, size, name, side)
    local right = side == "RIGHT"
    local label = (right and self.number or self.text)(self, text, right and x or x + size + 4, y, size, name, side)
    if right then x = x - math.ceil(label:GetStringWidth()) - size - 4 end
    self:glyph("warn", x, y - size / 2 - Skin.art.sign, size, name)
    return label
end

-- The mark of what is in progress, 16 px wide and high. Its own pool: the animation stays on it.
function Canvas:record(x, y, paused)
    if paused then return self:take("halt", Skin.halt, x, y) end
    local mark = self:take("record", Skin.mark, x, y)
    mark.play()
    return mark
end

-- An item of the game, in a thin line of the colour of its quality.
local function newEdge(frame) return frame:CreateTexture(nil, "ARTWORK", nil, 6) end
local function newIcon(frame)
    local icon = frame:CreateTexture(nil, "ARTWORK", nil, 7)
    icon:SetTexCoord(.07, .93, .07, .93) -- without the grey border of the file
    return icon
end
function Canvas:icon(file, x, y, size, tint)
    local edge, icon = self:take("edge", newEdge, x, y), self:take("icon", newIcon, x + 1, y + 1)
    edge:SetSize(size, size)
    edge:SetColorTexture(tint[1], tint[2], tint[3])
    icon:SetSize(size - 2, size - 2)
    icon:SetTexture(file)
end

-- How many, on the corner of a picture: the outlined numbers of the game's bags. right, bottom: that corner.
local function newCount(frame) return frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall") end
function Canvas:count(number, right, bottom)
    local label = self:take("count", newCount)
    label:SetText(number)
    label:SetPoint("BOTTOMRIGHT", self.frame, "TOPLEFT", right, -bottom) -- its only point: the old one is replaced
end

-- The dragon of the game's nameplates: gold for a boss, silver for a rare.
local function newBadge(frame) return frame:CreateTexture(nil, "OVERLAY") end
function Canvas:badge(x, y, size, rare)
    local badge = self:take("badge", newBadge, x, y)
    badge:SetSize(size, size)
    badge:SetAtlas(rare and "nameplates-icon-elite-silver" or "nameplates-icon-elite-gold")
end

-- Dashes around an empty place, or around a guess in its colour.
function Canvas:dashes(x, y, width, height, name)
    for at = 0, width - 4, 7 do
        for _, side in ipairs({ y, y + height - 1 }) do self:rect(x + at, side, 4, 1, name or "line", 1) end
    end
    for at = 0, height - 4, 7 do
        for _, side in ipairs({ x, x + width - 1 }) do self:rect(side, y + at, 1, 4, name or "line", 1) end
    end
end

local function newLine(frame) return frame:CreateLine(nil, "OVERLAY") end
function Canvas:line(x1, y1, x2, y2, name, thick, alpha)
    local line = self:take("line", newLine)
    line:SetThickness(thick or 1.5)
    line:SetStartPoint("TOPLEFT", self.frame, x1, -y1)
    line:SetEndPoint("TOPLEFT", self.frame, x2, -y2)
    Skin.fill(line, name, alpha)
end

local function newArea(frame)
    local area = CreateFrame("Button", nil, frame)
    local wash = area:CreateTexture(nil, "HIGHLIGHT")
    wash:SetAllPoints(area)
    wash:SetColorTexture(1, 1, 1, .06)
    area.wash = wash
    -- What was there when the button went down: a drawing before it goes up may put another line under the mouse.
    area:SetScript("OnMouseDown", ns.guard(function() area.pressed = area.click end))
    Controls.click(area, function() if area.pressed then area.pressed() end end)
    area.show = Controls.tip(area, function(tip)
        local ok, known = false, nil
        if area.link then ok, known = pcall(tip.SetHyperlink, tip, area.link) end
        local item = ok and known ~= false
        if area.link and not item then tip:SetOwner(area, "ANCHOR_BOTTOM") end -- the game hides it when it knows nothing of the link
        if area.tip then tip[item and "AddLine" or "SetText"](tip, area.tip, unpack(Skin.color.tip)) end
        return item or area.tip ~= nil
    end)
    area.again = ns.guard(area.show)
    return area
end
-- A part that reacts to the mouse: a click, a text in a tooltip, the link of an item for its own tooltip with the text below. Each may be nil.
function Canvas:area(x, y, width, height, click, tip, link)
    local area = self:take("area", newArea, x, y)
    area:SetSize(width, height)
    area.wash:Show() -- a caller may hide it
    local other = tip ~= area.tip or link ~= area.link
    area.click, area.tip, area.link, area.same = click, tip, link
    area.UpdateTooltip = tip and link and area.again or nil -- the game calls it by this name: when it loads the item late it writes the tooltip again, and only its own lines
    if other and GameTooltip:IsOwned(area) then
        if Read.plain(area:IsMouseOver()) then area.show() else GameTooltip:Hide() end -- used again elsewhere, or the game hides where the mouse is
    end
    return area
end

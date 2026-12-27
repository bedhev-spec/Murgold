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
    paint(self)
    for _, pool in pairs(self.pools) do
        for i = pool.used + 1, #pool do pool[i]:Hide() end
    end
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
-- level: -1 to 7, the order over other rectangles; -1 is the ground of a graph.
function Canvas:rect(x, y, width, height, name, level, alpha)
    if width <= 0 or height <= 0 then return end
    local rect = self:take("rect", newRect, x, y)
    rect:SetDrawLayer("ARTWORK", level or 0)
    rect:SetSize(width, height)
    Skin.fill(rect, name, alpha)
end

local function newGlyph(frame) return frame:CreateTexture(nil, "OVERLAY") end
function Canvas:glyph(name, x, y, size, tint, upsideDown)
    local icon = self:take("glyph", newGlyph, x, y)
    icon:SetSize(size, size)
    Skin.glyph(icon, name, tint, upsideDown)
    return icon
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
    -- What was there when the button went down: a drawing before it goes up may put another line under the mouse.
    area:SetScript("OnMouseDown", function() area.pressed = area.click end)
    area:SetScript("OnClick", function() if area.pressed then area.pressed() end end)
    area.show = Controls.tip(area, function(tip)
        if not area.tip then return false end
        tip:SetText(area.tip, unpack(Skin.color.tip))
    end)
    return area
end
-- A part that reacts to the mouse: click and tip may be nil.
function Canvas:area(x, y, width, height, click, tip)
    local area = self:take("area", newArea, x, y)
    area:SetSize(width, height)
    local old = area.tip
    area.click, area.tip = click, tip
    if tip ~= old and GameTooltip:IsOwned(area) then
        if Read.plain(area:IsMouseOver()) then area.show() else GameTooltip:Hide() end -- used again elsewhere, or the game hides where the mouse is
    end
    return area
end

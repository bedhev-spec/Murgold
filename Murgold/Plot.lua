-- What every graph is made of: axes, lines in steps, names above, last amounts, the cross under the mouse.
local _, ns = ...
local Skin, State, Text = ns.Skin, ns.State, ns.Text
local POINT = ns.L(".") -- of a number: a comma in French and German
local Plot = {}
ns.Plot = Plot

-- Room around the plot, and how many marks it wants on the gold axis. left: at least; the amounts of the axis make their own room, so a small graph starts under its title.
local SMALL = { width = Skin.SIDE - 38, left = 0, right = 0, bottom = 18, marks = 3, font = 11 }
local BIG = { width = Skin.MIDDLE + Skin.SIDE - 40, left = 58, right = 14, bottom = 24, marks = 6, font = 13, height = 490, ground = "well" } -- on a card, as the graphs of My gold
local BAR = { width = 413, left = 0, right = 8, bottom = 18, marks = 3, font = 11, height = 106, still = true } -- still: a click opens nothing. ground: another colour than "plot". wash: as in Plot.steps, under the line of the gold. Its panel is 12 wider: Prompt.WIDTH
local WIDE = { width = Skin.MIDDLE - 28, left = 0, right = 0, bottom = 22, marks = 4, font = 12, height = 174, still = true, times = { 0, .25, .5, .75, 1 } } -- under a list
local LINE = 2 -- thickness, and the smallest step in time that is drawn

Plot.SMALL, Plot.BIG, Plot.BAR, Plot.WIDE = SMALL, BIG, BAR, WIDE

-- Round amounts between low and high.
local function ticks(low, high, want)
    local raw = math.max(high - low, 1) / want
    local power, step = 10 ^ math.floor(math.log10(raw)), nil
    for _, k in ipairs({ 1, 2, 5, 10 }) do
        step = k * power
        if step >= raw then break end
    end
    local list = {}
    for i = math.ceil(low / step), math.floor(high / step + 1e-6) do list[#list + 1] = i * step end
    return list
end
-- On an axis: in gold, or in silver when it does not reach 1g.
local function amount(copper, silver)
    if copper == 0 then return "0" end
    return (("%.4f"):format(copper / (silver and 100 or 10000)):gsub("%.?0+$", ""):gsub("%.", POINT)) .. (silver and "s" or "g")
end

local meter -- a hidden text that measures
function Plot.width(text, size, name)
    if not meter then
        meter = Skin.label(UIParent, size, "body")
        meter:Hide()
    end
    Skin.dress(meter, size, name or "body")
    meter:SetText(text)
    return meter:GetStringWidth()
end

local counter -- the same for amounts, that have a font of their own
-- The room at the right of a large graph for its last amounts, as Plot.tail writes them. Takes a name, its amount, a name...
function Plot.side(...)
    counter = counter or Skin.number(UIParent, BIG.font + 1)
    counter:Hide()
    Skin.dress(counter, BIG.font + 1, "text")
    local room = 0
    for i = 1, select("#", ...), 2 do
        local name, text = select(i, ...)
        counter:SetText(text)
        room = math.max(room, Plot.width(name, BIG.font), counter:GetStringWidth())
    end
    return math.ceil(room) + 14
end

-- The plot of a graph of this size at x, y of the canvas. low and high in copper, length in seconds or days.
function Plot.new(c, x, y, size, height, top, right, low, high, length)
    local p = { c = c, size = size, x0 = x, top = y + top, bottom = y + height - size.bottom, right = x + size.width - right, foot = y + height - 8, length = length }
    local marks, left = ticks(low, high, size.marks + (low > 0 and 2 or low < 0 and high > 0 and 1 or 0)), size.left
    local silver = math.max(high, -low) < 10000
    for _, v in ipairs(marks) do left = math.max(left, Plot.width(amount(v, silver), size.font) + 6) end -- "2499,95g" needs more room than "40g"
    p.left = x + left
    c:rect(p.left, p.top, p.right - p.left, p.bottom - p.top, size.ground or "plot", -1)
    function p.x(t) return p.left + t / length * (p.right - p.left) end
    function p.y(copper) return p.bottom - (copper - low) / (high - low) * (p.bottom - p.top) end
    for _, v in ipairs(marks) do
        c:rect(p.left, p.y(v), p.right - p.left, 1, v == 0 and "axis" or "grid", 1)
        c:text(amount(v, silver), p.left - 5, p.y(v), size.font, "muted", "RIGHT")
    end
    return p
end

function Plot.times(p)
    local length, marks = p.length, p.size.times or { 0, .5, 1 }
    if p.size == BIG then
        local step = math.ceil(length / 288000) * 28800 -- ten at most: a clock that was wrong can make a session of years
        for _, minutes in ipairs({ 240, 120, 60, 30, 20, 15, 10, 5 }) do if length / (minutes * 60) <= 10 then step = minutes * 60 end end
        marks = {}
        for i = 0, math.floor(length / step) do marks[#marks + 1] = i * step / length end
    end
    for _, part in ipairs(marks) do
        if part == 0 or length * part >= 60 then -- no "0 min"
            p.c:text(part == 0 and "0" or Text.duration(length * part), p.x(length * part), p.foot, p.size.font, "muted", part == 0 and "LEFT" or part == 1 and "RIGHT" or "CENTER")
        end
    end
end

-- A line in steps. points: time, copper, time, copper... in order of time. Rises closer than LINE are drawn as one, and rises
-- under a pixel wait for the next: a long farm has thousands.
-- p.start: what it has before the first point. paint(copper) names the colour; wash: how strong the ground between the line and zero is.
-- look: { thick, alpha, stop = the time where the line ends }, each may be nil.
function Plot.steps(p, points, level, paint, wash, look)
    local c, zero = p.c, math.min(p.y(0), p.bottom) -- the graph may begin above 0
    local thick, alpha = look and look.thick or LINE, look and look.alpha
    local at, value = p.left, p.start or 0
    local function flat(to)
        local y = p.y(value)
        c:rect(at, y - thick / 2, to - at, thick, paint(value), level, alpha)
        if wash then c:rect(at, math.min(y, zero), to - at, math.abs(y - zero), paint(value), 3, wash) end
    end
    local function rise(x, from, to)
        local y1, y2 = p.y(math.max(from, to)), p.y(math.min(from, to))
        c:rect(x - thick / 2, y1 - thick / 2, thick, y2 - y1 + thick, paint(from + to), level, alpha)
    end
    local i = 1
    while points[i] do
        local x = math.max(at, math.min(p.right, p.x(points[i]))) -- the clock of the computer may have been set back meanwhile
        while points[i + 2] and p.x(points[i + 2]) - x < LINE do i = i + 2 end
        local new = points[i + 1]
        if new ~= value and math.abs(p.y(new) - p.y(value)) >= 1 then
            flat(x)
            if value < 0 and new > 0 or value > 0 and new < 0 then
                rise(x, value, 0)
                rise(x, 0, new)
            else
                rise(x, value, new)
            end
            at, value = x, new
        end
        i = i + 2
    end
    flat(p.x(look and look.stop or p.length))
end

-- Value of a line at a time.
function Plot.at(points, t)
    local value = 0
    for i = 1, #points, 2 do
        if points[i] > t then break end
        value = points[i + 1]
    end
    return value
end

local function newHover(frame)
    local f = CreateFrame("Button", nil, frame)
    f.cross = f:CreateTexture(nil, "OVERLAY")
    f.dots = {} -- as many as a graph has thick lines
    for i = 1, 3 do
        f.dots[i] = f:CreateTexture(nil, "OVERLAY", nil, 1)
        f.dots[i]:SetSize(9, 9)
    end
    local function clear()
        f:SetScript("OnUpdate", nil)
        f.cross:Hide()
        for _, dot in ipairs(f.dots) do dot:Hide() end
        if GameTooltip:IsOwned(f) then GameTooltip:Hide() end
    end
    local function follow()
        local scale, left, top = f:GetEffectiveScale(), f:GetLeft(), f:GetTop()
        if not left then return end
        local x, y = GetCursorPosition()
        x, y = x / scale - left, y / scale - top
        if x == f.mouse then return end
        f.mouse = x
        local p = f.plot
        local from = p.left - f.x
        local t = math.max(0, math.min(p.length, (x - from) / (p.right - p.left) * p.length))
        GameTooltip:SetOwner(f, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        local size = scale / GameTooltip:GetEffectiveScale() -- the offsets count in the scale of the tooltip, and the window is smaller on some screens
        GameTooltip:SetPoint("TOPLEFT", f, "TOPLEFT", x * size + 16, y * size - 16)
        GameTooltip:ClearLines()
        local at, dots = f.info(t, function(name, text) GameTooltip:AddDoubleLine(name, text, unpack(Skin.color.muted)) end)
        GameTooltip:Show()
        local thick = p.thick or 1
        f.cross:SetSize(thick, p.bottom - p.top)
        f.cross:ClearAllPoints()
        f.cross:SetPoint("TOPLEFT", p.x(at) - f.x - thick / 2, 0)
        Skin.fill(f.cross, "caption", p.thick and .35 or .8)
        f.cross:Show()
        for index, dot in ipairs(f.dots) do
            local one = dots and dots[index]
            if one then
                Skin.glyph(dot, "dot", one[2])
                dot:ClearAllPoints()
                dot:SetPoint("CENTER", f, "TOPLEFT", p.x(at) - f.x, p.top - p.y(one[1]))
            end
            dot:SetShown(one and true or false)
        end
    end
    ns.Controls.hover(f, function()
        f.mouse = nil
        f:SetScript("OnUpdate", ns.guard(follow))
    end, clear)
    ns.Controls.click(f, function() if not f.plot.size.still then State.grow(f.plot.id) end end)
    clear()
    return f
end

-- Exact values under the mouse. info(t, add) writes the tooltip; returns where the cross stands and its dots { copper, colour }.
function Plot.hover(p, info)
    local x = p.x0
    local f = p.c:take("hover", newHover, x, p.top)
    f:SetSize(p.size.width, p.foot + 8 - p.top)
    f.plot, f.info, f.x, f.mouse = p, info, x, nil
end

-- The names under bars, one for each length of 1: the last one and every step-th before it, moved to stay inside the plot, a repeated one only once. name(index) gives one.
function Plot.names(p, count, step, name)
    local named
    for i = count, 1, -step do
        local text = name(i)
        local half = Plot.width(text, p.size.font) / 2
        if text ~= named then p.c:text(text, math.max(p.left + half, math.min(p.right - half, p.x(i - .5))), p.foot, p.size.font, "muted", "CENTER") end
        named = text
    end
end

-- The mouse over the same bars: it takes a whole one. bar: how wide they are. info(index, add) writes the tooltip of one, add as in Plot.hover.
function Plot.pick(p, count, bar, info)
    p.thick = bar + 2
    Plot.hover(p, function(t, add)
        local index = math.min(count, math.floor(t) + 1)
        info(index, add)
        return index - .5
    end)
end

-- Large view: names above the plot, each at the right of its own line. A name that reaches the next line goes one row higher; above
-- the eighth row it keeps only its line (row nil): the graph needs the room.
-- names: { t, name } in order of time. right: what the last amounts take. Returns the room they take above and at the right.
function Plot.flags(names, length, right)
    local room = BIG.width - BIG.left
    for _, one in ipairs(names) do
        one.width = Plot.width(one.name, BIG.font)
        if one.t > 0 then right = math.max(right, room - (room - 8 - one.width) / (one.t / length)) end
    end
    local rows = 0
    for i = #names, 1, -1 do
        local one = names[i]
        one.x, one.row = BIG.left + one.t / length * (room - right), 0
        for j = i + 1, #names do
            if names[j].row and names[j].x < one.x + one.width + 14 then one.row = math.max(one.row, names[j].row + 1) end
        end
        if one.row < 8 then rows = math.max(rows, one.row + 1) else one.row = nil end
    end
    return math.max(rows * 18 + 12, 20), right, rows -- 20: the name of the upper last amount stays below the key
end
function Plot.drawFlags(p, y, names, rows)
    for _, one in ipairs(names) do
        local top = one.row and y + (rows - one.row) * 18 - 12 or p.top
        local at = p.x(one.t) -- not one.x: long amounts on the axis move the plot
        p.c:rect(at, top, 1, p.bottom - top, "flag", 2)
        if one.row then p.c:text(one.name, at + 6, top + 7, BIG.font, "caption") end
    end
end

function Plot.tail(p, name, text, at)
    p.c:text(name, p.right + 8, at - 9, BIG.font, "muted")
    p.c:number(text, p.right + 8, at + 7, BIG.font + 1, "text")
end

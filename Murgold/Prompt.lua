-- A small panel that asks something and never blocks the game: two buttons, under what its owner draws.
local _, ns = ...
local Skin, Controls, Canvas = ns.Skin, ns.Controls, ns.Canvas
local Prompt = {}
ns.Prompt = Prompt
Prompt.WIDTH = 425 -- of the farm bar too, at most

-- yes, no: { caption, click }. edge: its margin; its owner sets its size. sizes: widths of both buttons and their height.
-- It comes by itself: a click in its first half second was meant for what was there before, and does nothing. Its owner calls changed when it asks something else.
function Prompt.new(parent, yes, no, edge, sizes)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Skin.panel(panel, "offer")
    panel:EnableMouse(true)
    local body = CreateFrame("Frame", nil, panel)
    body:SetPoint("TOPLEFT", edge, -edge)
    body:SetPoint("TOPRIGHT", -edge, -edge)
    body:SetHeight(1)
    panel.canvas = Canvas.new(body)
    local first, second, high = unpack(sizes or { 108, 108, 32 })
    local since = GetTime()
    function panel.changed() since = GetTime() end
    panel:SetScript("OnShow", ns.guard(panel.changed))
    function panel.calm(click) return function() if GetTime() - since >= .5 then click() end end end
    panel.yes = Controls.main(panel, first, high, yes[1], panel.calm(yes[2]))
    panel.yes:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -edge, 16)
    panel.no = Controls.second(panel, second, high, no[1], panel.calm(no[2]))
    panel.no:SetPoint("RIGHT", panel.yes, "LEFT", -8, 0)
    return panel
end

-- The top of one with a canvas, inside its thin line: { x, y, width, height }.
function Prompt.top(width, edge, height) return { x = 2 - edge, y = 2 - edge, width = width - 4, height = height } end
-- Draws the place of a farm there, with a line below it. strip: of PlaceArt, for this size. Returns where that line is.
function Prompt.head(c, at, strip, run)
    c:rect(at.x, at.y, at.width, at.height, "head", -8) -- where the place has no picture
    Skin.try(strip, c, at.x, at.y, run) -- an error here must not keep the rest away
    c:rect(at.x, at.y + at.height, at.width, 1, "rich", 3, .75)
    return at.y + at.height
end
-- The top of one that is about Murgold itself: the logo and a title.
function Prompt.brand(panel, width, edge, words)
    local head = Prompt.top(width, edge, 52)
    panel.canvas:draw(function(c)
        c:rect(head.x, head.y, head.width, head.height, "head", -8)
        c:rect(head.x, head.y + head.height, head.width, 1, "rich", 3, .75)
        c:text(words, 44, head.y + head.height / 2, 20, "page", "LEFT", width - 2 * edge - 44)
    end)
    local logo = panel.canvas.frame:CreateTexture(nil, "OVERLAY")
    logo:SetTexture("Interface\\AddOns\\Murgold\\Media\\Icon")
    logo:SetSize(44, 44)
    logo:SetPoint("CENTER", panel, "TOPLEFT", edge + 16, -(2 + head.height / 2))
end

-- What presents something new, under Prompt.brand: rows with a sign at their left, then the buttons. Intro and PauseDemo look the same by these.
Prompt.EDGE, Prompt.ROWS, Prompt.SIGN, Prompt.GAP = 18, 70, 28, 20 -- its margin, where the first row stands, from a sign to its text, and up to the bar it is about
-- The text of a row. above: the row before it. The caller puts the sign, 16 px wide, at its left.
function Prompt.row(panel, width, above)
    local text = Skin.words(panel, 14, "ask", width - 2 * Prompt.EDGE - Prompt.SIGN, 3)
    if above then text:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -10) else text:SetPoint("TOPLEFT", Prompt.EDGE + Prompt.SIGN, -Prompt.ROWS) end
    return text
end
function Prompt.sign(frame, text) frame:SetPoint("TOPLEFT", text, "TOPLEFT", -Prompt.SIGN, 0) end
-- A thin line between the rows and the options. above: the last row.
function Prompt.rule(panel, width, above)
    local line = Skin.fill(panel:CreateTexture(nil, "ARTWORK"), "line")
    line:SetSize(width - 2 * Prompt.EDGE, 1)
    line:SetPoint("TOPLEFT", above, "BOTTOMLEFT", -Prompt.SIGN, -14)
    return line
end
-- A box for a setting, as on the page of the settings. off: the field turns it off. above: the line, or the option before it. changed: called after a click, or nil.
function Prompt.option(panel, width, name, field, off, above, changed)
    local one = CreateFrame("Button", nil, panel)
    one:SetSize(width - 2 * Prompt.EDGE, 22)
    one:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, above.look and -6 or -10)
    local box = CreateFrame("Frame", nil, one)
    box:SetSize(18, 18)
    box:SetPoint("LEFT")
    local check, text = Skin.art.check(box), Skin.label(one, 14, "ask")
    text:SetPoint("LEFT", Prompt.SIGN, 0)
    text:SetText(name)
    function one.look() check(not MurgoldDB[field] == off, true) end
    one.look()
    Controls.click(one, panel.calm(function()
        MurgoldDB[field] = not MurgoldDB[field] or nil
        one.look()
        if changed then changed() end
    end))
    return one
end
Prompt.OPTIONS = 14 + 1 + 10 + 22 + 6 + 22 -- how high a line and two options are
-- A check mark before the caption of a button.
function Prompt.tick(button)
    local tick = CreateFrame("Frame", nil, button)
    tick:SetSize(18, 18)
    tick:SetPoint("RIGHT", button.text, "LEFT", -5, 0)
    for _, stroke in ipairs(Skin.tick(tick)) do Skin.fill(stroke, "onMain") end
    button.text:SetPoint("CENTER", 11, 0)
end

-- A small panel that asks something and never blocks the game: two buttons, under a text or under what its owner draws.
local _, ns = ...
local Skin, Controls, Canvas = ns.Skin, ns.Controls, ns.Canvas
local Prompt = {}
ns.Prompt = Prompt
Prompt.WIDTH = 410 -- of the farm bar too

-- yes, no: { caption, click }. edge: its margin, for one that has a canvas and no text; its owner sets its size.
function Prompt.new(parent, yes, no, edge)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Skin.panel(panel, "offer")
    panel:EnableMouse(true)
    if edge then
        local body = CreateFrame("Frame", nil, panel)
        body:SetPoint("TOPLEFT", edge, -edge)
        body:SetPoint("TOPRIGHT", -edge, -edge)
        body:SetHeight(1)
        panel.canvas = Canvas.new(body)
    else
        panel.text = Skin.label(panel, 14, "ask")
        panel.text:SetWordWrap(true)
        panel.text:SetPoint("TOPLEFT", 15, -16)
        panel.text:SetWidth(Prompt.WIDTH - 30)
        panel.text:SetJustifyH("LEFT")
    end
    local wide = edge and 108 or 92
    panel.yes = Controls.main(panel, wide, 32, yes[1], yes[2])
    panel.yes:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -(edge or 15), 16)
    panel.no = Controls.second(panel, wide, 32, no[1], no[2])
    panel.no:SetPoint("RIGHT", panel.yes, "LEFT", -8, 0)
    return panel
end

-- Returns the height it takes.
function Prompt.say(panel, text)
    panel.text:SetText(text)
    local height = panel.text:GetStringHeight() + 76
    panel:SetSize(Prompt.WIDTH, height)
    return height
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

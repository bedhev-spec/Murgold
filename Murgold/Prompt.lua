-- A small panel that asks something and never blocks the game: a text and two buttons, with or without a name on top.
local _, ns = ...
local Skin, Controls = ns.Skin, ns.Controls
local Prompt = {}
ns.Prompt = Prompt
Prompt.WIDTH = 410 -- of the farm bar too

-- yes, no: { caption, click }. named: centred, a name over the text, and only as wide as its content.
function Prompt.new(parent, yes, no, named)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Skin.art.panel(panel, "offer")
    panel:EnableMouse(true)
    panel.text = Skin.label(panel, 14, "ask")
    if named then
        panel.name = Skin.label(panel, 18, "page")
        panel.name:SetWordWrap(true)
        panel.name:SetJustifyH("CENTER")
        panel.name:SetPoint("TOP", 0, -24)
        panel.text:SetPoint("TOP", panel.name, "BOTTOM", 0, -8)
    else
        panel.text:SetWordWrap(true)
        panel.text:SetPoint("TOPLEFT", 15, -16)
        panel.text:SetWidth(Prompt.WIDTH - 30)
        panel.text:SetJustifyH("LEFT")
    end
    local wide = named and 108 or 92
    panel.yes = Controls.main(panel, wide, 32, yes[1], yes[2])
    panel.yes:SetPoint("BOTTOMRIGHT", panel, named and "BOTTOM" or "BOTTOMRIGHT", named and 112 or -15, named and 24 or 16)
    panel.no = Controls.second(panel, wide, 32, no[1], no[2])
    panel.no:SetPoint("RIGHT", panel.yes, "LEFT", -8, 0)
    return panel
end

-- name: for a named one. Returns the height it takes.
function Prompt.say(panel, text, name)
    panel.text:SetText(text)
    local width, height = Prompt.WIDTH, panel.text:GetStringHeight() + 76
    if name then
        panel.name:SetText(name)
        panel.name:SetWidth(0) -- its own width, to measure it
        width = math.min(width, 48 + math.max(224, math.ceil(math.max(panel.name:GetStringWidth(), panel.text:GetStringWidth())))) -- 224: both buttons
        panel.name:SetWidth(width - 46)
        height = height + panel.name:GetStringHeight() + 28
    end
    panel:SetSize(width, height)
    return height
end

-- A small panel that asks something and never blocks the game: a text, a red button, a dark one.
local _, ns = ...
local Skin, Controls = ns.Skin, ns.Controls
local Prompt = {}
ns.Prompt = Prompt
Prompt.WIDTH = 410 -- of the farm bar too

-- yes, no: { caption, click }.
function Prompt.new(parent, yes, no)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Skin.panel(panel, .96, "thumb")
    panel:EnableMouse(true)
    panel.text = Skin.label(panel, 14, "tip")
    panel.text:SetWordWrap(true)
    panel.text:SetPoint("TOPLEFT", 15, -12)
    panel.text:SetWidth(Prompt.WIDTH - 30)
    panel.text:SetJustifyH("LEFT")
    panel.yes = Controls.red(panel, 92, 32, yes[1], yes[2])
    panel.yes:SetPoint("BOTTOMRIGHT", -15, 12)
    panel.no = Controls.dark(panel, 92, 32, no[1], no[2])
    panel.no:SetPoint("RIGHT", panel.yes, "LEFT", -8, 0)
    return panel
end

-- Returns the height it takes.
function Prompt.say(panel, text)
    panel.text:SetText(text)
    local height = panel.text:GetStringHeight() + 65
    panel:SetSize(Prompt.WIDTH, height)
    return height
end

-- A small panel that asks something and never blocks the game: a text and two buttons.
local _, ns = ...
local Skin, Controls = ns.Skin, ns.Controls
local Prompt = {}
ns.Prompt = Prompt
Prompt.WIDTH = 410 -- of the farm bar too

-- yes, no: { caption, click }. narrow: centred, and only as wide as its text and buttons.
function Prompt.new(parent, yes, no, narrow)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Skin.art.panel(panel, "offer")
    panel:EnableMouse(true)
    panel.text = Skin.label(panel, 14, "ask")
    panel.text:SetWordWrap(true)
    panel.text:SetPoint("TOPLEFT", 15, -12)
    panel.text:SetWidth(Prompt.WIDTH - 30)
    panel.text:SetJustifyH(narrow and "CENTER" or "LEFT")
    panel.narrow = narrow
    panel.yes = Controls.main(panel, 92, 32, yes[1], yes[2])
    panel.yes:SetPoint("BOTTOMRIGHT", panel, narrow and "BOTTOM" or "BOTTOMRIGHT", narrow and 96 or -15, 12)
    panel.no = Controls.second(panel, 92, 32, no[1], no[2])
    panel.no:SetPoint("RIGHT", panel.yes, "LEFT", -8, 0)
    return panel
end

-- Returns the height it takes.
function Prompt.say(panel, text)
    panel.text:SetText(text)
    local width = Prompt.WIDTH
    if panel.narrow then
        panel.text:SetWidth(0) -- its own width, to measure it
        width = math.min(width, math.max(222, math.ceil(panel.text:GetStringWidth()) + 32)) -- 222: both buttons
        panel.text:SetWidth(width - 30)
    end
    local height = panel.text:GetStringHeight() + 65
    panel:SetSize(width, height)
    return height
end

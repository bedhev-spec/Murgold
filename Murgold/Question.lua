-- The question before a delete, over the whole window.
local _, ns = ...
local Skin, Controls, State, Text = ns.Skin, ns.Controls, ns.State, ns.Text
local Question = {}
ns.Question = Question

local shade, text

function Question.build(win)
    shade = CreateFrame("Frame", nil, win)
    shade:SetAllPoints(win)
    shade:Hide() -- an error before the first drawing must not leave it over the window
    shade:SetFrameLevel(win:GetFrameLevel() + 60)
    shade:EnableMouse(true)
    shade:EnableMouseWheel(true)
    shade:SetScript("OnMouseWheel", function() end)
    local dark = shade:CreateTexture(nil, "BACKGROUND")
    dark:SetAllPoints(shade)
    Skin.fill(dark, "shade")
    local box = CreateFrame("Frame", nil, shade, "BackdropTemplate")
    box:SetSize(380, 128)
    box:SetPoint("CENTER")
    Skin.panel(box, "dialog")
    text = Skin.label(box, 14, "body")
    text:SetPoint("TOPLEFT", 22, -20)
    text:SetWidth(336)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(true)
    local note = Skin.label(box, 13, "muted")
    note:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -4)
    note:SetText("Cette action est définitive.")
    local yes = Controls.danger(box, 100, 32, "Supprimer", State.delete)
    yes:SetPoint("BOTTOMRIGHT", -20, 16)
    Controls.second(box, 92, 32, "Annuler", function() State.set("ask", false) end):SetPoint("RIGHT", yes, "LEFT", -8, 0)
end

function Question.draw()
    if State.ask then -- first, and not asked after an error in it: the words would be those of an older question
        State.ask = false
        text:SetText(State.page == "ses" and "Supprimer la session de " .. Text.who(State.ses) .. " du " .. Text.day(State.ses.start) .. " ?"
            or "Supprimer le farm « " .. State.run.place .. " » du " .. Text.day(State.run.start) .. " ?")
        State.ask = true
    end
    shade:SetShown(State.ask)
end

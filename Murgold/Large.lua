-- The large graph, over the list and the detail. The menu stays.
local _, ns = ...
local Skin, Controls, Canvas, State = ns.Skin, ns.Controls, ns.Canvas, ns.State
local Large = {}
ns.Large = Large

local canvas

function Large.build(frame)
    frame:Hide()
    frame:EnableMouse(true) -- nothing below takes a click
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function() end)
    Skin.fill(frame:CreateTexture(nil, "BACKGROUND"), "wide"):SetAllPoints(frame)
    Controls.second(frame, 76, 30, "Réduire", State.grow):SetPoint("TOPRIGHT", -20, -15)
    canvas = Canvas.new(frame)
end

function Large.draw()
    canvas.frame:SetShown(State.big)
    if not State.big then return end
    local graph = (State.page == "ses" and ns.SessionPage or ns.FarmPage).graph()
    canvas:draw(function(c)
        local title = c:text(graph.name, 20, 31, 25, "page")
        c:text(graph.about, 34 + title:GetStringWidth(), 33, 14, "caption")
        c:text(graph.title, 20, 81, 14, "heading")
        graph.key(c, 1044, 81)
        graph.draw(c, 20, 96, true)
    end)
end

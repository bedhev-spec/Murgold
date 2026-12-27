-- The large graph, over the list and the detail. The menu stays.
local _, ns = ...
local Controls, Canvas, State = ns.Controls, ns.Canvas, ns.State
local Large = {}
ns.Large = Large

local canvas

function Large.build(frame)
    local word = ns.L("Shrink") -- the German one is long
    Controls.second(frame, #word > 8 and 92 or 76, 30, word, State.grow):SetPoint("TOPRIGHT", -20, -15)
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
        graph.key(c, 20 + ns.Plot.BIG.width, 81)
        graph.draw(c, 20, 96, true)
    end)
end

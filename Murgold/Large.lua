-- The large graph, or the page that compares, over the list and the detail. The menu stays.
local _, ns = ...
local Controls, Canvas, State, ComparePage, L = ns.Controls, ns.Canvas, ns.State, ns.ComparePage, ns.L
local Large = {}
ns.Large = Large

local canvas, back, part, view, rows
local shown -- the farm compared last: another one starts at its top

function Large.build(frame)
    local word = L("Shrink") -- the German one is long
    back = Controls.second(frame, #word > 8 and 92 or 76, 30, word, State.grow)
    back:SetPoint("TOPRIGHT", -20, -15)
    canvas = Canvas.new(frame)
    part = CreateFrame("Frame", nil, frame) -- hides the bar of the scroll too
    part:SetAllPoints(frame)
    view = Controls.scroll(part, ns.Plot.BIG.width, frame:GetHeight() - ComparePage.TOP - 10)
    view:SetPoint("TOPLEFT", 20, -ComparePage.TOP)
    rows = Canvas.new(view.child)
end

function Large.draw()
    canvas.frame:SetShown(not not State.big)
    if not State.big then return end
    local compare = State.big == "compare"
    back.text:SetText(compare and L("Back") or L("Shrink"))
    part:SetShown(compare)
    if compare then
        local list, tall = ns.Compare.items(State.run) or {}, nil
        canvas:draw(function(c) ComparePage.head(c, list) end)
        rows:draw(function(c) tall = ComparePage.rows(c, list) end)
        view:Fit(tall)
        if shown ~= State.run then view:Top() end
        shown = State.run
        return
    end
    local graph = (State.page == "ses" and ns.SessionPage or ns.FarmPage).graph()
    canvas:draw(function(c)
        local title = c:text(graph.name, 20, 31, 25, "page")
        c:text(graph.about, 34 + title:GetStringWidth(), 33, 14, "caption")
        c:text(graph.title, 20, 81, 14, "heading")
        graph.key(c, 20 + ns.Plot.BIG.width, 81)
        graph.draw(c, 20, 96, true)
    end)
end

-- The large graph, or the page that compares, over the list and the detail. The menu stays.
local _, ns = ...
local Controls, Canvas, State, ComparePage, L = ns.Controls, ns.Canvas, ns.State, ns.ComparePage, ns.L
local Large = {}
ns.Large = Large

local canvas, back, part, view, rows
local shown -- the farm compared last: another one starts at its top

function Large.build(frame)
    local word = L("Shrink") -- the German one is long
    back = Controls.lone(frame, #word > 8 and 92 or 76, 30, word, State.grow)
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
    back:SetPoint("TOPRIGHT", compare and -20 or -14, -15) -- over the end of what is below
    part:SetShown(compare)
    if compare then
        local tall
        canvas:draw(function(c) ComparePage.head(c) end)
        rows:draw(function(c) tall = ComparePage.rows(c, ns.Compare.items(State.run) or {}) end)
        view:Fit(tall)
        if shown ~= State.run then view:Top() end
        shown = State.run
        return
    end
    canvas:draw(function(c)
        local graph = (State.page == "ses" and ns.SessionPage or ns.FarmPage).graph() -- in here: after an error nothing of another farm is left
        local title = c:text(graph.name, 20, 31, 25, "page")
        c:text(graph.about, 34 + title:GetStringWidth(), 33, 14, "caption")
        ns.Skin.art.box(c, 14, 74, ns.Plot.BIG.width + 12, 528) -- where the cards of My gold are
        c:text(graph.title, 26, 92, 14, "heading")
        graph.key(c, 14 + ns.Plot.BIG.width, 92)
        graph.draw(c, 20, 107, true)
    end)
end

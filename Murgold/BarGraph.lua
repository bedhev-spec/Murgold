-- The small graph the farm bar can open: the gold of the farm so far.
local _, ns = ...
local Skin, Canvas, Plot, Graph, Blocks, Farms, Run, Prompt = ns.Skin, ns.Canvas, ns.Plot, ns.Graph, ns.Blocks, ns.Farms, ns.Run, ns.Prompt
local BarGraph = {}
ns.BarGraph = BarGraph
BarGraph.HEIGHT = 136

local EVERY = 5 -- seconds between two drawings when no gold came: only the time goes on

function BarGraph.new(bar)
    local panel = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    Skin.panel(panel, .93, "axis")
    panel:SetSize(Prompt.WIDTH, BarGraph.HEIGHT)
    panel:EnableMouse(true)
    panel.canvas = Canvas.new(panel)
    return panel
end

-- Called twice a second: draws only what is new.
function BarGraph.draw(panel, run, seconds)
    local sum, priced = Run.totals(run), Farms.priced(run) -- another table after each change
    if sum == panel.sum and priced == panel.priced and seconds < panel.next then return end
    panel.sum, panel.priced, panel.next = sum, priced, seconds + EVERY
    panel.canvas:draw(function(c)
        c:text("Or au cours du farm", 12, 15, 12, "muted")
        local parts = { { "vendor", "Vendeur" } }
        if priced then table.insert(parts, 1, { "ah", "HV" }) end
        Blocks.key(parts)(c, Prompt.WIDTH - 12, 15)
        Graph.run(c, 6, 24, run, seconds, priced, Plot.BAR)
    end)
end

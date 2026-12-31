-- The small graph the farm bar can open: the gold of the farm so far, or of all farms since the login when the bar shows the session.
local _, ns = ...
local Skin, Canvas, Plot, Graph, Blocks, Farms, Sessions, Purse, Run, Prompt, L = ns.Skin, ns.Canvas, ns.Plot, ns.Graph, ns.Blocks, ns.Farms, ns.Sessions, ns.Purse, ns.Run, ns.Prompt, ns.L
local BarGraph = {}
ns.BarGraph = BarGraph
BarGraph.HEIGHT = 136

local SOON, EVERY = 2, 5 -- seconds between two drawings: with new gold, and when only the time goes on

function BarGraph.new(bar)
    local panel = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    Skin.panel(panel, "bar")
    panel:SetSize(Prompt.WIDTH, BarGraph.HEIGHT)
    panel:EnableMouse(true)
    panel.canvas = Canvas.new(panel)
    panel:Hide() -- until it has a place
    return panel
end

-- Called twice a second. Rarely draws: a long farm has thousands of finds, and this runs in combat.
function BarGraph.draw(panel, run, seconds, whole)
    local sum, priced = Run.totals(run), Farms.priced(run) -- another table after each change
    local session = whole and (Purse.current() or true) -- false: this farm alone; true: the session is not known yet
    local same = run == panel.run and priced == panel.priced and session == panel.session and (not whole or Run.past == panel.past)
    -- In a pause the seconds stand still, but an item may still arrive. 350: a pixel of the graph
    if same and seconds < panel.at + (sum ~= panel.sum and (run.paused and 0 or SOON) or math.max(EVERY, panel.at / 350)) then return end
    if not same or whole and not panel.before and seconds >= panel.again then -- after an error it is tried again a minute later; until then this farm alone
        panel.session, panel.past, panel.before, panel.again = session, Run.past, nil, seconds + 60
        if whole then Skin.try(function() panel.before = Graph.before(Sessions.farmed(run)) end) end
    end
    panel.run, panel.sum, panel.priced, panel.at = run, sum, priced, seconds
    panel.canvas:draw(function(c)
        c:text(panel.before and L("Gold of your farms since login") or L("Gold during the farm"), 12, 15, 12, "muted")
        local parts = { { "vendor", L("Vendor") } }
        if priced then table.insert(parts, 1, { "ah", L("AH") }) end
        Blocks.key(parts)(c, Prompt.WIDTH - 12, 15)
        if panel.before then return Graph.farms(c, 6, 24, panel.before, run, seconds, priced, Plot.BAR) end
        Graph.run(c, 6, 24, run, seconds, priced, Plot.BAR)
    end)
end

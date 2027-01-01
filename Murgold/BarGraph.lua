-- The small graph the farm bar can open: the gold of the farm so far, or the gold per hour of each farm since the login when the bar shows the session.
local _, ns = ...
local Skin, Canvas, Plot, Graph, Blocks, Farms, Sessions, Sources, Purse, Run, Prompt, Text, money, L = ns.Skin, ns.Canvas, ns.Plot, ns.Graph, ns.Blocks, ns.Farms, ns.Sessions, ns.Sources, ns.Purse, ns.Run, ns.Prompt, ns.Text, ns.Prices.money, ns.L
local BarGraph = {}
ns.BarGraph = BarGraph
BarGraph.HEIGHT = 136

local SOON, EVERY = 2, 5 -- seconds between two drawings: with new gold, and when only the time goes on
local CUT = 3 -- times the average: one lucky farm must not flatten the others

function BarGraph.new(bar)
    local panel = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    Skin.panel(panel, "bar")
    panel:SetSize(Prompt.WIDTH, BarGraph.HEIGHT)
    panel:EnableMouse(true)
    panel.canvas = Canvas.new(panel)
    panel:Hide() -- until it has a place
    return panel
end

-- A bar for each farm since the login, the one in progress last, and the line of their average: the gold per hour that the farm bar shows. One under 5 minutes has no bar.
local function hourly(c, x, y, run, seconds, kind, right)
    local size, list, gold, all, top = Plot.BAR, {}, 0, 0, 0
    for i, one in ipairs(Sessions.farmed(run)) do
        local sum, long = Run.totals(one), one == run and seconds or one.seconds
        list[i] = { place = one.place, seconds = long, ah = sum.ah, vendor = sum.vendor, rate = Run.rate(sum[kind], long) } -- not the farm: the mouse would keep it in memory after its end
        gold, all, top = gold + sum[kind], all + long, math.max(top, list[i].rate or 0)
    end
    local count, average = #list, Run.rate(gold, all)
    Blocks.key({ { kind, kind == "ah" and L("AH") or L("Vendor"), true }, average and { "text", "Session" } or nil })(c, right, 15)
    if average then top = math.max(average, math.min(top, average * CUT)) end
    local p = Plot.new(c, x, y, size, size.height, 4, size.right, 0, (top > 0 and math.max(top, 100) or 10000) * 1.08, count)
    local room = (p.right - p.left) / count
    local bar, word = math.min(26, room * .7), Plot.width("Farm " .. count, size.font) + 6 <= room
    local step = word and 1 or math.ceil((Plot.width(count, size.font) + 6) / room) -- between two numbers, from the right
    p.thick = bar + 2
    for i, one in ipairs(list) do
        local middle, rate = p.x(i - .5), one.rate or 0
        local high = p.y(math.min(rate, top))
        c:rect(middle - bar / 2, high, bar, p.bottom - high, kind, 3)
        if rate > top then c:glyph("down", middle - 4, high - 10, 8, "caption", true) end
        if (count - i) % step == 0 then c:text(word and "Farm " .. i or i, middle, p.foot, size.font, i == count and "text" or "muted", "CENTER") end
    end
    if average then
        c:rect(p.left, p.y(average) - 1, p.right - p.left, 2, "text", 5)
    else
        c:text(select(2, Blocks.average()), (p.left + p.right) / 2, p.y(7500), 12, "muted", "CENTER") -- between the lines of 50s and 1g
    end
    local perHour = Farms.perHour() -- in words, as the bars were drawn
    Plot.hover(p, function(t, add)
        local index = math.min(count, math.floor(t) + 1)
        local one = list[index]
        add("Farm " .. index, Text.place(one.place))
        add(perHour, (Blocks.average(one.rate)))
        add(L("Time"), Text.duration(one.seconds))
        if kind == "ah" then add(L("AH"), money(one.ah)) end
        add(L("Vendor"), money(one.vendor))
        return index - .5
    end)
end

-- Called twice a second. Rarely draws: a long farm has thousands of finds, and this runs in combat.
function BarGraph.draw(panel, run, seconds, whole)
    local sum, priced = Run.totals(run), Farms.priced(run) -- another table after each change
    local session = Purse.current()
    local same = run == panel.run and priced == panel.priced and whole == panel.whole and session == panel.session and Run.past == panel.past and run.paused == panel.paused
    -- In a pause the seconds stand still: drawn when it begins, and when an item still arrives. 350: a pixel of the graph
    if same and seconds < panel.at + (sum ~= panel.sum and (run.paused and 0 or SOON) or math.max(EVERY, panel.at / 350)) then return end
    panel.run, panel.sum, panel.priced, panel.whole, panel.session, panel.past, panel.paused, panel.at = run, sum, priced, whole, session, Run.past, run.paused, seconds
    panel.canvas:draw(function(c)
        local right = Prompt.WIDTH - 12
        c:text(whole and L("Gold per hour of each farm") or L("Gold during the farm"), 12, 15, 12, "muted")
        if whole then return hourly(c, 6, 24, run, seconds, Sources.kind(), right) end
        local parts = { { "vendor", L("Vendor") } }
        if priced then table.insert(parts, 1, { "ah", L("AH") }) end
        Blocks.key(parts)(c, right, 15)
        Graph.run(c, 6, 24, run, seconds, priced, Plot.BAR)
    end)
end

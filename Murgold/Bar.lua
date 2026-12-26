-- The bar shown while a farm is recorded: place, time, gold so far and Stop. Below it, the graph when the player opened it
-- (MurgoldDB.graph), then the offer to stop.
local _, ns = ...
local Read, Skin, Controls, Prompt, BarGraph, Recorder, Run, Text, money = ns.Read, ns.Skin, ns.Controls, ns.Prompt, ns.BarGraph, ns.Recorder, ns.Run, ns.Text, ns.Prices.money
local Bar = {}
ns.Bar = Bar

local WIDTH = Prompt.WIDTH
local bar, offer, graph -- made at the first farm; the graph when it is first opened

local function acts(click)
    return function()
        click()
        Bar.refresh()
    end
end

local function build()
    bar = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    bar:SetSize(WIDTH, 42)
    bar:SetFrameStrata("MEDIUM")
    Skin.panel(bar, .93, "axis")
    Controls.movable(bar, "bar", { "TOP", "TOP", 0, -14 })

    local dot = bar:CreateTexture(nil, "ARTWORK")
    dot:SetSize(20, 20)
    dot:SetPoint("CENTER", bar, "LEFT", 17, 0)
    dot:SetAtlas("common-radiobutton-dot")
    dot:SetDesaturated(true)
    dot:SetVertexColor(1, .23, .19)
    local blink = dot:CreateAnimationGroup()
    local fade = blink:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(.35)
    fade:SetDuration(.8)
    blink:SetLooping("BOUNCE")
    bar:SetScript("OnShow", function() blink:Play() end)
    blink:Play()

    local stop = Controls.red(bar, 92, 32, "Stop farm", acts(function()
        local _, seconds = Recorder.current()
        -- The bar may appear between the two clicks of a double click on a Start button in the same place.
        if seconds and seconds >= 1 then Recorder.stop() end
    end))
    stop:SetPoint("RIGHT", -9, 0)
    Controls.tip(stop, function(tip)
        tip:SetText("Stop farm")
        tip:AddLine(Text.STOP_FARM, unpack(Skin.color.tip))
    end)
    local more = Controls.square(bar, "down", "caption", acts(function()
        MurgoldDB.graph = not MurgoldDB.graph or nil
        if bar.more.again then bar.more.again() end
    end))
    more:SetSize(24, 24)
    more:SetPoint("RIGHT", stop, "LEFT", -6, 0)
    more.icon:SetSize(10, 10)
    more.again = Controls.tip(more, function(tip) tip:SetText(MurgoldDB.graph and "Masquer le graphique" or "Afficher le graphique", unpack(Skin.color.tip)) end)
    bar.more = more
    bar.gold = Skin.number(bar, 15, "text")
    bar.gold:SetPoint("RIGHT", more, "LEFT", -10, 0)
    bar.time = Skin.number(bar, 15, "text")
    bar.time:SetPoint("RIGHT", bar.gold, "LEFT", -12, 0)
    bar.place = Skin.label(bar, 14)
    bar.place:SetPoint("LEFT", 41, 0)
    bar.place:SetPoint("RIGHT", bar.time, "LEFT", -12, 0)
    bar.place:SetJustifyH("LEFT")

    offer = Prompt.new(bar, { "Stop farm", acts(Recorder.stop) }, { "Continuer", acts(function()
        local run = Recorder.current()
        if run and run.offer == offer.asked then run.offer = nil end -- not one that came since, and that nobody saw
    end) })
    offer:Hide() -- until it has a place
end

function Bar.refresh()
    local run, seconds = Recorder.current()
    if not run then
        if bar then bar:Hide() end
        if graph then graph.run, graph.sum = nil, nil end -- a farm that is over is not kept in memory
        return
    end
    if not bar then build() end
    bar.place:SetText(run.place)
    bar.time:SetText(Text.clock(seconds))
    bar.gold:SetText(money(Run.totals(run).ah))
    bar:Show() -- with its Stop button, before the parts that ask more from the game
    local open, tall = MurgoldDB.graph, 0
    if open then
        graph = graph or BarGraph.new(bar)
        BarGraph.draw(graph, run, seconds)
        tall = BarGraph.HEIGHT + 4
    end
    if graph then graph:SetShown(open or false) end
    if run.offer then
        offer.asked = run.offer
        tall = tall + Prompt.say(offer, run.offer) + 4
    end
    offer:SetShown(run.offer ~= nil)
    -- Both below the bar, or both above it when there is no room.
    local above, last = (Read.plain(bar:GetBottom()) or tall) < tall, bar
    local place = (above and "above" or "below") .. (open and " open" or "")
    if place == bar.panels then return end
    bar.panels = place
    Skin.glyph(bar.more.icon, "down", "caption", open)
    for _, panel in ipairs({ open and graph or offer, open and offer or nil }) do
        panel:ClearAllPoints()
        panel:SetPoint(above and "BOTTOM" or "TOP", last, above and "TOP" or "BOTTOM", 0, above and 4 or -4)
        last = panel
    end
end

C_Timer.NewTicker(.5, Bar.refresh)

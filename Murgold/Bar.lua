-- The bar shown while a farm is recorded: place, time, gold so far and Stop, and the gold per hour of the farms since the login. Below it, the graph when the player opened it
-- (MurgoldDB.graph), then the offer to stop.
local _, ns = ...
local Read, Skin, Controls, Prompt, BarGraph, Recorder, Run, Text, money = ns.Read, ns.Skin, ns.Controls, ns.Prompt, ns.BarGraph, ns.Recorder, ns.Run, ns.Text, ns.Prices.money
local Sessions, Sources, Blocks, Wear, Offers, L = ns.Sessions, ns.Sources, ns.Blocks, ns.Wear, ns.Offers, ns.L
local Bar = {}

local WIDTH = Prompt.WIDTH
local ROOM = WIDTH - 182 -- for the second line, between the light and the graph button
local CALM = 10 -- seconds of farm between two looks at the gold per hour: it changes with every second
local bar, offer, graph -- made at the first farm; the graph when it is first opened

local function acts(click)
    return function()
        click()
        Bar.refresh()
    end
end

-- The second line. "Session" gives its room to the armor when the line is too long.
local function fit()
    bar.farms:SetText(L("Session, %1", bar.count))
    local wide = bar.farms:GetStringWidth() + bar.rate:GetStringWidth() + 10
    if bar.low then wide = wide + 12 + bar.armor:GetWidth() end
    if wide > ROOM then bar.farms:SetText(bar.count) end
end

-- The icon and the percent of the most worn item.
local function dress(low, item)
    bar.low, bar.item = low, item
    bar.armor:SetShown(low ~= nil)
    if low then
        local tint = low >= 70 and "fit" or low >= 40 and "worn" or low >= 20 and "tired" or "broken"
        Skin.glyph(bar.armor.icon, "armor", tint)
        bar.armor.left:SetText(L("%1%", low))
        bar.armor.left:SetTextColor(unpack(Skin.color[tint]))
        bar.armor:SetWidth(19 + math.ceil(bar.armor.left:GetStringWidth()))
    end
    if bar.count then fit() end
end

local function build()
    bar = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    bar:SetSize(WIDTH, 42)
    bar:SetFrameStrata("MEDIUM")
    Skin.panel(bar, "bar")
    Controls.movable(bar, "bar", { "TOP", "TOP", 0, -14 })

    Skin.try(function()
        bar.mark = Skin.mark(bar)
        bar.mark:SetPoint("CENTER", bar, "LEFT", 17, 0)
    end)

    local stop = Controls.main(bar, 92, 32, "Stop farm", acts(function()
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
    more.again = Controls.tip(more, function(tip) tip:SetText(MurgoldDB.graph and L("Hide the graph") or L("Show the graph"), unpack(Skin.color.tip)) end)
    bar.more = more
    bar.gold = Skin.number(bar, 15, "text")
    bar.gold:SetPoint("RIGHT", more, "LEFT", -10, 8)
    bar.time = Skin.number(bar, 15, "text")
    bar.time:SetPoint("RIGHT", bar.gold, "LEFT", -12, 0)
    bar.place = Skin.label(bar, 14)
    bar.place:SetPoint("LEFT", 41, 8)
    bar.place:SetPoint("RIGHT", bar.time, "LEFT", -12, 0)
    bar.place:SetJustifyH("LEFT")
    bar.farms = Skin.label(bar, 12, "muted")
    bar.farms:SetPoint("LEFT", 41, -10)
    bar.rate = Skin.number(bar, 12, "muted")
    bar.rate:SetPoint("RIGHT", more, "LEFT", -10, -10)
    bar.about = Controls.tip(bar, function(tip)
        tip:SetText(L("Gold per hour of your session"))
        tip:AddLine(" ")
        tip:AddLine(Sources.kind() == "ah" and L("Average of your farms since login, at AH prices.\nThe time between two farms does not count.") or L("Average of your farms since login, at vendor prices.\nThe time between two farms does not count."), unpack(Skin.color.tip))
        if bar.known then return end
        tip:AddLine(" ")
        tip:AddLine(select(2, Blocks.average()), unpack(Skin.color.muted))
    end)

    offer = Prompt.new(bar, { "Stop farm", acts(Recorder.stop) }, { L("Continue"), acts(function()
        local run = Recorder.current()
        if run and run.offer == offer.asked then run.offer = nil end -- not one that came since, and that nobody saw
    end) })
    offer:Hide() -- until it has a place

    -- Last: an error here must not keep the parts above away.
    local armor = CreateFrame("Frame", nil, bar)
    armor:SetSize(19, 18)
    armor:SetPoint("LEFT", bar.farms, "RIGHT", 12, 0)
    armor:EnableMouse(true)
    armor:SetMouseClickEnabled(false) -- the bar is dragged from here too
    armor.icon = armor:CreateTexture(nil, "ARTWORK")
    armor.icon:SetSize(15, 15)
    armor.icon:SetPoint("LEFT")
    armor.left = Skin.number(armor, 12, "muted")
    armor.left:SetPoint("LEFT", 19, 0)
    armor.about = Controls.tip(armor, function(tip)
        tip:SetText(L("Equipment durability"))
        tip:AddLine(" ")
        tip:AddLine(bar.item and L("Lowest: %1, %2%", Text.item({ link = bar.item }), bar.low) or L("Lowest: %1%", bar.low), unpack(Skin.color.tip))
    end)
    armor:Hide()
    bar.armor = armor
end

-- An open tooltip that says something else now.
local function rewrite(frame)
    if GameTooltip:IsOwned(frame) and GameTooltip:IsShown() then frame.about() end
end

function Bar.refresh()
    local run, seconds = Recorder.current()
    if not run then
        if bar then bar:Hide() end
        if graph then graph.run, graph.sum = nil, nil end -- a farm that is over is not kept in memory
        return
    end
    if not bar then build() end
    bar:Show() -- with its Stop button, before anything that can fail
    if bar.mark then bar.mark.play() end
    bar.place:SetText(Text.place(run.place))
    bar.time:SetText(Text.clock(seconds))
    if run.noAH and Sources.kind() == "ah" then Recorder.reprice() end -- an addon that is ready late: before any amount
    bar.gold:SetText(money(Run.totals(run).ah))
    local open, tall = MurgoldDB.graph, 0
    if open then
        graph = graph or BarGraph.new(bar)
        BarGraph.draw(graph, run, seconds)
        tall = BarGraph.HEIGHT + 4
    end
    if graph then graph:SetShown(open or false) end
    if run.offer then
        offer.asked = run.offer
        tall = tall + Prompt.say(offer, Offers.text(run.offer)) + 4
    end
    offer:SetShown(run.offer ~= nil)
    -- Both below the bar, or both above it when there is no room.
    local above, last = (Read.plain(bar:GetBottom()) or tall) < tall, bar
    local place = (above and "above" or "below") .. (open and " open" or "")
    if place ~= bar.panels then
        bar.panels = place
        Skin.glyph(bar.more.icon, "down", "caption", open)
        for _, panel in ipairs({ open and graph or offer, open and offer or nil }) do
            panel:ClearAllPoints()
            panel:SetPoint(above and "BOTTOM" or "TOP", last, above and "TOP" or "BOTTOM", 0, above and 4 or -4)
            last = panel
        end
    end
    if Wear.low ~= bar.low or Wear.item ~= bar.item then
        dress(Wear.low, Wear.item)
        rewrite(bar.armor)
    end
    -- The offer to stop does not wait for this one: an error here must not keep it away.
    local step, kind = math.floor(seconds / CALM), Sources.kind()
    if bar.run ~= run or bar.step ~= step or bar.kind ~= kind then
        local count, gold, spent = Sessions.farming(run, seconds)
        local rate = Run.rate(gold, spent)
        bar.count = Text.farms(count)
        bar.rate:SetText(rate and L("about %1 / h", money(rate)) or L("— / h"))
        local known = rate and kind
        if known ~= bar.known then
            bar.known = known
            rewrite(bar) -- it says at which prices, or why there is no amount
        end
        bar.run, bar.step, bar.kind = run, step, kind -- after an error above it is tried again at the next tick
        fit()
    end
end

C_Timer.NewTicker(.5, Bar.refresh)

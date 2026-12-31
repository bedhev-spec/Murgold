-- The bar shown while a farm is recorded: place, time, gold so far and Stop, and the gold per hour of the farms since the login. Below it, the graph when the player opened it
-- (MurgoldDB.graph), then the offer to stop.
local _, ns = ...
local Read, Skin, Controls, Slot, Armor, Prompt, BarGraph, Recorder, Run, Text, money = ns.Read, ns.Skin, ns.Controls, ns.Slot, ns.Armor, ns.Prompt, ns.BarGraph, ns.Recorder, ns.Run, ns.Text, ns.Prices.money
local Sessions, Sources, Blocks, Offers, L = ns.Sessions, ns.Sources, ns.Blocks, ns.Offers, ns.L
local Bar = {}
ns.Bar = Bar

local WIDTH = Prompt.WIDTH
local ROOM = WIDTH - 182 -- for the second line, between the light and the graph button
local EDGE = Prompt.EDGE -- of the question below the bar
local WIDE, HEAD = WIDTH - 2 * EDGE, Prompt.top(WIDTH, EDGE, 56)
local strip = ns.PlaceArt.strip(HEAD.width, HEAD.height)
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
    local wide = bar.farms:GetStringWidth() + bar.rate:GetStringWidth() + 10 -- the rate keeps its text during a pause, so nothing moves
    if bar.armor and bar.armor:IsShown() then wide = wide + 12 + bar.armor:GetWidth() end
    if wide > ROOM then bar.farms:SetText(bar.count) end
end

local function build()
    bar = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    bar:SetSize(WIDTH, Slot.HEIGHT)
    bar:SetFrameStrata("MEDIUM")
    Skin.panel(bar, "bar")
    Slot.hold(bar, "TOPLEFT")
    Slot.handle(bar)
    bar:Hide() -- to come in as at every other farm

    Skin.try(function()
        local dot = Slot.button(bar, acts(function()
            local run, seconds = Recorder.current()
            -- Not the second click of a double click that started the farm with the widget, in the same place.
            if run and (run.paused or seconds >= 1) then Recorder.flip() end
        end))
        Skin.try(function() -- without its art the button still pauses and resumes
            local mark, halt = Skin.mark(dot), Skin.halt(dot)
            mark:SetPoint("CENTER")
            halt:SetPoint("CENTER")
            bar.mark, bar.halt = mark, halt
        end)
        dot.about = Controls.tip(dot, function(tip)
            local run = Recorder.current()
            tip:SetText(run and run.paused and L("Resume the farm") or L("Pause the farm"))
        end)
        bar.dot = dot
    end)

    local stop = Controls.main(bar, 92, 32, "Stop farm", acts(function()
        local run, seconds = Recorder.current()
        -- The bar may appear between the two clicks of a double click on a Start button in the same place.
        if run and (run.paused or seconds >= 1) then Recorder.stop() end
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
    bar.halted = Skin.label(bar, 12, "worth") -- in its place while the farm is paused, in the font of the words beside it
    bar.halted:SetPoint("RIGHT", more, "LEFT", -10, -10)
    bar.halted:SetText(L("Paused"))
    bar.about = Controls.tip(bar, function(tip)
        tip:SetText(L("Gold per hour of your session"))
        tip:AddLine(" ")
        tip:AddLine(Sources.kind() == "ah" and L("Average of your farms since login, at AH prices.\nThe time between two farms does not count.") or L("Average of your farms since login, at vendor prices.\nThe time between two farms does not count."), unpack(Skin.color.tip))
        if bar.known then return end
        tip:AddLine(" ")
        tip:AddLine(select(2, Blocks.average()), unpack(Skin.color.muted))
    end)

    offer = Prompt.new(bar, { "Stop farm", acts(function()
        if Offers.choice(offer.asked) == "record" then Recorder.replace() else Recorder.stop() end -- what its caption says, also when the question just changed
    end) }, { L("Continue"), acts(function()
        local run = Recorder.current()
        if not run or run.offer ~= offer.asked then return end -- not one that came since, and that nobody saw
        if Offers.choice(run.offer) == "pause" then Recorder.pause() else run.offer = nil end
    end) }, EDGE, { (WIDE - 8) / 2, (WIDE - 8) / 2, 32 })
    offer.text = Skin.label(offer, 14, "ask")
    offer.text:SetPoint("TOPLEFT", EDGE, -(2 + HEAD.height + 14))
    offer.text:SetWidth(WIDE)
    offer.text:SetJustifyH("LEFT")
    offer.text:SetWordWrap(true)
    offer.text:SetSpacing(3)
    offer:Hide() -- until it has a place

    -- Last: an error here must not keep the parts above away.
    bar.armor = Armor.new(bar, 12, 15)
    bar.armor:SetPoint("LEFT", bar.farms, "RIGHT", 12, 0)
    Slot.handle(bar.armor)
end

-- The question of a farm, under the name and the picture of its place, or of the dungeon that can be recorded. Returns the height it takes.
local function ask(run)
    local choice, place, of = Offers.choice(run.offer), run.place, run
    if choice == "record" then
        local ok, kind, name, instance = pcall(Read.place)
        if ok and kind == "dungeon" then offer.inside = { name, { instance = instance } } end -- a ghost outside still reads about that one
        if offer.inside then place, of = unpack(offer.inside) end
    end
    offer.text:SetText(Offers.text(run.offer, run.place))
    offer.yes.text:SetText(choice == "record" and L("Record dungeon") or "Stop farm")
    offer.no.text:SetText(choice == "pause" and L("Pause") or run.paused and L("Stay paused") or L("Continue"))
    local high = math.ceil(2 + HEAD.height + 14 + offer.text:GetStringHeight() + 18 + 32 + 16)
    offer:SetSize(WIDTH, high)
    Skin.try(offer.canvas.draw, offer.canvas, function(c)
        Prompt.head(c, HEAD, strip, of)
        c:text(Text.place(place), 0, HEAD.y + HEAD.height / 2, 20, "page", "LEFT", WIDE)
    end)
    return high
end

function Bar.refresh()
    local run, seconds = Recorder.current()
    if not run then
        if bar then bar:Hide() end
        if graph then graph.run, graph.sum = nil, nil end -- a farm that is over is not kept in memory
        return
    end
    if not bar then build() end
    if not bar:IsShown() then
        bar:Show() -- with its Stop button, before anything that can fail
        Slot.home() -- it may be in the middle of the screen, see Intro
        Slot.room(WIDTH)
        Skin.try(Skin.arrive, bar)
    end
    local paused = run.paused ~= nil
    if bar.paused ~= paused then -- all of it at once, before the amounts, that may fail
        bar.paused = paused
        if bar.mark then
            bar.mark:SetShown(not paused)
            bar.halt:SetShown(paused)
        end
        bar.rate:SetShown(not paused)
        bar.halted:SetShown(paused)
        bar.time:SetTextColor(unpack(Skin.color[paused and "muted" or "text"]))
        if bar.dot then Controls.retell(bar.dot) end
    end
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
    local asked = ns.Ending.asked(run)
    if asked then
        offer.asked = run.offer
        tall = tall + ask(run) + 4
    end
    offer:SetShown(asked ~= nil)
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
    if bar.armor and bar.armor.look() and bar.count then fit() end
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
            Controls.retell(bar) -- it says at which prices, or why there is no amount
        end
        bar.run, bar.step, bar.kind = run, step, kind -- after an error above it is tried again at the next tick
        fit()
    end
end

C_Timer.NewTicker(.5, Bar.refresh)

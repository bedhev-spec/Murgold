-- The bar shown while a farm is recorded: its place, time, gold so far and gold per hour, and Stop. A click on the name shows the session instead, all the farms since the login
-- (MurgoldDB.barSession), and back. Below it, the graph when the player opened it (MurgoldDB.graph), then the offer to stop.
local _, ns = ...
local Read, Skin, Controls, Slot, Armor, Prompt, BarGraph, Recorder, Run, Text, money = ns.Read, ns.Skin, ns.Controls, ns.Slot, ns.Armor, ns.Prompt, ns.BarGraph, ns.Recorder, ns.Run, ns.Text, ns.Prices.money
local Sessions, Sources, Blocks, Offers, L = ns.Sessions, ns.Sources, ns.Blocks, ns.Offers, ns.L
local Bar = {}
ns.Bar = Bar

local WIDTH = Prompt.WIDTH
local SIGN = 7 + 16 -- after the name: the gap and the two-way sign
local ROOM = WIDTH - 41 - SIGN - 2 * 12 - 109 -- for the name with the time and the gold: 109 is what the buttons take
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

-- The bar may appear between the two clicks of a double click that started the farm, in the same place: the second one does nothing.
local function ready()
    local run, seconds = Recorder.current()
    return run and (run.paused or seconds >= 1)
end

-- The sign stands right after the name, that is cut when there is no room for both. A click reaches as far as the widest name that this farm had, so a second one in the same place goes back.
local function fit()
    local room = ROOM - math.ceil(bar.time:GetStringWidth()) - math.ceil(bar.gold:GetStringWidth())
    bar.place:SetWidth(bar.swap and room or room + SIGN)
    if not bar.swap then return end
    local wide = math.min(math.ceil(bar.place:GetStringWidth()), room)
    bar.reach = math.max(wide, bar.reach or 0) -- also over the longer time of the session
    bar.sign:SetPoint("LEFT", wide + 7, 0)
    bar.swap:SetWidth(bar.reach + SIGN)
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
        local dot = Slot.button(bar, acts(function() if ready() then Recorder.flip() end end))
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

    local stop = Controls.main(bar, 60, Skin.art.stop, "Stop", acts(function() if ready() then Recorder.stop() end end))
    stop:SetPoint("RIGHT", -9, 0)
    Controls.tip(stop, function(tip)
        tip:SetText("Stop farm")
        tip:AddLine(Text.STOP_FARM, unpack(Skin.color.tip))
    end)
    local more = Controls.square(bar, "down", "caption", acts(function()
        if not ready() then return end
        MurgoldDB.graph = not MurgoldDB.graph or nil
        if bar.more.again then bar.more.again() end
    end))
    more:SetSize(22, 22)
    more:SetPoint("RIGHT", stop, "LEFT", -8, 0)
    more.icon:SetSize(10, 10)
    more.again = Controls.tip(more, function(tip) tip:SetText(MurgoldDB.graph and L("Hide the graph") or L("Show the graph"), unpack(Skin.color.tip)) end)
    bar.more = more
    bar.gold = Skin.number(bar, 15, "text")
    bar.gold:SetPoint("RIGHT", more, "LEFT", -10, 8)
    bar.time = Skin.number(bar, 15, "text")
    bar.time:SetPoint("RIGHT", bar.gold, "LEFT", -12, 0)
    bar.place = Skin.label(bar, 14)
    bar.place:SetPoint("LEFT", 41, 8)
    bar.place:SetJustifyH("LEFT")
    bar.farms = Skin.label(bar, 12, "muted")
    bar.farms:SetPoint("LEFT", 41, -10)
    bar.rate = Skin.number(bar, 12, "muted")
    bar.rate:SetPoint("RIGHT", more, "LEFT", -10, -10)
    bar.halted = Skin.label(bar, 12, "worth") -- in its place while the farm is paused, in the font of the words beside it
    bar.halted:SetPoint("RIGHT", more, "LEFT", -10, -10)
    bar.halted:SetText(L("Paused"))
    bar.about = Controls.tip(bar, function(tip)
        if not bar.count then return false end -- after an error
        tip:SetText(bar.kind == "ah" and L("Gold per hour, at AH prices") or L("Gold per hour, at vendor prices"))
        local r, g, b = unpack(Skin.color.tip)
        tip:AddDoubleLine(L("This farm"), (Blocks.average(bar.own)), r, g, b, 1, 1, 1)
        tip:AddDoubleLine(L("Session, %1", Text.farms(bar.count)), (Blocks.average(bar.all)), r, g, b, 1, 1, 1)
        tip:AddLine(" ")
        if not bar.own then tip:AddLine(select(2, Blocks.average()), unpack(Skin.color.muted)) end
        tip:AddLine(L("The time between two farms does not count."), unpack(Skin.color.muted))
        if bar.swap then tip:AddLine(bar.whole and L("Click the name to show this farm.") or L("Click the name to show the session."), unpack(Skin.color.tip)) end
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

    -- Last: an error here must not keep the parts above away. Without the switch the bar is about the farm.
    Skin.try(function()
        local swap = CreateFrame("Frame", nil, bar) -- over the name and its sign
        swap:SetPoint("LEFT", 41, 8)
        swap:SetSize(60 + SIGN, 18) -- until fit, and if it never can: the way back from the session must be there
        Slot.click(swap, acts(function() if ready() then MurgoldDB.barSession = not MurgoldDB.barSession or nil end end))
        local sign = swap:CreateTexture(nil, "ARTWORK")
        sign:SetSize(16, 16)
        sign:SetPoint("LEFT", 67, 0)
        local function paint(name, tint)
            return function()
                bar.place:SetTextColor(unpack(Skin.color[name]))
                Skin.glyph(sign, "swap", tint)
            end
        end
        local rest = paint("title", "swap")
        Skin.try(rest)
        swap:HookScript("OnEnter", paint("text", "text"))
        swap:HookScript("OnLeave", rest)
        swap:HookScript("OnHide", rest)
        swap:HookScript("OnEnter", bar.about) -- the same, at the same place: below the whole bar
        swap:HookScript("OnLeave", function() if GameTooltip:IsOwned(bar) then GameTooltip:Hide() end end)
        bar.sign, bar.swap = sign, swap
    end)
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
    local open, tall, whole = MurgoldDB.graph, 0, MurgoldDB.barSession and bar.swap ~= nil or false
    if open then
        graph = graph or BarGraph.new(bar)
        -- An error there keeps neither the question nor the numbers away, and leaves the graph empty: half of it would be of the other view.
        if not Skin.try(BarGraph.draw, graph, run, seconds, whole) then graph.canvas:draw(function() end) end
        tall = BarGraph.HEIGHT + 4
    end
    if graph then
        graph:SetShown(open or false)
        if not open then graph.run = nil end -- opened again it is drawn, also in a pause
    end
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
    if bar.armor then bar.armor.look() end
    Skin.try(fit)
    -- The offer to stop does not wait for this one: an error here must not keep it away.
    local step, kind = math.floor(seconds / CALM), Sources.kind()
    local held = paused and Run.totals(run) or nil -- the seconds stand still, but an item may still arrive
    if bar.run ~= run or bar.step ~= step or bar.kind ~= kind or bar.whole ~= whole or bar.others ~= Run.past or bar.held ~= held then
        if bar.run ~= run then -- an error below must not leave the numbers of the last farm
            bar.count, bar.reach = nil, nil
            bar.farms:SetText("")
            bar.rate:SetText("")
        end
        local count, gold, spent = Sessions.farming(run, seconds)
        local mine = Run.totals(run)[kind]
        bar.count, bar.own, bar.all = count, Run.rate(mine, seconds), Run.rate(gold, spent)
        bar.past = { gold - mine, spent - seconds } -- of the farms before this one
        local rate = bar.own
        if whole then rate = bar.all end
        bar.farms:SetText(whole and Text.farms(count) or "Farm " .. count)
        bar.rate:SetText(rate and L("about %1 / h", money(rate)) or L("— / h"))
        bar.run, bar.step, bar.kind, bar.whole, bar.others, bar.held = run, step, kind, whole, Run.past, held -- others: one was deleted, also in a pause; after an error above it is tried again at the next tick
        Controls.retell(bar)
    end
    if whole then -- over the farm, that is there first: after an error above it stays
        bar.place:SetText("Session")
        bar.time:SetText(Text.clock(bar.past[2] + seconds))
        bar.gold:SetText(money(bar.past[1] + Run.totals(run)[kind]))
        Skin.try(fit)
    end
end

C_Timer.NewTicker(.5, Bar.refresh)

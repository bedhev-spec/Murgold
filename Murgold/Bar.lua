-- The bar shown while a farm is recorded: its place, time, gold so far and gold per hour, and Stop. A click on the name shows the session instead, all the farms since the login
-- (MurgoldDB.barSession), and back. Below it, the graph when the player opened it (MurgoldDB.graph), then the offer to stop.
local _, ns = ...
local Read, Skin, Controls, Slot, Armor, Prompt, BarGraph, Recorder, Run, Text, money = ns.Read, ns.Skin, ns.Controls, ns.Slot, ns.Armor, ns.Prompt, ns.BarGraph, ns.Recorder, ns.Run, ns.Text, ns.Prices.money
local Sessions, Sources, Blocks, Offers, L = ns.Sessions, ns.Sources, ns.Blocks, ns.Offers, ns.L
local Bar = {}
ns.Bar = Bar

local LEAST, WIDTH = 352, Prompt.WIDTH -- between them it is as wide as what it shows: a session with small amounts, or a short name, has always the same size
local LEFT, RIGHT, GAP = 41, 109, 18 -- what the light and what the buttons take; at least, between both sides of a line while there is room
local SIGN = 7 + 16 -- after the name: the gap and the two-way sign
local EDGE = Prompt.EDGE -- of the question below the bar
local WIDE, HEAD = WIDTH - 2 * EDGE, Prompt.top(WIDTH, EDGE, 56)
local strip = ns.PlaceArt.strip(HEAD.width, HEAD.height)
local GLIDE = .2 -- seconds from one width to another, as a fade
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

local function wide(part) return math.ceil(part:GetStringWidth()) end
-- For the name, beside the time and the gold, on a bar of this width.
local function room(width) return width - LEFT - (bar.swap and SIGN or 0) - 12 - wide(bar.time) - 12 - wide(bar.gold) - RIGHT end
-- The sign stands right after the name, that is cut when there is no room for both. A click reaches as far as the widest name that this farm had, so a second one in the same place goes back.
local function fit()
    local most = room(WIDTH)
    bar.place:SetWidth(most)
    if not bar.swap then return end
    local name = math.min(wide(bar.place), most)
    bar.reach = math.max(name, bar.reach or 0) -- also over the longer time of the session
    bar.sign:SetPoint("LEFT", name + 7, 0)
    bar.swap:SetWidth(bar.reach + SIGN)
end
local function over() return Read.plain(bar:IsMouseOver()) ~= false end
local function be(width)
    bar.now = width
    bar:SetWidth(width)
    Slot.room(width)
end
local function size(width)
    bar:SetScript("OnUpdate", nil)
    bar.goal = nil
    be(width)
end
-- The same, but not at once. least: what the numbers need, they never run into each other meanwhile.
local function glide(width, least)
    local from, passed = math.max(bar.now, least), 0
    if from == width then return size(width) end
    if bar.goal == width then return end -- on its way
    bar.goal = width
    be(from)
    bar:SetScript("OnUpdate", ns.guard(function(_, seconds)
        if width < from and over() then -- the mouse came meanwhile: before the next step
            bar.wide = bar.now
            return size(bar.now)
        end
        passed = passed + seconds
        local part = math.min(passed / GLIDE, 1)
        if part == 1 then return size(width) end
        be(math.floor(from + (width - from) * part * (2 - part) + .5))
    end))
end
-- As wide as both its lines need, or as a panel below it. Not narrower again in the same farm and view, so that Stop rarely moves, and never under the mouse: a second click on the button of the graph would stop the farm.
local function widen(whole, below)
    local first = wide(bar.place) + (bar.swap and SIGN or 0) + GAP + wide(bar.time) + 12 + wide(bar.gold)
    local second = wide(bar.farms) + (bar.armor and bar.armor:IsShown() and 12 + bar.armor:GetWidth() or 0) + GAP + wide(bar.rate) -- its place is large enough for "Paused"
    bar.least = bar.least or {}
    bar.least[whole] = math.max(bar.least[whole] or LEAST, LEFT + math.max(first, second) + RIGHT)
    local width = below and WIDTH or math.min(bar.least[whole], WIDTH)
    if over() then width = math.max(width, bar.wide or 0) end
    if bar.wide then glide(width, math.min(bar.least[whole], width)) else size(width) end -- at once when it comes in
    bar.place:SetWidth(room(math.min(width, bar.now))) -- on its way to more, the name has what is there
    bar.wide, bar.torn = width, nil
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
        Skin.try(function() bar.light = Skin.light(dot, "CENTER") end) -- without its art the button still pauses and resumes
        dot.about = Controls.tip(dot, function(tip)
            local run = Recorder.current()
            tip:SetText(run and run.paused and L("Resume the farm") or L("Pause the farm"))
        end)
        bar.dot = dot
    end)

    local stop = Controls.main(bar, 60, Skin.art.stop, "Stop", acts(function() if ready() then Recorder.stop() end end))
    stop:SetPoint("RIGHT", -9, 0)
    Controls.hint(stop, "Stop farm", Text.STOP_FARM)
    local more = Controls.square(bar, "down", "caption", acts(function()
        if not ready() then return end
        MurgoldDB.graph = not MurgoldDB.graph or nil
        if bar.more.again then bar.more.again() end
    end))
    more:SetSize(Skin.art.more, Skin.art.more)
    more:SetPoint("CENTER", stop, "LEFT", -19, 0)
    more.icon:SetSize(10, 10)
    more.again = Controls.tip(more, function(tip) tip:SetText(MurgoldDB.graph and L("Hide the graph") or L("Show the graph"), unpack(Skin.color.tip)) end)
    bar.more = more
    bar.gold = Skin.number(bar, 15, "text")
    bar.gold:SetPoint("RIGHT", stop, "LEFT", -40, 8)
    bar.time = Skin.number(bar, 15, "text")
    bar.time:SetPoint("RIGHT", bar.gold, "LEFT", -12, 0)
    bar.place = Skin.label(bar, 14)
    bar.place:SetPoint("LEFT", LEFT, 8)
    bar.place:SetJustifyH("LEFT")
    bar.farms = Skin.label(bar, 12, "muted")
    bar.farms:SetPoint("LEFT", LEFT, -10)
    bar.rate = Skin.number(bar, 12, "muted")
    bar.rate:SetPoint("RIGHT", stop, "LEFT", -40, -10)
    bar.halted = Skin.label(bar, 12, "worth") -- in its place while the farm is paused, in the font of the words beside it
    bar.halted:SetPoint("RIGHT", stop, "LEFT", -40, -10)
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
        if offer.choice == "record" then Recorder.replace() else Recorder.stop() end -- what its caption says, also when the question just changed
    end) }, { L("Continue"), acts(function()
        local run = Recorder.current()
        if not run or run.offer ~= offer.asked then return end -- not one that came since, and that nobody saw
        if offer.choice == "pause" then Recorder.pause() elseif offer.choice == "resume" then Recorder.flip() else run.offer = nil end
    end) }, EDGE, { (WIDE - 8) / 2, (WIDE - 8) / 2, 32 })
    offer.text = Skin.words(offer, 14, "ask", WIDE, 3)
    offer.text:SetPoint("TOPLEFT", EDGE, -(2 + HEAD.height + 14))
    offer:Hide() -- until it has a place

    -- Last: an error here must not keep the parts above away. Without the switch the bar is about the farm.
    Skin.try(function()
        local swap = CreateFrame("Frame", nil, bar) -- over the name and its sign
        swap:SetPoint("LEFT", LEFT, 8)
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
        Controls.hover(swap, paint("text", "text"), rest)
        swap:HookScript("OnEnter", ns.guard(bar.about)) -- the same, at the same place: below the whole bar
        swap:HookScript("OnLeave", ns.guard(function() if GameTooltip:IsOwned(bar) then GameTooltip:Hide() end end))
        bar.sign, bar.swap = sign, swap
    end)
    bar.armor = Armor.new(bar, 12, 15)
    bar.armor:SetPoint("LEFT", bar.farms, "RIGHT", 12, 0)
    Slot.handle(bar.armor)
end

-- The question of a farm, under the name and the picture of its place, or of the dungeon that can be recorded. Returns the height it takes.
local function ask(run)
    local choice, place, of = Offers.choice(run.offer), run.place, run
    if choice == "resume" and not (run.paused and Recorder.there()) then choice = nil end
    if offer.asked ~= run.offer or offer.choice ~= choice then offer.changed() end
    offer.asked, offer.choice = run.offer, choice -- what the text and the buttons say
    if choice == "record" then
        local ok, kind, name, instance = pcall(Read.place)
        if ok and kind == "dungeon" then offer.inside = { name, { instance = instance } } end -- a ghost outside still reads about that one
        if offer.inside then place, of = unpack(offer.inside) end
    end
    offer.text:SetText(Offers.text(run.offer, run.place))
    offer.yes.text:SetText(choice == "record" and L("Record dungeon") or "Stop farm")
    offer.no.text:SetText(choice == "pause" and L("Pause") or choice == "resume" and L("Resume") or run.paused and L("Stay paused") or L("Continue"))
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
        if graph then graph.run, graph.sum = nil, nil end -- a farm that is over is not kept in memory
        if not bar or not Skin.here(bar) then return end
        bar:SetScript("OnUpdate", nil) -- its end would take the room of the next one
        Skin.leave(bar)
        return Slot.next()
    end
    if not bar then build() end
    if not Skin.here(bar) then
        bar:Show() -- with its Stop button, before anything that can fail
        Slot.home() -- it may be in the middle of the screen, see Intro
        size(WIDTH)
        bar.wide = nil
        Skin.try(Skin.arrive, bar)
    end
    local paused = run.paused ~= nil
    if bar.paused ~= paused then -- all of it at once, before the amounts, that may fail
        bar.paused = paused
        bar.rate:SetShown(not paused)
        bar.halted:SetShown(paused)
        bar.time:SetTextColor(unpack(Skin.color[paused and "muted" or "text"]))
        if bar.dot then Controls.retell(bar.dot) end
    end
    if bar.light then bar.light.show(true, paused) end
    if bar.torn then size(WIDTH) end -- the last look ended in an error: the name of the farm may need all of it
    bar.torn = true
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
            bar.count, bar.reach, bar.least = nil, nil, nil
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
    Skin.try(widen, whole, open or asked ~= nil)
end

Slot.turn(Bar.refresh)
C_Timer.NewTicker(.5, ns.guard(Bar.refresh))

-- The result of the farm that was just stopped (Recorder.done), where the farm bar was, also while the window is open. It stays through loading screens, and goes with a click, Escape, the next farm, the question at the entrance of a dungeon or a /reload.
local _, ns = ...
local Recorder, Run, Farms, Finds, State, Prompt, Text, money = ns.Recorder, ns.Run, ns.Farms, ns.Finds, ns.State, ns.Prompt, ns.Text, ns.Prices.money
local Sources, L, P = ns.Sources, ns.L, ns.P
local Result = {}
ns.Result = Result

local EDGE, WIDE, LOW = 24, Prompt.WIDTH - 48, 18 -- LOW: under the buttons
local HEAD = Prompt.top(Prompt.WIDTH, EDGE, 62)
local place = ns.PlaceArt.strip(HEAD.width, HEAD.height)
local panel, run, version
local prices -- the kind of its amounts
local left, minutes, guess, why -- at the last drawing, see limit
local pressed -- when Escape was
local away -- the whole interface is hidden: Escape only brings it back

function Result.hide()
    Recorder.done = nil
    if panel and not panel.gone then ns.Skin.leave(panel) end
end
local function close()
    Result.hide()
    ns.Slot.next()
end

-- On the screen, or about to be there.
function Result.due() return panel and ns.Skin.here(panel) or Recorder.done end

-- One line, in this order: why the gold is not complete, why it cannot be compared, or how it compares.
local function verdict(rate, gold)
    local unknown = 0
    for _, one in ipairs(Finds.items(run)) do if one.item and not one.item.vendor and (prices == "vendor" or not one.item.ah) then unknown = unknown + 1 end end
    if unknown > 0 then return P(unknown, "%1 item without a price, not counted", "%1 items without a price, not counted"), "muted" end
    if not gold then return L("The price addon was not loaded: no AH prices."), "muted" end
    if not rate then return L("Under 5 minutes: too short for an average"), "muted" end
    local usual = Run.usual(MurgoldDB.runs, run, Sources.kind())
    if not usual or usual <= 0 then return L("Not enough farms here to compare yet"), "muted" end
    local change = math.floor((rate / usual - 1) * 100 + .5)
    if math.abs(change) < 5 then return L("As usual here"), "body" end
    if change > 0 then return L("%1% better than usual here", change), "up" end
    return L("%1% worse than usual here", -change), "down"
end

-- As Lockout.left. Nothing while there are enough, nor after a farm in the open world.
local function limit()
    if run.kind ~= "dungeon" then return end
    local count, wait, doubt, reason = ns.Lockout.left()
    if count and count < 3 then return count, wait, doubt, reason end
end

-- An answer over the whole width. quiet: it is none.
local function band(c, y, text, tint, quiet)
    c:rect(0, y, WIDE, 28, quiet and "well" or tint, -3, quiet and .8 or .13)
    c:rect(0, y, 3, 28, tint, -2)
    if text then c:text(text, 13, y + 14, 14, quiet and "body" or tint, "LEFT", WIDE - 20) end
end

-- Why it is not sure, over this line. The panel can still be dragged there.
local function explain(c, y, height)
    local area = c:area(0, y, WIDE, height, nil, why)
    area.wash:Hide()
    if not area.held then area.held = true; ns.Slot.handle(area) end
end

-- An amount in its frame.
local function figure(c, x, y, width, name, copper, rim, alpha)
    c:box(x, y, width, 62, "well", rim, -3, nil, alpha)
    c:text(name, x + 12, y + 17, 13, "caption")
    c:number(money(copper), x + 12, y + 41, ns.Skin.art.figure, "text")
end

local function draw(c)
    version, prices, left, minutes, guess, why = Run.version, Sources.kind(), limit()
    local sum, _, gold, rate = Farms.numbers(run)
    local kind = gold and prices or "vendor" -- of the amounts
    local text, tint = verdict(rate, gold)
    local y = Prompt.head(c, HEAD, place, run) + 12
    c:text(L("Farm finished"), 0, -8, 12, "caption")
    c:text(Text.place(run.place), 0, 13, 20, "page", "LEFT", WIDE - 70)
    c:text(Text.duration(run.seconds), WIDE, 13, 14, "body", "RIGHT")
    local half = (WIDE - 10) / 2
    figure(c, 0, y, rate and half or WIDE, kind == "ah" and L("Estimated gold (AH)") or L("Gold at vendor"), sum[kind], "rich", .75)
    if rate then figure(c, half + 10, y, half, L("Per hour"), rate, "line") end
    y = y + 74
    band(c, y, text, tint, tint == "muted")
    y = y + 34
    local function line(name, amount)
        c:text(name, 0, y + 13, 13, "muted")
        c:number(amount, WIDE, y + 13, 14, "body", "RIGHT")
        y = y + 26
        c:rect(0, y, WIDE, 1, "rule")
    end
    local ok, mine = pcall(ns.Gathered.split, run) -- nor an error here
    if ok and next(mine.items) then line(L("Gathering and chests"), money(mine[kind])) end
    if run.repair > 0 then line(L("Repairs, not deducted"), money(run.repair)) end
    if minutes then
        local tone = guess and "few" or "down"
        band(c, y + 10, nil, tone)
        c:unsure(L("Next dungeon in ~%1 min", minutes), 13, y + 24, 14, tone)
        explain(c, y + 10, 28)
        y = y + 38
    elseif left then
        line(L("Dungeons left this hour"), guess and "" or left)
        if guess then
            c:unsure(left, WIDE, y - 13, 14, "few", "RIGHT")
            explain(c, y - 26, 26)
        end
    end
    local high = EDGE + y + 16 + 32 + LOW
    panel:SetHeight(high)
    ns.Slot.room(Prompt.WIDTH, high) -- at each drawing: a price that comes late may change it
end

local function build()
    panel = Prompt.new(UIParent, { L("View farm"), function()
        Result.hide()
        State.farm(run)
        ns.open()
    end }, { L("Close"), close }, EDGE)
    panel:SetWidth(Prompt.WIDTH)
    panel.yes:SetPoint("BOTTOMRIGHT", -EDGE, LOW)
    panel:SetFrameStrata("DIALOG") -- over the window; never raised: the questions of the game are in this layer, and are raised when they show
    panel:SetClampedToScreen(true)
    ns.Slot.handle(panel)
    panel:Hide() -- an error in its first drawing must not leave it half empty
    panel.gone = true -- until show
    -- The game hides it at Escape, but also by itself: at a loading screen, a death, a fear or after Alt-Z. Shown again each time; after Escape it then fades out as after Close.
    panel:HookScript("OnHide", ns.guard(function()
        if panel:IsShown() or panel.gone then return end
        panel:Show()
        local now = GetTime()
        C_Timer.After(0, ns.guard(function() if pressed == now then close() end end)) -- not in here: the client may leave an animation stopped that starts in an OnHide
    end))
    MurgoldResult = panel -- Escape finds it by its name
    UISpecialFrames[#UISpecialFrames + 1] = "MurgoldResult"
    hooksecurefunc("ToggleGameMenu", ns.guard(function() if not away then pressed = GetTime() end end)) -- only the key calls it, whatever key that is
end

local function show()
    run, Recorder.done = Recorder.done, nil -- first: an error is not repeated at every look
    if not panel then build() end
    ns.Slot.hold(panel, "TOPLEFT")
    panel.canvas:draw(draw)
    panel:Show()
    ns.Skin.arrive(panel)
    ns.Bar.refresh() -- goes at the same time: a farm can be stopped without its bar
end

-- Not deleted in the window meanwhile. It is the last one, or near it.
local function kept(one)
    for i = #MurgoldDB.runs, 1, -1 do if MurgoldDB.runs[i] == one then return true end end
end

-- Its own look and the one of the farm bar that goes, never a call from Recorder.stop: an error here cannot keep a farm from being stopped.
local function look()
    away = not UIParent:IsShown()
    if panel and not panel.gone then panel:Show() end -- hidden while the whole interface was: no OnHide told it
    if not Result.due() then return end
    if Recorder.current() or not kept(Recorder.done or run) then return close() end
    if Recorder.done then return show() end
    local count, wait, doubt = limit()
    if version ~= Run.version or prices ~= Sources.kind() or left ~= count or minutes ~= wait or guess ~= doubt then panel.canvas:draw(draw) end -- prices that came after Stop, another choice of them, or a minute less to wait
end
ns.Slot.turn(look)
C_Timer.NewTicker(.1, ns.guard(look)) -- often, so that nothing is missing for long after Stop

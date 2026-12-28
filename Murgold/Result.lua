-- The result of the farm that was just stopped (Recorder.done), where the farm bar was. It goes with a click, Escape, the window, the next farm, the question at the entrance of a dungeon or a /reload.
local _, ns = ...
local Recorder, Run, Farms, Finds, State, Canvas, Prompt, Text, money = ns.Recorder, ns.Run, ns.Farms, ns.Finds, ns.State, ns.Canvas, ns.Prompt, ns.Text, ns.Prices.money
local Sources, L, P = ns.Sources, ns.L, ns.P
local Result = {}
ns.Result = Result

local EDGE, WIDE, LOW = 24, Prompt.WIDTH - 48, 18 -- LOW: under the buttons
local HEAD = { x = 2 - EDGE, y = 2 - EDGE, width = Prompt.WIDTH - 4, height = 62 } -- the top of the panel, inside its thin line
local place = ns.PlaceArt.strip(HEAD.width, HEAD.height)
local panel, run, version, since

function Result.hide()
    Recorder.done = nil
    if panel then panel:Hide() end
end

-- One line, in this order: why the gold is not complete, why it cannot be compared, or how it compares.
local function verdict(rate, gold)
    local unknown = 0
    for _, one in ipairs(Finds.items(run)) do if one.item and not one.item.vendor then unknown = unknown + 1 end end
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

-- An amount in its frame.
local function figure(c, x, y, width, name, copper, rim, alpha)
    c:rect(x, y, width, 62, "well", -3)
    c:outline(x, y, width, 62, rim, -2, alpha)
    c:text(name, x + 12, y + 17, 13, "caption")
    c:number(money(copper), x + 12, y + 41, ns.Skin.art.figure, "text")
end

local function draw(c)
    version = Run.version
    local sum, _, gold, rate = Farms.numbers(run)
    local kind = gold and Sources.kind() or "vendor" -- of the amounts
    local text, tint = verdict(rate, gold)
    c:rect(HEAD.x, HEAD.y, HEAD.width, HEAD.height, "head", -8) -- where the place has no picture
    ns.Skin.try(place, c, HEAD.x, HEAD.y, run) -- an error here must not keep the result away
    c:text(L("Farm finished"), 0, -8, 12, "caption")
    c:text(Text.place(run.place), 0, 13, 20, "page", "LEFT", WIDE - 70)
    c:text(Text.duration(run.seconds), WIDE, 13, 14, "body", "RIGHT")
    local y = HEAD.y + HEAD.height
    c:rect(HEAD.x, y, HEAD.width, 1, "rich", 3, .75)
    y = y + 12
    local half = (WIDE - 10) / 2
    figure(c, 0, y, rate and half or WIDE, kind == "ah" and L("Estimated gold (AH)") or L("Gold at vendor"), sum[kind], "rich", .75)
    if rate then figure(c, half + 10, y, half, L("Per hour"), rate, "line") end
    y = y + 74
    local quiet = tint == "muted" -- it does not answer
    c:rect(0, y, WIDE, 28, quiet and "well" or tint, -3, quiet and .8 or .13)
    c:rect(0, y, 3, 28, tint, -2)
    c:text(text, 13, y + 14, 14, quiet and "body" or tint, "LEFT", WIDE - 20)
    y = y + 34
    local function line(name, copper)
        c:text(name, 0, y + 13, 13, "muted")
        c:number(money(copper), WIDE, y + 13, 14, "body", "RIGHT")
        y = y + 26
        c:rect(0, y, WIDE, 1, "rule")
    end
    local ok, mine = pcall(ns.Gathered.split, run) -- nor an error here
    if ok and next(mine.items) then line(L("Gathering and chests"), mine[kind]) end
    if run.repair > 0 then line(L("Repairs, not deducted"), run.repair) end
    panel:SetHeight(EDGE + y + 16 + 32 + LOW)
end

-- The second click of a double click on Stop farm may land here.
local function calm(click) return function() if GetTime() - since >= .5 then click() end end end

local function build()
    panel = Prompt.new(UIParent, { L("View farm"), calm(function()
        Result.hide()
        State.farm(run)
        ns.open()
    end) }, { L("Close"), calm(Result.hide) }, true)
    panel:SetWidth(Prompt.WIDTH)
    panel.yes:SetPoint("BOTTOMRIGHT", -EDGE, LOW)
    panel:SetFrameStrata("MEDIUM")
    panel:SetClampedToScreen(true)
    local body = CreateFrame("Frame", nil, panel)
    body:SetPoint("TOPLEFT", EDGE, -EDGE)
    body:SetSize(WIDE, 1)
    panel.canvas = Canvas.new(body)
    panel:Hide() -- an error in its first drawing must not leave it half empty
    MurgoldResult = panel -- Escape finds it by its name
    UISpecialFrames[#UISpecialFrames + 1] = "MurgoldResult"
end

local function show()
    run, since, Recorder.done = Recorder.done, GetTime(), nil -- first: an error is not repeated at every look
    if not panel then build() end
    local at = MurgoldDB.bar or { "TOP", "TOP", 0, -14 }
    panel:ClearAllPoints()
    panel:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    panel.canvas:draw(draw)
    panel:Show()
end

-- Its own look, never a call from Stop: an error here cannot keep a farm from being stopped.
C_Timer.NewTicker(.5, function()
    local shown, open = panel and panel:IsShown(), MurgoldWindow and MurgoldWindow:IsShown()
    local done = Recorder.done or shown and run
    if not done then return end
    local there = open and State.run == done and State.farming() -- the window shows it already
    if Recorder.current() or there or open and shown then return Result.hide() end
    if open then return end -- waits until the window is closed
    if Recorder.done then show() elseif version ~= Run.version then panel.canvas:draw(draw) end -- prices that came after Stop
end)

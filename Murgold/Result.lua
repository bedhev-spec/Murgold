-- The result of the farm that was just stopped (Recorder.done), where the farm bar was. It goes with a click, Escape, the window, the next farm, the question at the entrance of a dungeon or a /reload.
local _, ns = ...
local Recorder, Run, Farms, State, Canvas, Blocks, Prompt, Text, money = ns.Recorder, ns.Run, ns.Farms, ns.State, ns.Canvas, ns.Blocks, ns.Prompt, ns.Text, ns.Prices.money
local Result = {}
ns.Result = Result

local EDGE, WIDE = 24, Prompt.WIDTH - 48
local panel, run, version, since

function Result.hide()
    Recorder.done = nil
    if panel then panel:Hide() end
end

-- One line, in this order: why the gold is not complete, why it cannot be compared, or how it compares.
local function verdict(rate, ah)
    local unknown = 0
    for _, item in ipairs(run.items) do if not item.vendor then unknown = unknown + 1 end end
    if unknown > 0 then return unknown .. (unknown > 1 and " objets" or " objet") .. " sans prix, non compté" .. (unknown > 1 and "s" or ""), "muted" end
    if not ah then return "Auctionator n'est pas chargé : pas de prix HV", "muted" end
    if not rate then return "Moins de 5 minutes : trop peu pour une moyenne", "muted" end
    local usual = Run.usual(MurgoldDB.runs, run)
    if not usual or usual <= 0 then return "Pas encore assez de farms ici pour comparer", "muted" end
    local change = math.floor((rate / usual - 1) * 100 + .5)
    if math.abs(change) < 5 then return "Comme d'habitude ici", "body" end
    return math.abs(change) .. " % de " .. (change > 0 and "mieux" or "moins") .. " que d'habitude ici", change > 0 and "up" or "down"
end

local function draw(c)
    version = Run.version
    local sum, _, ah, rate = Farms.numbers(run)
    local text, tint = verdict(rate, ah)
    c:text(run.place, 0, ns.Skin.art.head, 18, "page", "LEFT", WIDE - 70)
    c:text(Text.duration(run.seconds), WIDE, ns.Skin.art.head, 14, "muted", "RIGHT")
    c:text(ah and "Or estimé avec HV" or "Or via vendeur", 0, 41, 13, "caption")
    c:number(money(ah or sum.vendor), 0, 64, ns.Skin.art.figure, "text")
    if rate then
        c:text("Par heure", Blocks.COLUMN, 41, 13, "caption")
        c:number(money(rate), Blocks.COLUMN, 64, ns.Skin.art.figure, "text")
    end
    c:text(text, 0, 99, tint == "muted" and 14 or 16, tint) -- larger when it answers
    local y = 107
    local ok, mine = pcall(ns.Gathered.split, run) -- one line more: an error here must not keep the result away
    if ok and next(mine.items) then
        local x = c:text("Récolte et coffres", 0, y + 15, 13, "muted"):GetStringWidth() + 4
        c:number(money(ah and mine.ah or mine.vendor), x, y + 15, 14, "body")
        y = y + 22
    end
    if run.repair > 0 then
        Blocks.repairs(c, y + 15, run)
        y = y + 22
    end
    panel:SetHeight(EDGE + y + 20 + 32 + EDGE)
end

-- The second click of a double click on Stop farm may land here.
local function calm(click) return function() if GetTime() - since >= .5 then click() end end end

local function build()
    panel = Prompt.new(UIParent, { "Voir le farm", calm(function()
        Result.hide()
        State.farm(run)
        ns.open()
    end) }, { "Fermer", calm(Result.hide) }, true)
    panel:SetWidth(Prompt.WIDTH)
    panel.yes:SetPoint("BOTTOMRIGHT", -EDGE, EDGE)
    panel:SetFrameStrata("MEDIUM")
    panel:SetClampedToScreen(true)
    local body = CreateFrame("Frame", nil, panel)
    body:SetPoint("TOPLEFT", EDGE, -EDGE)
    body:SetSize(WIDE, 1)
    panel.canvas = Canvas.new(body)
    panel:Hide() -- an error in its first drawing must not leave it half empty
    MurgoldResult = panel -- Escape finds it by its name
    UISpecialFrames[#UISpecialFrames + 1] = "MurgoldResult"
    pcall(ns.Skin.art.ribbon, panel, 46) -- only a look: an error here must not keep the result away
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
    local there = open and State.run == done and (State.page == "all" or State.page == "world") -- the window shows it already
    if Recorder.current() or there or open and shown then return Result.hide() end
    if open then return end -- waits until the window is closed
    if Recorder.done then show() elseif version ~= Run.version then panel.canvas:draw(draw) end -- prices that came after Stop
end)

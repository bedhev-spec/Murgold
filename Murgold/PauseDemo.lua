-- Presents the pause of a farm once, for all characters: a picture of the farm bar, and a text with OK below it.
-- The picture is not the farm bar and never becomes it: no button, no mouse, fixed amounts. This file only asks whether a farm is recorded; it never starts, stops, pauses or changes one.
local _, ns = ...
local plain, Skin, Prompt, Shine, Recorder, L = ns.Read.plain, ns.Skin, ns.Prompt, ns.Shine, ns.Recorder, ns.L
local PauseDemo = {}
ns.PauseDemo = PauseDemo

local WIDTH, HEIGHT, GAP = Prompt.WIDTH, 42, 20 -- the size of the real one
local CALM = 5 -- seconds in a row in which nothing speaks against it
local GLOW, REST = 2.4, 1 -- seconds: the red light, then the pause
local demo -- made when it comes; false once it is over
local calm -- since when nothing speaks against it
local first -- whether the widget was still to be presented at the login: then this waits for the next one
local away = true -- behind a loading screen

-- Everything that speaks against it. What the game hides speaks against it too.
local function fits()
    return not away and not first and MurgoldDB.miniSeen and #MurgoldDB.runs > 0 -- a new player reads about the pause on the red dot
        and plain(UnitGUID("player")) -- hidden, nobody knows yet whether a farm goes on
        and not Recorder.current() and plain(InCombatLockdown()) == false and plain(UnitIsDeadOrGhost("player")) == false
        and not ns.Result.due() and not ns.Entry.asking() and not ns.Intro.open()
        and not (MurgoldWindow and MurgoldWindow:IsShown()) and UIParent:IsVisible() or false
end

local function over()
    local was = demo
    demo = false
    if was then was:Hide() end
end

local function paint(paused)
    demo.glow:SetShown(not paused)
    demo.halt:SetShown(paused)
    demo.glow.play()
    demo.time:SetTextColor(unpack(Skin.color[paused and "muted" or "text"]))
    demo.rate:SetTextColor(unpack(Skin.color[paused and "worth" or "muted"]))
    demo.rate:SetText(paused and L("Paused") or L("about %1 / h", ns.Prices.money(269400)))
end

local function turn(paused)
    if not demo then return end
    if not Skin.try(paint, paused) then return over() end
    C_Timer.After(paused and REST or GLOW, function() turn(not paused) end)
end

local function build()
    demo = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    demo:Hide() -- until it is whole
    demo:SetSize(WIDTH, HEIGHT)
    demo:SetFrameStrata("MEDIUM")
    demo:EnableMouse(false)
    Skin.panel(demo, "bar")
    demo.glow, demo.halt = Skin.mark(demo), Skin.halt(demo)
    demo.glow:SetPoint("CENTER", demo, "LEFT", 17, 0)
    demo.halt:SetPoint("CENTER", demo, "LEFT", 17, 0)
    -- Only the look of the button
    local stop = CreateFrame("Frame", nil, demo)
    stop:SetSize(92, 32)
    stop:SetPoint("RIGHT", -9, 0)
    stop:EnableMouse(false)
    Skin.art.main(stop, 92, 32)("normal")
    local caption = Skin.label(stop, 14, "onMain")
    caption:SetPoint("CENTER")
    caption:SetText("Stop farm")

    local more = CreateFrame("Frame", nil, demo)
    more:SetSize(24, 24)
    more:SetPoint("RIGHT", stop, "LEFT", -6, 0)
    more:EnableMouse(false)
    Skin.art.square(more, "down")("normal")
    local arrow = more:CreateTexture(nil, "ARTWORK")
    arrow:SetSize(10, 10)
    arrow:SetPoint("CENTER")
    Skin.glyph(arrow, "down", "caption")

    local gold = Skin.number(demo, 15, "text")
    gold:SetPoint("RIGHT", more, "LEFT", -10, 8)
    gold:SetText(ns.Prices.money(237800))
    demo.time = Skin.number(demo, 15, "text")
    demo.time:SetPoint("RIGHT", gold, "LEFT", -12, 0)
    demo.time:SetText("32:22")
    local name = Skin.label(demo, 14)
    name:SetPoint("LEFT", 41, 8)
    name:SetText(L("Example farm"))
    local count = Skin.label(demo, 12, "muted")
    count:SetPoint("LEFT", 41, -10)
    count:SetText(ns.Text.farms(2))
    demo.rate = Skin.number(demo, 12, "muted")
    demo.rate:SetPoint("RIGHT", more, "LEFT", -10, -10)

    local since = GetTime()
    local function ok() if GetTime() - since >= .5 then over() end end -- not the second click of a double click on what was there before
    local words = Prompt.new(demo, { "OK", ok }, { "", ok })
    words.no:Hide()
    local high = Prompt.say(words, L("You can now pause a farm with Murgold.\nClick the red dot to pause, and again to resume.\nA dungeon farm can't be resumed in the open world."))
    words:SetPoint("TOP", demo, "BOTTOM", 0, -GAP)
    demo:SetPoint("TOP", UIParent, "CENTER", 0, math.floor((HEIGHT + GAP + high) / 2))
    Skin.try(function() Shine.new(demo):Show() end) -- without the stars the rest is still there
end

function PauseDemo.look()
    if demo == false or MurgoldDB.pauseSeen and not demo then return end
    local ok, fit = pcall(fits)
    fit = ok and fit
    if demo then
        if not fit then over() end
        return
    end
    if not fit then calm = nil return end
    calm = calm or GetTime()
    if GetTime() - calm < CALM then return end
    MurgoldDB.pauseSeen = true -- first: whatever comes next, it never comes back
    if not Skin.try(build) then return over() end
    demo:SetScript("OnUpdate", PauseDemo.look) -- before each picture on the screen: it is never seen beside the bar of a farm
    demo:SetScript("OnHide", over) -- with the whole interface too: it does not come back with it
    demo:Show()
    turn(false)
end

local events = CreateFrame("Frame")
for _, name in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "PLAYER_REGEN_DISABLED" }) do events:RegisterEvent(name) end
events:SetScript("OnEvent", function(_, name)
    if name == "PLAYER_LOGIN" then first = not (MurgoldDB.miniSeen or MurgoldDB.noMini) end
    if name == "PLAYER_ENTERING_WORLD" then away = false elseif name == "PLAYER_LEAVING_WORLD" then away = true end
    calm = nil
    if demo then over() end
end)
C_Timer.NewTicker(1, function() if not demo then PauseDemo.look() end end)

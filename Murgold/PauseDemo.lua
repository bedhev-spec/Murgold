-- Presents the pause of a farm once, for all characters: a picture of the farm bar, and a text, two settings of dungeon farms and OK below it. To a player who does not know the widget either, OK is "Next": the widget presents itself after it.
-- The picture is not the farm bar and never becomes it: no button, no mouse, fixed amounts. This file only asks whether a farm is recorded; it never starts, stops, pauses or changes one.
local _, ns = ...
local plain, Skin, Prompt, Shine, Recorder, L = ns.Read.plain, ns.Skin, ns.Prompt, ns.Shine, ns.Recorder, ns.L

local WIDTH, HEIGHT, GAP = Prompt.WIDTH, 42, Prompt.GAP -- the size of the real one
local CALM = 5 -- seconds in a row in which nothing speaks against it
local GLOW, REST = 2.4, 1 -- seconds: the red light, then the pause
local demo -- made when it comes; false once it is over
local calm -- since when nothing speaks against it
local away = true -- behind a loading screen

-- Everything that speaks against it. What the game hides speaks against it too.
local function fits()
    return not away and plain(UnitGUID("player")) -- hidden, nobody knows yet whether a farm goes on
        and not Recorder.current() and plain(InCombatLockdown()) == false and plain(UnitIsDeadOrGhost("player")) == false
        and not ns.Result.due() and not ns.Entry.asking() and not ns.Intro.open()
        and not (MurgoldWindow and MurgoldWindow:IsShown()) and UIParent:IsVisible() or false
end

local function over()
    local was = demo
    demo = false
    if not was then return end
    was:StopMovingOrSizing()
    was:Hide()
end

local function paint(paused)
    demo.glow:SetShown(not paused)
    demo.halt:SetShown(paused)
    demo.glow.play()
    demo.time:SetTextColor(unpack(Skin.color[paused and "muted" or "text"]))
    demo.rate:SetTextColor(unpack(Skin.color[paused and "worth" or "muted"]))
    demo.rate:SetText(paused and L("Paused") or L("about %1 / h", ns.Prices.money(440800)))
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
    stop:SetSize(60, Skin.art.stop)
    stop:SetPoint("RIGHT", -9, 0)
    stop:EnableMouse(false)
    Skin.art.main(stop, 60, Skin.art.stop)("normal")
    local caption = Skin.label(stop, 14, "onMain")
    caption:SetPoint("CENTER")
    caption:SetText("Stop")

    local more = CreateFrame("Frame", nil, demo)
    more:SetSize(22, 22)
    more:SetPoint("RIGHT", stop, "LEFT", -8, 0)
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
    local sign = demo:CreateTexture(nil, "ARTWORK")
    sign:SetSize(16, 16)
    sign:SetPoint("LEFT", name, "RIGHT", 7, 0)
    Skin.glyph(sign, "swap", "swap")
    local count = Skin.label(demo, 12, "muted")
    count:SetPoint("LEFT", 41, -10)
    count:SetText("Farm 2")
    local plate = demo:CreateTexture(nil, "ARTWORK")
    plate:SetSize(15, 15)
    plate:SetPoint("LEFT", count, "RIGHT", 12, 0)
    Skin.glyph(plate, "armor", "fit")
    local worn = Skin.number(demo, 12, "fit")
    worn:SetPoint("LEFT", plate, "RIGHT", 3, 0)
    worn:SetText(L("%1%", 75))
    demo.rate = Skin.number(demo, 12, "muted")
    demo.rate:SetPoint("RIGHT", more, "LEFT", -10, -10)

    local since = GetTime()
    local function ok() if GetTime() - since >= .5 then over() end end -- not the second click of a double click on what was there before
    local known, edge = MurgoldDB.miniSeen, Prompt.EDGE
    local words = Prompt.new(demo, { known and "OK" or L("Next"), ok }, { "", ok }, edge, { WIDTH - 2 * edge, 1, 36 })
    words.no:Hide()
    if known then Prompt.tick(words.yes) end
    Prompt.brand(words, WIDTH, edge, L("Pause a farm"))
    local how = Prompt.row(words, WIDTH)
    how:SetText(L("You can now pause a farm with Murgold. Click the red dot to pause, and again to resume."))
    local dot = CreateFrame("Frame", nil, words)
    dot:SetSize(16, 16)
    Skin.target(dot, "record")
    Prompt.sign(dot, how)
    local where = Prompt.row(words, WIDTH, how)
    where:SetText(L("A dungeon farm can't be resumed in the open world, nor an open-world farm in a dungeon."))
    Prompt.sign(Skin.halt(words), where)
    -- Two settings that are new too, with their names on the page of the settings
    local function option(name, field, above, off) -- off: the field turns it off
        local one
        one = Prompt.option(words, WIDTH, name, above, function() return not MurgoldDB[field] == (off or false) end, function()
            if GetTime() - since < .5 then return end
            MurgoldDB[field] = not MurgoldDB[field] or nil
            one.look()
        end)
        one.look()
        return one
    end
    local start = option(L("Start a dungeon farm automatically when solo"), "noAutoStart", Prompt.rule(words, WIDTH, where), true)
    option(L("When solo, stop once the final boss is looted"), "autoStop", start)
    local high = math.ceil(Prompt.ROWS + how:GetStringHeight() + 10 + where:GetStringHeight() + Prompt.OPTIONS + 18 + 36 + 16)
    words:SetSize(WIDTH, high)
    words:SetPoint("TOP", demo, "BOTTOM", 0, -GAP)
    demo:SetPoint("TOP", UIParent, "CENTER", 0, math.floor((HEIGHT + GAP + high) / 2))
    -- The text is the handle, and the picture follows it: its place is not saved, it comes only once
    demo:SetMovable(true)
    demo:SetClampedToScreen(true)
    demo:SetClampRectInsets(0, 0, 0, -(GAP + high))
    words:RegisterForDrag("LeftButton")
    local frame = demo -- the mouse may be released after it is over
    words:SetScript("OnDragStart", function() frame:StartMoving() end)
    words:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    Skin.try(function() Shine.new(demo):Show() end) -- without the stars the rest is still there
end

-- Until it is over, however it ends, so the widget never waits for nothing.
function ns.Intro.after() return demo or demo == nil and not MurgoldDB.pauseSeen end

local function look()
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
    demo:SetScript("OnUpdate", look) -- before each picture on the screen: it is never seen beside the bar of a farm
    demo:SetScript("OnHide", over) -- with the whole interface too: it does not come back with it
    demo:Show()
    turn(false)
end

local events = CreateFrame("Frame")
for _, name in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "PLAYER_REGEN_DISABLED" }) do events:RegisterEvent(name) end
events:SetScript("OnEvent", function(_, name)
    if name == "PLAYER_ENTERING_WORLD" then away = false elseif name == "PLAYER_LEAVING_WORLD" then away = true end
    calm = nil
    if demo then over() end
end)
C_Timer.NewTicker(1, function() if not demo then look() end end)

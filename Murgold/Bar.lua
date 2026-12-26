-- The bar shown while a farm is recorded: place, time, gold so far and Stop. Below it, the offer to stop.
local _, ns = ...
local Skin, Controls, Recorder, Run, money = ns.Skin, ns.Controls, ns.Recorder, ns.Run, ns.Prices.money
local Bar = {}
ns.Bar = Bar

local WIDTH = 380
local bar, offer -- made at the first farm; offer: the panel below the bar

local function button(parent, kind, caption, click)
    return kind(parent, 92, 32, caption, function()
        click()
        Bar.refresh()
    end)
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

    local stop = button(bar, Controls.red, "Stop farm", Recorder.stop)
    stop:SetPoint("RIGHT", -9, 0)
    Controls.tip(stop, function(tip)
        tip:SetText("Stop farm")
        tip:AddLine(ns.Text.STOP_FARM, unpack(Skin.color.tip))
    end)
    bar.gold = Skin.number(bar, 15, "text")
    bar.gold:SetPoint("RIGHT", stop, "LEFT", -12, 0)
    bar.time = Skin.number(bar, 15, "text")
    bar.time:SetPoint("RIGHT", bar.gold, "LEFT", -12, 0)
    bar.place = Skin.label(bar, 14)
    bar.place:SetPoint("LEFT", 41, 0)
    bar.place:SetPoint("RIGHT", bar.time, "LEFT", -12, 0)
    bar.place:SetJustifyH("LEFT")

    offer = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    Skin.panel(offer, .96, "thumb")
    offer:EnableMouse(true)
    offer.text = Skin.label(offer, 14, "tip")
    offer.text:SetWordWrap(true)
    offer.text:SetPoint("TOPLEFT", 15, -12)
    offer.text:SetWidth(WIDTH - 30)
    offer.text:SetJustifyH("LEFT")
    local yes = button(offer, Controls.red, "Stop farm", Recorder.stop)
    yes:SetPoint("BOTTOMRIGHT", -15, 12)
    button(offer, Controls.dark, "Continuer", function()
        local run = Recorder.current()
        if run and run.offer == offer.asked then run.offer = nil end -- not one that came since, and that nobody saw
    end):SetPoint("RIGHT", yes, "LEFT", -8, 0)
end

local function clock(seconds)
    local hours, rest = math.floor(seconds / 3600), ("%02d:%02d"):format(math.floor(seconds / 60) % 60, math.floor(seconds) % 60)
    return hours > 0 and hours .. ":" .. rest or rest
end

function Bar.refresh()
    local run, seconds = Recorder.current()
    if not run then
        if bar then bar:Hide() end
        return
    end
    if not bar then build() end
    bar.place:SetText(run.place)
    bar.time:SetText(clock(seconds))
    bar.gold:SetText(money(Run.totals(run).ah))
    if run.offer then
        offer.asked = run.offer
        offer.text:SetText(run.offer)
        local height = offer.text:GetStringHeight() + 65
        offer:SetSize(WIDTH, height)
        offer:ClearAllPoints()
        if (bar:GetBottom() or height) < height + 4 then -- no room below
            offer:SetPoint("BOTTOM", bar, "TOP", 0, 4)
        else
            offer:SetPoint("TOP", bar, "BOTTOM", 0, -4)
        end
    end
    offer:SetShown(run.offer ~= nil)
    bar:Show()
end

C_Timer.NewTicker(.5, Bar.refresh)

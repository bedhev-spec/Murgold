-- The bar shown while a farm is recorded: place, time, gold so far and Stop. Below it, the offer to stop.
local _, ns = ...
local Skin, Controls, Prompt, Recorder, Run, Text, money = ns.Skin, ns.Controls, ns.Prompt, ns.Recorder, ns.Run, ns.Text, ns.Prices.money
local Bar = {}
ns.Bar = Bar

local WIDTH = Prompt.WIDTH
local bar, offer -- made at the first farm; offer: the panel below the bar

local function acts(click)
    return function()
        click()
        Bar.refresh()
    end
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

    local stop = Controls.red(bar, 92, 32, "Stop farm", acts(Recorder.stop))
    stop:SetPoint("RIGHT", -9, 0)
    Controls.tip(stop, function(tip)
        tip:SetText("Stop farm")
        tip:AddLine(Text.STOP_FARM, unpack(Skin.color.tip))
    end)
    bar.gold = Skin.number(bar, 15, "text")
    bar.gold:SetPoint("RIGHT", stop, "LEFT", -12, 0)
    bar.time = Skin.number(bar, 15, "text")
    bar.time:SetPoint("RIGHT", bar.gold, "LEFT", -12, 0)
    bar.place = Skin.label(bar, 14)
    bar.place:SetPoint("LEFT", 41, 0)
    bar.place:SetPoint("RIGHT", bar.time, "LEFT", -12, 0)
    bar.place:SetJustifyH("LEFT")

    offer = Prompt.new(bar, { "Stop farm", acts(Recorder.stop) }, { "Continuer", acts(function()
        local run = Recorder.current()
        if run and run.offer == offer.asked then run.offer = nil end -- not one that came since, and that nobody saw
    end) })
end

function Bar.refresh()
    local run, seconds = Recorder.current()
    if not run then
        if bar then bar:Hide() end
        return
    end
    if not bar then build() end
    bar.place:SetText(run.place)
    bar.time:SetText(Text.clock(seconds))
    bar.gold:SetText(money(Run.totals(run).ah))
    if run.offer then
        offer.asked = run.offer
        local height = Prompt.say(offer, run.offer)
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

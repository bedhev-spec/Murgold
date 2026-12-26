-- The bar shown while a farm is recorded: place, time, gold so far and Stop. Below it, the offer to stop.
local _, ns = ...
local Recorder, Run, money = ns.Recorder, ns.Run, ns.Prices.money
local Bar = {}
ns.Bar = Bar

local WIDTH = 380
local WHITE = "Interface\\Buttons\\WHITE8X8"
local bar, offer -- made at the first farm; offer: the panel below the bar

local function ground(frame, alpha, r, g, b)
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    frame:SetBackdropColor(.055, .039, .031, alpha)
    frame:SetBackdropBorderColor(r, g, b)
end

local function label(parent, font)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    local file, _, flags = text:GetFont()
    text:SetFont(file, 14, flags)
    return text
end

-- The client's own art: two red pieces, or one dark plate.
local function button(parent, red, caption, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(92, 32)
    local paint
    if red then
        -- Both ends keep the shape of their art, 114x128 and 292x128, so the right one is cut. No room for the middle piece.
        local left, right = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND")
        left:SetPoint("TOPLEFT")
        left:SetSize(28, 32)
        right:SetPoint("TOPRIGHT")
        right:SetSize(64, 32)
        local light = b:CreateTexture(nil, "HIGHLIGHT")
        light:SetAllPoints(b)
        light:SetAtlas("128-RedButton-Highlight")
        light:SetBlendMode("ADD")
        paint = function(state)
            state = state == "pressed" and "-Pressed" or ""
            left:SetAtlas("128-RedButton-Left" .. state)
            right:SetAtlas("128-RedButton-Right" .. state)
            right:SetTexCoord(1 - 64 / 73, 1, 0, 1) -- again: SetAtlas shows the whole piece
        end
    else
        local plate = b:CreateTexture(nil, "BACKGROUND")
        plate:SetAllPoints(b)
        paint = function(state)
            plate:SetAtlas("common-button-tertiary-" .. state)
            plate:SetTextureSliceMargins(14, 11, 14, 11)
        end
    end
    local text = label(b, "GameFontNormal")
    text:SetPoint("CENTER")
    text:SetText(caption)
    b:SetScript("OnMouseDown", function() paint("pressed") end)
    b:SetScript("OnMouseUp", function() paint("normal") end)
    b:SetScript("OnEnter", function() paint("hover") end)
    b:SetScript("OnLeave", function() paint("normal") end)
    b:SetScript("OnClick", function()
        click()
        Bar.refresh()
    end)
    paint("normal")
    return b
end

local function build()
    bar = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    bar:SetSize(WIDTH, 42)
    bar:SetFrameStrata("MEDIUM")
    ground(bar, .93, .478, .38, .282)
    local at = MurgoldDB.bar or { "TOP", "TOP", 0, -14 }
    bar:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    bar:SetClampedToScreen(true)
    bar:SetMovable(true)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() bar:StartMoving() end)
    local function drop()
        bar:StopMovingOrSizing()
        local point, _, screen, x, y = bar:GetPoint(1)
        MurgoldDB.bar = { point, screen, x, y }
    end
    bar:SetScript("OnDragStop", drop)
    bar:SetScript("OnHide", drop) -- a macro can stop the farm in the middle of a drag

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

    local stop = button(bar, true, "Stop farm", Recorder.stop)
    stop:SetPoint("RIGHT", -9, 0)
    stop:HookScript("OnEnter", function()
        GameTooltip:SetOwner(stop, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Stop farm")
        GameTooltip:AddLine("Termine ce farm, le garde dans la liste\net affiche l'or avec l'HV et l'or via vendeur.\nUn farm sans butin n'est pas gardé.", .94, .9, .84)
        GameTooltip:Show()
    end)
    stop:HookScript("OnLeave", function() GameTooltip:Hide() end)
    stop:HookScript("OnHide", function() if GameTooltip:IsOwned(stop) then GameTooltip:Hide() end end)
    bar.gold = label(bar, "GameFontHighlight")
    bar.gold:SetPoint("RIGHT", stop, "LEFT", -12, 0)
    bar.time = label(bar, "GameFontHighlight")
    bar.time:SetPoint("RIGHT", bar.gold, "LEFT", -12, 0)
    bar.place = label(bar, "GameFontNormal")
    bar.place:SetPoint("LEFT", 41, 0)
    bar.place:SetPoint("RIGHT", bar.time, "LEFT", -12, 0)
    bar.place:SetJustifyH("LEFT")
    bar.place:SetWordWrap(false)

    offer = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    ground(offer, .96, .604, .478, .298)
    offer:EnableMouse(true)
    offer.text = label(offer, "GameFontHighlight")
    offer.text:SetPoint("TOPLEFT", 15, -12)
    offer.text:SetWidth(WIDTH - 30)
    offer.text:SetJustifyH("LEFT")
    offer.text:SetTextColor(.94, .9, .84)
    local yes = button(offer, true, "Stop farm", Recorder.stop)
    yes:SetPoint("BOTTOMRIGHT", -15, 12)
    button(offer, false, "Continuer", function()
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

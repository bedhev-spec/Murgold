-- The small bar of the session, while no farm is recorded: a record button, the gold since the login, its gold per hour, the armor and the free bag slots.
-- The farm bar takes its place during a farm. Off on the page of the settings: MurgoldDB.noMini.
local _, ns = ...
local plain, Skin, Controls, Armor, Recorder, Purse, Sessions, Run, Text, Prices, L = ns.Read.plain, ns.Skin, ns.Controls, ns.Armor, ns.Recorder, ns.Purse, ns.Sessions, ns.Run, ns.Text, ns.Prices, ns.L
local MiniBar = {}
ns.MiniBar = MiniBar

local EDGE, GAP, SIZE = 12, 14, 15 -- at both ends, between two parts, of the texts
local MUCH = 10000000 -- copper: from 1000g the silver is left out, the tooltip has it
local CALM = 10 -- seconds between two looks at the gold per hour: it changes with every second
local FULL = 5 -- under this many free slots the number is orange
local bar -- made when it is first wanted; false after an error

local function short(copper) return copper >= MUCH and Prices.gold(copper) or Prices.money(copper) end
local function sign(copper) return copper < 0 and "-" or copper > 0 and "+" or "" end

-- Not over the result of a farm, nor over the question at a dungeon: they come to the same place.
local function wanted()
    return not MurgoldDB.noMini and not Recorder.current() and not ns.Result.due() and not ns.Entry.asking() and Purse.current() or nil
end

local function tell(tip)
    local session = Purse.current()
    if not session then return false end
    local earned, spent = Purse.totals(session)
    local name, amount = Skin.color.muted, Skin.color.text
    local function row(text, value) tip:AddDoubleLine(text, value, name[1], name[2], name[3], amount[1], amount[2], amount[3]) end
    tip:SetText(L("Your session"))
    row(L("Since login"), Text.duration(Purse.length(session)))
    row(L("Earned"), Prices.money(Purse.sum(earned)))
    row(L("Spent"), Prices.money(Purse.sum(spent)))
    row(L("Per hour"), bar.hourly and Prices.money(bar.hourly) or "—") -- the one of the bar, not a newer one
    tip:AddLine(" ")
    local farms, worth = Sessions.farming()
    if farms > 0 then -- an estimate: never added to the gold above
        row(L("%1, estimated", Text.farms(farms)), "~" .. Prices.money(worth))
        tip:AddLine(" ")
    end
    tip:AddLine(L("Per hour: quests, coin, vendor and AH sales.\nTime in town counts. Mail and trades do not."), unpack(Skin.color.tip))
end

local function line()
    local one = Skin.fill(bar:CreateTexture(nil, "ARTWORK"), "line")
    one:SetSize(1, 16)
    return one
end

local function build()
    bar:SetHeight(36)
    bar:SetFrameStrata("MEDIUM")
    Skin.panel(bar, "mini")
    bar.again = Controls.movable(bar, "bar", { "TOP", "TOP", 0, -14 })

    local rec = CreateFrame("Button", nil, bar)
    rec:SetSize(28, 28)
    rec:SetPoint("CENTER", bar, "LEFT", EDGE + 8, 0)
    Controls.movable(bar, "bar", { "TOP", "TOP", 0, -14 }, rec) -- a click starts a farm, a drag moves the bar
    local glow = rec:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints(rec)
    Skin.fill(glow, "record", .18)
    -- Gray until the mouse is over it: all red would say that a farm is recorded.
    local ring = Skin.target(rec, "record")
    local function tint(name) return function() Skin.glyph(ring, "ring", name) end end
    tint("caption")()
    rec:HookScript("OnEnter", tint("record"))
    rec:HookScript("OnLeave", tint("caption"))
    rec:HookScript("OnHide", tint("caption"))
    Controls.tip(rec, function(tip)
        tip:SetText("Start farm")
        tip:AddLine(L("Records your farm until Stop farm."), unpack(Skin.color.tip))
    end)
    local dragged -- the button follows the mouse: letting go of it may count as a click
    rec:HookScript("OnMouseDown", function() dragged = false end)
    rec:HookScript("OnDragStart", function() dragged = true end)
    rec:SetScript("OnClick", function()
        if dragged then return end
        Recorder.start()
        ns.Bar.refresh()
        MiniBar.refresh()
    end)

    bar.first, bar.second = line(), line()
    bar.gold, bar.rate = Skin.number(bar, SIZE, "text"), Skin.number(bar, SIZE, "muted")
    bar.armor = Armor.new(bar, SIZE, 16)
    bar.bag = bar:CreateTexture(nil, "ARTWORK")
    bar.bag:SetAtlas("gamepad-radialgamemenu-icon-main-bags")
    bar.bag:SetSize(20, 20)
    bar.free = Skin.number(bar, SIZE, "muted")
    bar.about = Controls.tip(bar, tell)
end

-- One part after the other, and the bar as wide as they are.
local function fit()
    local x = EDGE + 16
    local function put(part, wide, gap)
        part:SetPoint("LEFT", bar, "LEFT", x + gap, 0)
        x = x + gap + math.ceil(wide)
    end
    put(bar.first, 1, GAP)
    put(bar.gold, bar.gold:GetStringWidth(), GAP)
    if bar.rate:IsShown() then put(bar.rate, bar.rate:GetStringWidth(), GAP) end
    local armor, bags = bar.armor:IsShown(), bar.free:IsShown()
    bar.second:SetShown(armor or bags)
    if armor or bags then put(bar.second, 1, GAP) end
    if armor then put(bar.armor, bar.armor:GetWidth(), GAP) end
    if bags then
        put(bar.bag, 20, GAP)
        put(bar.free, bar.free:GetStringWidth(), 5)
    end
    bar:SetWidth(x + GAP)
end

-- What changed since the last look; true when a width did.
local function goldChanged(session)
    if bar.session == session and bar.booked == Purse.booked then return false end
    local earned, spent = Purse.totals(session)
    local sum = Purse.sum(earned) - Purse.sum(spent)
    bar.gold:SetText(sign(sum) .. short(math.abs(sum)))
    bar.session, bar.booked = session, Purse.booked
    return true
end
local function rateChanged(session)
    local seconds = Purse.length(session)
    local step = math.floor(seconds / CALM)
    if bar.step == step then return false end
    local hourly = Run.rate(Purse.income(session), seconds) -- nil under 5 minutes
    bar.rate:SetShown(hourly ~= nil)
    if hourly then bar.rate:SetText(L("%1 / h", short(hourly))) end
    bar.hourly, bar.step = hourly, step
    return true
end
local function bagsChanged()
    local ok, free = pcall(function() return plain(C_Container.CalculateTotalNumberOfFreeBagSlots()) end)
    if not ok then free = nil end -- without this number the rest of the bar is still there
    if bar.slots == free then return false end
    bar.bag:SetShown(free ~= nil)
    bar.free:SetShown(free ~= nil)
    if free then
        bar.free:SetText(tostring(free))
        bar.free:SetTextColor(unpack(Skin.color[free < FULL and "tired" or "muted"]))
    end
    bar.slots = free
    return true
end

function MiniBar.refresh()
    local session = wanted()
    if not session then
        if bar then bar:Hide() end
        return
    end
    if bar == nil then
        bar = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        bar:Hide() -- until it is whole
        bar.slots = false -- not looked at yet: nil is a number that the game hides
        if not Skin.try(build) then bar = false end
    end
    if not bar then return end
    local gold, hourly = goldChanged(session), rateChanged(session)
    local armor, bags = bar.armor.look(), bagsChanged()
    if gold or hourly or armor or bags then fit() end
    if gold or hourly then Controls.retell(bar) end
    if bar:IsShown() then return end
    bar.again() -- the farm bar may have been moved since
    bar:Show()
end

C_Timer.NewTicker(.5, MiniBar.refresh)

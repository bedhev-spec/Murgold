-- The small bar of the session, while no farm is recorded: a record button, the gold since the login and its gold per hour; the armor and the free bag slots when the player wants them.
-- The farm bar takes its place during a farm. On the page of the settings: MurgoldDB.noMini hides it, miniArmor and miniBags add a part to it.
local _, ns = ...
local plain, Skin, Controls, Slot, Armor, SessionTip, Intro, Recorder, Purse, Run, Prices, L = ns.Read.plain, ns.Skin, ns.Controls, ns.Slot, ns.Armor, ns.SessionTip, ns.Intro, ns.Recorder, ns.Purse, ns.Run, ns.Prices, ns.L
local MiniBar = {}
ns.MiniBar = MiniBar

local EDGE, GAP, SIZE = 9, 14, 15 -- before the record button, that is where the light of the farm bar is; between two parts and at the end; of the texts
local HIGH = 39 -- it has one line, the farm bar has two
local MUCH = 10000000 -- copper: from 1000g the silver is left out, the tooltip has it
local CALM = 10 -- seconds between two looks at the gold per hour, also with new gold: a number that moves all the time looks like a clock
local bar -- made when it is first wanted; false after an error. bar.here: shown, and not on its way out

local function short(copper) return copper >= MUCH and Prices.gold(copper) or Prices.money(copper) end
local function sign(copper) return copper < 0 and "-" or copper > 0 and "+" or "" end

-- Not over the result of a farm, nor over the question at a dungeon: they come to the same place.
local function wanted()
    return not MurgoldDB.noMini and not Recorder.current() and not ns.Result.due() and not ns.Entry.asking() and Intro.calm() and Purse.current() or nil
end

local function line()
    local one = Skin.fill(bar:CreateTexture(nil, "ARTWORK"), "line")
    one:SetSize(1, 16)
    return one
end

local function build()
    bar:SetHeight(HIGH)
    bar:SetFrameStrata("MEDIUM")
    Skin.panel(bar, "mini")
    Slot.hold(bar, "LEFT") -- its button where the light of the farm bar is
    Slot.handle(bar)

    local rec = Slot.button(bar, function()
        MurgoldDB.miniSeen = true -- who uses it keeps it
        Intro.hide(true)
        Recorder.start()
        MiniBar.refresh()
    end)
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

    bar.first, bar.second = line(), line()
    bar.gold, bar.rate = Skin.number(bar, SIZE, "text"), Skin.number(bar, SIZE, "muted")
    bar.armor = Armor.new(bar, SIZE, 16)
    Slot.handle(bar.armor)
    bar.bag = bar:CreateTexture(nil, "ARTWORK")
    bar.bag:SetAtlas("gamepad-radialgamemenu-icon-main-bags")
    bar.bag:SetSize(20, 20)
    bar.free = Skin.number(bar, SIZE, "muted")
    local function room(part, text) -- each gets its own text before the bar shows
        part:SetText(text)
        return math.ceil(part:GetStringWidth())
    end
    bar.rooms = {} -- without them the bar is as wide as its numbers
    Skin.try(function()
        local most = Prices.money(MUCH - 1)
        bar.rooms = { gold = room(bar.gold, "+" .. most), rate = room(bar.rate, L("%1 / h", most)), armor = bar.armor:GetWidth() + room(bar.armor.left, L("%1%", 100)), free = room(bar.free, "99") }
    end)
    bar.tip = SessionTip.new(bar)
    bar:HookScript("OnEnter", function()
        if Intro.open() then return end -- at the same place
        bar.tip.tell(bar.session, bar.hourly)
        bar.tip:Show()
    end)
    bar:HookScript("OnLeave", function() bar.tip:Hide() end)
    bar:HookScript("OnHide", function() bar.tip:Hide() end)
end

-- One part after the other, each in the room of the most it usually shows: neither they nor the edge of the bar move with the numbers. The gold per hour is at the right of its room.
-- Never narrower than what the bar tells under the mouse needs.
local function fit()
    local x, rooms = EDGE + 16, bar.rooms
    local function put(part, wide, gap, room)
        part:SetPoint("LEFT", bar, "LEFT", x + gap, 0)
        x = x + gap + math.max(math.ceil(wide), room or 0)
    end
    put(bar.first, 1, GAP)
    put(bar.gold, bar.gold:GetStringWidth(), GAP, rooms.gold)
    x = x + GAP + math.max(math.ceil(bar.rate:GetStringWidth()), rooms.rate or 0)
    local armor, bags = bar.armor:IsShown(), bar.free:IsShown()
    if not (armor or bags) then x = math.max(x, SessionTip.LEAST - GAP) end
    bar.rate:SetPoint("RIGHT", bar, "LEFT", x, 0)
    bar.second:SetShown(armor or bags)
    if armor or bags then put(bar.second, 1, GAP) end
    if armor then put(bar.armor, bar.armor:GetWidth(), GAP, rooms.armor) end
    if bags then
        put(bar.bag, 20, GAP)
        put(bar.free, bar.free:GetStringWidth(), 5, rooms.free)
    end
    bar:SetWidth(x + GAP)
end

-- What changed since the last look; true when a width did.
local function goldChanged(session)
    if bar.session == session and bar.booked == Purse.booked then return false end
    local earned, spent = Purse.totals(session)
    local sum = Purse.sum(earned) - Purse.sum(spent)
    bar.gold:SetText(sign(sum) .. short(math.abs(sum)))
    bar.gold:SetTextColor(unpack(Skin.color[SessionTip.tint(sum)]))
    bar.session, bar.booked = session, Purse.booked
    return true
end
local function rateChanged(session)
    local seconds = Purse.length(session)
    local step = math.floor(seconds / CALM)
    if bar.step == step then return false end
    local hourly = Run.rate(Purse.income(session), seconds) -- nil under 5 minutes
    bar.rate:SetText(hourly and L("%1 / h", short(hourly)) or L("— / h"))
    bar.hourly, bar.step = hourly, step
    return true
end
-- All the slots of the bags that take anything: a quiver or a bag for herbs does not count. 0 when the game hides one of them.
local function slots()
    local all = 0
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 4 do
        local family, count = plain((select(2, C_Container.GetContainerNumFreeSlots(bag)))), plain(C_Container.GetContainerNumSlots(bag))
        if not count or count > 0 and not family then return 0 end
        if family == 0 then all = all + count end
    end
    return all
end
local function bagsChanged()
    local ok, free, known, all
    if MurgoldDB.miniBags then ok, free = pcall(function() return plain(C_Container.CalculateTotalNumberOfFreeBagSlots()) end) end
    if not ok then free = nil end -- without this number the rest of the bar is still there
    if free then known, all = pcall(slots) end -- their sizes may come later than the number, after a login
    if not known then all = 0 end
    if bar.slots == free and bar.all == all then return false end
    bar.bag:SetShown(free ~= nil)
    bar.free:SetShown(free ~= nil)
    if free then
        bar.free:SetText(tostring(free))
        bar.free:SetTextColor(unpack(Skin.color[all > 0 and Armor.tint(free * 100 / all) or "muted"]))
    end
    bar.slots, bar.all = free, all
    return true
end

function MiniBar.refresh()
    if MurgoldDB.noMini then MurgoldDB.miniSeen = true end -- hidden in the settings: nothing to explain when it comes back
    local session = wanted()
    if not session then
        if not bar then return end
        if not bar.here then
            if bar:IsShown() and not (bar:IsVisible() and bar.departure:IsPlaying()) then bar:Hide() end -- its fade was cut, or began while the interface was hidden
            return
        end
        bar.here = false
        bar.tip:Hide()
        Intro.hide()
        if not Recorder.current() then return bar:Hide() end
        Skin.leave(bar) -- under the farm bar, that comes in at the same time
        return ns.Bar.refresh()
    end
    if bar == nil then
        bar = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        bar:Hide() -- until it is whole
        bar.slots = false -- not looked at yet: nil is a number that the game hides
        if not Skin.try(build) then bar = false end
    end
    if not bar then return end
    local gold, hourly = goldChanged(session), rateChanged(session)
    local armor, bags = bar.armor.look(not MurgoldDB.miniArmor), bagsChanged()
    if gold or hourly or armor or bags then fit() end
    if bar.tip:IsShown() and (gold or hourly or armor or bags) then bar.tip.tell(session, bar.hourly) end
    if not bar.here then
        bar.here = true
        ns.Bar.refresh() -- gone before this one comes: a farm can be stopped without its bar
        bar:Show()
        Skin.arrive(bar)
    end
    Intro.refresh(bar, MiniBar.refresh)
    Slot.room(math.max(bar:GetWidth(), Intro.room()))
end

C_Timer.NewTicker(.1, MiniBar.refresh) -- often, so that nothing is missing for long when a farm starts or its result is closed

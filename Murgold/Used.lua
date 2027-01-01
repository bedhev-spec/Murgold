-- The consumables of a farm: a cast by the player, and at the same time one item less in the bags whose own spell it is. The game shows both in a fight.
-- run.used = { seconds, item, seconds, item, ... }, one pair for each use, item as in run.items. No key: nobody looked, never "nothing used".
local _, ns = ...
local Run, Loot, Boosts, Read, plain = ns.Run, ns.Loot, ns.Boosts, ns.Read, ns.Read.plain
local Used = {}
ns.Used = Used

local WAIT = 2 -- between the cast and the change of the bags, in any order
local OTHER = { [9] = true, [12] = true, [15] = true } -- item classes: recipe, quest, miscellaneous
local SKIP = { [262887] = true, [262888] = true, [262889] = true, [262890] = true } -- sealed commissions: the game has them among the consumables

local run, clock -- the farm in progress, and the function that tells its seconds
local known = {} -- by item id: { spell, link }, or false for an item that is not used up
local counts = {} -- in the bags at the last look, by item id
local casts, drops = {}, {} -- what waits for its other half: { spell, t, at }, { id, t, count }

-- An item in the bags, or nil while the client has not loaded it. Its link is kept: nobody can tell it once the last one is used.
local function learn(id, bag, slot)
    local class = plain(select(6, C_Item.GetItemInfoInstant(id)))
    if SKIP[id] or OTHER[class] then return false end
    local spell, link = plain(select(2, C_Item.GetItemSpell(id))), Read.link(C_Container.GetContainerItemLink(bag, slot))
    if spell and link then return { spell = spell, link = link } end
    if not spell and C_Item.GetItemInfo(id) then return false end
end

-- Counts what can be used up. What is less than at the last look waits for its cast.
local function look()
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 4 do
        for slot = 1, plain(C_Container.GetContainerNumSlots(bag)) or 0 do
            local id = plain(C_Container.GetContainerItemID(bag, slot))
            if id and known[id] == nil then known[id] = learn(id, bag, slot) end
        end
    end
    for id, one in pairs(known) do
        local now = one and plain(C_Item.GetItemCount(id))
        if now then
            if counts[id] and now < counts[id] then drops[#drops + 1] = { id = id, t = GetTime(), count = counts[id] - now } end
            counts[id] = now
        end
    end
end

local function fresh(list)
    local kept = {}
    for _, one in ipairs(list) do if GetTime() - one.t <= WAIT and one.count ~= 0 then kept[#kept + 1] = one end end
    return kept
end

-- One cast uses one item.
local function match()
    casts, drops = fresh(casts), fresh(drops)
    for _, cast in ipairs(casts) do
        for _, drop in ipairs(drops) do
            if drop.count > 0 and known[drop.id].spell == cast.spell then
                drop.count, cast.count = drop.count - 1, 0
                local before, item = #run.items, Run.item(run, known[drop.id].link)
                if item > before then run.items[item].used = true end -- not loot: it does not choose who tells the prices
                run.used[#run.used + 1], run.used[#run.used + 2] = math.floor(cast.at), item
                Loot.learn(run, item)
                Run.changed(run)
                break
            end
        end
    end
end

-- Without the setting the farm loses its list, and does not get it back: half a count would mislead.
local function watched(farm)
    if farm and MurgoldDB.noBuffs then farm.used = nil end
    return farm and farm.used
end

-- What is used from now on goes to this farm, or to none.
function Used.follow(to, seconds)
    watched(run)
    run, clock, known, counts, casts, drops = to, seconds, {}, {}, {}, {}
    if watched(run) then look() end
end

-- The seconds that a buff was there, at most: a death may have ended it. times: when it was used, in order; it is renewed, not added.
local function lasted(times, long, till)
    local sum = 0
    for i, t in ipairs(times) do sum = sum + math.max(0, math.min(long, (times[i + 1] or till) - t)) end
    return sum
end

-- The one reader of run.used: nil when nobody looked, else { { item, count, worth, spell, boost }, ... }, the most valuable first. worth: at auction prices without the cut, or nil.
-- spell, boost: of a short buff that it gives, and for how many seconds of the farm, or nil.
function Used.list(farm)
    if type(farm.used) ~= "table" then return end
    local list, by = {}, {}
    for i = 2, #farm.used, 2 do
        local item, t = farm.items[farm.used[i]], farm.used[i - 1]
        if item and type(t) == "number" then
            by[item] = by[item] or { item = item, count = 0, times = {} }
            local one = by[item]
            if one.count == 0 then list[#list + 1] = one end
            one.count, one.times[#one.times + 1] = one.count + 1, t
        end
    end
    for index, one in ipairs(list) do
        one.index, one.worth, one.spell = index, one.item.ah and one.item.ah * one.count, Boosts.spell(Read.itemID(one.item.link))
        one.boost, one.times = one.spell and lasted(one.times, Boosts.seconds(one.spell), farm.seconds), nil
    end
    table.sort(list, function(a, b)
        if (a.worth or 0) ~= (b.worth or 0) then return (a.worth or 0) > (b.worth or 0) end
        return a.index < b.index
    end)
    return list
end

local on = {}
function on.UNIT_SPELLCAST_SUCCEEDED(_, _, spell)
    spell = plain(spell)
    if spell then casts[#casts + 1] = { spell = spell, t = GetTime(), at = clock() } end
end
on.BAG_UPDATE_DELAYED = look
local events = CreateFrame("Frame")
events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
events:RegisterEvent("BAG_UPDATE_DELAYED")
-- An error stays here: it only loses a use, and would be told at each cast.
events:SetScript("OnEvent", ns.guard(function(_, name, ...)
    if watched(run) and pcall(on[name], ...) then pcall(match) end
end))

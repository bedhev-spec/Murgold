-- What a farm receives: from the loot window to the loot line, and coin. Every item and coin goes to the corpse it came from.
local _, ns = ...
local Read, Sources, Prices, Run = ns.Read, ns.Sources, ns.Prices, ns.Run
local plain = Read.plain
local Loot = {}
ns.Loot = Loot

local ROLL_WAIT = 300 -- an item under a roll may arrive this long after its window
local LINE_WAIT = 3 -- between a loot line and its window
local CORPSE_LIFE = 1800 -- after this, the same GUID is another creature: since 1.60.1 a respawn can take the old one
local GOLD_WAIT = 2 -- between a hidden money line and the change of gold

local run, clock -- the run in progress, and the function that tells its seconds
local window -- last loot window: { open, closed, key, guid, read, coin, part }, also of one that nobody counts
local pending, early = {}, {} -- items seen in a window and not received yet; lines received before their window
local counted, coinTaken = {}, {} -- when each corpse was counted as looted, and when its coin was taken
local rolls = {} -- the rolls that the farm in progress saw, as in pending: nobody sees the window of a corpse that a groupmate opened. A lost one stays: the game does not tell
local late = {} -- the farms that ended with items not received yet, the latest last: { t, run, pending, counted }. A roll that was open then still gives them its item
local opened = {} -- the creatures whose corpse was opened since the last final boss died, by GUID
local gold, gain, hiddenAt -- last known gold, last rise { amount, t }, time of a money line that could not be read

local function read(item, farm) -- after an error the other items still get theirs
    local ok, there = ns.try(Prices.read, item, farm)
    return there or not ok
end
-- Reads these items. Returns those that the client has to fetch first.
local function pass(farm, list)
    local missing = {}
    for _, item in ipairs(list) do
        if not read(item, farm) then missing[#missing + 1] = item end
    end
    Run.changed(farm)
    return missing
end
-- The prices of the items that wanted(item) names. Those that the client has to fetch first are asked again a moment later.
function Loot.price(farm, wanted)
    local list = {}
    for _, item in ipairs(farm.items) do if wanted(item) then list[#list + 1] = item end end
    local missing = pass(farm, list)
    if #missing > 0 then C_Timer.After(5, ns.guard(function() pass(farm, missing) end)) end
end

-- Settles who tells the prices, from this item on. True when all the items must be read again.
function Loot.settle(farm, first)
    for _, item in ipairs(farm.items) do if not item.vendor then pcall(Prices.look, item) end end
    return Sources.settle(farm, first)
end

-- Settles the prices with this item, and reads its own when it is new. over: the farm has ended, who tells its prices stays.
function Loot.learn(farm, index, over)
    local this = farm.items[index]
    if this.vendor then return end
    local all = not over and Loot.settle(farm, index)
    Loot.price(farm, function(one) return all or one == this end)
end

local take
-- What comes from now on goes to this run, or to none.
function Loot.follow(to, seconds)
    if to and to == run then -- after a pause
        gold = plain(GetMoney())
        if window and window.open and not window.read then take() end -- opened in the pause
        return
    end
    local seen, twins = #pending, {}
    for _, roll in ipairs(not to and rolls or {}) do
        local over, twin = GetTime() - roll.t > ROLL_WAIT, nil -- what a window showed is one of the rolls, not one more
        for i = 1, over and 0 or seen do
            local wait = pending[i]
            if not twin and wait.id == roll.id and wait.key ~= "bag" and not twins[wait] and GetTime() - wait.t <= ROLL_WAIT then twin = wait end
        end
        if twin then twins[twin] = true elseif not over then pending[#pending + 1] = roll end
    end
    if not to and #pending > 0 and #run.ev > 0 then late[#late + 1] = { t = GetTime(), run = run, pending = pending, counted = counted } end -- without loot it is not kept
    run, clock = to, seconds -- before the game is asked: a farm that is over receives no coin and no new item, even if it refuses
    pending, early, rolls, opened, counted, coinTaken, gain, hiddenAt = {}, {}, {}, {}, {}, {}, nil, nil
    gold = plain(GetMoney())
    -- A window that is open, or was a moment ago: its lines are still on their way, and the farm before has counted them, or nobody should
    if window and not window.open and GetTime() - window.closed > LINE_WAIT then window = nil end
    if to and not to.paused and window and window.open and (not window.read or window.key == "bag") then ns.try(take) end -- an error here must not stop the start
end
-- During a pause the farm still waits for its items, but nothing else counts.
local function counts() return run and not run.paused end

local function first(seen, key)
    local now = GetTime()
    if seen[key] and now - seen[key] < CORPSE_LIFE then return false end
    seen[key] = now
    return true
end

-- What comes out of a container or a disenchant does not count: the item itself did, when it dropped. old: the farm that ended, as in late.
local function add(key, guid, item, count, old)
    if key == "bag" then return end
    local farm = old and old.run or run
    if type(key) == "number" and guid and first(old and old.counted or counted, guid) then
        local from = farm.from[Run.source(farm, key)]
        from.looted = from.looted + 1
    end
    return Run.add(farm, old and farm.seconds or clock(), Run.source(farm, key), item, count)
end

-- Who a slot comes from: a list of { guid, quantity }. Area loot puts several corpses in one slot.
local function sources(slot)
    local list, info = {}, { GetLootSourceInfo(slot) }
    for i = 1, #info, 2 do
        list[#list + 1] = { plain(info[i]), plain(info[i + 1]) or 1 }
    end
    if #list == 0 then list[1] = { nil, 1 } end
    return list
end

local function keyOf(guid)
    if plain(IsFishingLoot()) then return "fish" end
    local kind, id = Read.source(guid)
    return kind == "creature" and id or kind
end

-- Alone, the coin of the window is the player's. Each corpse gives its coin once, also when it is opened again.
-- The amount is part of the key: a rogue's Pick Pocket gives other coin from the same creature before its death.
local function takeCoin(copper, list)
    local all, left = 0, copper
    for _, source in ipairs(list) do all = all + source[2] end
    for index, source in ipairs(list) do
        local guid = source[1]
        local part = index == #list and left or math.floor(copper * source[2] / math.max(all, 1))
        left = left - part
        if part > 0 and (not guid or first(coinTaken, guid .. ":" .. part)) then add(keyOf(guid), guid, 0, part) end
    end
end

-- Takes up to count of an item from the newest windows of a list that showed it. each(key, guid, n) for every corpse; returns the rest.
local function claim(list, id, count, each)
    for i = #list, 1, -1 do
        local wait = list[i]
        if count == 0 then break end
        local shut = wait.key == "bag" and wait.window.closed -- nobody rolls for what is in a container
        if wait.id == id and GetTime() - wait.t <= ROLL_WAIT and not (shut and GetTime() - shut > LINE_WAIT) then
            local n = math.min(count, wait.left)
            wait.left, count = wait.left - n, count - n
            if wait.left == 0 then table.remove(list, i) end
            each(wait.key, wait.guid, n)
        end
    end
    return count
end

-- The open window, for the run in progress.
function take()
    local now = GetTime()
    local seen, fresh = {}, {}
    window.read = true
    for slot = 1, plain(GetNumLootItems()) or 0 do
        local list, kind = sources(slot), plain(GetLootSlotType(slot))
        local _, name, quantity = GetLootSlotInfo(slot)
        window.guid = window.guid or list[1][1]
        for _, source in ipairs(list) do
            local guid = source[1]
            if guid and not seen[guid] then
                seen[guid] = true
                local _, id = Read.source(guid)
                if id then -- learned now, while the corpse is there
                    opened[guid] = id
                    Read.npcName(id, guid)
                    Read.learnRare(id, guid)
                end
            end
        end
        -- With no readable source, the money line counts it: a second look or a container must add nothing.
        if kind == Enum.LootSlotType.Money and list[1][1] and not IsInGroup() then
            local copper = Read.coins(name)
            if copper then
                window.coin = true
                takeCoin(copper, list)
            end
        elseif kind == Enum.LootSlotType.Item then
            local link = plain(GetLootSlotLink(slot))
            local id = link and Read.itemID(link)
            window.part = window.part or not link
            for _, source in ipairs(id and list or {}) do
                fresh[#fresh + 1] = { id = id, guid = source[1], key = window.key == "bag" and "bag" or keyOf(source[1]), t = now, window = window,
                    left = #list == 1 and plain(quantity) or source[2] }
            end
        end
    end
    -- A corpse opened again shows what is left on it: that replaces what was expected from it.
    for i = #pending, 1, -1 do
        local wait = pending[i]
        local again = wait.guid and seen[wait.guid]
        if again or now - wait.t > ROLL_WAIT then table.remove(pending, i) end
        if wait.guid and not again and now - wait.t > ROLL_WAIT then opened[wait.guid] = nil end -- it still has loot: for Ending it must be opened again
    end
    for _, wait in ipairs(fresh) do pending[#pending + 1] = wait end
    for _, line in ipairs(early) do
        if now - line.t <= LINE_WAIT then
            claim(pending, line.id, line.count, function(key, guid, n)
                if key == "bag" then
                    run.ev[line.at + 2] = run.ev[line.at + 2] - n
                    return
                end
                -- The line is moved to its corpse, whole: it named one item from one window.
                run.ev[line.at] = Run.source(run, key)
                if type(key) == "number" and guid and first(counted, guid) then
                    run.from[run.ev[line.at]].looted = run.from[run.ev[line.at]].looted + 1
                end
            end)
        end
    end
    early = {}
    Run.changed(run)
end

local function readWindow()
    if (plain(GetNumLootItems()) or 0) == 0 then return end -- LOOT_OPENED may still find them
    -- Read once, unless a link was missing. Another corpse is another window, also when the first one never said that it closed.
    local corpse = plain((GetLootSourceInfo(1)))
    if window and window.open and not window.part and (not corpse or corpse == window.guid) then return end
    window = { open = true, guid = corpse, key = keyOf(corpse) }
    if counts() then take() end
end

local function onLoot(text)
    local link, count = Read.lootLine(text)
    if not link then return end
    local id = Read.itemID(link)
    local function received(old)
        local farm, item = old and old.run or run, nil
        return function(key, guid, n)
            if key == "bag" then return end
            item = item or Run.item(farm, link)
            local this = farm.items[item]
            if this.used then this.used, this.vendor = nil, nil end -- only used until now: it is new as loot
            Loot.learn(farm, item, old)
            return add(key, guid, item, n, old)
        end
    end
    local common = Read.common(link)
    local function nothing() end
    local rolled = count - claim(rolls, id, count, nothing)
    local rest = run and claim(pending, id, count, run.paused and common and nothing or received()) or count
    -- Only what is rolled for, uncommon or better: cloth left on a corpse of that farm is not the cloth of the next one.
    while late[1] and GetTime() - late[1].t > ROLL_WAIT do table.remove(late, 1) end
    local own = math.min(rest, rolled) -- this farm saw a roll for it: not for an older one that waits for the same item
    rest = rest - own
    for i = common and 0 or #late, 1, -1 do rest = claim(late[i].pending, id, rest, received(late[i])) end
    if run and run.paused then -- only a roll that the farm saw still gives it its item
        if own > 0 and not common then received()("other", nil, own) end
        return
    end
    rest = rest + own
    if run and rest > 0 then early[#early + 1] = { at = received()("other", nil, rest), id = id, count = rest, t = GetTime() } end
end

local function addCoin(copper, shared)
    local near = window and (window.open or GetTime() - window.closed <= LINE_WAIT)
    -- A groupmate's corpse can pay while the player opens a container.
    if near and not (shared and window.key == "bag") then add(window.key, window.guid, 0, copper) else add("other", nil, 0, copper) end
end

local function onMoneyLine(text)
    if not counts() then return end
    local copper, hidden, shared = Read.moneyLine(text)
    if window and window.coin and not IsInGroup() then return end -- already read in the window
    if copper then return addCoin(copper, shared) end
    if not hidden then return end
    -- The amount is not readable: the change of gold that comes with the line gives it.
    if gain and GetTime() - gain.t <= GOLD_WAIT then
        addCoin(gain.amount)
        gain = nil
    else
        hiddenAt = GetTime()
    end
end

local function onGold()
    local now = plain(GetMoney())
    if not now then return end
    local rise = gold and gold > 0 and now - gold or 0 -- 0 may only mean that the game was not ready
    gold = now
    if not counts() or rise <= 0 then return end
    if hiddenAt and GetTime() - hiddenAt <= GOLD_WAIT then
        addCoin(rise)
        hiddenAt = nil
    else
        gain = { amount = rise, t = GetTime() }
    end
end

-- For Ending.
function Loot.forget() opened = {} end
function Loot.opened() return opened end
-- No window for this many seconds, and nothing left on this corpse.
function Loot.over(guid, seconds)
    if not window or window.open or GetTime() - window.closed < seconds then return false end
    for _, wait in ipairs(pending) do if wait.guid == guid then return false end end
    return true
end

local events = CreateFrame("Frame")
local on = {}
function on.PLAYER_LOGIN() gold = plain(GetMoney()) end
on.LOOT_READY = readWindow
function on.LOOT_OPENED(_, fromItem)
    readWindow()
    if not (plain(fromItem) and window and window.open) then return end
    window.key = "bag"
    for _, wait in ipairs(pending) do if wait.window == window then wait.key = "bag" end end
end
function on.LOOT_CLOSED() if window then window.open, window.closed = false, GetTime() end end
function on.START_LOOT_ROLL(roll)
    local link, _, _, count = plain(GetLootRollItemLink(roll)), GetLootRollItemInfo(roll)
    if counts() and link then rolls[#rolls + 1] = { id = Read.itemID(link), key = "other", t = GetTime(), window = {}, left = plain(count) or 1 } end
end
on.CHAT_MSG_LOOT = onLoot
on.CHAT_MSG_MONEY = onMoneyLine
on.PLAYER_MONEY = onGold
for name in pairs(on) do events:RegisterEvent(name) end
events:SetScript("OnEvent", ns.guard(function(_, name, ...) on[name](...) end))

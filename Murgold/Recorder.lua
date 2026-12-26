-- Records the run in progress: start, stop, /reload, loot window to loot line, coin, bosses, route, time per zone and group size.
local _, ns = ...
local Read, Prices, Run, Wear, Offers = ns.Read, ns.Prices, ns.Run, ns.Wear, ns.Offers
local plain, money = Read.plain, Prices.money
local Recorder = {}
ns.Recorder = Recorder

local ROLL_WAIT = 300 -- an item under a roll may arrive this long after its window
local LINE_WAIT = 3 -- between a loot line and its window
local CORPSE_LIFE = 1800 -- after this, the same GUID is another creature: since 1.60.1 a respawn can take the old one
local GOLD_WAIT = 2 -- between a hidden money line and the change of gold
local PLACE_WAIT = 2 -- after a loading screen, until the game says if the player is a ghost

local run, player -- the run in progress of this character, and the character's GUID
local since, zone, size = 0, nil, 1 -- last time counted in run.seconds, and the map and group size it goes to
local window -- last loot window: { open, closed, key, guid, coin }
local pending, early = {}, {} -- items seen in a window and not received yet; lines received before their window
local counted, coinTaken = {}, {} -- when each corpse was counted as looted, and when its coin was taken
local gold, gain, hiddenAt -- last known gold, last rise { amount, t }, time of a money line that could not be read
local pressed = -1
local fresh -- a real login whose farm was not looked for yet: the character may be hidden
local ENOUGH = 300 -- shorter than this, gold per hour says nothing

local function say(text) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Murgold|r : " .. text) end

local function duration(seconds)
    local minutes = math.floor(seconds / 60 + 0.5)
    return minutes < 60 and minutes .. " min" or ("%d h %02d"):format(math.floor(minutes / 60), minutes % 60)
end

ns.say, ns.duration = say, duration

-- Adds the time since the last call to the run and to its zone.
local function mark()
    local now = GetTime()
    run.seconds = run.seconds + now - since
    if zone then run.zones[zone] = (run.zones[zone] or 0) + now - since end
    run.party[size] = (run.party[size] or 0) + now - since
    since = now
end
local function elapsed() return run.seconds + GetTime() - since end

-- The farm in progress and its seconds, for the bar.
function Recorder.current() return run, run and elapsed() end

local function forget()
    window, pending, early, counted, coinTaken, gain, hiddenAt = nil, {}, {}, {}, {}, nil, nil
end

local function first(seen, key)
    local now = GetTime()
    if seen[key] and now - seen[key] < CORPSE_LIFE then return false end
    seen[key] = now
    return true
end

-- Alone, the game says 0.
local function look() zone, size = plain(C_Map.GetBestMapForUnit("player")), math.max(1, plain(GetNumGroupMembers()) or 1) end

local function onGroup()
    if not run then return end
    mark()
    look()
end

-- The place follows the player until the first loot, so Record can be pressed at the dungeon's door.
local function arrive()
    if not run then return end
    mark()
    look()
    if #run.ev > 0 then return end
    local kind, place, instance = Read.place()
    if place == "" then return end
    if instance ~= run.instance then run.offer = nil end
    run.kind, run.place, run.instance = kind, place, instance
end

-- A ghost that runs back to its corpse has not left the dungeon.
local function checkPlace()
    if not run then return end
    local kind, _, instance = Read.place()
    local inside = kind == "dungeon" and (not instance or not run.instance or instance == run.instance)
    if inside or plain(UnitIsDeadOrGhost("player")) == false then Offers.place(run, inside) end
end
local places = 0
local function onPlace()
    places = places + 1
    local mine = places
    -- Only the last loading screen counts: a timer from before it may run while the game does not yet say "ghost".
    C_Timer.After(PLACE_WAIT, function() if mine == places then checkPlace() end end)
end

-- What comes out of a container or a disenchant does not count: the item itself did, when it dropped.
local function add(key, guid, item, count)
    if key == "bag" then return end
    if type(key) == "number" and guid and first(counted, guid) then
        local from = run.from[Run.source(run, key)]
        from.looted = from.looted + 1
    end
    return Run.add(run, elapsed(), Run.source(run, key), item, count)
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

-- Takes up to count of an item from the newest windows that showed it. each(key, guid, n) for every corpse; returns the rest.
local function claim(id, count, each)
    for i = #pending, 1, -1 do
        local wait = pending[i]
        if count == 0 then break end
        if wait.id == id and GetTime() - wait.t <= ROLL_WAIT then
            local n = math.min(count, wait.left)
            wait.left, count = wait.left - n, count - n
            if wait.left == 0 then table.remove(pending, i) end
            each(wait.key, wait.guid, n)
        end
    end
    return count
end

local function readWindow()
    if not run then return end
    local slots = plain(GetNumLootItems()) or 0
    if slots == 0 then return end -- LOOT_OPENED may still find them
    -- Read once, unless a link was missing. Another corpse is another window, also when the first one never said that it closed.
    local corpse = plain((GetLootSourceInfo(1)))
    if window and window.open and not window.part and (not corpse or corpse == window.guid) then return end
    local now = GetTime()
    window = { open = true }
    local seen, fresh = {}, {}
    for slot = 1, slots do
        local list, kind = sources(slot), plain(GetLootSlotType(slot))
        local _, name, quantity = GetLootSlotInfo(slot)
        window.guid = window.guid or list[1][1]
        window.key = window.key or keyOf(list[1][1])
        for _, source in ipairs(list) do
            local guid = source[1]
            if guid and not seen[guid] then
                seen[guid] = true
                local _, id = Read.source(guid)
                if id then Read.npcName(id, guid) end -- learned now, while the corpse is there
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
                fresh[#fresh + 1] = { id = id, guid = source[1], key = keyOf(source[1]), t = now, window = window,
                    left = #list == 1 and plain(quantity) or source[2] }
            end
        end
    end
    -- A corpse opened again shows what is left on it: that replaces what was expected from it.
    for i = #pending, 1, -1 do
        local wait = pending[i]
        if now - wait.t > ROLL_WAIT or wait.guid and seen[wait.guid] then table.remove(pending, i) end
    end
    for _, wait in ipairs(fresh) do pending[#pending + 1] = wait end
    for _, line in ipairs(early) do
        if now - line.t <= LINE_WAIT then
            claim(line.id, line.count, function(key, guid, n)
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

local function onLoot(text)
    local link, count = Read.lootLine(text)
    if not run or not link then return end
    local id, item = Read.itemID(link), nil
    local function received(key, guid, n)
        if key == "bag" then return end
        item = item or Run.item(run, link)
        if not run.items[item].vendor then Prices.read(run.items[item]) end
        return add(key, guid, item, n)
    end
    local rest = claim(id, count, received)
    if rest > 0 then early[#early + 1] = { at = received("other", nil, rest), id = id, count = rest, t = GetTime() } end
end

local function addCoin(copper, shared)
    local near = window and (window.open or GetTime() - window.closed <= LINE_WAIT)
    -- A groupmate's corpse can pay while the player opens a container.
    if near and not (shared and window.key == "bag") then add(window.key, window.guid, 0, copper) else add("other", nil, 0, copper) end
end

local function onMoneyLine(text)
    if not run then return end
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
    if not run or rise <= 0 then return end
    if hiddenAt and GetTime() - hiddenAt <= GOLD_WAIT then
        addCoin(rise)
        hiddenAt = nil
    else
        gain = { amount = rise, t = GetTime() }
    end
end

local function onWear()
    if run then run.repair = run.repair + Wear.read() end
end

local function walk()
    if not run then return end
    local map = plain(C_Map.GetBestMapForUnit("player"))
    if map and map ~= zone then -- the map may come later than the event of the zone
        mark()
        look()
    end
    if IsInInstance() or UnitOnTaxi("player") then return end
    local spot = map and C_Map.GetPlayerMapPosition(map, "player")
    if not spot then return end
    local x, y = spot:GetXY()
    x, y = plain(x), plain(y)
    if x and y then Run.point(run, elapsed(), map, x, y) end
end

-- One kill can send both boss events. The same boss may die again in a new copy of the dungeon.
local function onBoss(id, name)
    id = plain(id)
    if not run or not id then return end
    local t = math.floor(elapsed())
    for _, boss in ipairs(run.boss) do
        if boss.id == id and t - boss.t < 30 then return end
    end
    run.boss[#run.boss + 1] = { t = t, id = id, name = plain(name) }
    Offers.boss(run, id, plain(name))
end

-- The game may hide the character's own GUID at a login inside a dungeon: asked again at each loading screen and at Record.
local function resume()
    if player then return end
    player = plain(UnitGUID("player"))
    run = player and MurgoldDB.active[player]
    if not run then return end
    since = GetTime()
    look()
    run.clock[#run.clock + 1], run.clock[#run.clock + 2] = math.floor(run.seconds), time()
    Wear.reset()
end

function Recorder.start()
    if run then return end
    resume()
    if run then return ns.open() end -- a farm the hidden GUID had kept out of sight
    if not player then return say("le jeu cache encore ton personnage. Réessaie après un écran de chargement.") end
    local kind, place, instance = Read.place()
    run = Run.new(plain(GetUnitName("player", true)), player, time(), kind, place, instance)
    MurgoldDB.active[player] = run
    since, gold = GetTime(), plain(GetMoney())
    look()
    Wear.reset()
    walk()
    say("farm commencé, " .. place .. ".")
end

local function report(done, unpriced)
    local sum = Run.totals(done)
    local perHour = done.seconds >= ENOUGH and " (" .. money(sum.ah / done.seconds * 3600) .. " par heure)" or ""
    say(done.place .. ", " .. duration(done.seconds) .. ".")
    say("Or estimé avec HV : " .. (Auctionator and money(sum.ah) .. perHour or "—, Auctionator n'est pas chargé") .. ".")
    local missing = 0
    for _, item in ipairs(done.items) do
        if item.vendor and not item.ah and not item.unsellable then missing = missing + 1 end
    end
    if Auctionator and missing > 0 then say(missing .. " objet(s) sans prix HV, comptés au vendeur.") end
    say("Or via vendeur : " .. money(sum.vendor) .. ", dont pièces " .. money(sum.coin) .. ".")
    if done.repair > 0 then say("Réparations causées par ce farm : " .. money(done.repair) .. ", non déduites.") end
    if unpriced > 0 then say(unpriced .. " objet(s) sans prix : le jeu ne les avait pas encore chargés.") end
    local best = {}
    for index, part in pairs(sum.from) do
        local from = done.from[index]
        if from.npc then best[#best + 1] = { name = Read.npcName(from.npc) .. " x" .. from.looted, ah = part.ah } end
    end
    table.sort(best, function(a, b) return a.ah > b.ah end)
    local names = {}
    for i = 1, math.min(3, #best) do names[i] = best[i].name .. " " .. money(best[i].ah) end
    if #names > 0 then say("Ennemis les plus rentables : " .. table.concat(names, ", ") .. ".") end
end

function Recorder.stop()
    if not run then return end
    mark()
    onWear() -- a cost that could not be read at the last event
    run.stop = time()
    if run.kind == "dungeon" then run.path = nil end
    run.offer, run.away = nil, nil
    local done, unpriced = run, 0
    run, MurgoldDB.active[player] = nil, nil
    forget()
    if #done.ev == 0 then return say("farm sans butin, non gardé.") end
    -- Kept before the prices are read: an error there must not lose the farm.
    local last = MurgoldDB.runs[#MurgoldDB.runs]
    done.id = last and last.id + 1 or 1
    MurgoldDB.runs[#MurgoldDB.runs + 1] = done
    for _, item in ipairs(done.items) do
        if not Prices.read(item) and not item.vendor then unpriced = unpriced + 1 end
    end
    Run.changed(done)
    report(done, unpriced)
end

-- For the button and the macro. A second press within a second is a double click.
function Recorder.toggle()
    local now = GetTime()
    if now - pressed < 1 then return end
    pressed = now
    if run then Recorder.stop() else Recorder.start() end
end

local events = CreateFrame("Frame")
local on = {}
function on.ADDON_LOADED(name)
    if name ~= "Murgold" then return end
    MurgoldDB = MurgoldDB or { v = 1 }
    for _, part in ipairs({ "npc", "active", "runs", "open", "sessions", "sales" }) do MurgoldDB[part] = MurgoldDB[part] or {} end
end
function on.PLAYER_LOGIN()
    gold = plain(GetMoney())
    resume()
end
function on.PLAYER_ENTERING_WORLD(login)
    fresh = fresh or login
    resume()
    arrive() -- first: a farm without loot takes the new place, and drops the offer of the old one
    if run and fresh then
        say("farm en cours : " .. run.place .. ", " .. duration(run.seconds) .. ". /murgold rec pour l'arrêter.")
        Offers.login(run)
    end
    if player then fresh = nil end
    onPlace()
end
on.PLAYER_UNGHOST = onPlace
on.ZONE_CHANGED_NEW_AREA = arrive
on.GROUP_ROSTER_UPDATE = onGroup
on.UPDATE_INVENTORY_DURABILITY = onWear
on.PLAYER_EQUIPMENT_CHANGED = onWear
function on.PLAYER_LOGOUT() if run then mark() end end
on.LOOT_READY = readWindow
function on.LOOT_OPENED(_, fromItem)
    readWindow()
    if not (plain(fromItem) and window and window.open) then return end
    window.key = "bag"
    for _, wait in ipairs(pending) do if wait.window == window then wait.key = "bag" end end
end
function on.LOOT_CLOSED() if window then window.open, window.closed = false, GetTime() end end
on.CHAT_MSG_LOOT = onLoot
on.CHAT_MSG_MONEY = onMoneyLine
on.PLAYER_MONEY = onGold
on.BOSS_KILL = onBoss
function on.ENCOUNTER_END(id, name, _, _, success) if plain(success) == 1 then onBoss(id, name) end end
for name in pairs(on) do events:RegisterEvent(name) end
events:SetScript("OnEvent", function(_, name, ...) on[name](...) end)

-- What /murgold, the minimap button and the options page open. The window will take its place.
function ns.open()
    if run then
        say("farm en cours : " .. run.place .. ", " .. duration(elapsed()) .. ". Or via vendeur : " .. money(Run.totals(run).vendor) .. ".")
    end
    say("/murgold rec commence ou arrête un farm. /murgold gold montre l'or de la session.")
end

C_Timer.NewTicker(3, walk)

SLASH_MURGOLD1 = "/murgold"
SlashCmdList.MURGOLD = function(text)
    local word = strtrim(text):lower()
    if word == "rec" then Recorder.toggle() elseif word == "gold" then ns.Purse.report() else ns.open() end
end

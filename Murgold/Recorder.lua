-- The run in progress: start, stop, /reload, place, bosses, route, time per zone and group size. What it receives is in Loot.
local _, ns = ...
local Read, Sources, Prices, Run, Path, Loot, Wear, Offers = ns.Read, ns.Sources, ns.Prices, ns.Run, ns.Path, ns.Loot, ns.Wear, ns.Offers
local plain, say, duration, named, L = Read.plain, ns.Text.say, ns.Text.duration, ns.Text.place, ns.L
local Recorder = {}
ns.Recorder = Recorder

local PLACE_WAIT = 2 -- after a loading screen, until the game says if the player is a ghost

local run, player -- the run in progress of this character, and the character's GUID
local since, zone, size = 0, nil, 1 -- last time counted in run.seconds, and the map and group size it goes to
local pressed = -1
local left -- the farm had no loot when the character came out of its dungeon, maybe as a ghost
local down -- the character died and was not seen alive since
local fresh -- a real login whose farm was not looked for yet: the character may be hidden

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

-- Alone, the game says 0.
local function look() zone, size = plain(C_Map.GetBestMapForUnit("player")), math.max(1, plain(GetNumGroupMembers()) or 1) end

local function onGroup()
    if not run then return end
    mark()
    look()
end

local places, onPlace = 0, nil
-- A ghost that runs back to its corpse has not left the dungeon.
local function checkPlace()
    if not run then return end
    local kind, place, instance = Read.place()
    local inside = kind == "dungeon" and (not instance or not run.instance or instance == run.instance)
    if not inside and plain(UnitIsDeadOrGhost("player")) ~= false then return end
    if left and place == "" then return onPlace() end -- until the zone has its name
    if (left or kind ~= "dungeon" and #run.ev == 0) and place ~= "" then
        run.kind, run.place, run.instance, left = kind, place, instance, nil
        Run.changed(run) -- it may have loot already: the lists show where
    end
    Offers.place(run, inside, kind ~= "dungeon")
end
function onPlace()
    places = places + 1
    local mine = places
    -- Only the last loading screen counts: a timer from before it may run while the game does not yet say "ghost".
    C_Timer.After(PLACE_WAIT, function() if mine == places then checkPlace() end end)
end

-- The place follows the player until the first loot, or until it has a name, so Record can be pressed at the dungeon's door. Out of its dungeon, checkPlace changes it.
local function arrive()
    if not run then return end
    mark()
    look()
    local kind, place, instance = Read.place()
    left = kind ~= "dungeon" and (left or #run.ev == 0 and run.kind == "dungeon")
    if left then return onPlace() end
    if place == "" or #run.ev > 0 and (run.place ~= "" or kind ~= run.kind or instance ~= run.instance) then return end
    if instance ~= run.instance then run.offer = nil end
    run.kind, run.place, run.instance = kind, place, instance
    Run.changed(run)
end

local function onWear()
    if run then run.repair = run.repair + Wear.read() end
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
    -- Where the player is, also in a farm of the open world; the farm's own dungeon for a ghost outside.
    local kind, _, instance = Read.place()
    if kind == "dungeon" or run.kind == "dungeon" and plain(UnitIsDeadOrGhost("player")) then Offers.boss(run, instance or run.instance, id, plain(name)) end
end

local function read(item, farm) -- after an error the other items still get theirs
    local ok, there = xpcall(Prices.read, CallErrorHandler, item, farm)
    return there or not ok
end
local FEW = 3 -- items in one frame, when each price is computed
local function pass(farm, list, done)
    local missing, source = {}, Sources.of(farm)
    local step = source and source.estimate and FEW or #list
    local function part(first)
        for i = first, math.min(first + step - 1, #list) do if not read(list[i], farm) then missing[#missing + 1] = list[i] end end
        Run.changed(farm)
        if first + step <= #list then C_Timer.After(0, function() part(first + step) end) elseif done then done(missing) end
    end
    part(1)
end
-- The prices of the items that wanted(item) names. Those that the client has to fetch first are asked again a moment later.
local function price(farm, wanted)
    local list = {}
    for _, item in ipairs(farm.items) do if wanted(item) then list[#list + 1] = item end end
    pass(farm, list, function(missing)
        if #missing > 0 then C_Timer.After(5, function() pass(farm, missing) end) end
    end)
end
-- The farm in progress: who tells its prices now, and those that miss. After a login, and when the player chooses another addon.
local function refresh()
    Sources.settle(run)
    price(run, function(item) return not run.noAH and not item.ah and not item.unsellable end)
end
function Recorder.reprice() if run then xpcall(refresh, CallErrorHandler) end end

-- The game may hide the character's own GUID at a login inside a dungeon: asked again every 3 seconds, at each loading screen and at Record.
-- last: the character before a /reload, which does not change it.
local function resume(last)
    if player then return end
    player = plain(UnitGUID("player")) or last
    run = player and MurgoldDB.active[player]
    if not run then return end
    Run.mend(run, player, time())
    Recorder.reprice()
    since = GetTime()
    Loot.follow(run, elapsed)
    look()
    run.clock[#run.clock + 1], run.clock[#run.clock + 2] = math.floor(run.seconds), time()
    Wear.reset()
    onPlace() -- the check of the loading screen had no farm yet
end

local function status() say(L("farm in progress: %1, %2. /murgold rec to stop it.", named(run.place), duration(elapsed()))) end

-- After a loading screen, or as soon as the game shows the character.
local function appear(last)
    resume(last)
    arrive() -- first: a farm without loot takes the new place, and drops the offer of the old one
    if run and fresh then
        status()
        Offers.login(run, Read.place() ~= "dungeon")
    end
    if player then fresh = nil end
end

local function walk()
    down = down and plain(UnitIsDeadOrGhost("player"))
    if not player then appear() end
    if not run then return end
    mark() -- the time per zone is shown while the farm runs
    if run.place == "" and select(2, Read.place()) ~= "" then arrive() end -- the zone may get its name without an event
    local map = plain(C_Map.GetBestMapForUnit("player"))
    if map and map ~= zone then look() end -- the map may come later than the event of the zone
    local inside = plain(IsInInstance())
    if inside then Path.leave(run, elapsed()) end
    if inside ~= false or plain(UnitOnTaxi("player")) ~= false then return end
    local spot = map and C_Map.GetPlayerMapPosition(map, "player")
    if not spot then return end
    local x, y = spot:GetXY()
    x, y = plain(x), plain(y)
    if x and y then Path.add(run, elapsed(), map, x, y) end
end

function Recorder.start()
    if run then return end
    resume()
    if run then -- a farm the hidden GUID had kept out of sight
        fresh = nil
        return status()
    end
    if not player then return say(L("the game still hides your character. Try again in a few seconds.")) end
    local kind, place, instance = Read.place()
    run = Run.new(plain(GetUnitName("player", true)), player, time(), kind, place, instance, plain(UnitLevel("player")))
    MurgoldDB.active[player], fresh = run, nil -- nothing to look for any more
    since = GetTime()
    Loot.follow(run, elapsed)
    look()
    Wear.reset()
    walk()
    say(L("farm started, %1.", named(place)))
end

function Recorder.stop()
    if not run then return end
    pcall(mark) -- a wrong time in a damaged save only loses this part
    -- Ended and kept before anything else is asked from the game or another addon: an error there must not leave a farm that
    -- cannot be stopped, nor lose it.
    local done = run
    run, left, MurgoldDB.active[player] = nil, nil, nil
    done.stop = time()
    done.offer, done.away = nil, nil
    if #done.ev > 0 then
        local last = MurgoldDB.runs[#MurgoldDB.runs]
        done.id = (last and tonumber(last.id) or #MurgoldDB.runs) + 1
        MurgoldDB.runs[#MurgoldDB.runs + 1] = done
        Run.changed(done)
    end
    xpcall(Loot.follow, CallErrorHandler) -- of nothing
    local read, cost = pcall(Wear.read) -- a cost that could not be read at the last event; an error only loses this part
    if read then done.repair = done.repair + cost end
    if not done.id then return say(L("farm without loot, not kept.")) end
    Recorder.done = done -- for Result, that looks for it
    if done.kind == "dungeon" or not pcall(Path.pack, done) then done.path = nil end
    done.enchanter = Read.enchanter()
    Sources.settle(done)
    price(done, function() return true end)
    say(L("farm ended, %1, %2.", named(done.place), duration(done.seconds)))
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
function on.PLAYER_LOGIN() resume() end
function on.PLAYER_ENTERING_WORLD(login, reload)
    fresh = fresh or login
    appear(reload and MurgoldDB.last or nil)
    onPlace()
    down = down or plain(UnitIsDeadOrGhost("player"))
end
-- It may come again for the same death. A farm older than this count has none: half a count would mislead.
function on.PLAYER_DEAD()
    if run and run.deaths and not down then run.deaths = run.deaths + 1 end
    down = true
end
function on.PLAYER_ALIVE() down = down and plain(UnitIsDeadOrGhost("player")) end -- also sent when a corpse becomes a ghost
function on.PLAYER_UNGHOST()
    down = nil
    if run and #run.ev > 0 then left = nil end -- a ghost opens nothing: this came from the dungeon, by a roll
    onPlace()
end
on.ZONE_CHANGED_NEW_AREA = arrive
on.GROUP_ROSTER_UPDATE = onGroup
on.UPDATE_INVENTORY_DURABILITY = onWear
on.PLAYER_EQUIPMENT_CHANGED = onWear
function on.PLAYER_LOGOUT() if run then mark() end end
on.BOSS_KILL = onBoss
function on.ENCOUNTER_END(id, name, _, _, success) if plain(success) == 1 then onBoss(id, name) end end
for name in pairs(on) do events:RegisterEvent(name) end
events:SetScript("OnEvent", function(_, name, ...) on[name](...) end)

C_Timer.NewTicker(3, walk)

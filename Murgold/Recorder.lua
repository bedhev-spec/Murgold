-- The run in progress: start, stop, /reload, place, bosses, route, time per zone and group size. What it receives is in Loot.
local _, ns = ...
local Read, Run, Path, Loot, Used, Wear, Offers, Buffs, Ending = ns.Read, ns.Run, ns.Path, ns.Loot, ns.Used, ns.Wear, ns.Offers, ns.Buffs, ns.Ending
local plain, say, duration, named, L = Read.plain, ns.Text.say, ns.Text.duration, ns.Text.place, ns.L
local Recorder = {}
ns.Recorder = Recorder

local PLACE_WAIT = 2 -- after a loading screen, until the game says if the player is a ghost

local run, player -- the run in progress of this character, and the character's GUID
local since, zone, size = 0, nil, 1 -- last time counted in run.seconds, and the map and group size it goes to
local pressed, flipped = -1, -1
local left -- the farm had no loot when the character came out of its dungeon, maybe as a ghost
local down -- the character died and was not seen alive since
local fresh -- a real login whose farm was not looked for yet: the character may be hidden
local entered -- the first loading screen is over: nobody knows before it if this is a login

-- Adds the time since the last call to the run and to its zone. A pause adds nothing.
-- run.paused: true during a pause, else nil. The player sets it, or the next login; only the player ends it. Whatever comes meanwhile is not of the farm.
local function mark()
    local now = GetTime()
    if run.paused then return end -- goOn sets the time again
    run.seconds = run.seconds + now - since
    if zone then run.zones[zone] = (run.zones[zone] or 0) + now - since end
    run.party[size] = (run.party[size] or 0) + now - since
    since = now
end
local function elapsed() return run.paused and run.seconds or run.seconds + GetTime() - since end

-- The farm in progress and its seconds, for the bar.
function Recorder.current() return run, run and elapsed() end

-- Alone, the game says 0. While it hides the size, the last known one stays.
local function look() zone, size = plain(C_Map.GetBestMapForUnit("player")), math.max(1, plain(GetNumGroupMembers()) or size) end

local function onGroup()
    if run then mark() end
    look() -- without a farm too: the next one may start while the size is hidden
end

-- Does the farm belong here? In its own dungeon, or anywhere in the open world. The game may hide the id of a dungeon, or its name too.
local function home(kind, place, instance)
    if kind ~= run.kind or kind ~= "dungeon" then return kind == run.kind end
    if instance and run.instance then return instance == run.instance end
    return place == run.place or place == Read.UNNAMED or run.place == Read.UNNAMED
end

-- In its dungeon, or in a zone where it recorded: closer than home, for what offers to go on here. Without loot its place is not fixed yet.
function Recorder.there()
    if not run or #run.ev == 0 then return run ~= nil end
    local ok, kind, place, instance = pcall(Read.place)
    if not ok or not home(kind, place, instance) then return false end
    local known, map = pcall(C_Map.GetBestMapForUnit, "player")
    return kind == "dungeon" or place == run.place or known and run.zones[plain(map) or 0] ~= nil
end

-- The farm belongs here from now on. What is known of its dungeon stays when the game hides it for a moment.
local function settle(kind, place, instance)
    if kind == "dungeon" and home(kind, place, instance) then
        place, instance = place == Read.UNNAMED and run.place or place, instance or run.instance
    end
    run.kind, run.place, run.instance = kind, place, instance
    Run.changed(run) -- it may have loot already: the lists show where
end

-- Where the player is, for run.at. In the place of the farm it is the name that the farm has, also when the game hides it now.
local function here(kind, place, instance)
    if home(kind, place, instance) then place = run.place end
    return Run.here(kind, place)
end

local screen -- where the last loading screen led, until its look
local places, onPlace = 0, nil
-- run.at is where the player is, for the farm. It changes when they arrive somewhere, and only then a question about the place is asked.
-- A ghost outside has not left the dungeon.
local function checkPlace()
    local kind, place, instance = Read.place()
    screen = nil
    if not run then return end
    if Read.dungeon() == nil then return onPlace() end -- until the game tells the place
    if kind ~= "dungeon" and plain(UnitIsDeadOrGhost("player")) ~= false then return end
    local mine = home(kind, place, instance)
    if run.auto and #run.ev == 0 and not mine then return Recorder.stop() end -- nobody asked for it, and it has nothing: it must not go on elsewhere, nor wait
    if not run.paused then
        if left and place == "" then return onPlace() end -- until the zone has its name
        if (left or #run.ev == 0) and place ~= "" then
            settle(kind, place, instance)
            left = nil
        end
    end
    local at = here(kind, place, instance)
    mine = home(kind, place, instance)
    -- The question of a login gives way to the one about another dungeon, also when that one was asked before.
    if at == run.at and (mine or kind ~= "dungeon" or Offers.choice(run.offer) ~= "resume") then return end
    run.at = at
    -- As Entry without a farm: alone, and not when the player wants no question at an entrance.
    local ask = kind == "dungeon" and not (MurgoldDB.quiet and MurgoldDB.noAutoStart) and not Read.gamepad() and Read.alone()
    Offers.arrive(run, mine, ask)
end
function onPlace()
    places = places + 1
    local mine = places
    -- Only the last loading screen counts: a timer from before it may run while the game does not yet say "ghost".
    C_Timer.After(PLACE_WAIT, ns.guard(function() if mine == places then checkPlace() end end))
end

-- The place follows the player until the first loot, or until it has a name, so Record can be pressed at the dungeon's door. Out of its dungeon, checkPlace changes it.
local function arrive()
    if not run then return end
    mark()
    look()
    if run.paused or Read.dungeon() == nil then return end
    local kind, place, instance = Read.place()
    left = kind ~= "dungeon" and (left or #run.ev == 0 and run.kind == "dungeon")
    if left then return onPlace() end
    if place == "" or #run.ev > 0 and (run.place ~= "" or kind ~= run.kind or instance ~= run.instance) then return end
    settle(kind, place, instance)
end

local function onWear()
    local cost = Wear.read() -- without a farm too: a repair is compared with it
    if run and not run.paused then run.repair = run.repair + cost end
end

-- One kill can send both boss events. The same boss may die again in a new copy of the dungeon.
local function onBoss(id, name)
    id = plain(id)
    if not run or run.paused or not id then return end
    local t = math.floor(elapsed())
    for _, boss in ipairs(run.boss) do
        if boss.id == id and t - boss.t < 30 then return end
    end
    run.boss[#run.boss + 1] = { t = t, id = id, name = plain(name) }
    -- Where the player is, also in a farm of the open world; the farm's own dungeon for a ghost outside.
    local kind, place, instance = Read.place()
    if kind == "dungeon" or run.kind == "dungeon" and plain(UnitIsDeadOrGhost("player")) then
        local asks, final = Offers.boss(run, instance or run.instance, id, plain(name))
        if asks and kind == "dungeon" then run.at = here(kind, place, instance) end -- this place has asked
        if final then Ending.wait(id) end
    end
end

-- The farm in progress: who tells its prices now, and those that miss. After a login, and when the player chooses another addon.
local function refresh()
    local all = Loot.settle(run, 1)
    Loot.price(run, function(item) return not item.vendor or not run.noAH and (all or not item.ah and not item.unsellable) end)
end
function Recorder.reprice() if run then ns.try(refresh) end end

local function halt()
    Buffs.pause(run)
    run.paused, run.offer = true, nil
end

-- After a real login the farm waits for the player: at the logout the game does not say if it is only a /reload, and now they may be anywhere, for anything.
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
    if fresh then
        if not run.paused then halt() end
        Offers.login(run)
    elseif not run.paused and Offers.choice(run.offer) == "resume" then
        run.offer = nil -- asked by 1.3, where the farm recorded meanwhile
    end
    Loot.follow(run, elapsed)
    if not run.paused then
        pcall(Used.follow, run, elapsed)
        run.clock[#run.clock + 1], run.clock[#run.clock + 2] = math.floor(run.seconds), time()
    end
    look()
    Wear.reset(player)
    onPlace() -- the check of the loading screen had no farm yet
end

local function status()
    local place, long = named(run.place), duration(elapsed())
    say(run.paused and L("farm paused: %1, %2. /murgold pause to resume it.", place, long) or L("farm in progress: %1, %2. /murgold rec to stop it.", place, long))
end

-- After a loading screen, or as soon as the game shows the character.
local function appear(last)
    resume(last)
    arrive() -- first: a farm without loot takes the new place
    if run and fresh then status() end
    if player then fresh = nil end
end

-- Apart from walk, to end soon after the loot.
local function finish()
    if not run or run.paused then return end
    local told, over = pcall(Ending.due, run)
    if not told or not over then return end
    pressed = GetTime() -- the player may press Stop at the same moment: that must not start a new farm
    Recorder.stop()
end

local function walk()
    down = down and plain(UnitIsDeadOrGhost("player"))
    if not player and entered then appear() end
    if not run then return end
    mark() -- the time per zone is shown while the farm runs
    if run.paused then return end
    Buffs.look(run)
    if run.place == "" and select(2, Read.place()) ~= "" then arrive() end -- the zone may get its name without an event
    local map = plain(C_Map.GetBestMapForUnit("player"))
    if map and map ~= zone then look() end -- the map may come later than the event of the zone
    local inside = Read.inside()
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
    run.at = Run.here(kind, place)
    since = GetTime()
    Loot.follow(run, elapsed)
    pcall(Used.follow, run, elapsed)
    look()
    Wear.reset(player)
    walk()
    say(L("farm started, %1.", named(place)))
    return true
end

-- Without a click, at the entrance of a dungeon. The player may press Record at the same moment: that must not stop it.
function Recorder.auto()
    pressed = GetTime()
    if Recorder.start() then run.auto = true end -- not a farm that only came back
end

function Recorder.stop()
    if not run then return end
    pcall(mark) -- a wrong time in a damaged save only loses this part
    -- Ended and kept before anything else is asked from the game or another addon: an error there must not leave a farm that
    -- cannot be stopped, nor lose it.
    local done, paused = run, run.paused
    run, left, MurgoldDB.active[player] = nil, nil, nil
    done.stop = time()
    done.offer, done.at, done.paused, done.auto = nil, nil, nil, nil
    if #done.ev > 0 then
        local last = MurgoldDB.runs[#MurgoldDB.runs]
        done.id = (last and tonumber(last.id) or #MurgoldDB.runs) + 1
        MurgoldDB.runs[#MurgoldDB.runs + 1] = done
        Run.changed(done)
    end
    ns.try(Loot.follow) -- of nothing
    pcall(Used.follow)
    local read, cost = pcall(Wear.read) -- a cost that could not be read at the last event; an error only loses this part
    if read and not paused then done.repair = done.repair + cost end
    if not done.id then return say(L("farm without loot, not kept.")) end
    Recorder.done = done -- for Result, that looks for it
    Buffs.stop(done)
    if done.kind == "dungeon" or not pcall(Path.pack, done) then done.path = nil end
    done.enchanter = Read.enchanter()
    Loot.settle(done, 1)
    Loot.price(done, function() return true end)
    say(L("farm ended, %1, %2.", named(done.place), duration(done.seconds)))
end

-- Nothing counts from now on, but a roll that is open may still give its item, as after Stop.
function Recorder.pause()
    if not run or run.paused then return end
    local read, cost = pcall(Wear.read)
    if read then run.repair = run.repair + cost end
    mark()
    halt()
    run.auto = nil
    pcall(Used.follow)
    say(L("farm paused, %1.", named(run.place)))
end

-- For a click: is the player in a place that is not of the farm? nil when the game does not tell.
local function elsewhere()
    local dungeon = Read.dungeon()
    if dungeon == nil then return end
    if dungeon then return not home(Read.place()) end
    return run.kind == "dungeon"
end

-- Elsewhere it stays paused and asks: loot from another place would spoil the gold per hour of its own.
-- When the game does not tell the place it goes on: nothing may keep a pause from ending.
local function goOn()
    local ok, kind, place = pcall(Read.place)
    if not ok then kind = "world" end
    run.at = Run.here(kind, place)
    if #run.ev > 0 and elsewhere() then return Offers.elsewhere(run, kind == "dungeon") end -- without loot its place is not fixed yet
    run.paused, run.offer, since = nil, nil, GetTime()
    run.clock[#run.clock + 1], run.clock[#run.clock + 2] = math.floor(run.seconds), time()
    pcall(Wear.read) -- damage from the pause does not count
    ns.try(arrive) -- without loot it takes the place where it goes on
    ns.try(Loot.follow, run, elapsed) -- after it: an open window may give the first loot
    pcall(Used.follow, run, elapsed)
    ns.try(walk)
    say(L("farm resumed, %1.", named(run.place)))
end

-- The farm of another place ends, as by Stop farm, and the one of this dungeon starts.
function Recorder.replace()
    if not run then return end
    if Read.dungeon() == false then return say(L("go back into the dungeon first.")) end -- a ghost, or just left
    run.offer = nil
    if not run.paused and elsewhere() == false then return end -- it went on here meanwhile
    ns.try(Recorder.stop) -- it is over and kept before anything there can fail: the new one starts all the same
    Recorder.start()
end

-- For the dot and the macro. The second click of a double click does nothing.
function Recorder.flip()
    local now = GetTime()
    if now - flipped < .5 then return end
    flipped = now
    if not run then
        resume() -- a farm the hidden GUID had kept out of sight
        if run then
            fresh = nil
            return status()
        end
        return say(player and L("no farm in progress.") or L("the game still hides your character. Try again in a few seconds."))
    end
    if run.paused then goOn() else Recorder.pause() end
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
-- Not at PLAYER_LOGIN: Auctioneer has no price before this event.
function on.PLAYER_ENTERING_WORLD(login, reload)
    -- Nobody known: the game hid the character from the login to the logout, or Purse, that comes first, saw that the addon was off for a while.
    fresh, entered = fresh or login or reload and not MurgoldDB.last, true
    appear(reload and MurgoldDB.last or nil)
    onPlace()
    down = down or plain(UnitIsDeadOrGhost("player"))
    if not run then Wear.read() end -- for the small bar: an event may only come with the next damage
    local kind = Read.place() -- last: an error here must not keep the farm away
    if run and screen == "world" and kind == "dungeon" then run.at = "world" end -- out and in again before the look: too quick for a ghost
    screen = kind
end
-- It may come again for the same death. A farm older than this count has none: half a count would mislead.
function on.PLAYER_DEAD()
    if run and run.deaths and not run.paused and not down then run.deaths = run.deaths + 1 end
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
function on.PLAYER_EQUIPMENT_CHANGED(slot)
    Wear.forget(slot)
    onWear()
end
function on.PLAYER_LOGOUT()
    if not run or run.paused then return end
    mark()
    Buffs.look(run)
end
on.BOSS_KILL = onBoss
function on.ENCOUNTER_END(id, name, _, _, success, units)
    if plain(success) ~= 1 then return end
    onBoss(id, name)
    pcall(Ending.units, id, units)
end
for name in pairs(on) do events:RegisterEvent(name) end
events:SetScript("OnEvent", ns.guard(function(_, name, ...) on[name](...) end))

C_Timer.NewTicker(1, ns.guard(finish))
C_Timer.NewTicker(3, ns.guard(walk))

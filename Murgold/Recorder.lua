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

-- Adds the time since the last call to the run and to its zone. A pause adds nothing.
-- run.paused: true during a pause, else nil. Only the player sets and ends it. Whatever comes meanwhile is not of the farm.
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

-- Alone, the game says 0.
local function look() zone, size = plain(C_Map.GetBestMapForUnit("player")), math.max(1, plain(GetNumGroupMembers()) or 1) end

local function onGroup()
    if not run then return end
    mark()
    look()
end

-- Does the farm belong here? In its own dungeon, or anywhere in the open world. Without loot its place is not fixed yet: anywhere.
local function home(kind, instance)
    if #run.ev == 0 then return true end
    return kind == run.kind and (kind ~= "dungeon" or not instance or not run.instance or instance == run.instance)
end

-- Alone, once for each visit, unless the player wants no question at an entrance: as Entry without a farm.
local asked -- the dungeon the player is in, or ran out of as a ghost
local screen -- where the last loading screen led, until its look
local function enter(kind, place, instance)
    if kind ~= "dungeon" then
        if plain(UnitIsDeadOrGhost("player")) == false then asked = nil end
        return
    end
    local here = instance or place
    if here == asked then return end
    asked = here
    return not (MurgoldDB.quiet and MurgoldDB.noAutoStart) and not Read.gamepad() and Read.alone()
end

local places, onPlace = 0, nil
-- A ghost that runs back to its corpse has not left the dungeon.
local function checkPlace()
    local kind, place, instance = Read.place()
    local new = enter(kind, place, instance) -- without a farm too: it counts the visits
    screen = nil
    if not run then return end
    if run.paused then
        if kind ~= "dungeon" and plain(UnitIsDeadOrGhost("player")) ~= false then return end -- a ghost comes back to its question
        local fixed = home(kind, instance) and (#run.ev > 0 or kind ~= "dungeon" or kind == run.kind and instance == run.instance)
        if fixed or kind ~= "dungeon" and Offers.choice(run.offer) == "record" then run.offer = nil end -- its question has no sense any more
        if new and not fixed then Offers.elsewhere(run, true) end
        return
    end
    local inside = kind == "dungeon" and (not instance or not run.instance or instance == run.instance)
    if not inside and plain(UnitIsDeadOrGhost("player")) ~= false then return end
    if run.auto and #run.ev == 0 and not inside then -- nobody asked for it, and it has nothing: it must not go on elsewhere
        local known = plain(IsInInstance())
        if known == false or known and plain((select(2, GetInstanceInfo()))) ~= nil then return Recorder.stop() end
        return onPlace() -- the game does not tell the place: until it does
    end
    if left and place == "" then return onPlace() end -- until the zone has its name
    if (left or kind ~= "dungeon" and #run.ev == 0) and place ~= "" then
        run.kind, run.place, run.instance, left = kind, place, instance, nil
        Run.changed(run) -- it may have loot already: the lists show where
    end
    Offers.place(run, inside, kind ~= "dungeon")
    if new and not home(kind, instance) then Offers.elsewhere(run, true) end -- its loot would go to a farm of another place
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
    if run.paused then return end
    local kind, place, instance = Read.place()
    left = kind ~= "dungeon" and (left or #run.ev == 0 and run.kind == "dungeon")
    if left then return onPlace() end
    if place == "" or #run.ev > 0 and (run.place ~= "" or kind ~= run.kind or instance ~= run.instance) then return end
    if instance ~= run.instance then run.offer = nil end
    run.kind, run.place, run.instance = kind, place, instance
    Run.changed(run)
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
    local kind, _, instance = Read.place()
    if kind == "dungeon" or run.kind == "dungeon" and plain(UnitIsDeadOrGhost("player")) then
        if Offers.boss(run, instance or run.instance, id, plain(name)) then Ending.wait(id) end
    end
end

-- The farm in progress: who tells its prices now, and those that miss. After a login, and when the player chooses another addon.
local function refresh()
    local all = Loot.settle(run, 1)
    Loot.price(run, function(item) return not item.vendor or not run.noAH and (all or not item.ah and not item.unsellable) end)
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
    if not run.paused then
        Loot.follow(run, elapsed)
        pcall(Used.follow, run, elapsed)
    end
    look()
    run.clock[#run.clock + 1], run.clock[#run.clock + 2] = math.floor(run.seconds), time()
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
    arrive() -- first: a farm without loot takes the new place, and drops the offer of the old one
    if run and fresh then
        status()
        if not run.paused then Offers.login(run, Read.place() ~= "dungeon" or not Ending.asked(run)) end
    end
    if player then fresh = nil end
end

local function walk()
    down = down and plain(UnitIsDeadOrGhost("player"))
    if not player then appear() end
    if not run then return end
    mark() -- the time per zone is shown while the farm runs
    if run.paused then return end
    local told, over = pcall(Ending.due, run)
    if told and over then
        pressed = GetTime() -- the player may press Stop at the same moment: that must not start a new farm
        return Recorder.stop()
    end
    Buffs.look(run)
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
    done.offer, done.away, done.paused, done.auto = nil, nil, nil, nil
    if #done.ev > 0 then
        local last = MurgoldDB.runs[#MurgoldDB.runs]
        done.id = (last and tonumber(last.id) or #MurgoldDB.runs) + 1
        MurgoldDB.runs[#MurgoldDB.runs + 1] = done
        Run.changed(done)
    end
    xpcall(Loot.follow, CallErrorHandler) -- of nothing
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
    Buffs.pause(run)
    run.paused, run.offer, run.auto = true, nil, nil
    xpcall(Loot.follow, CallErrorHandler) -- of nothing
    pcall(Used.follow)
    say(L("farm paused, %1.", named(run.place)))
end

-- Elsewhere it stays paused and asks: loot from another place would spoil the gold per hour of its own.
-- When the game does not tell the place it goes on: nothing may keep a pause from ending.
local function goOn()
    local ok, kind, _, instance = pcall(Read.place)
    local known, inside = pcall(IsInInstance)
    inside = known and plain(inside)
    if not known then inside = nil end
    if not ok then kind, instance = "world", nil end -- counts only when the game says that it is outside
    local told = inside == false or ok and inside and plain((select(2, GetInstanceInfo()))) ~= nil
    if told and not home(kind, instance) then return Offers.elsewhere(run, kind == "dungeon") end
    run.paused, run.offer, run.away, since = nil, nil, nil, GetTime()
    run.clock[#run.clock + 1], run.clock[#run.clock + 2] = math.floor(run.seconds), time()
    pcall(Wear.read) -- damage from the pause does not count
    xpcall(Loot.follow, CallErrorHandler, run, elapsed)
    pcall(Used.follow, run, elapsed)
    xpcall(arrive, CallErrorHandler) -- without loot it takes the place where it goes on
    xpcall(Loot.look, CallErrorHandler) -- after it: this may be the first loot
    xpcall(walk, CallErrorHandler)
    say(L("farm resumed, %1.", named(run.place)))
end

-- The farm of another place ends, as by Stop farm, and the one of this dungeon starts.
function Recorder.replace()
    if not run then return end
    local told, kind, _, instance = pcall(Read.place)
    if told and kind ~= "dungeon" and plain(IsInInstance()) == false then -- just left, or a ghost, that comes back to its question
        if plain(UnitIsDeadOrGhost("player")) == false then run.offer = nil end
        return
    end
    run.offer = nil
    if told and not run.paused and home(kind, instance) then return end -- it went on here meanwhile
    xpcall(Recorder.stop, CallErrorHandler) -- it is over and kept before anything there can fail: the new one starts all the same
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
    fresh = fresh or login
    appear(reload and MurgoldDB.last or nil)
    onPlace()
    down = down or plain(UnitIsDeadOrGhost("player"))
    if not run then Wear.read() end -- for the small bar: an event may only come with the next damage
    -- Last: an error here must not keep the farm away. A login is not an entrance; out and in again before the look is one.
    local kind, place, instance = Read.place()
    if login or reload then enter(kind, place, instance) elseif screen == "world" and kind == "dungeon" then asked = nil end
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
events:SetScript("OnEvent", function(_, name, ...) on[name](...) end)

C_Timer.NewTicker(3, walk)

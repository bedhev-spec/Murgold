-- The pause of a farm: what counts, where it goes on, the dot of the bar. Loot during a pause is in murgold_spec. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world, chat = T.C, T.same, T.has, T.world, T.chat
local slots, source = 1, "Creature-0-4621-209-76516-8127-00001" -- a loot window without anything to read
function GetNumLootItems() return slots end
function GetLootSourceInfo() return source, 1 end
function GetLootSlotType() return 0 end
function GetLootSlotInfo() end
function IsFishingLoot() return false end
Enum.LootSlotType = { None = 0, Item = 1, Money = 2 }
local buffs = {}
C_UnitAuras = { GetBuffDataByIndex = function(_, i) return buffs[i] end }
C_MountJournal = { GetMountFromSpell = function() end }

local ns
local function run() return (ns.Recorder.current()) end
local function seconds() return math.floor(select(2, ns.Recorder.current())) end
local function fresh(...) MurgoldDB, world.dead, world.group, world.gear = { v = 1 }, nil, nil, nil; world.kind, world.name, world.id, world.zone = "none", "Kalimdor", 1, "Tanaris"; T.load(true); ns = T.ns(); C.wait(5) end
local function go(kind, name, id, zone) world.kind, world.name, world.id, world.zone = kind, name, id, zone or world.zone; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(2); C.wait(1) end -- the second one: a question counts a click half a second after it came
local function zul() go("party", "Zul'Farrak", 209) end
local function out(zone) go("none", "Kalimdor", 1, zone) end
local function coin() C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or") end
local function macro() C.wait(1); SlashCmdList.MURGOLD("pause"); C.wait(.5); C.wait(.5) end
local function start() C.wait(2); SlashCmdList.MURGOLD("rec"); C.wait(1); return run() end
local function fight() C.fire("PLAYER_REGEN_DISABLED"); C.wait(1) end
local function loot() C.fire("LOOT_READY"); C.wait(1) end
local function reload(login) C.fire("PLAYER_LOGOUT"); T.load(login or false); ns = T.ns(); C.wait(2); C.wait(1) end
local function dot() -- the round button of the farm bar
    local found
    C.each(function(w) if w.kind == "Button" and w.w == 28 and w.h == 28 and w:IsVisible() and w.about then found = w end end)
    return found
end
local function click() local b = C.box(dot()); C.click(b[1] + 14, b[2] + 14) end
local AWAY = "Ce farm ne reprend qu'ici%.\nL'arrêter, ou le garder en pause jusqu'à ton retour %?"
local function ENTER(place) return "Ton farm de " .. place .. " est en pause%.\nL'arrêter et enregistrer ce donjon %?" end
local SECRET_ = {}; C.hidden[SECRET_] = true
local STAY, RECORD = "Rester en pause", "Enregistrer le donjon"
local LEFT = "Tu es sorti du donjon%.\nArrêter le farm, ou le mettre en pause %?"

-- Nothing counts: time, zones, group, coin, bosses, deaths, wear. The clock knows when it went on
fresh(); world.gear = { [5] = { T.link(20, "Plastron"), 90, 100 } }
C_TooltipInfo.GetInventoryItem = function() return { repairCost = (100 - world.gear[5][2]) * 10 } end
local one = start(); coin(); C.wait(59); local at, events = seconds(), #one.ev; macro(); at = at + 1; same(one.paused, true); same(seconds(), at)
world.group = 5; C.fire("GROUP_ROSTER_UPDATE"); coin(); C.fire("BOSS_KILL", 600, "Ukorz"); C.fire("PLAYER_DEAD"); world.gear[5][2] = 50; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(600)
same(seconds(), at); same(math.floor(one.seconds), at); same(#one.ev, events); same(#one.boss, 0); same(one.deaths, 0); same(one.repair, 0); same(one.party[5], nil)
local zones = 0; for _, t in pairs(one.zones) do zones = zones + t end; same(math.floor(zones), at)
world.gear[5][2] = 45; macro(); same(one.paused, nil); same(one.repair, 0, "damage from the pause"); same(one.clock[#one.clock - 1], at); same(one.clock[#one.clock], time() - 1, "when it went on")
C.wait(60); same(seconds(), at + 61); coin(); same(#one.ev, events + 4); C.fire("PLAYER_UNGHOST"); C.fire("PLAYER_DEAD"); same(one.deaths, 1); world.gear[5][2] = 40; C.fire("UPDATE_INVENTORY_DURABILITY"); same(one.repair, 50); same(math.floor(one.party[5]), 61)
assert(table.concat(chat, "|"):find("farm en pause, Tanaris") and table.concat(chat, "|"):find("farm repris, Tanaris"))
-- Damage just before the pause is of the farm
world.gear[5][2] = 30; macro(); same(one.repair, 150)

-- The game hides the size of the group: the last known one stays. Already at the start: the farm starts all the same, as alone
fresh(); world.group = 5; one = start(); C.wait(60); world.group = SECRET_; C.fire("GROUP_ROSTER_UPDATE"); C.wait(60); same(one.party[1], nil); assert(one.party[5] > 110); world.group = 2; C.fire("GROUP_ROSTER_UPDATE"); C.wait(60); assert(one.party[2] > 50)
fresh(); world.group = 5; start(); C.wait(5); ns.Recorder.stop(); world.group = nil; C.fire("GROUP_ROSTER_UPDATE"); world.group = SECRET_; one = start(); C.wait(60); assert(one.party[1] > 50, "the group has ended between two farms"); same(one.party[5], nil)
fresh(); world.group = SECRET_; one = start(); assert(one, "it starts"); C.wait(60); assert(one.party[1] > 50); world.group = 5; C.fire("GROUP_ROSTER_UPDATE"); C.wait(60); assert(one.party[5] > 50)

-- Buffs: a pause is not in what they covered
fresh(); buffs = { { spellId = 1459, duration = 0, expirationTime = 0 } }; one = start(); coin(); C.wait(60); macro(); local covered, had = one.looked, one.buffs[1].t; assert(covered >= 60 and covered <= 62); C.wait(600); same(one.looked, covered); macro(); C.wait(60)
assert(one.looked - covered <= 62 and one.buffs[1].t - had <= 62, "the pause was counted: " .. one.looked); buffs = {}

-- The sessions show the farm from its start to its end, the pause in it
fresh(); one = start(); coin(); C.wait(100); macro(); C.wait(1000); macro(); C.wait(100); local farms = ns.Sessions.farms(ns.Purse.current()); same(#farms, 1); local length = farms[1].to - farms[1].from; assert(length > 1190 and length < 1215, length)
-- A /reload or a login in a pause does not make it longer
fresh(); one = start(); coin(); C.wait(100); macro(); for _ = 1, 2 do C.wait(1000); reload() end; farms = ns.Sessions.farms(ns.Purse.current()); same(#farms, 1); length = farms[1].to - farms[1].from; assert(length > 90 and length < 115, length)
-- Left paused through two logins, then stopped: only the session in which it was recorded has it, also for the search. One that goes on after the login counts as a whole
local function since() local count, gold, long = ns.Sessions.farming(); return count .. " " .. gold .. " " .. math.floor(long / 10) end
local function with(name) local list = {}; for i, of in ipairs(ns.Sessions.list()) do list[i] = #ns.Sessions.farms(of) end; return table.concat(list, " ") .. ", " .. #ns.Finder.sessions(ns.Sessions.list(), name) end
-- The one in the middle has some gold: without any it is not kept
for _, case in ipairs({ { false, 5 }, { true, 5 }, { false }, { true } }) do
    local resumed, gold = case[1], case[2]; local middle = gold and "0 " or ""
    fresh(); start(); coin(); C.wait(600); macro(); C.wait(700); reload(true); if gold then T.change(gold) end; C.wait(700); reload(true); C.wait(700)
    same(with("tanaris"), "0 " .. middle .. "1, 1", "paused"); if resumed then macro(); C.wait(100); macro() end
    start(); same(run(), nil); same(since(), resumed and "1 10000 70" or "0 0 0"); same(#ns.Sessions.farmed(), resumed and 1 or 0); same(with("tanaris"), (resumed and "1 " or "0 ") .. middle .. (resumed and "1, 2" or "1, 1"), "stopped")
end

-- A dungeon farm goes on in its dungeon only. Outside, a click asks; "keep" closes the question
fresh(); zul(); one = start(); coin(); C.wait(10); macro(); out(); assert(not has(LEFT), "no question at the door"); assert(one.paused)
fight(); loot(); assert(one.paused, "a fight outside"); macro(); assert(one.paused and has(AWAY) and has(STAY) and not has(RECORD)); C.press(STAY); assert(one.paused and not has(AWAY)); same(one.offer, nil)
macro(); assert(has(AWAY)); go("party", "Uldaman", 70); assert(has(ENTER("Zul'Farrak")) and not has(AWAY), "another dungeon"); fight(); macro(); assert(one.paused and has(ENTER("Zul'Farrak"))); zul(); assert(not has(AWAY), "back: nothing to ask"); assert(one.paused); macro(); same(one.paused, nil)
-- Only the player ends a pause: no fight and no loot window does, there either
C.wait(5); macro(); at = seconds(); events = #one.ev; fight(); assert(one.paused, "fight"); loot(); C.fire("LOOT_OPENED", true, false); C.wait(5); assert(one.paused, "loot"); same(seconds(), at); same(#one.ev, events); macro(); same(one.paused, nil)
-- Left without a pause: the question pauses, and back inside the farm goes on at a click
out(); assert(has(LEFT) and not has("Continuer")); C.press("Pause"); assert(one.paused and not has(LEFT)); at = seconds(); C.wait(60); same(seconds(), at); zul(); fight(); assert(one.paused and not has(LEFT)); macro(); same(one.paused, nil); same(one.away, nil)
out(); assert(has(LEFT), "asked again the next time"); same(one.place, "Zul'Farrak")
-- A click in the first half second of the question was for what was there before: nothing ends. So each time it comes
for i = 1, 2 do
    macro(); zul(); macro(); same(one.paused, nil); world.kind, world.name, world.id = "none", "Kalimdor", 1; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(2); assert(has(LEFT), i)
    C.press("Stop farm"); assert(run() == one, "at once"); C.wait(.4); C.press("Stop farm"); assert(run() == one and has(LEFT), "after .4")
    if i == 1 then C.wait(.2); C.press("Pause"); assert(one.paused and not has(LEFT), "after .6") end
end
C.wait(.2); C.press("Stop farm"); same(run(), nil, "after .6"); same(#MurgoldDB.runs, 1); fresh(); zul(); one = start(); coin(); C.wait(5); out()
-- Stop from the question
C.press("Pause"); macro(); assert(has(AWAY)); C.press("Stop farm"); same(run(), nil); same(#MurgoldDB.runs, 1); for _, key in ipairs({ "paused", "offer", "away" }) do same(MurgoldDB.runs[1][key], nil, key) end

-- The open world: a click anywhere in it, and nothing else
fresh(); one = start(); coin(); C.wait(9); macro(); world.zone = "Un'Goro"; C.fire("ZONE_CHANGED_NEW_AREA"); fight(); loot(); assert(one.paused, "another zone"); zul(); C.press(STAY); macro(); assert(one.paused and has(ENTER("Tanaris"))); C.press(STAY); out("Tanaris"); fight(); loot(); assert(one.paused, "the zone of the pause"); macro(); same(one.paused, nil)
macro(); world.zone = "Un'Goro"; C.fire("ZONE_CHANGED_NEW_AREA"); macro(); same(one.paused, nil); same(one.place, "Tanaris")
-- Without loot its place is not fixed: it takes the one where it goes on
fresh(); one = start(); C.wait(5); macro(); zul(); same(one.place, "Tanaris"); assert(has(ENTER("Tanaris")), "it asks too"); fight(); assert(one.paused); macro(); same(one.paused, nil); same(one.place, "Zul'Farrak"); same(one.kind, "dungeon")

local BACK = "Ton farm précédent est toujours en pause%.\nLe garder ou l'arrêter %?"
-- Into a dungeon with a paused farm: asked once for each visit. "Record" ends that farm, as Stop does, and starts the one of the dungeon
local function paused() fresh(); one = start(); coin(); C.wait(20); macro(); at = seconds() end
local function asks(place) return has(ENTER(place or "Tanaris")) and has(RECORD) and has(STAY) and not has("Continuer") end
paused(); zul(); assert(asks()); assert(has("Stop") and not has("Stop farm"), "only the one of the bar")
C.press(RECORD); local new = run(); assert(new ~= one and not new.paused); same(new.place, "Zul'Farrak"); same(new.kind, "dungeon"); same(new.instance, 209); same(#new.ev, 0); same(#MurgoldDB.runs, 1); same(MurgoldDB.runs[1], one); same(math.floor(one.seconds), at); same(one.place, "Tanaris"); for _, key in ipairs({ "paused", "offer", "away" }) do same(one[key], nil, key) end
C.wait(3); assert(not has(ENTER(".*")) and not has("En pause")); coin(); same(#new.ev, 4); same(#one.ev, 4); out(); assert(has(LEFT) and has("Pause") and not has(RECORD), "the other questions keep their buttons")
paused(); zul(); C.press(STAY); assert(one.paused and run() == one and not has(ENTER(".*"))); go("party", "Zul'Farrak", 209); assert(not has(ENTER(".*")), "another loading screen inside"); reload(); assert(run().paused and not has(ENTER(".*")), "a /reload inside"); reload(true); assert(asks() and not has(BACK), "a login inside asks about that dungeon again"); C.press(STAY); go("party", "Zul'Farrak", 209); assert(not has(ENTER(".*")), "once"); out(); zul(); assert(asks(), "the next visit")
out(); assert(run().paused and not has(ENTER(".*")), "out again without an answer"); zul(); assert(asks()); go("party", "Uldaman", 70); assert(asks()); reload(); assert(asks(), "not answered: it stays through a /reload"); C.press(RECORD); same(run().place, "Uldaman")
-- A ghost that runs back in is not a new visit
paused(); zul(); C.press(STAY); world.dead = true; out(); zul(); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(3); assert(not has(ENTER(".*")), "ghost")
-- One that died before its answer finds the question again
paused(); zul(); assert(asks()); world.dead = true; out(); zul(); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(3); assert(asks(), "ghost, not answered")
-- Out and in again, quicker than the look at the place
paused(); zul(); C.press(STAY); world.kind, world.name, world.id = "none", "Kalimdor", 1; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(1); zul(); assert(asks(), "a quick new visit")
-- A dungeon farm that leaves another dungeon: the question about that one goes
fresh(); zul(); one = start(); coin(); C.wait(5); macro(); out(); go("party", "Uldaman", 70); assert(asks("Zul'Farrak")); out(); assert(one.paused and not has(ENTER(".*")))
-- Its own dungeon asks nothing, with or without loot; nor a farm that records
fresh(); zul(); one = start(); C.wait(5); macro(); out(); zul(); assert(one.paused and not has(ENTER(".*")), "without loot"); macro(); same(one.paused, nil)
fresh(); zul(); one = start(); coin(); C.wait(5); macro(); out(); zul(); assert(one.paused and not has(ENTER(".*"))); macro(); same(one.paused, nil); go("party", "Uldaman", 70); assert(not has(ENTER(".*")) and has("Ton farm de Zul'Farrak est toujours en cours%.\nL'arrêter et enregistrer ce donjon %?")); zul(); same(one.offer, nil, "straight back")
fresh(); one = start(); coin(); C.wait(5); zul(); assert(not one.paused and not has(ENTER(".*")))
-- Visits without a farm count too
fresh(); zul(); start(); coin(); start(); same(run(), nil); out(); one = start(); coin(); C.wait(5); macro(); zul(); assert(asks())
fresh(); start(); coin(); zul(); start(); same(run(), nil, "stopped inside"); out(); one = start(); coin(); C.wait(5); macro(); zul(); assert(asks(), "left without a farm")
-- With a gamepad it does not ask by itself
paused(); ns.Read.gamepad = function() return true end; zul(); assert(not has(ENTER(".*"))); macro(); assert(asks())
paused(); zul(); world.dead = true; out(); C.press(RECORD); assert(run() == one and asks(), "a ghost outside keeps the question of a paused farm"); world.dead = nil
-- Pressed for a farm that goes on already in its own dungeon: nothing ends
fresh(); zul(); one = start(); coin(); ns.Recorder.replace(); assert(run() == one); same(#MurgoldDB.runs, 0)

-- A farm that records enters a dungeon that is not its own: asked too, once for each visit. Without an answer it goes on
local function going(place) return has("Ton farm de " .. (place or "Tanaris") .. " est toujours en cours%.\nL'arrêter et enregistrer ce donjon %?") and has(RECORD) and has("Continuer") and not has(STAY) end
local function world_farm() fresh(); one = start(); coin(); C.wait(5) end
world_farm(); zul(); assert(going()); same(one.paused, nil); at = seconds(); coin(); C.wait(10); same(seconds(), at + 10); same(#one.ev, 8); C.press(RECORD); same(#MurgoldDB.runs, 1); assert(MurgoldDB.runs[1] == one); same(run().place, "Zul'Farrak"); same(run().kind, "dungeon"); coin(); same(#run().ev, 4); assert(not has(RECORD))
world_farm(); zul(); C.press("Continuer"); assert(run() == one and not has(RECORD)); C.wait(60); reload(); assert(not has(RECORD), "once"); out(); assert(not has(LEFT) and not has(RECORD)); zul(); assert(going(), "the next visit")
reload(); assert(going(), "it stays through a reload"); out(); same(run().offer, nil, "outside it has no sense any more"); one = run(); zul(); macro(); assert(one.paused and not has(RECORD), "paused instead"); macro(); assert(asks(), "and then it cannot go on here")
world_farm(); zul(); world.dead = true; out(); C.press(RECORD); assert(run() == one and going(), "a ghost outside"); assert(chat[#chat]:find("retourne d'abord dans le donjon"), chat[#chat]); zul(); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(3); assert(going()); C.press(RECORD); assert(MurgoldDB.runs[1] == one and run().place == "Zul'Farrak")
-- Paused, and resumed by the ghost outside: inside again it is a new question
paused(); zul(); C.press(STAY); world.dead = true; out(); macro(); same(one.paused, nil); zul(); assert(going()); world.dead = nil
-- A click on the dot before the question comes is the question of that visit
paused(); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(.6); SlashCmdList.MURGOLD("pause"); C.wait(.05); C.wait(.55); assert(asks()); C.press(STAY); C.wait(5); assert(one.paused and not has(RECORD), "asked twice")
-- Out of its dungeon at a login: one question, not two
fresh(); zul(); one = start(); coin(); C.wait(5); C.fire("PLAYER_LOGOUT"); world.kind, world.name, world.id = "none", "Kalimdor", 1; T.load(true); ns = T.ns(); C.wait(1); C.wait(5); assert(has("Ton farm précédent est toujours en pause%.\nLe garder ou l'arrêter %?") and not has(LEFT)); C.press(STAY); C.wait(5); assert(not has(LEFT)); zul(); macro(); same(ns.Recorder.current().paused, nil); out(); assert(has(LEFT), "the next time it leaves")
-- A boss of the other dungeon does not take the question of the way out away
fresh(); zul(); one = start(); coin(); C.wait(5); out(); go("party", "Uldaman", 70); C.fire("BOSS_KILL", 554, "Boss"); C.wait(1); out(); assert(has(LEFT), "after a boss")
-- Without loot, and the game names the dungeon a little late: it takes that place, and nothing is asked
fresh(); one = start(); C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(.5); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; C.wait(3); assert(not has(RECORD), "named late"); same(one.place, "Zul'Farrak"); same(one.kind, "dungeon"); same(one.instance, 209)
-- Without loot it only takes the new place; in a group, or with the questions off, nobody asks
fresh(); one = start(); zul(); assert(not has(RECORD)); same(one.place, "Zul'Farrak")
for _, set in ipairs({ function() world.group = 5 end, function() MurgoldDB.quiet = true end }) do world_farm(); set(); zul(); assert(run() == one and not has(RECORD)) end; world.group = nil
-- From one dungeon into another and out again: each place asks what it asks, once
fresh(); zul(); one = start(); coin(); C.wait(5); out(); assert(has(LEFT)); go("party", "Uldaman", 70); assert(going("Zul'Farrak")); out(); assert(has(LEFT)); go("party", "Uldaman", 70); C.press("Continuer"); out(); assert(has(LEFT) and not has(RECORD)); out(); go("party", "Uldaman", 70); zul(); assert(not has(RECORD), "in its own again"); same(one.offer, nil)
-- A boss that dies while its ghost runs back keeps its question inside
fresh(); zul(); one = start(); coin(); world.dead = true; out(); C.fire("BOSS_KILL", 600, "Ukorz"); C.wait(1); local boss = one.offer; assert(boss); zul(); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(3); same(one.offer, boss)
-- What it was asked is saved with it: a /reload before the look, or of a ghost, neither loses a question nor asks it again
local function reach(kind, name, id) world.kind, world.name, world.id = kind, name, id; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(.5); reload() end
world_farm(); reach("party", "Zul'Farrak", 209); one = run(); assert(going(), "reload before the look"); C.press("Continuer"); world.dead = true; out(); reload(); zul(); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(3); assert(run() and not has(RECORD), "a ghost that reloads")
fresh(); zul(); start(); coin(); C.wait(5); reach("none", "Kalimdor", 1); assert(has(LEFT), "left, and a reload before the look"); reload(); assert(has(LEFT))
-- A login is no arrival: not of a ghost, that comes back to what was answered, and in a dungeon the question of the place still comes
world_farm(); zul(); C.press("Continuer"); world.dead = true; out(); reload(true); assert(has(BACK)); zul(); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(3); assert(run().paused and asks(), "a ghost that logs in, and has not answered")
world_farm(); zul(); C.press("Continuer"); world.dead = true; out(); reload(true); C.press("Reprendre"); same(run().paused, nil); zul(); assert(going(), "it went on outside: the way in asks, as after any pause"); world.dead = nil
world_farm(); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(.5); reload(true); assert(asks(), "a login before the look: the farm is paused")
-- The id of the dungeon is hidden now and then: still the same place
world_farm(); zul(); C.press("Continuer"); C.hidden[209] = true; reload(); assert(not has(RECORD), "hidden id"); C.hidden[209] = nil; reload(); assert(not has(RECORD), "and shown again")
fresh(); zul(); start(); coin(); C.fire("BOSS_KILL", 600, "Ukorz"); C.wait(1); boss = run().offer; assert(boss); C.hidden[209] = true; reload(); same(run().offer, boss, "a boss, hidden id"); C.hidden[209] = nil
fresh(); zul(); start(); coin(); C.wait(5); reach("none", "Kalimdor", 1); one = run()
-- A save of 1.2: outside, it was asked already
MurgoldDB.active["Player-1"].at, MurgoldDB.active["Player-1"].away, MurgoldDB.active["Player-1"].offer = nil, true, nil; reload(); assert(not has(LEFT)); same(run().away, nil); run().at = {}; reload(); assert(has(LEFT), "damaged: as at home")
-- In a group, or when the questions at an entrance are off: a click on the dot still offers it
for _, set in ipairs({ function() world.group = 5 end, function() MurgoldDB.quiet = true end }) do paused(); set(); zul(); assert(not has(ENTER(".*"))); macro(); assert(asks()); C.press(RECORD); same(run().place, "Zul'Farrak") end
-- The button pressed when the player is already out: nothing ends
paused(); zul(); world.kind, world.name, world.id = "none", "Kalimdor", 1; C.fire("PLAYER_ENTERING_WORLD", false, false); C.press(RECORD); assert(run() == one and one.paused); C.wait(3); assert(not has(ENTER(".*"))); same(#MurgoldDB.runs, 0)
-- A paused farm without loot is not kept, and the new one starts
fresh(); one = start(); C.wait(5); macro(); zul(); C.press(RECORD); assert(run() ~= one); same(run().place, "Zul'Farrak"); same(#MurgoldDB.runs, 0)

-- It stays through a /reload and a login, that asks nothing. What is damaged goes
fresh(); one = start(); coin(); C.wait(20); macro(); at = seconds(); for _, login in ipairs({ false, true }) do reload(login); one = run(); assert(one.paused and has("En pause") and not has("Continuer"), "login"); C.wait(60); same(seconds(), at); coin(); same(#one.ev, 4) end
assert(table.concat(chat, "|"):find("farm en pause : Tanaris, .- /murgold pause pour le reprendre")); macro(); C.wait(10); same(seconds(), at + 11); coin(); same(#one.ev, 8)
one.paused = "Tanaris"; reload(); same(run().paused, true, "a test version kept the place"); one = run(); one.paused = false; reload(); same(run().paused, nil)
-- Stop while paused keeps the farm, and the next one records
macro(); at = seconds(); C.wait(100); C.press("Stop"); same(#MurgoldDB.runs, 1); same(math.floor(MurgoldDB.runs[1].seconds), at); same(MurgoldDB.runs[1].paused, nil); one = start(); coin(); same(#one.ev, 4); same(one.paused, nil)
-- Damage from the pause is not added at Stop either
fresh(); world.gear = { [5] = { T.link(20, "Plastron"), 90, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); one = start(); coin(); C.wait(5); macro(); world.gear[5][2] = 20; C.press("Stop"); same(MurgoldDB.runs[1].repair, 0); world.gear = nil
-- A login away from the dungeon of a paused farm asks nothing
fresh(); zul(); one = start(); coin(); C.wait(5); macro(); world.kind, world.name, world.id = "none", "Kalimdor", 1; reload(true); assert(run().paused and not has("Continuer") and not has(LEFT)); assert(has(BACK) and has(STAY) and not has("Reprendre")); C.press(STAY); same(run().offer, nil)
-- Paused in its first second: the button of the bar stops it
fresh(); SlashCmdList.MURGOLD("rec"); SlashCmdList.MURGOLD("pause"); C.wait(5); assert(run().paused); C.press("Stop"); same(run(), nil); C.wait(2); start()
-- Without a farm the command says so
C.wait(2); SlashCmdList.MURGOLD("rec"); macro(); assert(chat[#chat]:find("aucun farm en cours")); same(run(), nil)

-- The game refuses an answer at the pause: the farm can still be stopped, and is kept
for _, name in ipairs({ "GetMoney", "GetInstanceInfo", "GetInventoryItemDurability" }) do
    for _, second in ipairs({ false, true }) do
        fresh(); start(); coin(); C.wait(5); if second then macro() end
        C.expects = true; local was = _G[name]; _G[name] = function() error("refused by the game") end; pcall(macro); _G[name] = was; C.expects = nil
        C.wait(5); C.press("Stop"); same(run(), nil, name); same(#MurgoldDB.runs, 1, name)
    end
end

-- Nothing keeps a pause from ending, nor the farm of the dungeon from starting: each answer that the game or an addon refuses or hides
local SECRET = {}; C.hidden[SECRET] = true
local HOMES = { { _G, "GetInstanceInfo" }, { _G, "IsInInstance" }, { _G, "GetRealZoneText" }, { _G, "GetMoney" }, { _G, "GetNumLootItems" }, { _G, "GetInventoryItemDurability" }, { _G, "GetInventoryItemLink" }, { _G, "GetNumGroupMembers" }, { _G, "UnitIsDeadOrGhost" }, { _G, "UnitOnTaxi" }, { _G, "InCombatLockdown" },
    { C_Map, "GetBestMapForUnit" }, { C_Map, "GetPlayerMapPosition" }, { C_SpellBook, "IsSpellKnown" }, { C_UnitAuras, "GetBuffDataByIndex" }, { "Wear", "read" }, { "Loot", "settle" }, { "Loot", "price" }, { "Buffs", "stop" }, { "Buffs", "look" }, { "Used", "follow" }, { "Path", "pack" }, { "Read", "enchanter" } }
local function refuse(call, how, act)
    local where, name = type(call[1]) == "string" and ns[call[1]] or call[1], call[2]
    local was = where[name]; where[name] = how == "fails" and function() error("refused by the game") end or function() return SECRET, SECRET, SECRET, SECRET, SECRET, SECRET, SECRET, SECRET end
    pcall(act); where[name] = was; C.wait(1)
end
for _, call in ipairs(HOMES) do for _, how in ipairs(type(call[1]) == "string" and { "fails" } or { "fails", "hidden" }) do
    local why = call[2] .. " " .. how
    C.expects = true; fresh(); one = start(); coin(); C.wait(5); macro(); refuse(call, how, function() SlashCmdList.MURGOLD("pause") end); same(one.paused, nil, why .. ": it goes on"); if call[1] == C_Map then assert(chat[#chat]:find("farm repris"), why) end; C.wait(5); coin(); same(#one.ev, 8, why .. ": and records"); assert(run() == one); C.expects = nil
    if call[2] ~= "GetInstanceInfo" and call[2] ~= "IsInInstance" then -- the start of any farm needs these two
        C.expects = true; paused(); zul(); refuse(call, how, function() C.press(RECORD) end); assert(run() and run() ~= one, why .. ": the new one starts"); same(#MurgoldDB.runs, 1, why .. ": the old one is kept"); C.wait(5); same(run().paused, nil); coin(); same(#run().ev, 4, why .. ": the new one records"); C.expects = nil
    end
end end
-- In its dungeon, whose place the game refuses or hides
for _, name in ipairs({ "GetInstanceInfo", "IsInInstance" }) do for _, how in ipairs({ "fails", "hidden" }) do
    fresh(); zul(); one = start(); coin(); C.wait(5); macro(); refuse({ _G, name }, how, function() SlashCmdList.MURGOLD("pause") end); same(one.paused, nil, name .. " " .. how .. ", in the dungeon"); same(one.place, "Zul'Farrak"); same(one.kind, "dungeon"); coin(); same(#one.ev, 8)
end end
-- Outside its dungeon it stays paused when only the name or the type of the place is refused
for _, name in ipairs({ "GetInstanceInfo", "GetRealZoneText" }) do for _, how in ipairs({ "fails", "hidden" }) do
    fresh(); zul(); one = start(); coin(); C.wait(5); macro(); out(); refuse({ _G, name }, how, function() SlashCmdList.MURGOLD("pause") end); assert(one.paused and has(AWAY), name .. " " .. how .. ", outside")
end end
-- The place refused when "Record" is pressed: the old farm is kept, and the next Start works
for _, how in ipairs({ "fails", "hidden" }) do paused(); zul(); refuse({ _G, "GetInstanceInfo" }, how, function() C.press(RECORD) end); same(#MurgoldDB.runs, 1, how); if not run() then start() end; coin(); same(#run().ev, 4) end
-- A /reload at any moment, also as a real login, then each way out works
for _, login in ipairs({ false, true }) do
    fresh(); one = start(); coin(); C.wait(5); macro(); for _ = 1, 3 do reload(login) end; macro(); same(run().paused, nil, "resumed after reloads"); coin(); same(#run().ev, 8)
    paused(); zul(); reload(login); C.wait(3); if not asks() then macro() end; assert(asks()); C.press(RECORD); same(run().place, "Zul'Farrak"); same(#MurgoldDB.runs, 1); reload(login); C.wait(1); same(run().place, "Zul'Farrak"); same(run().paused, login or nil); if login then C.wait(1); C.press("Reprendre") end; same(run().paused, nil); coin(); same(#run().ev, 4)
end
-- The character hidden after a login: the command finds the farm as soon as the game shows it
fresh(); one = start(); coin(); C.wait(5); macro(); C.fire("PLAYER_LOGOUT"); world.me = SECRET; T.load(true); ns = T.ns(); SlashCmdList.MURGOLD("pause"); assert(chat[#chat]:find("cache encore ton personnage"), chat[#chat]); world.me = "Player-1"; C.now = C.now + 1; SlashCmdList.MURGOLD("pause"); assert(run() and run().paused); C.wait(1); SlashCmdList.MURGOLD("pause"); same(run().paused, nil)
-- The interface hidden: the command works, and the bar is right when it comes back; the question waits
fresh(); one = start(); coin(); C.wait(5); macro(); UIParent:Hide(); C.wait(5); macro(); same(one.paused, nil); macro(); UIParent:Show(); C.wait(1); assert(has("En pause") and dot()); click(); same(one.paused, nil)
paused(); UIParent:Hide(); zul(); UIParent:Show(); C.wait(1); assert(asks()); UIParent:Hide(); UIParent:Show(); assert(asks()); C.wait(1); C.press(RECORD); same(run().place, "Zul'Farrak")
-- No loop: one pause, one resume or one record does its work once, and leaves no timer that goes on for ever
local function calm() C.wait(5); C.wait(5); return #C.timers end
fresh(); one = start(); coin(); local quiet = calm(); for _ = 1, 10 do macro(); macro() end; same(calm(), quiet, "timers"); same(#one.clock, 2 + 2 * 10, "one pair for each resume"); local lines = #chat; macro(); same(#chat, lines + 1); macro(); same(#chat, lines + 2)
paused(); zul(); quiet = calm(); local made = C.made; C.press(RECORD); same(#MurgoldDB.runs, 1); for _ = 1, 20 do C.wait(1) end; same(#MurgoldDB.runs, 1, "once"); assert(calm() <= quiet, "timers"); assert(run() and not run().paused)
-- The light fails when the farm goes on: the words beside it are right all the same
fresh(); one = start(); coin(); C.wait(1); click(); C.wait(1); assert(dot().parent.halted:IsShown()); dot().parent.light.mark.play = function() error("no light") end
C.expects = true; C.reported = {}; click(); C.wait(1); C.expects = nil; same(#C.reported, 1); assert(dot().parent.rate:IsShown() and not dot().parent.halted:IsShown(), "in progress")

-- The art of the dot fails: the button still works
C.expects = true; for _, part in ipairs({ "mark", "halt" }) do fresh(); local was = ns.Skin[part]; ns.Skin[part] = function() error("broken") end; one = start(); coin(); pcall(C.wait, 5); C.wait(1); ns.Skin[part] = was; click(); assert(one.paused, part); C.wait(1); assert(has("En pause")); click(); same(one.paused, nil) end; C.expects = nil

-- The question has the name of its place over the text: of the farm, or of the dungeon that can be recorded; two buttons of the same size
local function panel() local found; C.each(function(w) if w.yes and w.canvas and w:IsVisible() then found = w end end); return found end
local function titled(name, yes, no) local w = panel(); assert(w and has(name, w), name); local a, b = C.box(w.yes), C.box(w.no); same(a[3], b[3]); same(a[2], b[2]); assert(b[1] + b[3] < a[1]); same(w.yes.text.text, yes); same(w.no.text.text, no); assert(select(2, C.find(name, 1, w)) < C.box(w.text)[2], "over the text") end
local function pictures(of) local n = 0; C.each(function(w) if w.kind == "Texture" and tostring(w.file):find("UI%-LFG%-BACKGROUND%-" .. (of or "")) then n = n + 1 end end, panel()); return n end
local function tiles() local n = 0; C.each(function(w) if w.kind == "Texture" and type(w.file) == "number" and math.floor(w.file / 100) == 1446 then n = n + 1 end end, panel()); return n end -- of the map of Tanaris
fresh(); zul(); one = start(); coin(); C.wait(5); out(); titled("Zul'Farrak", "Stop farm", "Pause"); same(pictures(), 1); C.press("Pause"); macro(); titled("Zul'Farrak", "Stop farm", STAY)
go("party", "Uldaman", 70); titled("Uldaman", RECORD, STAY); same(pictures("Uldaman"), 1); same(pictures(), 1); assert(has(ENTER("Zul'Farrak"))); C.press(STAY); out(); macro(); titled("Zul'Farrak", "Stop farm", STAY)
fresh(); start(); coin(); C.wait(5); reload(true); titled("Tanaris", "Stop farm", "Reprendre"); same(pictures(), 0); assert(tiles() > 0, "the map of its zone")
-- A ghost outside still reads about the dungeon it died in
paused(); go("party", "Uldaman", 70); world.dead = true; out(); titled("Uldaman", RECORD, STAY); same(pictures("Uldaman"), 1); go("party", "Uldaman", 70); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(3); titled("Uldaman", RECORD, STAY); C.press(STAY); out(); zul(); titled("Zul'Farrak", RECORD, STAY); same(pictures("ZulFarak"), 1, "the next one")
-- The main button does what it says, also when the question changed since it was drawn
paused(); zul(); one.offer = nil; C.press(RECORD); assert(run() ~= one); same(run().place, "Zul'Farrak"); same(#MurgoldDB.runs, 1)
fresh(); zul(); one = start(); coin(); C.wait(5); macro(); out(); macro(); assert(has(AWAY)); ns.Offers.elsewhere(one, true); C.press("Stop farm"); same(run(), nil, "it only stops"); same(#MurgoldDB.runs, 1)
-- The place refused while the question is there: the bar goes on
paused(); zul(); local was = GetInstanceInfo; GetInstanceInfo = function() error("refused") end; local fine = pcall(ns.Bar.refresh); GetInstanceInfo = was; assert(fine, "the bar stands still"); titled("Zul'Farrak", RECORD, STAY)
-- The game hides the place at the click: "Record" still records
for _, hide in ipairs({ function() IsInInstance = function() return SECRET_ end end, function() IsInInstance = function() end end, function() GetInstanceInfo = function() return SECRET_, SECRET_, SECRET_, SECRET_, SECRET_, SECRET_, SECRET_, SECRET_ end end, function() GetInstanceInfo = function() end end }) do
    local inst, info = IsInInstance, GetInstanceInfo
    world_farm(); zul(); assert(going()); hide(); C.press(RECORD); IsInInstance, GetInstanceInfo = inst, info; C.wait(3); assert(run() ~= one, "hidden at Record"); same(#MurgoldDB.runs, 1); C.fire("ZONE_CHANGED_NEW_AREA"); same(run().place, "Zul'Farrak")
end
-- A damaged question or clock in the save
for _, wrong in ipairs({ true, 5, {} }) do fresh(); start(); coin(); C.wait(5); run().offer = wrong; reload(); same(run().offer, nil); macro(); assert(run().paused); macro(); same(run().paused, nil) end
for _, wrong in ipairs({ { 0 }, { 0, 5, 9 } }) do fresh(); start(); coin(); C.wait(5); run().clock = wrong; reload(); same(#run().clock % 2, 0); assert(#ns.Sessions.farms(ns.Purse.current()) <= 1) end
-- The id of its dungeon, once known, stays: hidden for a moment before the first loot, by a look or by a zone event
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
    fresh(); zul(); one = start(); if event == "PLAYER_ENTERING_WORLD" then C.fire(event, false, false); C.hidden[209] = true; C.wait(3) else C.hidden[209] = true; C.fire(event) end
    C.hidden[209] = nil; same(one.instance, 209, event); coin(); C.wait(5); go("party", "Uldaman", 70); assert(going("Zul'Farrak"), event)
end
-- A battleground is no dungeon: a farm of the open world goes on there, as it did before a pause, and "Record" that is late ends nothing
world_farm(); macro(); go("pvp", "Warsong", 489); macro(); same(one.paused, nil, "battleground"); same(one.offer, nil); out()
world_farm(); zul(); world.kind, world.name, world.id = "pvp", "Warsong", 489; C.fire("PLAYER_ENTERING_WORLD", false, false); C.press(RECORD); assert(run() == one); out()
world_farm(); zul(); world.dead = true; out(); do local inst = IsInInstance; IsInInstance = function() return SECRET_ end; C.press(RECORD); IsInInstance = inst end; assert(run() == one and going(), "a ghost, half hidden"); world.dead = nil
-- Name and id hidden before the first loot: still its dungeon. Only the id hidden: the name tells the dungeons apart
fresh(); zul(); one = start(); C.fire("PLAYER_ENTERING_WORLD", false, false); C.hidden[209], C.hidden["Zul'Farrak"] = true, true; C.wait(3); C.hidden[209], C.hidden["Zul'Farrak"] = nil, nil; same(one.place, "Zul'Farrak"); same(one.instance, 209); coin(); C.wait(5); go("party", "Uldaman", 70); assert(going("Zul'Farrak"))
fresh(); zul(); one = start(); coin(); C.wait(5); macro(); C.hidden[70] = true; go("party", "Uldaman", 70); assert(asks("Zul'Farrak"), "id hidden"); macro(); assert(one.paused); C.press(RECORD); C.hidden[70] = nil; same(run().place, "Uldaman"); same(#MurgoldDB.runs, 1)
-- The game refuses to tell if this is an instance: the farm ends, and the new one starts all the same
paused(); zul(); do local inst = IsInInstance; IsInInstance = function() error("refused") end; C.press(RECORD); IsInInstance = inst end; assert(run() and run() ~= one); same(#MurgoldDB.runs, 1)
-- The game does not tell the place at a look, hidden or refused: that is no way out. It looks again
for _, silent in ipairs({ function() return SECRET_ end, function() error("refused") end }) do for _, looted in ipairs({ true, false }) do
    local inst = IsInInstance; fresh(); zul(); one = start(); if looted then coin(); C.wait(5) end
    IsInInstance = silent; pcall(C.fire, "PLAYER_ENTERING_WORLD", false, false); pcall(C.wait, 5); assert(not has(LEFT), "still inside"); same(one.kind, "dungeon"); same(one.place, "Zul'Farrak")
    world.kind, world.name, world.id = "party", "Uldaman", 70; IsInInstance = inst; if not looted then world.kind, world.name, world.id = "party", "Zul'Farrak", 209; coin(); out(); assert(has(LEFT)) else C.wait(3); assert(going("Zul'Farrak"), "seen at the next look") end
end end
-- A farm that began without a name belongs to its dungeon when the name comes
fresh(); zul(); C.hidden[209], C.hidden["Zul'Farrak"] = true, true; one = start(); coin(); C.wait(5); C.hidden[209], C.hidden["Zul'Farrak"] = nil, nil; zul(); assert(not has(RECORD) and not has(LEFT), "named later")
-- Its picture fails: the text and both buttons are there
C.expects = true; for _, press in ipairs({ RECORD, STAY }) do paused(); ns.Prompt.head = function() error("broken") end; pcall(zul); pcall(C.wait, 1); assert(asks()); C.press(press); same(run() == one, press == STAY) end; C.expects = nil

-- The figures of the session fail: the bar still shows a pause, or none, as a whole
do
    fresh(); local farming = ns.Sessions.farming; ns.Sessions.farming = function() error("broken") end
    local function look_(paused_) pcall(C.wait, 1); pcall(ns.Bar.refresh); local at = dot().parent; same(at.halted:IsShown(), paused_); same(at.rate:IsShown(), not paused_); same(at.light.halt:IsShown(), paused_); same(at.light.mark:IsShown(), not paused_) end
    C.expects = true; pcall(C.wait, 2); SlashCmdList.MURGOLD("rec"); look_(false); pcall(C.wait, 1); SlashCmdList.MURGOLD("pause"); look_(true); SlashCmdList.MURGOLD("pause"); look_(false); ns.Sessions.farming = farming; C.expects = nil
end

-- The dot of the bar, in both looks
for _, theme in ipairs({ "forever", "modern" }) do
    fresh(); MurgoldDB.theme = theme; reload(); C.wait(3); start(); coin(); C.wait(5); C.wait(1); one = run(); at = seconds()
    assert(dot(), theme); assert(not has("En pause")); click(); assert(one.paused, theme); C.wait(1); assert(has("En pause") and has("Stop")); at = seconds()
    C.move(1, 1); C.move(C.box(dot())[1] + 14, C.box(dot())[2] + 14); same(T.tooltip(), "Reprendre le farm"); C.wait(1); click(); same(one.paused, nil); C.wait(1); same(T.tooltip(), "Mettre le farm en pause", "the tip follows"); assert(not has("En pause"))
    click(); C.wait(.1); click(); assert(one.paused, "the second click of a double click"); C.wait(1)
    -- A drag moves the bar and is not a click
    local handle = dot(); handle.scripts.OnMouseDown(handle); handle.scripts.OnDragStart(handle); handle.scripts.OnDragStop(handle); handle.scripts.OnClick(handle); assert(one.paused, "dragged"); C.wait(1); click(); same(one.paused, nil)
    -- The window says it too
    C.wait(1); ns.open("all"); ns.State.farm(one); C.wait(2); assert(has("En cours", MurgoldWindow)); macro(); C.wait(2); assert(has("En pause", MurgoldWindow) and has("En pause ·.*", MurgoldWindow) and not has("En cours.*", MurgoldWindow), "window")
    local red, still = 0, 0; C.each(function(w) if w.kind == "Frame" and w:IsVisible() and #w.kids == 3 and w.w == 16 then still = still + 1 elseif w.kind == "Frame" and w.anim and w.w == 16 and w:IsVisible() then red = red + 1 end end, MurgoldWindow); same(red, 0, "no red dot"); same(still, 2, "two bars in the list and in the detail")
    macro(); C.wait(2); assert(has("En cours", MurgoldWindow)); red = 0; C.each(function(w) if w.kind == "Frame" and w.anim and w.w == 16 and w:IsVisible() then red = red + 1 end end, MurgoldWindow); same(red, 2); still = 0; C.each(function(w) if w.kind == "Frame" and w:IsVisible() and #w.kids == 3 and w.w == 16 then still = still + 1 end end, MurgoldWindow); same(still, 0, "no bars left"); macro(); MurgoldWindow:Hide()
    -- A pause moves nothing in the bar
    macro(); C.wait(2); local function places() local at = {}; for _, w in ipairs({ dot().parent.farms, dot().parent.time, dot().parent.gold }) do at[#at + 1] = C.box(w)[1] end return table.concat(at, " ") .. dot().parent.farms.text end
    one.seconds = 4000; C.wait(11); local there = places(); macro(); same(places(), there, "moved by the pause"); assert(dot().parent.halted:IsVisible() and not dot().parent.rate:IsVisible())
    -- Not in the first second: it may be the second click on the button of the widget
    C.press("Stop"); C.wait(3); SlashCmdList.MURGOLD("rec"); C.wait(.5); if dot() then click() end; same(run().paused, nil, "too early")
end

-- The game was quit with a farm: after the login it waits. Nothing counts until the player says what to do with it: not the time, loot, a death, a boss, wear nor a buff
for _, was in ipairs({ "in progress", "paused" }) do
    fresh(); world.gear = { [5] = { T.link(20, "Plastron"), 90, 100 } }; buffs = { { spellId = 1459, duration = 0, expirationTime = 0 } }; one = start(); coin(); C.wait(600); if was == "paused" then macro(); C.wait(50) end; at = seconds(); local events, pairs_ = #one.ev, #one.clock
    chat = T.chat; reload(true); one = run(); local looked, had = one.looked, one.buffs[1].t; assert(looked > 590 and had > 590); C.wait(300); coin(); fight(); C.fire("PLAYER_DEAD"); C.fire("PLAYER_UNGHOST"); world.gear[5][2] = 50; C.fire("UPDATE_INVENTORY_DURABILITY"); C.fire("BOSS_KILL", 1, "Azuregos"); C.wait(300)
    same(one.paused, true, was); same(seconds(), at, was .. ": the time"); same(#one.ev, events); same(#one.clock, pairs_); same(#one.boss, 0); same(one.deaths, 0); same(one.repair, 0); same(one.looked, looked); same(one.buffs[1].t, had); assert(has(BACK) and has("En pause") and has("Stop farm") and has("Reprendre") and not has("Continuer"), was)
    -- A /reload keeps the question and the pause
    reload(); one = run(); same(one.paused, true); assert(has(BACK) and has("Reprendre")); same(seconds(), at)
    C.wait(1); C.press("Reprendre"); same(one.paused, nil, was); same(one.offer, nil); same(one.repair, 0, "worn before the answer"); assert(not has(BACK)); coin(); C.wait(60); same(#one.ev, events + 4); same(seconds(), at + 60); same(#one.clock, pairs_ + 2)
    reload(true); C.wait(1); C.press("Stop farm"); same(run(), nil); same(#MurgoldDB.runs, 1, was .. ": kept with its loot"); same(MurgoldDB.runs[1].paused, nil); same(MurgoldDB.runs[1].offer, nil); same(math.floor(MurgoldDB.runs[1].seconds), at + 60); buffs = {}
end
-- "Resume" only where the farm was: in its zone, or in its dungeon. Elsewhere it can be kept paused, and the button follows the player
fresh(); one = start(); coin(); C.wait(5); world.zone = "Orgrimmar"; reload(true); one = run(); assert(has(BACK) and has(STAY) and not has("Reprendre"), "another zone"); world.zone = "Tanaris"; C.fire("ZONE_CHANGED_NEW_AREA"); C.wait(1); assert(has("Reprendre") and not has(STAY), "back in its zone")
world.zone = "Orgrimmar"; C.fire("ZONE_CHANGED_NEW_AREA"); C.wait(1); C.wait(1); C.press(STAY); assert(one.paused and one.offer == nil and not has(BACK)); C.wait(60); assert(one.paused and not has(BACK), "asked once"); reload(true); assert(has(BACK), "and again at the next login"); world.zone = "Tanaris"
fresh(); zul(); one = start(); coin(); C.wait(5); reload(true); assert(has(BACK) and has("Reprendre"), "the connection was lost inside"); C.wait(1); C.press("Reprendre"); one = run(); same(one.paused, nil); coin(); same(#one.ev, 8); out(); assert(has(LEFT), "it goes on as before")
fresh(); zul(); one = start(); coin(); C.wait(5); world.kind, world.name, world.id = "none", "Kalimdor", 1; reload(true); assert(has(BACK) and has(STAY) and not has("Reprendre"), "outside"); zul(); assert(has(BACK) and has("Reprendre"), "back inside")
fresh(); zul(); one = start(); coin(); C.wait(5); world.kind, world.name, world.id = "party", "Uldaman", 70; reload(true); assert(has(ENTER("Zul'Farrak")) and has(RECORD) and has(STAY) and not has("Reprendre"), "in another dungeon")
-- It went on to another zone before the logout: it can be resumed in each of them, and keeps the name of the first
for _, zone in ipairs({ "Tanaris", "Un'Goro" }) do
    fresh(); one = start(); coin(); C.wait(60); world.zone = "Un'Goro"; C.fire("ZONE_CHANGED_NEW_AREA"); C.wait(60); coin(); world.zone = "Orgrimmar"; reload(true); assert(has(BACK) and has(STAY) and not has("Reprendre"), "where it never was")
    world.zone = zone; C.fire("ZONE_CHANGED_NEW_AREA"); C.wait(1); assert(has("Reprendre") and not has(STAY), zone); C.wait(1); C.press("Reprendre"); one = run(); same(one.paused, nil); coin(); same(#one.ev, 12); same(one.place, "Tanaris")
end
-- The map refused or hidden: the name of the zone is enough, and the question is there
for _, how in ipairs({ "fails", "hidden" }) do fresh(); one = start(); coin(); C.wait(5); reload(true); C.expects = true; local drawn; refuse({ C_Map, "GetBestMapForUnit" }, how, function() C.wait(1); drawn = has(BACK) and has("Reprendre"); world.zone = "Orgrimmar"; C.wait(1); drawn = drawn and has(BACK) and has(STAY) end); C.expects = nil; assert(drawn, how); world.zone = "Tanaris" end
-- Kept paused after the login, then back in its dungeon: asked, once for each visit. Without it the whole visit would be lost without a word
fresh(); zul(); one = start(); coin(); C.wait(5); world.kind, world.name, world.id = "none", "Kalimdor", 1; reload(true); C.wait(1); C.press(STAY); C.wait(60); assert(not has(BACK)); zul(); one = run(); assert(one.paused and has(BACK) and has("Reprendre") and has("Stop farm") and not has(STAY) and not has(RECORD), "back in its dungeon")
reload(); assert(has(BACK) and has("Reprendre"), "not answered: it stays through a /reload"); C.wait(1); C.press("Reprendre"); one = run(); same(one.paused, nil); same(one.offer, nil); coin(); same(#one.ev, 8); go("party", "Zul'Farrak", 209); assert(not has(BACK), "another loading screen inside"); out(); assert(has(LEFT))
-- Paused by hand the same, also in a group and without the questions at an entrance: it is about a farm that is there. Stop farm keeps it
for _, how in ipairs({ "alone", "group", "no questions" }) do
    fresh(); if how == "no questions" then MurgoldDB.quiet, MurgoldDB.noAutoStart = true, true end; zul(); one = start(); coin(); C.wait(5); macro(); go("party", "Zul'Farrak", 209); assert(not has(BACK), "it was never left"); out(); assert(not has(BACK), "outside"); if how == "group" then world.group = 5 end
    zul(); assert(run() == one and one.paused and has(BACK) and has("Reprendre"), how); C.wait(1); C.press("Stop farm"); same(run(), nil); same(#MurgoldDB.runs, 1); world.group = nil
end
-- Not for a ghost that runs back, nor for a farm of the open world that comes out of a dungeon
fresh(); zul(); one = start(); coin(); C.wait(5); macro(); world.dead = true; out(); zul(); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(3); assert(one.paused and not has(BACK), "ghost")
paused(); zul(); C.press(STAY); out(); assert(one.paused and not has(BACK), "open world")
-- Without loot it has no place yet
fresh(); one = start(); C.wait(5); world.zone = "Orgrimmar"; reload(true); assert(has("Reprendre")); C.wait(1); C.press("Reprendre"); C.wait(3); same(run().paused, nil); same(run().place, "Orgrimmar"); world.zone = "Tanaris"
-- One that started by itself and has no loot is thrown away when it was left, as without a login: it must not wait for ever. Inside it waits, and goes on as before
for _, where in ipairs({ "outside", "another dungeon" }) do fresh(); zul(); one = start(); one.auto = true; C.wait(5); if where == "outside" then world.kind, world.name, world.id = "none", "Kalimdor", 1 else world.name, world.id = "Uldaman", 70 end; reload(true); same(run(), nil, where); same(#MurgoldDB.runs, 0); assert(not has(BACK) and not has(ENTER(".*"))) end
fresh(); zul(); one = start(); one.auto = true; C.wait(5); reload(true); assert(run().paused and has(BACK)); C.wait(1); C.press("Reprendre"); C.wait(5); assert(run() and not run().paused); out(); same(run(), nil, "left without loot"); same(#MurgoldDB.runs, 0)
fresh(); zul(); one = start(); one.auto = true; coin(); C.wait(5); world.kind, world.name, world.id = "none", "Kalimdor", 1; reload(true); assert(run().paused and has(BACK), "with loot it waits, also outside")
-- Paused by the player it is theirs: it waits without loot too
fresh(); zul(); one = start(); one.auto = true; C.wait(5); macro(); same(one.auto, nil); out(); assert(run() == one and one.paused, "paused by hand, then left")
-- In a group nobody is asked about another dungeon: the question of the login stays, and the farm cannot go on there
fresh(); zul(); one = start(); coin(); C.wait(5); world.group = 5; world.name, world.id = "Uldaman", 70; reload(true); assert(has(BACK) and has(STAY) and not has("Reprendre") and not has(RECORD), "in a group"); C.wait(1); C.press(STAY); assert(run().paused and not has(BACK)); world.group = nil
-- The question of 1.3, answered by nobody: that farm recorded meanwhile, and a /reload into this version lets it
fresh(); one = start(); coin(); C.wait(5); one.offer = "Ton farm est toujours en cours.\nLe continuer ou l'arrêter ?"; reload(); same(run().paused, nil); same(run().offer, nil); assert(not has(BACK) and not has("Continuer"))
-- The game hides the character from the login to a /reload: for the farm it is still that login
fresh(); one = start(); coin(); C.wait(5); at = seconds(); C.fire("PLAYER_LOGOUT"); world.me = SECRET; T.load(true); ns = T.ns(); C.wait(5); same(run(), nil); C.fire("PLAYER_LOGOUT"); same(MurgoldDB.last, nil); T.load(false); ns = T.ns(); C.wait(5); same(run(), nil); world.me = "Player-1"; C.wait(4); assert(run().paused and has(BACK), "hidden until a /reload"); same(seconds(), at)
-- What a paused farm was asked before gives way too
fresh(); zul(); one = start(); coin(); C.wait(5); macro(); out(); macro(); assert(has(AWAY)); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; reload(true); assert(has(BACK) and not has(AWAY) and has("Reprendre"))
-- The place refused at the click or while it is drawn: no error, and the farm can still be stopped
for _, how in ipairs({ "fails", "hidden" }) do fresh(); one = start(); coin(); C.wait(5); reload(true); C.wait(1); C.expects = true; refuse({ _G, "GetInstanceInfo" }, how, function() C.wait(1); C.wait(1) end); C.expects = nil; assert(run().paused and has("Stop farm"), how); C.press("Stop farm"); same(#MurgoldDB.runs, 1, how) end
-- The name of the zone refused while the question is drawn: it is there all the same
fresh(); one = start(); coin(); C.wait(5); C.expects = true; local drawn; refuse({ _G, "GetRealZoneText" }, "fails", function() reload(true); drawn = has(BACK) and has("Stop farm") and has(STAY) end); C.expects = nil; assert(drawn); assert(has("Reprendre"), "known again")
-- The game hides the character at the login: the same question when "Record" or the pause command finds the farm
for _, word in ipairs({ "rec", "pause" }) do
    fresh(); one = start(); coin(); C.wait(5); at = seconds(); C.fire("PLAYER_LOGOUT"); world.me = SECRET; T.load(true); ns = T.ns(); C.wait(1); same(run(), nil); world.me = "Player-1"; C.now = C.now + 1; SlashCmdList.MURGOLD(word); C.wait(1); assert(run().paused and has(BACK), word); same(seconds(), at, word)
end
-- The addon was off at the login and is turned on with a /reload: it is a login for the farm, as for the session. A /reload of a minute is not
for _, away in ipairs({ 60, 86400 }) do
    fresh(); one = start(); coin(); C.wait(5); at = seconds(); C.fire("PLAYER_LOGOUT"); C.now = C.now + away; T.load(false); ns = T.ns(); C.wait(2); C.wait(1); one = run(); same(one.paused, away > 600 or nil, away); same(has(BACK) and true or false, away > 600); coin(); same(#one.ev, away > 600 and 4 or 8); if away > 600 then same(seconds(), at) end
end
-- Another character turns it on, and the game hides it: not the farm of the first one
fresh(); one = start(); coin(); C.wait(5); C.fire("PLAYER_LOGOUT"); C.now = C.now + 86400; world.me = SECRET; T.load(false); ns = T.ns(); C.wait(5); same(run(), nil); coin(); world.me = "Player-2"; C.wait(5); same(run(), nil); same(#MurgoldDB.active["Player-1"].ev, 4); world.me = "Player-1"
-- A timer before the event of the login: it does not look for the farm, that would record on
fresh(); one = start(); coin(); C.wait(5); C.fire("PLAYER_LOGOUT")
do
    local fire, early = C.fire, 0
    C.fire = function(event, ...) if event == "PLAYER_ENTERING_WORLD" then for _, ticker in ipairs(C.tickers) do early = early + 1; ticker.fn() end end return fire(event, ...) end
    T.load(true); C.fire = fire; assert(early > 0); ns = T.ns(); C.wait(2); C.wait(1); one = run(); assert(one.paused and has(BACK), "a timer came first"); coin(); same(#one.ev, 4)
end
-- A question that takes the place of another one: a click of that moment was meant for the one before, and does nothing. Half a second later it does
local function turns(into) for _ = 1, 40 do if has(into) then break end C.wait(.1) end; assert(has(into), into); C.press(into) end
fresh(); zul(); one = start(); coin(); C.wait(5); C.fire("PLAYER_LOGOUT"); world.name, world.id = "Uldaman", 70; T.load(true); ns = T.ns(); C.wait(1); one = run(); assert(has("Stop farm") and not has(RECORD)); turns(RECORD); C.wait(.1); assert(run() == one and has(RECORD), "the login, then another dungeon"); same(#MurgoldDB.runs, 0); C.wait(.5); C.press(RECORD); assert(run() ~= one); same(#MurgoldDB.runs, 1)
fresh(); zul(); one = start(); coin(); C.fire("BOSS_KILL", 600, "Ukorz"); C.wait(2); assert(has("Continuer")); world.kind, world.name, world.id = "none", "Kalimdor", 1; C.fire("PLAYER_ENTERING_WORLD", false, false); turns("Pause"); C.wait(.1); assert(not one.paused and has(LEFT), "the boss, then out"); C.wait(.5); C.press("Pause"); assert(one.paused)
fresh(); one = start(); coin(); C.wait(5); world.zone = "Orgrimmar"; reload(true); C.wait(1); one = run(); world.zone = "Tanaris"; turns("Reprendre"); C.wait(.1); assert(one.paused and has("Reprendre"), "the same question with another button"); C.wait(.5); C.press("Reprendre"); same(one.paused, nil)
-- Another question with the same buttons: nobody has read it yet
fresh(); go("party", "Donjon inconnu", 999); one = start(); coin(); C.fire("BOSS_KILL", 1, "Un"); C.wait(2); assert(has("Un est mort%..*")); C.wait(1); C.fire("BOSS_KILL", 2, "Deux"); C.wait(.1); assert(has("Deux est mort%..*")); C.press("Continuer"); C.wait(.1); assert(one.offer and has("Deux est mort%..*")); C.wait(.5); C.press("Continuer"); same(one.offer, nil)
-- A farm of the open world that enters a dungeon in a group has left none
fresh(); one = start(); coin(); world.group = 5; zul(); assert(run() == one and not one.paused and not has(LEFT) and not has(RECORD), "in a group"); world.group = nil
-- It took the place outside and has loot there: it keeps that one in the next zone
fresh(); zul(); one = start(); out(); same(one.place, "Tanaris"); coin(); C.wait(5); world.zone = "Durotar"; C.fire("ZONE_CHANGED_NEW_AREA"); C.wait(5); same(one.place, "Tanaris"); world.zone = "Tanaris"
-- The character hidden at a login in another dungeon: that dungeon is asked about once the farm is found
fresh(); zul(); one = start(); coin(); C.wait(5); C.fire("PLAYER_LOGOUT"); world.me, world.name, world.id = SECRET, "Uldaman", 70; T.load(true); ns = T.ns(); C.wait(5); same(run(), nil); world.me = "Player-1"; C.wait(4); C.wait(3); assert(run().paused and has(RECORD), "found late")
-- The save keeps the words of 1.3, and goes back there
fresh(); one = start(); coin(); C.wait(5); reload(true); same(run().offer, "Ton farm est toujours en cours.\nLe continuer ou l'arrêter ?")
print("ok")

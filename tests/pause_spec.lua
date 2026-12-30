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
local function go(kind, name, id, zone) world.kind, world.name, world.id, world.zone = kind, name, id, zone or world.zone; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3) end
local function zul() go("party", "Zul'Farrak", 209) end
local function out(zone) go("none", "Kalimdor", 1, zone) end
local function coin() C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or") end
local function macro() C.wait(1); SlashCmdList.MURGOLD("pause"); C.wait(1) end
local function start() C.wait(2); SlashCmdList.MURGOLD("rec"); C.wait(1); return run() end
local function fight() C.fire("PLAYER_REGEN_DISABLED"); C.wait(1) end
local function loot() C.fire("LOOT_READY"); C.wait(1) end
local function reload(login) C.fire("PLAYER_LOGOUT"); T.load(login or false); ns = T.ns(); C.wait(3) end
local function dot() -- the round button of the farm bar
    local found
    C.each(function(w) if w.kind == "Button" and w.w == 28 and w.h == 28 and w:IsVisible() and w.about then found = w end end)
    return found
end
local function click() local b = C.box(dot()); C.click(b[1] + 14, b[2] + 14) end
local AWAY, INSIDE = "Ce farm est celui de Zul'Farrak%.\nL'arrêter, ou le garder en pause jusqu'à ton retour %?", "Ce farm est en monde ouvert%.\nL'arrêter, ou le garder en pause jusqu'à ta sortie du donjon %?"
local LEFT = "Tu es sorti du donjon%.\nArrêter le farm, ou le mettre en pause %?"

-- Nothing counts: time, zones, group, coin, bosses, deaths, wear. The clock knows when it went on
fresh(); world.gear = { [5] = { T.link(20, "Plastron"), 90, 100 } }
C_TooltipInfo.GetInventoryItem = function() return { repairCost = (100 - world.gear[5][2]) * 10 } end
local one = start(); coin(); C.wait(59); local at, events = seconds(), #one.ev; macro(); at = at + 1; same(one.paused, "Tanaris"); same(seconds(), at)
world.group = 5; C.fire("GROUP_ROSTER_UPDATE"); coin(); C.fire("BOSS_KILL", 600, "Ukorz"); C.fire("PLAYER_DEAD"); world.gear[5][2] = 50; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(600)
same(seconds(), at); same(math.floor(one.seconds), at); same(#one.ev, events); same(#one.boss, 0); same(one.deaths, 0); same(one.repair, 0); same(one.party[5], nil)
local zones = 0; for _, t in pairs(one.zones) do zones = zones + t end; same(math.floor(zones), at)
world.gear[5][2] = 45; macro(); same(one.paused, nil); same(one.repair, 0, "damage from the pause"); same(one.clock[#one.clock - 1], at); same(one.clock[#one.clock], time() - 1, "when it went on")
C.wait(60); same(seconds(), at + 61); coin(); same(#one.ev, events + 4); C.fire("PLAYER_UNGHOST"); C.fire("PLAYER_DEAD"); same(one.deaths, 1); world.gear[5][2] = 40; C.fire("UPDATE_INVENTORY_DURABILITY"); same(one.repair, 50); same(math.floor(one.party[5]), 61)
assert(table.concat(chat, "|"):find("farm en pause, Tanaris") and table.concat(chat, "|"):find("farm repris, Tanaris"))
-- Damage just before the pause is of the farm
world.gear[5][2] = 30; macro(); same(one.repair, 150)

-- Buffs: a pause is not in what they covered
fresh(); buffs = { { spellId = 1459, duration = 0, expirationTime = 0 } }; one = start(); coin(); C.wait(60); macro(); local covered, had = one.looked, one.buffs[1].t; assert(covered >= 60 and covered <= 62); C.wait(600); same(one.looked, covered); macro(); C.wait(60)
assert(one.looked - covered <= 62 and one.buffs[1].t - had <= 62, "the pause was counted: " .. one.looked); buffs = {}

-- The sessions show the farm from its start to its end, the pause in it
fresh(); one = start(); coin(); C.wait(100); macro(); C.wait(1000); macro(); C.wait(100); local farms = ns.Sessions.farms(ns.Purse.current()); same(#farms, 1); local length = farms[1].to - farms[1].from; assert(length > 1190 and length < 1215, length)

-- A dungeon farm goes on in its dungeon only. Outside, a click asks; "keep" closes the question
fresh(); zul(); one = start(); coin(); C.wait(10); macro(); out(); assert(not has(LEFT), "no question at the door"); assert(one.paused)
fight(); loot(); assert(one.paused, "a fight outside"); macro(); assert(one.paused and has(AWAY) and has("Garder en pause")); C.press("Garder en pause"); assert(one.paused and not has(AWAY)); same(one.offer, nil)
macro(); assert(has(AWAY)); go("party", "Uldaman", 70); assert(has(AWAY), "another dungeon"); fight(); macro(); assert(one.paused); zul(); assert(not has(AWAY), "back: nothing to ask"); assert(one.paused); macro(); same(one.paused, nil)
-- It goes on by itself there, in a fight or at a loot window, but not for a container
C.wait(5); macro(); fight(); same(one.paused, nil, "fight"); macro(); loot(); same(one.paused, nil, "loot"); macro(); source = "Item-0-1-1"; loot(); assert(one.paused, "container"); source = "Creature-0-4621-209-76516-8127-00001"; C.fire("LOOT_OPENED", true, true); assert(one.paused, "container, by its event"); local was = source; source = nil; loot(); C.fire("LOOT_OPENED", true, true); assert(one.paused, "container without a source"); source = was; slots = 0; loot(); assert(one.paused, "nothing to see yet"); slots = 1; C.fire("LOOT_OPENED", true, false); same(one.paused, nil)
-- Left without a pause: the question pauses, and back inside the farm goes on in a fight
out(); assert(has(LEFT) and not has("Continuer")); C.press("Pause"); assert(one.paused and not has(LEFT)); at = seconds(); C.wait(60); same(seconds(), at); zul(); assert(one.paused and not has(LEFT)); fight(); same(one.paused, nil); same(one.away, nil)
out(); assert(has(LEFT), "asked again the next time"); same(one.place, "Zul'Farrak")
-- Stop from the question
C.press("Pause"); macro(); assert(has(AWAY)); C.press("Stop farm", 2); same(run(), nil); same(#MurgoldDB.runs, 1); for _, key in ipairs({ "paused", "offer", "away" }) do same(MurgoldDB.runs[1][key], nil, key) end

-- The open world: a click anywhere in it, by itself only in the zone of the pause
fresh(); one = start(); coin(); C.wait(9); macro(); world.zone = "Un'Goro"; C.fire("ZONE_CHANGED_NEW_AREA"); fight(); loot(); assert(one.paused, "another zone"); zul(); macro(); assert(one.paused and has(INSIDE)); C.press("Garder en pause"); out("Tanaris"); fight(); same(one.paused, nil)
macro(); world.zone = "Un'Goro"; C.fire("ZONE_CHANGED_NEW_AREA"); macro(); same(one.paused, nil); same(one.place, "Tanaris")
-- Without loot its place is not fixed: it takes the one where it goes on
fresh(); one = start(); C.wait(5); macro(); zul(); same(one.place, "Tanaris"); fight(); assert(one.paused); macro(); same(one.paused, nil); same(one.place, "Zul'Farrak"); same(one.kind, "dungeon")

-- It stays through a /reload and a login, that asks nothing. What is damaged goes
fresh(); one = start(); coin(); C.wait(20); macro(); at = seconds(); for _, login in ipairs({ false, true }) do reload(login); one = run(); assert(one.paused and has("En pause") and not has("Continuer"), "login"); C.wait(60); same(seconds(), at); coin(); same(#one.ev, 4) end
assert(table.concat(chat, "|"):find("farm en pause : Tanaris, .- /murgold pause pour le reprendre")); macro(); C.wait(10); same(seconds(), at + 11); coin(); same(#one.ev, 8)
one.paused = 5; reload(); same(run().paused, nil)
-- Stop while paused keeps the farm, and the next one records
macro(); at = seconds(); C.wait(100); C.press("Stop farm"); same(#MurgoldDB.runs, 1); same(math.floor(MurgoldDB.runs[1].seconds), at); same(MurgoldDB.runs[1].paused, nil); one = start(); coin(); same(#one.ev, 4); same(one.paused, nil)
-- Damage from the pause is not added at Stop either
fresh(); world.gear = { [5] = { T.link(20, "Plastron"), 90, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); one = start(); coin(); C.wait(5); macro(); world.gear[5][2] = 20; C.press("Stop farm"); same(MurgoldDB.runs[1].repair, 0); world.gear = nil
-- A login away from the dungeon of a paused farm asks nothing
fresh(); zul(); one = start(); coin(); C.wait(5); macro(); world.kind, world.name, world.id = "none", "Kalimdor", 1; reload(true); assert(run().paused and not has("Continuer") and not has(LEFT)); same(run().offer, nil)
-- Without a farm the command says so
C.wait(2); SlashCmdList.MURGOLD("rec"); macro(); assert(chat[#chat]:find("aucun farm en cours")); same(run(), nil)

-- The game refuses an answer at the pause: the farm can still be stopped, and is kept
for _, name in ipairs({ "GetMoney", "GetInstanceInfo", "GetInventoryItemDurability" }) do
    for _, second in ipairs({ false, true }) do
        fresh(); start(); coin(); C.wait(5); if second then macro() end
        local was = _G[name]; _G[name] = function() error("refused by the game") end; pcall(macro); _G[name] = was
        C.wait(5); C.press("Stop farm"); same(run(), nil, name); same(#MurgoldDB.runs, 1, name)
    end
end

-- The dot of the bar, in both looks
for _, theme in ipairs({ "forever", "modern" }) do
    fresh(); MurgoldDB.theme = theme; reload(); C.wait(3); start(); coin(); C.wait(5); C.wait(1); one = run(); at = seconds()
    assert(dot(), theme); assert(not has("En pause")); click(); assert(one.paused, theme); C.wait(1); assert(has("En pause") and has("Stop farm")); at = seconds()
    C.move(1, 1); C.move(C.box(dot())[1] + 14, C.box(dot())[2] + 14); same(T.tooltip(), "Reprendre le farm"); C.wait(1); click(); same(one.paused, nil); C.wait(1); same(T.tooltip(), "Mettre le farm en pause", "the tip follows"); assert(not has("En pause"))
    click(); C.wait(.1); click(); assert(one.paused, "the second click of a double click"); C.wait(1)
    -- A drag moves the bar and is not a click
    local handle = dot(); handle.scripts.OnMouseDown(handle); handle.scripts.OnDragStart(handle); handle.scripts.OnDragStop(handle); handle.scripts.OnClick(handle); assert(one.paused, "dragged"); C.wait(1); click(); same(one.paused, nil)
    -- The window says it too
    C.wait(1); ns.open("all"); ns.State.farm(one); C.wait(2); assert(has("En cours", MurgoldWindow)); macro(); C.wait(2); assert(has("En pause", MurgoldWindow) and not has("En cours", MurgoldWindow), "window"); MurgoldWindow:Hide()
    -- Not in the first second: it may be the second click on the button of the widget
    C.press("Stop farm"); C.wait(3); SlashCmdList.MURGOLD("rec"); C.wait(.5); if dot() then click() end; same(run().paused, nil, "too early")
end

print("ok")

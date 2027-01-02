-- The farm that stops by itself once the final boss is looted (the setting autoStop). Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world, chat = T.C, T.same, T.has, T.world, T.chat
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "Vous recevez : %s.", "Vous recevez : %sx%d."
function IsFishingLoot() return false end
Enum.LootSlotType = { None = 0, Item = 1, Money = 2 }
local slots, combat, group, secret, names = {}, false, false, nil, {}
function GetNumLootItems() return #slots end
function GetLootSourceInfo(i) if slots[i] then return slots[i].from, 1 end end
function GetLootSlotType() return 1 end
function GetLootSlotInfo() return 1, "Objet", 1 end
function GetLootSlotLink(i) return slots[i].link end
function InCombatLockdown() return combat end
function IsInGroup() return group end
function issecretvalue(value) return secret ~= nil and value == secret end
C_TooltipInfo.GetHyperlink = function(unit) local name = names[tonumber(unit:match("0%-(%d+)%-0+$"))]; return name and { lines = { { leftText = name } } } end

local ns
local BOSS, TRASH, UKORZ = "Creature-0-4621-209-76516-7267-00001", "Creature-0-4621-209-76516-8127-00002", 600
local ASK = "Ukorz, le boss final, est mort%.\nRamasse ton butin%. Plus rien à tuer %? Clique sur Stop farm%."
local LEFT = "Tu es sorti du donjon%.\nArrêter le farm, ou le mettre en pause %?"
local function asks() return has(ASK) or has("Continuer") end
local ITEM, OTHER = T.link(20, "Plastron"), "|cff1eff00|Hitem:21::::|h[Bottes]|h|r"
local function run() return (ns.Recorder.current()) end
local function go(kind, name, id) world.kind, world.name, world.id = kind, name, id; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(2); C.wait(1) end
local function open(guid, ...) slots = {}; for i, link in ipairs({ ... }) do slots[i] = { from = guid, link = link } end; C.fire("LOOT_READY"); C.fire("LOOT_OPENED", true, false) end
local function take(link) C.fire("CHAT_MSG_LOOT", "Vous recevez : " .. link .. ".") end
local function close() slots = {}; C.fire("LOOT_CLOSED") end
local function loot(guid) open(guid, ITEM); take(ITEM); close() end
local function kill(id, name, units) C.fire("BOSS_KILL", id or UKORZ, name or "Ukorz"); C.fire("ENCOUNTER_END", id or UKORZ, name or "Ukorz", 1, 5, 1, units or { { creatureID = 7267, creatureName = "Ukorz" } }) end
-- A farm in Zul'Farrak that has loot already
local function farm(off)
    combat, group, secret, names, slots, world.dead, world.group = false, false, nil, {}, {}, nil, nil
    MurgoldDB = { v = 1, autoStop = not off or nil }; world.kind, world.name, world.id = "none", "Kalimdor", 1; T.load(true); ns = T.ns(); C.wait(5)
    go("party", "Zul'Farrak", 209); C.wait(2); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(TRASH); C.wait(10); return run()
end
local function goes(why) C.wait(30); assert(run() and #MurgoldDB.runs == 0, why or "it stopped") end
local function ends(why) C.wait(9); same(run(), nil, why or "still there"); same(#MurgoldDB.runs, 1) end

-- Off by default: the question of before, and nothing ends
farm(true); kill(); C.wait(1); assert(has(ASK)); loot(BOSS); goes(); assert(has(ASK))

-- On: nothing is asked, then it ends once, some seconds after the window closed, with the loot in it
local one = farm(); kill(); C.wait(1); assert(not asks()); goes("not looted yet"); assert(not asks())
open(BOSS, ITEM); take(ITEM); goes("the window is open"); close(); C.wait(3); assert(run(), "too early"); ends()
same(MurgoldDB.runs[1], one); same(#one.ev, 8); same(one.offer, nil); same(one.boss[1].id, UKORZ); C.wait(60); same(#MurgoldDB.runs, 1, "once"); same(run(), nil)
-- Stop pressed at the same moment starts no farm
farm(); kill(); loot(BOSS); local n = 0; while run() and n < 20 do C.wait(1); n = n + 1 end; same(run(), nil); same(n, 4, "the wait"); ns.Recorder.toggle(); same(run(), nil); C.wait(2); ns.Recorder.toggle(); assert(run())
-- C.wait runs every ticker each time: the end must not need one that is slower than a second
farm(); kill(); loot(BOSS); C.now = C.now + 4; for _, ticker in ipairs(C.tickers) do if ticker.every <= 1 then ticker.fn() end end; same(run(), nil, "looked at every second"); same(#MurgoldDB.runs, 1)

-- Not for another corpse, another boss, the boss event of a lost fight, or a dungeon whose final boss is not known
farm(); kill(); loot(TRASH); goes("trash")
farm(); kill(595, "Theka"); loot(BOSS); goes("not the final one")
farm(); C.fire("ENCOUNTER_END", UKORZ, "Ukorz", 1, 5, 0, { { creatureID = 7267 } }); loot(BOSS); goes("a wipe")
farm(); go("party", "Donjon inconnu", 999); names[7267] = "Grubbis"; kill(378, "Grubbis"); loot(BOSS); goes("not known")
-- The same with a farm of that dungeon: there the place does not keep it, only that nobody knows the last boss
farm(); C.press("Stop"); MurgoldDB.runs = {}; C.wait(2); go("party", "Donjon inconnu", 999); names[7267] = "Grubbis"; if not run() then SlashCmdList.MURGOLD("rec") end; C.wait(1); loot(TRASH); C.wait(2); same(run().instance, 999); kill(378, "Grubbis"); loot(BOSS); goes("a farm of a dungeon that is not known"); assert(has("Grubbis est mort%..*"))
-- A corpse with the same creature, opened before the kill, is not the boss that just died
farm(); loot(BOSS); kill(); goes("before the kill"); loot(BOSS); ends()
-- A boss killed after the final one takes nothing away
farm(); kill(); kill(594, "Gahz'rilla", { { creatureID = 7273 } }); loot("Creature-0-4621-209-76516-7273-00003"); goes("the other one"); loot(BOSS); ends()

-- The setting can come on or go off between the kill and the loot: the question comes back, and its "Continue" keeps the farm going
farm(); kill(); C.wait(1); assert(not asks()); MurgoldDB.autoStop = nil; C.wait(1); assert(has(ASK)); C.wait(1); C.press("Continuer"); MurgoldDB.autoStop = true; loot(BOSS); goes("Continue")
-- What it cannot see is asked on the way out, and by a login: somebody else loots the boss, or an item stays on it
for _, item in ipairs({ false, true }) do farm(); kill(); if item then open(BOSS, ITEM, OTHER); take(ITEM); close() end; goes(); assert(not asks()); world.kind, world.name, world.id = "none", "Kalimdor", 1; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); assert(run() and has(LEFT), "asked outside"); C.press("Stop"); same(run(), nil); same(#MurgoldDB.runs, 1) end
farm(); kill(); C.fire("PLAYER_LOGOUT"); T.load(true); ns = T.ns(); C.wait(5); assert(run() and has("Ton farm précédent est toujours en pause%..*"), "a login")
-- That login was inside, and the farm goes on: the way out still asks. After a login outside it is paused, and nothing more is asked
for _, inside in ipairs({ true, false }) do
    farm(); kill(); C.fire("PLAYER_LOGOUT"); if not inside then world.kind, world.name, world.id = "none", "Kalimdor", 1 end
    T.load(true); ns = T.ns(); C.wait(5); assert(has("Ton farm précédent est toujours en pause%..*")); C.wait(1); C.press(inside and "Reprendre" or "Rester en pause"); same(run().paused, not inside or nil); go("none", "Kalimdor", 1); same(has(LEFT) and true or false, inside, "the way out")
end
-- A farm in progress of an older version, that was outside its dungeon or not
for _, away in ipairs({ true, false }) do
    farm(); kill(); names[7267] = "Ukorz"; C.fire("PLAYER_LOGOUT"); local old = MurgoldDB.active["Player-1"]; old.at, old.away = nil, away or nil
    T.load(false); ns = T.ns(); C.wait(1); same(asks() and true or false, away, "older save")
end
-- A dungeon whose final boss is not known still asks after each boss
farm(); go("party", "Donjon inconnu", 999); kill(378, "Grubbis"); C.wait(1); assert(has("Grubbis est mort%..*") and has("Continuer"))
farm(); kill(); MurgoldDB.autoStop = nil; loot(BOSS); goes("turned off"); MurgoldDB.autoStop = true; ends("turned on")
-- A pause takes the offer: it goes on without an end
farm(); kill(); loot(BOSS); SlashCmdList.MURGOLD("pause"); goes("paused"); assert(run().paused); SlashCmdList.MURGOLD("pause"); C.wait(1); same(run().paused, nil); goes("after the pause")

-- Not in a fight, nor while other corpses are opened; a combat state that is hidden counts as a fight
farm(); kill(); loot(BOSS); combat = true; goes("a fight"); combat = "hidden"; secret = "hidden"; goes("hidden"); combat, secret = false, nil; ends()
farm(); kill(); loot(BOSS); for _ = 1, 5 do C.wait(3); loot(TRASH) end; assert(run(), "still looting"); ends()

-- A fight that ends long after the loot leaves the time to open its corpses, also a short one between two looks
farm(); kill(); loot(BOSS); combat = true; C.wait(20); combat = false; C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); assert(run(), "just after the fight"); loot(TRASH); C.wait(3); assert(run(), "its corpses"); ends()
farm(); kill(); loot(BOSS); C.wait(3); C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); assert(run(), "a short fight"); ends()
farm(); kill(); names[7267] = "Ukorz"; C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(3); loot(BOSS); combat = true; C.wait(20); combat = false; C.wait(3); assert(run(), "a fight after a /reload"); ends()
farm(); kill(); names[7267] = "Ukorz"; C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(3); loot(BOSS); C.wait(3); C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); assert(run(), "a short fight after a /reload"); ends()

-- An item left on the boss keeps the farm until it is taken
farm(); kill(); open(BOSS, ITEM, OTHER); take(ITEM); close(); goes("full bags"); open(BOSS, OTHER); take(OTHER); close(); ends()
-- Several sides: asked after each one, and it ends by itself after the last, in any order
local function side(id, name, npc, guid) kill(id, name, { { creatureID = npc } }); C.wait(1); return function() loot(guid) end end
local BARON, BALNAZZAR = "Creature-0-4621-329-76516-10440-00001", "Creature-0-4621-329-76516-10813-00002"
local function living() return side(478, "Balnazzar", 10813, BALNAZZAR) end
local function undead() return side(484, "Baron", 10440, BARON) end
local function strat() farm(true); SlashCmdList.MURGOLD("rec"); MurgoldDB.runs, MurgoldDB.autoStop = {}, true; go("party", "Stratholme", 329); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(TRASH); C.wait(10); same(run().instance, 329) end
for _, order in ipairs({ { living, undead, "Balnazzar" }, { undead, living, "Baron" } }) do
    for _, click in ipairs({ true, false }) do -- answered, or not
        strat(); local take_ = order[1](); assert(has(order[3] .. ", le boss final, est mort%..*")); take_(); goes("one side"); assert(has(order[3] .. ".*")); if click then C.press("Continuer") end
        take_ = order[2](); assert(not asks(), "nothing left to do"); goes("not looted yet"); take_(); ends("both sides")
    end
end
for id, last in pairs({ [229] = { 275, 3069 }, [329] = { 478, 484 }, [429] = { 346, 361, 368 } }) do local one = { instance = id, boss = {} }; for _, boss in ipairs(last) do same(ns.Offers.whole(one), false, id .. " has another side"); one.boss[#one.boss + 1] = { id = boss } end; same(ns.Offers.whole(one), true, id) end
strat(); living()(); living()(); goes("the same side twice"); assert(has("Balnazzar.*")); C.press("Stop"); same(#MurgoldDB.runs, 1)
-- A wing of the monastery is a dungeon of its own: one last boss is enough. Without the number of the dungeon: asked
farm(true); SlashCmdList.MURGOLD("rec"); MurgoldDB.runs, MurgoldDB.autoStop = {}, true; go("party", "Monastère écarlate", 189); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(TRASH); C.wait(10); kill(448, "Herod"); C.wait(1); assert(not asks()); loot(BOSS); ends("one wing")
farm(); run().instance = nil; kill(); C.wait(1); assert(has(ASK)); loot(BOSS); goes("a hidden number")
-- A farm of the open world that enters a dungeon is asked there, as before: nothing would ask it outside
farm(); SlashCmdList.MURGOLD("rec"); MurgoldDB.runs = {}; go("none", "Kalimdor", 1); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(TRASH); C.wait(10); same(run().kind, "world"); go("party", "Zul'Farrak", 209); kill(); C.wait(1); assert(has(ASK)); loot(BOSS); goes("a farm of the open world"); assert(has(ASK))
-- A farm that goes on in the dungeon of another: its last bosses are not the ones of this farm, so they are asked. Back in its own it ends by itself again
farm(); go("party", "Stratholme", 329); assert(has("Enregistrer le donjon")); C.press("Continuer"); living()(); goes("one side, of another farm"); assert(has("Balnazzar.*")); C.press("Continuer"); go("party", "Zul'Farrak", 209); kill(); C.wait(1); assert(not asks()); loot(BOSS); ends("back in its own")
-- Recorded in its place instead, the new farm has its own
farm(); go("party", "Les Mortemines", 36); C.press("Enregistrer le donjon"); C.wait(1); same(run().instance, 36); same(run().auto, nil, "by a click"); same(#MurgoldDB.runs, 1); loot(TRASH); C.wait(10); kill(2747, "VanCleef", { { creatureID = 639 } }); C.wait(1); assert(not asks()); loot("Creature-0-4621-36-76516-639-00001"); C.wait(9); same(run(), nil); same(#MurgoldDB.runs, 2)
-- Only alone. In a group, or when the game hides its size, the question of before, and nothing ends by itself
local function party(size) world.group, group = size, size ~= nil end
farm(); party(5); kill(); C.wait(1); assert(has(ASK)); loot(BOSS); goes("in a group"); assert(has(ASK)); C.press("Continuer"); party(); goes("alone later, after Continue")
farm(); party(2); kill(); loot(BOSS); goes(); party(); C.wait(1); assert(not asks()); ends("the group is over, the boss looted")
farm(); kill(); loot(BOSS); C.wait(1); party(3); C.wait(1); assert(has(ASK)); goes("a group before the end")
farm(); world.group = "size"; secret = "size"; kill(); C.wait(1); assert(has(ASK)); loot(BOSS); goes("hidden size"); secret, world.group = nil, nil

-- Left for longer than a roll lasts, with other corpses opened since: still not over
farm(); kill(); open(BOSS, ITEM, OTHER); take(ITEM); close(); C.wait(310); loot(TRASH); goes("left for long"); open(BOSS, OTHER); goes("open again"); take(OTHER); close(); ends()
farm(); kill(); open(BOSS, ITEM, OTHER); take(ITEM); close(); C.wait(310); open(BOSS, OTHER); take(OTHER); close(); ends("opened again after a long time")

-- The game hides the creatures, or gives none: the name finds the boss, also after a /reload
for _, units in ipairs({ { { creatureID = "hidden" } }, { "hidden" }, "hidden", {} }) do farm(); secret = "hidden"; names[7267] = "Ukorz"; kill(nil, nil, units); loot(BOSS); ends("by its name") end
farm(); kill(nil, nil, {}); loot(BOSS); goes("nothing to know it by"); assert(not asks())
farm(); kill(); names[7267] = "Ukorz"; C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(3); assert(run() and not asks()); loot(BOSS); ends("after a /reload")
-- The events in the other order, or one of them alone
farm(); C.fire("ENCOUNTER_END", UKORZ, "Ukorz", 1, 5, 1, { { creatureID = 7267 } }); C.fire("BOSS_KILL", UKORZ, "Ukorz"); loot(BOSS); ends("the other order")
farm(); names[7267] = "Ukorz"; C.fire("BOSS_KILL", UKORZ, "Ukorz"); loot(BOSS); ends("BOSS_KILL alone")

-- The game hides the name of the dungeon at the kill, or a boss of a damaged save has no id: the same
farm(); C.hidden["Zul'Farrak"] = true; secret = "Zul'Farrak"; kill(); C.hidden["Zul'Farrak"], secret = nil, nil; loot(BOSS); ends("a hidden name")
farm(); kill(); C.hidden["Zul'Farrak"] = true; secret = "Zul'Farrak"; go("party", "Zul'Farrak", 209); C.hidden["Zul'Farrak"], secret = nil, nil; loot(BOSS); ends("a hidden name on the next floor")
strat(); table.insert(run().boss, 1, { t = 1 }); living()(); goes("one side"); undead()(); ends("a boss without an id")
-- An error in here ends nothing, and the farm goes on
farm(); kill(); local due, units = ns.Ending.due, ns.Ending.units; ns.Ending.due, ns.Ending.units = function() error("broken") end, function() error("broken") end; local was = run().seconds; kill(594, "Gahz'rilla"); C.wait(9); assert(run() and run().seconds >= was + 9, "the time goes on"); SlashCmdList.MURGOLD("rec"); same(run(), nil); same(#MurgoldDB.runs, 1); same(MurgoldDB.runs[1].at, nil)
ns.Ending.due, ns.Ending.units = due, units

-- Outside the dungeon the offer is another one: the player answers
farm(); kill(); loot(BOSS); world.kind, world.name, world.id = "none", "Kalimdor", 1; C.fire("PLAYER_ENTERING_WORLD", false, false); combat = true; C.wait(4); combat = false; goes("left"); assert(has("Tu es sorti du donjon%..*"))

-- The next farm knows nothing of the last one
farm(); kill(); loot(BOSS); ends(); C.wait(2); SlashCmdList.MURGOLD("rec"); loot(TRASH); C.wait(30); assert(run()); same(#MurgoldDB.runs, 1)
C.fire("BOSS_KILL", UKORZ, "Ukorz"); C.wait(30); assert(run(), "the corpse of the last farm"); loot(BOSS); C.wait(30); assert(run(), "the creatures of the last farm"); same(#MurgoldDB.runs, 1)

-- By itself or by hand, the start and the end are the same: the screen, the chat and the saved farm
local function seen() local list = {}; C.each(function(w) if w.kind == "FontString" and w:IsVisible() and (w.text or "") ~= "" then list[#list + 1] = C.plain(w.text) end end); table.sort(list); return table.concat(list, " | ") end
local function text(value) if type(value) ~= "table" then return tostring(value) end local list = {}; for key, one in pairs(value) do list[#list + 1] = tostring(key) .. "=" .. text(one) end; table.sort(list); return "{" .. table.concat(list, ",") .. "}" end
local function frames() for _ = 1, 9 do C.frame() end end
local function play(auto, theme)
    for i = #chat, 1, -1 do chat[i] = nil end
    combat, group, secret, names, slots, world.dead, C.now, C.clock = false, false, nil, {}, {}, nil, 1000, 1790000000
    MurgoldDB = { v = 1, theme = theme }; world.kind, world.name, world.id = "none", "Kalimdor", 1; T.load(true); ns = T.ns(); C.wait(5)
    MurgoldDB.noAutoStart, MurgoldDB.quiet, MurgoldDB.autoStop = not auto or nil, true, auto or nil
    world.kind, world.name, world.id = "party", "Zul'Farrak", 209; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(2); if not auto then ns.Recorder.toggle() end
    for _ = 1, 3 do C.wait(1) end; frames(); local started = seen(); C.wait(600); kill(); loot(BOSS)
    for _ = 1, 4 do C.wait(1) end; if not auto then C.press("Stop") end
    same(run(), nil, auto and "by itself" or "by hand"); C.wait(1); frames(); return { started, seen(), text(MurgoldDB.runs), table.concat(chat, " | ") }
end
for _, theme in ipairs({ "murgold", "forever" }) do
    local auto, hand = play(true, theme), play(false, theme)
    for i, what in ipairs({ "the bar", "the result", "the saved farm", "the chat" }) do same(auto[i], hand[i], what) end
    assert(auto[1]:find("Stop") and auto[2]:find("Farm terminé") and auto[2]:find("Voir le farm") and auto[4]:find("farm commencé") and auto[4]:find("farm terminé"), "they are there")
end

print("ok")

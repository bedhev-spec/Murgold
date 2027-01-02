-- A paused farm with both automatic settings on: only the player ends the pause. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world = T.C, T.same, T.has, T.world
world.auto = true
local ns
local function run() return (ns.Recorder.current()) end
local function go(kind, name, id) world.kind, world.name, world.id = kind, name, id; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(4); C.wait(1) end -- the second one: a question counts a click half a second after it came
local function pause() SlashCmdList.MURGOLD("pause"); C.wait(2) end
local function coin() C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or") end
local function fresh() world.kind, world.name, world.id, world.group = "none", "Kalimdor", 1, nil; MurgoldDB = { v = 1, autoStop = true }; T.load(true); ns = T.ns(); C.wait(5) end
local function kill() C.fire("BOSS_KILL", 600, "Ukorz"); C.fire("ENCOUNTER_END", 600, "Ukorz", 1, 5, 1, { { creatureID = 7267 } }); C.wait(2) end
for _, loot in ipairs({ true, false }) do
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(2); if loot then coin() end; local one = run(); pause(); go("party", "Zul'Farrak", 209)
    same(run(), one); assert(one.paused and has("Enregistrer le donjon"), "asks, loot " .. tostring(loot))
    C.press("Enregistrer le donjon"); C.wait(2); assert(run() ~= one and not run().paused); same(run().instance, 209)
end
fresh(); SlashCmdList.MURGOLD("rec"); C.wait(2); coin(); local one = run(); pause(); world.group = 3; go("party", "Zul'Farrak", 209); same(run(), one); assert(one.paused and not has("Enregistrer le donjon"), "group")
fresh(); go("party", "Zul'Farrak", 209); one = run(); assert(one, "auto"); coin(); pause(); go("none", "Kalimdor", 1); go("party", "Zul'Farrak", 209); same(run(), one); assert(one.paused and has("Reprendre") and has("Stop farm") and not has("Enregistrer le donjon"), "its own dungeon again")
kill(); C.wait(60); same(run(), one); assert(one.paused and has("Reprendre"), "a boss changes nothing"); same(#one.boss, 0)
pause(); assert(not one.paused and not has("Reprendre")); same(one.offer, nil); C.wait(60); same(run(), one, "resumed: no stop"); go("none", "Kalimdor", 1); assert(has("Tu es sorti du donjon%..*"), "way out asks")
-- A last boss that dies after a pause ends the farm as ever: its loot is in it
Enum.LootSlotType = { None = 0, Item = 1, Money = 2 }; function GetLootSlotType() return 1 end; function GetLootSlotInfo() return 1, "Objet", 1 end; function InCombatLockdown() return false end; function IsFishingLoot() return false end
LOOT_ITEM_SELF = "Vous recevez : %s."
local slots, BOSS, ITEM = 0, "Creature-0-4621-209-76516-7267-00001", T.link(20, "Plastron")
function GetNumLootItems() return slots end; function GetLootSourceInfo(i) if i <= slots then return BOSS, 1 end end; function GetLootSlotLink() return ITEM end
local function open(take) slots = 1; C.fire("LOOT_READY"); C.fire("LOOT_OPENED", true, false); if take then C.fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(ITEM)) end; slots = 0; C.fire("LOOT_CLOSED") end
fresh(); go("party", "Zul'Farrak", 209); coin(); pause(); C.wait(20); pause(); one = run(); assert(one and not one.paused); kill(); C.wait(20); same(run(), one, "not looted yet"); open(true); for _ = 1, 5 do C.wait(3) end; same(run(), nil, "after a pause"); same(MurgoldDB.runs[1], one); same(#one.items, 1); same(one.boss[1].id, 600)
print("ok")

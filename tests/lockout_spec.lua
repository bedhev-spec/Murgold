-- How many dungeons are left this hour: what counts as a new one, when its hour is over, and what the game refuses. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, world, chat = T.C, T.same, T.world, T.chat
INSTANCE_RESET_SUCCESS, INSTANCE_RESET_FAILED, INSTANCE_RESET_FAILED_OFFLINE = "%s a été réinitialisé.", "Impossible de réinitialiser %s. Il y a encore des joueurs à l'intérieur.", "Impossible de réinitialiser %s. Des joueurs sont déconnectés."
TRANSFER_ABORT_TOO_MANY_INSTANCES = "Vous êtes entré dans trop d'instances récemment."
local MIN = 60
local ns
local player = UnitGUID
function UnitGUID(unit) if unit == "target" then return world.target end return player() end
function GetNumLootItems() return world.corpse and 1 or 0 end
function GetLootSourceInfo(slot) assert(slot == 1 and world.corpse, "no such slot"); return world.corpse, 1 end
function IsFishingLoot() return false end
local function left(count, minutes, why) local a, b = ns.Lockout.left(); same(a, count, why); same(b, minutes, why) end
local function screen(login, reload) C.fire("PLAYER_ENTERING_WORLD", login or false, reload or false) end
local function into(id) world.kind, world.name, world.id = "party", "Zul'Farrak", id or 209; screen() end
local function out() world.kind, world.dead = "none", nil; screen() end
local function say(text) C.fire("CHAT_MSG_SYSTEM", text) end
local function reset() say("Zul'Farrak a été réinitialisé.") end
local function fresh(save) world.kind, world.me, world.target, world.corpse, MurgoldDB = "none", "Player-1", nil, nil, save; T.load(true); ns = T.ns() end
-- A creature of a copy, and the player who targets one.
local function creature(copy, id, kind) return ("%s-0-5012-%d-%d-7272-00004C7A1B"):format(kind or "Creature", id or 209, copy) end
local function target(...) world.target = creature(...); C.wait(3); world.target = nil end
-- One whole visit: this many minutes inside, then the reset.
local function visit(minutes, id) into(id); C.wait((minutes or 1) * MIN); out(); reset() end
local function lines() local n = 0; for _, text in ipairs(chat) do if text:find("prochain donjon") then n = n + 1 end end return n, chat[#chat] end

-- Nothing to tell before the first dungeon. It counts at the entrance, without a farm and in a group too
fresh(); left(nil); into(); left(4); same(ns.Recorder.current(), nil); fresh(); world.group = 5; into(); left(4); world.group = nil
-- The same copy: the next floor, a /reload, a death and the way back, out and in again without a reset
screen(); left(4); T.load(false); ns = T.ns(); left(4); world.dead = true; world.kind = "none"; screen(); C.wait(5); into(); world.dead = nil; left(4); out(); C.wait(MIN); into(); left(4, nil, "no reset")
-- After a reset it is a new one; also when the game says that players are still inside. Players who are offline: no reset
out(); reset(); left(4, nil, "a reset alone uses nothing"); into(); left(3); out(); say("Impossible de réinitialiser Zul'Farrak. Il y a encore des joueurs à l'intérieur."); into(); left(2)
out(); say("Impossible de réinitialiser Zul'Farrak. Des joueurs sont déconnectés."); into(); left(2, nil, "offline"); say("Rexxar a atteint le niveau 42."); left(2)
-- A reset while inside, by the leader: the copy the player is in stays the same
reset(); screen(); left(2)
-- Another dungeon counts with the others; each has its own copy
fresh(); into(209); out(); into(70); left(3); out(); into(209); left(3, nil, "still the first copy"); into(70); left(3, nil, "straight from one into the other"); fresh(); into(209); into(70); left(3)
-- A battleground and the open world are none
fresh(); world.kind, world.name = "pvp", "Goulet"; screen(); C.wait(5); left(nil)

-- The hour begins with the way out or the reset, whichever is last, never while inside
fresh(); into(); C.wait(90 * MIN); left(4); out(); C.wait(59 * MIN); left(4); C.wait(MIN + 3); left(nil, nil, "an hour after the way out")
fresh(); into(); C.wait(MIN); out(); C.wait(30 * MIN); reset(); C.wait(59 * MIN); left(4, nil, "an hour after the reset"); C.wait(MIN + 3); left(nil)
-- None left: the minutes until the oldest one is over, then one more each time
fresh(); for _ = 1, 5 do visit(6) end; left(0, 36); C.wait(35 * MIN + 30); left(0, 1, "never 0 minutes"); C.wait(MIN); left(1); C.wait(6 * MIN); left(2)
-- In the fifth one: nothing is left although it is not over yet
fresh(); for _ = 1, 4 do visit(6) end; into(); left(0, 42)
-- The game lets the player into a sixth: for it the oldest one was over
out(); reset(); into(); left(0, 48); C.wait(48 * MIN + 3); left(1)
-- An older copy that was entered again is no longer the oldest
fresh(); into(209); C.wait(MIN); into(70); C.wait(MIN); out(); C.wait(10 * MIN); into(209); for _, id in ipairs({ 90, 43, 47 }) do C.wait(MIN); into(id) end; out(); left(0, 47)

-- Refused: one line in the chat, not one for each step in the entrance. The line of the game may come in red on the screen or in the chat
fresh(); for _ = 1, 5 do visit(6) end; local before = lines(); say(TRANSFER_ABORT_TOO_MANY_INSTANCES); local count, text = lines(); same(count, before + 1); same(text, "Murgold : prochain donjon dans ~36 min.")
C.fire("UI_ERROR_MESSAGE", 1, TRANSFER_ABORT_TOO_MANY_INSTANCES); same(lines(), before + 1); C.wait(10); C.fire("UI_ERROR_MESSAGE", 1, TRANSFER_ABORT_TOO_MANY_INSTANCES); same(lines(), before + 2)
-- Refused although some should be left, because of dungeons entered without the addon: none is left, until the oldest known one is over
fresh(); visit(6); C.wait(20 * MIN); visit(6); left(3); before = lines(); say(TRANSFER_ABORT_TOO_MANY_INSTANCES); left(0, 34); same(lines(), before + 1); reset(); C.wait(34 * MIN + 3); left(4, nil, "a reset after it changes nothing")
-- Nothing known at all: no line, as nobody knows when
fresh(); before = lines(); say(TRANSFER_ABORT_TOO_MANY_INSTANCES); left(nil); same(lines(), before)

-- A logout resets what was left behind, a /reload does not. A login inside is the same copy
fresh(); into(); out(); T.load(false); ns = T.ns(); into(); left(4, nil, "/reload"); out(); T.load(true); ns = T.ns(); left(4); into(); left(3, nil, "login"); T.load(true); ns = T.ns(); left(3); screen(); left(3, nil, "login inside")
-- A reset that the game tells after the login, before the next entrance: the hour begins with it. Later it is one of another copy
fresh(); into(); out(); T.load(true); ns = T.ns(); C.wait(30 * MIN); reset(); C.wait(40 * MIN); left(4); C.wait(20 * MIN + 3); left(nil)
fresh(); into(); out(); T.load(true); ns = T.ns(); C.wait(30 * MIN); into(); out(); reset(); left(3); C.wait(30 * MIN + 3); left(4)
-- One that was told before the logout keeps its time
fresh(); into(); out(); reset(); T.load(true); ns = T.ns(); C.wait(30 * MIN); reset(); C.wait(30 * MIN + 3); left(nil)
-- The login of a character that the game hides until after the next loading screen
fresh(); into(); out(); world.me = nil; T.load(true); ns = T.ns(); screen(); world.me = "Player-1"; C.wait(3); into(); left(3, nil, "a login all the same")
-- Each character has its own
world.me = "Player-2"; world.kind = "none"; T.load(true); ns = T.ns(); left(nil); into(); left(4); world.me = "Player-1"; world.kind = "none"; T.load(true); ns = T.ns(); left(3); world.me = "Player-1"

-- The number of the copy, from a creature. Another number: a new copy, although nobody told of a reset. The old one gets back the time of its own way out
fresh(); into(); target(1); out(); C.wait(30 * MIN); into(); C.wait(10 * MIN); left(4); target(2); left(3, nil, "another copy"); C.wait(20 * MIN); left(4, nil, "an hour after the way out of the first"); out(); C.wait(MIN); into(); target(2); left(4)
fresh(); into(); target(1); out(); C.wait(30 * MIN); into(); target(2); out(); reset(); left(3); C.wait(30 * MIN); left(4, nil, "the later reset was not one of the first copy")
-- The same from a corpse, also when it only comes with the second event, and from a vehicle
for index, event in ipairs({ "LOOT_READY", "LOOT_OPENED" }) do fresh(); into(); target(1, 209, "Vehicle"); out(); into(); C.fire("LOOT_READY"); left(4); world.corpse = creature(index + 1); C.fire(event, true, false); world.corpse = nil; left(3, nil, event) end
-- Two dungeons, or two servers, may have the same number
fresh(); into(209); target(1); into(70); target(1, 70); left(3); fresh(); into(); target(1); out(); into(); world.target = creature(1):gsub("5012", "5013"); C.wait(3); left(3); world.target = nil
-- The next floor is the same copy. A second number without a loading screen is not believed
fresh(); into(); target(1); screen(); target(1); left(4, nil, "a floor"); target(2); left(4, nil, "no screen between them")
-- The same number: no new copy, whatever was told or taken for a reset. It is open again, for the next entrance too
fresh(); into(); target(1); out(); reset(); into(); left(3); target(1); left(4, nil, "it was not reset"); out(); into(); left(4, nil, "open again")
out(); T.load(true); ns = T.ns(); into(); left(3); target(1); left(4, nil, "the login reset nothing")
-- So with five: the one that seemed over for the game counts again
fresh(); for copy = 1, 5 do into(); target(copy); C.wait(6 * MIN); out(); if copy < 5 then reset() end end; left(0, 36); reset(); into(); left(0, 42); target(5); left(0, 36)
-- A copy whose number was not seen takes the first one, and keeps it
fresh(); into(); out(); into(); target(3); left(4); out(); into(); target(3); left(4); out(); into(); target(4); left(3)
-- Back in an older one although another was open
fresh(); into(); target(1); out(); reset(); into(); target(2); out(); C.wait(10 * MIN); into(); target(1); left(3); out(); C.wait(50 * MIN); left(4, nil, "the second one kept its time")
-- No creature of this dungeon, or hidden: nothing changes
for _, guid in ipairs({ "Player-1", creature(2, 70), creature(2, 209, "Pet"), creature(2, 209, "GameObject"), "Creature-0-5012", {} }) do
    fresh(); into(); target(1); out(); into(); world.target = guid; if type(guid) == "table" then C.hidden[guid] = true end; C.wait(3); left(4); C.hidden = {}; target(2); left(3, nil, "the next one counts")
end
fresh(); into(); target(1); out(); into(); world.corpse = creature(2); C.hidden[world.corpse] = true; C.fire("LOOT_READY"); left(4, nil, "a hidden corpse"); C.hidden, world.corpse = {}, nil
world.target = creature(2); C.wait(3); out(); C.wait(3); left(3, nil, "outside"); world.target = nil

-- What the game hides for a moment: the character, the dungeon, its id. It counts once they are there
fresh(); world.kind, world.me = "party", nil; T.load(true); ns = T.ns(); left(nil); reset(); say(TRANSFER_ABORT_TOO_MANY_INSTANCES); world.me = "Player-1"; C.wait(3); left(4); same(ns.Recorder.current(), nil)
fresh(); into(); out(); world.kind, world.id = "party", nil; T.load(true); ns = T.ns(); C.wait(3); left(4, nil, "no id yet"); world.id = 209; C.wait(3); left(4, nil, "a login inside, its id came later"); screen(); left(4)
local veil, real = {}, IsInInstance; C.hidden[veil] = true; IsInInstance = function() return veil end; C.wait(3); left(4); IsInInstance = real; C.wait(3); left(4, nil, "the same copy")
C.hidden[INSTANCE_RESET_SUCCESS] = true; say(INSTANCE_RESET_SUCCESS); out(); into(); left(4, nil, "a hidden line"); C.hidden = {}
-- A client without these sentences
local sentence = TRANSFER_ABORT_TOO_MANY_INSTANCES; TRANSFER_ABORT_TOO_MANY_INSTANCES, INSTANCE_RESET_FAILED = nil, nil; say(sentence); left(4); INSTANCE_RESET_FAILED = "Impossible %s."; TRANSFER_ABORT_TOO_MANY_INSTANCES = sentence

-- A damaged save, a clock that went back
for _, entered in ipairs({ 5, { ["Player-1"] = "x" }, { ["Player-1"] = 5 }, { ["Player-1"] = { 5, {}, { at = "x" }, { at = 0 / 0 } } } }) do fresh({ v = 1, entered = entered }); left(nil); into(); left(4) end
fresh({ v = 1, entered = { ["Player-1"] = { { instance = 70, at = C.clock + 1e6, over = true } } } }); left(4); C.wait(61 * MIN); left(nil, nil, "never longer than an hour")
same(C.reported[1], nil)

print("ok")

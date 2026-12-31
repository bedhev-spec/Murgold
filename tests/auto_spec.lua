-- Alone at the entrance of a dungeon: the farm that starts by itself (off with the setting noAutoStart). The question in its place is in entry_spec. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world, chat = T.C, T.same, T.has, T.world, T.chat
world.auto = true
local ns
local QUESTION = "Commencer un farm en solo %?"
local function run() return (ns.Recorder.current()) end
local function screen() C.fire("PLAYER_ENTERING_WORLD", false, false) end
local function into(name, id) world.kind, world.name, world.id = "party", name or "Zul'Farrak", id or 209; screen() end
local function out() world.kind, world.name, world.id = "none", "Kalimdor", 1; screen() end
local function fresh(db) world.kind, world.name, world.id, world.dead, world.group, MurgoldDB = "none", "Kalimdor", 1, nil, nil, db; T.load(true); ns = T.ns(); C.wait(5) end
local function coin() C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or") end
local function macro() SlashCmdList.MURGOLD("rec") end

-- On for a new player and in an older save: after the loading screen the farm is there, without a question
fresh(); same(MurgoldDB.noAutoStart, nil); into(); C.wait(1); same(run(), nil, "still loading"); C.wait(1); same(run().place, "Zul'Farrak"); same(run().kind, "dungeon"); assert(not has(QUESTION)); C.wait(1); assert(has("Stop farm"))
assert(table.concat(chat, "|"):find("farm commencé, Zul'Farrak", 1, true), "the chat tells it")
fresh({ v = 1, quiet = true }); into(); C.wait(3); assert(run() and not has(QUESTION), "the question was off")
-- Kept like any other, and nothing of it says how it began
coin(); C.wait(60); macro(); same(run(), nil); same(#MurgoldDB.runs, 1); same(MurgoldDB.runs[1].auto, nil)
-- Stopped by hand: not again in this visit, but at the next one
C.wait(30); screen(); C.wait(5); same(run(), nil, "the next floor"); out(); C.wait(3); into(); C.wait(3); assert(run(), "next visit")

-- Nor when it is stopped just after a loading screen, or when the game hides the place, the number or the name of the dungeon for a moment
for _, paused in ipairs({ true, false }) do fresh(); macro(); C.wait(2); coin(); if paused then SlashCmdList.MURGOLD("pause"); C.wait(2) end; into(); C.wait(1); macro(); same(run(), nil); C.wait(9); same(run(), nil, "stopped at the door"); same(#MurgoldDB.runs, 1); out(); C.wait(3); into(); C.wait(3); assert(run(), "the next visit") end
do
    local real, veil = IsInInstance, {}; C.hidden[veil] = true
    fresh(); into(); C.wait(3); coin(); C.wait(2); macro(); same(run(), nil); IsInInstance = function() return veil end; screen(); C.wait(5); IsInInstance = real; screen(); C.wait(5); same(run(), nil, "a hidden place")
    for _, what in ipairs({ 209, "Zul'Farrak" }) do C.hidden[what] = true; screen(); C.wait(5); C.hidden[what] = nil; screen(); C.wait(5); same(run(), nil, "hidden: " .. what) end
    C.hidden[209], C.hidden["Zul'Farrak"] = true, true; screen(); C.wait(5); C.hidden[209], C.hidden["Zul'Farrak"] = nil, nil; screen(); C.wait(5); same(run(), nil, "both hidden")
    out(); C.wait(3); into(); C.wait(3); assert(run(), "the next visit")
    fresh(); C.hidden[209], C.hidden["Zul'Farrak"] = true, true; into(); C.wait(3); coin(); C.wait(2); macro(); C.hidden[209], C.hidden["Zul'Farrak"] = nil, nil; screen(); C.wait(5); same(run(), nil, "both hidden at the entrance")
end

-- Off: the question of before, or nothing when it is off too
fresh(); MurgoldDB.noAutoStart = true; into(); C.wait(3); assert(has(QUESTION) and not run())
fresh(); MurgoldDB.noAutoStart, MurgoldDB.quiet = true, true; into(); C.wait(3); assert(not has(QUESTION) and not run())

-- Not in a group, nor when the game hides its size, in the open world, in a battleground, or after a login or a /reload inside
fresh(); world.group = 3; into(); C.wait(5); same(run(), nil, "group"); world.group = nil; C.wait(5); same(run(), nil, "alone later")
fresh(); C.hidden[0] = true; world.group = 0; into(); C.wait(5); same(run(), nil, "hidden"); C.hidden[0] = nil
fresh(); screen(); C.wait(5); same(run(), nil, "open world"); world.kind, world.name = "pvp", "Goulet"; screen(); C.wait(5); same(run(), nil, "battleground")
for _, login in ipairs({ true, false }) do fresh(); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; T.load(login); ns = T.ns(); C.wait(5); same(run(), nil, "already inside") end
-- A group that forms later changes nothing
fresh(); into(); C.wait(3); world.group = 5; C.fire("GROUP_ROSTER_UPDATE"); C.wait(5); assert(run())
-- With a gamepad too: there is nothing to click
Enum.InputDeviceInterfaceType, C_InputInterfaceStyle = { Gamepad = 2 }, { GetCurrentStyle = function() return 2 end }; fresh(); into(); C.wait(3); assert(run(), "gamepad"); C_InputInterfaceStyle = nil

-- A farm in progress stays; a paused one of another place asks, also when the question of the entrance is off
fresh(); macro(); C.wait(2); coin(); local one = run(); into(); C.wait(5); same(run(), one); same(one.auto, nil)
for _, quiet in ipairs({ false, true }) do
    fresh(); MurgoldDB.quiet = quiet or nil; macro(); C.wait(2); coin(); one = run(); SlashCmdList.MURGOLD("pause"); C.wait(2); into(); C.wait(5); same(run(), one); assert(one.paused and has("Enregistrer le donjon"))
end

-- One that records in the dungeon of another keeps the question too, and starts nothing beside it
for _, quiet in ipairs({ false, true }) do
    fresh(); MurgoldDB.quiet = quiet or nil; into(); C.wait(3); coin(); one = run(); into("Uldaman", 70); C.wait(5); same(run(), one); assert(has("Enregistrer le donjon") and has("Continuer")); C.wait(30); same(run(), one, "no answer")
    C.press("Enregistrer le donjon"); C.wait(3); assert(run() ~= one); same(run().instance, 70); same(run().auto, nil); same(#MurgoldDB.runs, 1)
end
-- Left without any loot: thrown away, it does not go on in the open world. A manual one does, as before
fresh(); into(); C.wait(60); out(); C.wait(5); same(run(), nil); same(#MurgoldDB.runs, 0); assert(not has("Stop farm")); into(); C.wait(3); assert(run(), "the next visit")
fresh(); into(); C.wait(1); macro(); C.wait(3); one = run(); same(one.auto, nil); out(); C.wait(5); same(run(), one, "manual")
-- With loot it stays, and asks as before
fresh(); into(); C.wait(3); coin(); one = run(); out(); C.wait(5); same(run(), one); assert(has("Tu es sorti du donjon%..*"))
-- Not for a ghost that runs back, not after a pause of the player, and also after a /reload
fresh(); into(); C.wait(3); one = run(); world.dead = true; out(); C.wait(5); same(run(), one, "ghost"); into(); C.wait(3); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(5); same(run(), one)
fresh(); into(); C.wait(3); one = run(); SlashCmdList.MURGOLD("pause"); C.wait(2); out(); C.wait(5); same(run(), one, "paused"); SlashCmdList.MURGOLD("pause"); C.wait(5); same(run(), one, "and goes on"); same(one.paused, nil)
fresh(); into(); C.wait(3); C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(5); assert(run(), "/reload"); out(); C.wait(5); same(run(), nil)

-- A place that the game hides is not the way out
fresh(); into(); C.wait(3); one = run(); local real, veil = IsInInstance, {}; C.hidden[veil] = true; IsInInstance = function() return veil end; C.fire("PLAYER_UNGHOST"); C.wait(5); same(run(), one, "hidden place"); same(one.place, "Zul'Farrak", "still of its dungeon"); IsInInstance = real
world.kind = veil; C.fire("PLAYER_UNGHOST"); C.wait(5); same(run(), one, "hidden kind of place"); same(one.kind, "dungeon"); world.kind, world.name = "pvp", "Goulet"; screen(); C.wait(5); same(run(), nil, "a battleground is another place")
fresh(); into(); C.wait(3); IsInInstance = function() return veil end; C.fire("PLAYER_UNGHOST"); C.wait(5); world.kind, world.name, world.id = "none", "Kalimdor", 1; IsInInstance = real; C.wait(3); same(run(), nil, "told later, without an event")
-- A ghost that takes the spirit healer has left; out and in again at the door has not; straight into another dungeon it takes that place
fresh(); into(); C.wait(3); world.dead = true; out(); C.wait(5); assert(run()); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(5); same(run(), nil, "spirit healer")
fresh(); into(); C.wait(3); one = run(); out(); C.wait(1); into(); C.wait(5); same(run(), one, "at the door")
fresh(); into(); C.wait(3); into("Uldaman", 70); C.wait(5); same(run().place, "Uldaman"); same(run().instance, 70)
-- A farm that only came back, after the game hid the character, is not one that started by itself
fresh(); macro(); C.wait(2); one = run(); same(one.auto, nil); C.fire("PLAYER_LOGOUT"); world.me = veil; T.load(true); ns = T.ns(); C.wait(1); same(run(), nil); world.me = "Player-1"; ns.Recorder.auto(); assert(run()); same(run().auto, nil, "came back")

-- The macro pressed at the same moment does not stop it; a second later it does
fresh(); into(); C.wait(2); assert(run()); macro(); assert(run(), "same moment"); C.wait(2); macro(); same(run(), nil)

print("ok")

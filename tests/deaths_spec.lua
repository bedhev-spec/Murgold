-- The level of the character and its deaths, saved with each farm and shown on the pages.
local T = dofile("tests/window_support.lua")
local C, same, has, world, farm = T.C, T.same, T.has, T.world, T.farm
local SECRET = {}
C.hidden[SECRET] = true
MurgoldDB = nil; T.load(true); C.wait(5)
local ns = T.ns()
local function rec() C.wait(2); SlashCmdList.MURGOLD("rec"); C.wait(1); return ns.Recorder.current() end
local function die() world.dead = true; C.fire("PLAYER_DEAD") end
local function live() world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(3) end
local function loot() C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or") end

-- A death before the farm is not one of the farm. Neither is the same death, told again after Start
die(); C.wait(3); local run = rec(); same(run.level, 42); same(run.deaths, 0); C.fire("PLAYER_DEAD"); same(run.deaths, 0, "died before the farm"); live()
-- One death is counted once: told twice, as a ghost through a loading screen, and after a /reload as a corpse
die(); same(run.deaths, 1); C.fire("PLAYER_DEAD"); C.wait(6); C.fire("PLAYER_DEAD"); same(run.deaths, 1, "told again"); C.fire("PLAYER_ALIVE"); C.fire("PLAYER_DEAD"); same(run.deaths, 1, "its spirit released"); C.fire("PLAYER_ENTERING_WORLD", false, false); C.fire("PLAYER_DEAD"); same(run.deaths, 1, "a ghost")
world.dead = nil; C.fire("PLAYER_ENTERING_WORLD", false, false); C.fire("PLAYER_DEAD"); same(run.deaths, 1, "a ghost the game does not show yet")
live(); die(); same(run.deaths, 2, "alive in between")
-- Dead again at once: brought back as a corpse, then as a ghost
world.dead = nil; C.fire("PLAYER_ALIVE"); die(); same(run.deaths, 3, "a corpse brought back"); C.fire("PLAYER_ALIVE"); world.dead = nil; C.fire("PLAYER_UNGHOST"); die(); same(run.deaths, 4, "a ghost brought back")
-- The game shows it alive only after the event
C.fire("PLAYER_ALIVE"); world.dead = nil; C.wait(3); die(); same(run.deaths, 5, "alive, told late")
C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.fire("PLAYER_DEAD"); C.wait(3); run = ns.Recorder.current(); same(run.deaths, 5, "a corpse after a /reload"); live(); die(); same(run.deaths, 6); live()
-- The level is the one at the start, and stays
world.level = 43; C.wait(3); same(run.level, 42); loot(); C.wait(2); rec(); same(MurgoldDB.runs[1].level, 42); same(MurgoldDB.runs[1].deaths, 6)
die(); same(MurgoldDB.runs[1].deaths, 6, "after Stop"); live()
-- The game hides the level: the farm starts all the same
world.level = SECRET; run = rec(); same(run.level, nil); same(run.deaths, 0); loot(); C.wait(2); rec(); same(#MurgoldDB.runs, 2); world.level = nil
-- A farm in progress of an older version: no count that starts in its middle
run = rec(); run.level, run.deaths = nil, nil; die(); same(run.deaths, nil); live(); loot(); C.wait(2); rec(); same(MurgoldDB.runs[3].deaths, nil)

-- On the page of the farm
ns.open()
local function shown(more, others)
    local one = farm(1, "Tanaris", "world", 9, 3600, more)
    MurgoldDB.runs = others or {}; table.insert(MurgoldDB.runs, one); ns.Run.changed(one); ns.State.farm(one); C.press("Résumé")
end
shown({ level = 42, deaths = 2 }); assert(has("Niveau 42 · 2 morts")); shown({ level = 42, deaths = 1 }); assert(has("Niveau 42 · 1 mort")); shown({ level = 42, deaths = 0 }); assert(has("Niveau 42"))
shown({ deaths = 2 }); assert(has("2 morts")); shown({}); assert(not has("Niveau.*") and not has(".*morts?")); shown({ deaths = 0 }); assert(not has(".*morts?"))
-- Without a line about them, no room is left for one
local function graph() return T.at("Or au cours du farm")[2] end
local above = graph(); shown({ level = 42, deaths = 0 }); same(graph() - above, 18)
-- Beside the other farms of the place; one of another character has its name there
local older, unknown, other = farm(2, "Tanaris", "world", 20, 3600, { level = 40, deaths = 1 }), farm(3, "Tanaris", "world", 30, 1800), farm(4, "Tanaris", "world", 40, 3600, { level = 60, guid = "Player-2", who = "Jaina" })
local function line(run, words) return has(C.plain(ns.Text.when(run.start)) .. " · " .. words) end
shown({ level = 42, deaths = 0 }, { unknown, older }); assert(line(older, "1 h 00 · niv%. 40") and line(unknown, "30 min"), table.concat(C.texts(MurgoldWindow), "\n")); shown({}, { other }); assert(line(other, "Jaina"))
-- And on the page of a dungeon
local cave = farm(5, "Uldaman", "dungeon", 5, 3600, { level = 41, deaths = 0, instance = 70 }); MurgoldDB.runs = { cave }; ns.Run.changed(cave); ns.State.set("place", ns.Run.spot(cave)); assert(line(cave, "1 h 00 · niv%. 41"), table.concat(C.texts(MurgoldWindow), "\n"))

print("ok")

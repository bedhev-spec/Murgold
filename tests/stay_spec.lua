-- A farm that starts or stops changes nothing that the player looks at in the window. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has = T.C, T.same, T.has
local ns, State

local function fresh(none)
    MurgoldDB = nil; T.world.kind, T.world.name = "none", "Kalimdor"; T.load(true); ns = T.ns(); State = ns.State; C.wait(5)
    if not none then for i = 1, 30 do MurgoldDB.runs[i] = T.farm(i, i % 2 == 0 and "Uldaman" or "Azshara", i % 2 == 0 and "dungeon" or "world", 20 + i * 9, 1800, { ev = { 60, 1, 0, 500 * i } }); ns.Run.changed(MurgoldDB.runs[i]) end end
end
local function live() return (ns.Recorder.current()) end
local function loot() local run = live(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500) end
local function macro() C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3) end
local function button() C.wait(5); C.press(live() and "Stop farm" or "Démarrer"); C.wait(3) end
-- All that the player chose, as one text
local FIELDS = { "page", "tab", "at", "big", "graph", "run", "ses", "sesTab", "all", "place", "mob", "zone", "sort", "mobSort", "placeSort", "span", "ask", "hello" }
local function look()
    local list = {}
    for i, name in ipairs(FIELDS) do list[i] = name .. "=" .. tostring(State[name]) end
    for _, name in ipairs({ "find", "folded", "back" }) do for key, value in pairs(State[name]) do if type(value) == "table" then for inner in pairs(value) do list[#list + 1] = name .. "." .. key .. "." .. tostring(inner) end else list[#list + 1] = name .. "." .. key .. "=" .. tostring(value) end end end
    table.sort(list); return table.concat(list, " ")
end
local function stays(why, turn) local before = look(); turn(); same(look(), before, why) end

-- Every page, by the macro and by the button of the window, with loot and without: not at the start, not at the stop
for _, page in ipairs({ "gold", "ses", "all", "places", "world", "mobs", "opts" }) do
    for _, turn in ipairs({ macro, button }) do
        for _, some in ipairs({ true, false }) do
            fresh(); ns.open(page); C.wait(1); same(State.page, page)
            stays(page .. ": start", turn); assert(live()); if some then loot() end; stays(page .. ": while it goes on", function() C.wait(30) end); stays(page .. ": stop", turn); same(live(), nil); same(#MurgoldDB.runs, some and 31 or 30)
        end
    end
end

-- In the middle of something: an older farm on its tab, on the second page of the list, in another order, with a search, a closed section, a large graph
local function deep()
    fresh(); ns.open("all"); State.set("sort", "ah"); State.set("at", 2); State.run = MurgoldDB.runs[7]; State.set("tab", "loot"); C.wait(1)
end
for _, turn in ipairs({ macro, button }) do
    deep(); same(State.at, 2); stays("deep: start", turn); loot(); stays("deep: stop", turn); deep(); stays("deep: start", turn); stays("deep: stop without loot", turn)
end
fresh(); ns.open("all"); State.search("all", "azshara"); State.fold("recent"); stays("search: start", macro); loot(); stays("search: stop", macro); assert(State.find.all == "azshara")
fresh(); ns.open("all"); State.grow(); assert(State.big and has("Réduire")); stays("large: start", macro); loot(); stays("large: stop", macro); assert(State.big and has("Réduire"))
fresh(); ns.open("all"); State.confirm(); stays("question: start", macro); stays("question: stop", macro); assert(State.ask)

-- The farm in progress, chosen by the player: it stays there as a finished one, on the same tab
fresh(); ns.open("all"); macro(); loot(); State.set("run", live()); State.set("tab", "loot"); local run = live(); assert(has("En cours · .*")); stays("chosen: stop", macro); assert(State.run == run and run.id and State.tab == "loot" and not has("En cours · .*"))
-- It goes into a dungeon, seen from the page of the open world
fresh(); ns.open("world"); macro(); State.set("run", live()); T.world.kind, T.world.name = "party", "Uldaman"; stays("into a dungeon", function() C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3) end); same(live().kind, "dungeon"); assert(State.run == live()); loot(); stays("out of its page: stop", macro)
-- Stopped without loot it is gone: the newest farm takes its place, and nothing else moves; its large graph closes
fresh(); ns.open("all"); State.set("at", 2); macro(); State.run = live(); State.set("tab", "sum"); macro(); same(State.run, ns.Farms.newest("all")); assert(State.run.id); same(State.page, "all"); same(State.at, 2)
fresh(); ns.open("all"); macro(); State.set("run", live()); State.grow(); assert(State.big); macro(); same(State.big, false); assert(State.run.id)
-- Nothing was there to look at: the first farm shows
fresh(true); ns.open("all"); same(State.run, nil); macro(); same(State.run, live()); macro(); same(State.run, nil); macro(); loot(); macro(); same(State.run, MurgoldDB.runs[1])
-- It starts by itself at the entrance of a dungeon
T.world.auto = true; fresh(); ns.open("ses"); T.world.kind, T.world.name, T.world.id = "party", "Uldaman", 70; stays("by itself", function() C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(5) end); assert(live(), "it started")

print("ok")

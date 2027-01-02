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
local FIELDS = { "page", "tab", "at", "big", "graph", "run", "ses", "sesTab", "all", "place", "mob", "zone", "sort", "mobSort", "placeSort", "span", "ask", "hello", "menu", "optTab", "whole" }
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
    fresh(); ns.open("all"); State.set("sort", "gold"); State.set("at", 2); State.run = MurgoldDB.runs[7]; State.set("tab", "loot"); C.wait(1)
end
-- The detail stays where it was scrolled to, and the same farm is lit in the list
local function detail() local view; C.each(function(w) if w.kind == "ScrollFrame" and w:IsVisible() and w.scripts.OnMouseWheel then view = w end end, MurgoldWindow); return view end
local function lit() local list = {}; C.each(function(w) if w.kind == "Button" and w.cells and w.on and w:IsVisible() then list[#list + 1] = w.name.text .. C.plain(w.sub.text) end end, MurgoldWindow); return table.concat(list, "|") end
fresh(); ns.open("all"); State.set("run", MurgoldDB.runs[1]); C.wait(1); local view = detail(); C.wheel(view, -1); local down, row = view.offset, lit(); assert(down > 0 and row ~= ""); macro(); same(view.offset, down, "start"); same(lit(), row); loot(); macro(); same(view.offset, down, "stop"); same(lit(), row)
for _, turn in ipairs({ macro, button }) do
    deep(); same(State.at, 2); stays("deep: start", turn); loot(); stays("deep: stop", turn); deep(); stays("deep: start", turn); stays("deep: stop without loot", turn)
end
fresh(); ns.open("all"); State.search("all", "azshara"); State.fold("recent"); stays("search: start", macro); loot(); stays("search: stop", macro); assert(State.find.all == "azshara")
fresh(); ns.open("all"); State.grow(); assert(State.big and has("Réduire")); stays("large: start", macro); loot(); stays("large: stop", macro); assert(State.big and has("Réduire"))
-- An open list of periods, a tab of the settings
fresh(); ns.open("gold"); C.press("30 jours"); assert(State.menu); stays("menu: start", macro); stays("menu: stop", macro); assert(State.menu)
fresh(); ns.open("opts"); C.press("Farms"); stays("settings: start", macro); stays("settings: stop", macro)
fresh(); ns.open("all"); State.confirm(); stays("question: start", macro); stays("question: stop", macro); assert(State.ask)

-- The farm in progress, chosen by the player: it stays there as a finished one, on the same tab
fresh(); ns.open("all"); macro(); loot(); State.set("run", live()); State.set("tab", "loot"); local run = live(); assert(has("En cours · .*")); stays("chosen: stop", macro); assert(State.run == run and run.id and State.tab == "loot" and not has("En cours · .*"))
-- It goes into a dungeon, seen from the page of the open world
fresh(); ns.open("world"); macro(); State.set("run", live()); T.world.kind, T.world.name = "party", "Uldaman"; stays("into a dungeon", function() C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); ns.open() end); same(live().kind, "dungeon"); assert(State.run == live()); loot(); stays("out of its page: stop", macro)
-- From there a click on another farm of the dungeon opens the list that has it, and one of the open world stays; the search is not lost
State.search("world", "azshara"); State.set("run", MurgoldDB.runs[3]); same(State.page, "world"); same(State.find.world, "azshara"); State.set("run", MurgoldDB.runs[2]); same(State.page, "all"); same(State.find.world, "azshara"); same(State.run, MurgoldDB.runs[2])
-- Stopped without loot it is gone: the newest farm takes its place, and nothing else moves; its large graph closes
fresh(); ns.open("all"); State.set("at", 2); macro(); State.run = live(); State.set("tab", "sum"); macro(); same(State.run, ns.Farms.newest("all")); assert(State.run.id); same(State.page, "all"); same(State.at, 2)
fresh(); ns.open("all"); macro(); State.set("run", live()); State.grow(); assert(State.big); macro(); same(State.big, false); assert(State.run.id)
-- On the page of the open world it is the newest of these, and a large graph of another page stays open
fresh(); MurgoldDB.runs[31] = T.farm(31, "Uldaman", "dungeon", 5, 1800); ns.Run.changed(MurgoldDB.runs[31]); ns.open("world"); macro(); State.set("run", live()); macro(); same(State.run, MurgoldDB.runs[1]); same(State.page, "world")
fresh(); ns.open("all"); macro(); State.set("run", live()); State.set("page", "ses"); State.grow("gold"); assert(State.big and has("Réduire")); macro(); assert(State.run.id and State.big and has("Réduire")); same(State.page, "ses")
-- The page of the open world without a farm of its own: no "press Start farm" while one is in progress in a dungeon
T.world.kind, T.world.name, T.world.id = "none", "Kalimdor", 1; fresh(); MurgoldDB.runs = {}; T.load(false); ns = T.ns(); State = ns.State; C.wait(5); ns.open("world"); assert(has("Aucun farm%. .*")); macro(); T.world.kind, T.world.name, T.world.id = "party", "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); C.wait(3)
assert(not MurgoldWindow:IsShown(), "the game closes it behind a loading screen"); ns.open(); same(State.page, "world"); same(live().kind, "dungeon"); assert(has("0 farm") and not has("Aucun farm%. .*")); State.search("world", "z"); assert(has("Aucun farm trouvé%.")); State.search("world", ""); macro(); assert(has("Aucun farm%. .*")); T.world.kind, T.world.name, T.world.id = "none", "Kalimdor", 1
-- The farm on the screen had no loot and is gone at the click: no large graph of another one
fresh(); ns.open("all"); macro(); State.set("run", live()); C.wait(5); SlashCmdList.MURGOLD("rec"); State.grow("gold"); same(State.big, false); assert(State.run.id)
-- "Voir le farm" over an open list of periods: it does not stay open where nobody sees it
fresh(); ns.open("gold"); C.press("30 jours"); same(State.menu, true); State.farm(MurgoldDB.runs[1]); same(State.menu, false)
-- "Voir le farm" closes the welcome too, as a page of the menu does
fresh(); ns.open("ses"); macro(); loot(); macro(); C.wait(1); State.set("hello", true); C.press("Voir le farm"); same(State.hello, false); same(State.page, "all")
-- Nothing was there to look at: the first farm shows
fresh(true); ns.open("all"); same(State.run, nil); macro(); same(State.run, live()); macro(); same(State.run, nil); macro(); loot(); macro(); same(State.run, MurgoldDB.runs[1])
-- It starts by itself at the entrance of a dungeon
T.world.auto = true; fresh(); ns.open("ses"); T.world.kind, T.world.name, T.world.id = "party", "Uldaman", 70; stays("by itself", function() C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(5); ns.open() end); assert(live(), "it started")

print("ok")

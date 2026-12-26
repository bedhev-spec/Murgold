-- The panel with the result of a farm that was just stopped. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world, chat = T.C, T.same, T.has, T.world, T.chat
local ns
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local function up() return MurgoldResult ~= nil and MurgoldResult:IsShown() end
local function rec() C.wait(2); SlashCmdList.MURGOLD("rec") end
local function fresh(rates)
    world.kind, world.name, world.id, world.group, MurgoldDB, MurgoldResult = "party", "Uldaman", 70, nil, nil, nil
    T.load(true); ns = T.ns(); C.wait(5)
    for i, rate in ipairs(rates or {}) do MurgoldDB.runs[i] = T.farm(i, "Uldaman", "dungeon", 100 - i, 3600, { items = {}, ev = { 1, 1, 0, rate } }) end
end
-- A farm of this many seconds that gives copper.
local function farm(copper, seconds, repair)
    rec(); local run = ns.Recorder.current(); C.wait(seconds)
    if copper then ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, copper) end
    run.repair = repair or 0; SlashCmdList.MURGOLD("rec"); C.wait(1)
    return run
end

-- Against the usual here: 10g per hour
local USUAL = { 90000, 100000, 110000 }
for _, one in ipairs({ { 122000, "22 % de mieux que d'habitude ici" }, { 82000, "18 % de moins que d'habitude ici" }, { 104000, "Comme d'habitude ici" }, { 96000, "Comme d'habitude ici" } }) do
    fresh(USUAL); farm(one[1], 3600); assert(up(), one[2]); assert(has("Uldaman", MurgoldResult) and has("1 h 00") and has("Or estimé avec HV") and has("Par heure") and has(one[2]), table.concat(C.texts(), "\n")); assert(not has("Réparations"))
end
fresh(); farm(5000, 3600, 229); assert(has("Pas encore assez de farms ici pour comparer") and has("Réparations") and has(money(229)) and has("non déduites"))
fresh({ 0, 0, 0 }); farm(5000, 3600); assert(has("Pas encore assez de farms ici pour comparer"), "nothing to divide by")
fresh(USUAL); farm(5000, 200); assert(has("Moins de 5 minutes : trop peu pour une moyenne") and not has("Par heure"))
fresh(USUAL); farm(5000, 300); assert(has("Par heure") and has("40 % de moins que d'habitude ici") and has(money(60000)))
fresh(USUAL); Auctionator = nil; farm(5000, 3600); assert(has("Or via vendeur") and has("Auctionator n'est pas chargé : pas de prix HV") and not has("Par heure")); Auctionator = {}

-- The colour of the answer, the auction gold and not the vendor one, and the space under the last line, with or without repairs
local function color(text) local _, _, w = C.find(text, 1, MurgoldResult); return table.concat(w.tint, " ", 1, 3) end
local function space(text) local a, b = C.box(select(3, C.find(text, 1, MurgoldResult))), C.box(select(3, C.find("Fermer", 1, MurgoldResult)).parent); return b[2] - a[2] - a[4] / 2 end
fresh(USUAL); farm(122000, 3600); same(color("22 %% de mieux.*"), table.concat(ns.Skin.color.up, " ", 1, 3)); local gap = space("22 %% de mieux.*"); local p, b = C.box(MurgoldResult), C.box(select(3, C.find("Fermer")).parent); assert(math.abs(p[2] + p[4] - b[2] - b[4] - 24) < .01)
fresh(USUAL); rec(); local two = ns.Recorder.current(); C.wait(3600); two.items = { { link = T.link(10, "Dent"), vendor = 5000, ah = 82000 } }; ns.Run.add(two, 1, ns.Run.source(two, 8127), 1, 1); two.repair = 229; local read = ns.Prices.read; ns.Prices.read = function() return true end; SlashCmdList.MURGOLD("rec"); C.wait(1); ns.Prices.read = read
same(color("22 %% de moins.*"), table.concat(ns.Skin.color.down, " ", 1, 3)); assert(has(money(77900)) and not has(money(5000)), "less the 5 % of the auction house"); assert(math.abs(space("non déduites") - gap) < 8, "the buttons go down with the repairs")

-- Where the bar was put
fresh(); MurgoldDB.bar = { "TOPLEFT", "TOPLEFT", 100, -200 }; farm(5000, 60); same(C.box(MurgoldResult)[1], 100); same(C.box(MurgoldResult)[2], 200)

-- Items the game had not loaded: said, then the panel follows their price
fresh(USUAL); rec(); local run = ns.Recorder.current(); C.wait(3600); run.items = { { link = T.link(10, "Dent") }, { link = T.link(11, "Bâton") } }; ns.Run.add(run, 1, ns.Run.source(run, 8127), 1, 1)
SlashCmdList.MURGOLD("rec"); C.wait(1); assert(has("2 objets sans prix, non comptés"))
run.items[1].vendor = 122000; ns.Run.changed(run); C.wait(1); assert(has("1 objet sans prix, non compté")); run.items[2].vendor = 0; ns.Run.changed(run); C.wait(1); assert(has("22 %% de mieux.*"))

-- No loot: nothing but its line in chat
fresh(); local lines = #chat; farm(nil, 60); assert(not up()); same(chat[#chat], "Murgold : farm sans butin, non gardé."); same(#chat, lines + 2)
-- Loot: one line, no amount
farm(5000, 60); same(chat[#chat], "Murgold : farm terminé, Uldaman, 1 min."); same(#chat, lines + 4)

-- It stays: time, a fight, a loading screen. It goes: its button, Escape, the next farm, a /reload
C.wait(600); world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); assert(up()); C.press("Fermer"); assert(not up()); C.wait(5); assert(not up(), "closed for good")
farm(5000, 60); C.wait(1); C.escape(); assert(not up()); C.wait(5); assert(not up(), "Escape too")
farm(5000, 60); rec(); C.wait(1); assert(not up() and has("Stop farm")); C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(5); assert(not up(), "no loot: the old one does not come back")
farm(5000, 60); T.load(false); ns = T.ns(); C.wait(5); assert(not has("Voir le farm"))

-- The second click of a double click on Stop farm presses nothing
fresh(); farm(5000, 60); C.press("Voir le farm"); C.press("Fermer"); assert(up() and not MurgoldWindow); C.wait(1); assert(up()); C.press("Fermer"); assert(not up())
farm(5000, 60); C.wait(1); C.press("Voir le farm"); assert(not up()); assert(MurgoldWindow:IsShown()); same(ns.State.run, MurgoldDB.runs[#MurgoldDB.runs]); same(ns.State.page, "all"); same(ns.State.tab, "sum")
-- Also when a graph was large, or a question open, at the last look in the window
C.escape(); farm(5000, 60); ns.State.big, ns.State.ask = true, true; C.wait(1); C.press("Voir le farm"); assert(not ns.State.big and not ns.State.ask); assert(has("Or au cours du farm"))

-- The window is open. On this farm: no panel. Elsewhere its page stays, and the panel comes when it is closed
farm(5000, 60); same(ns.State.page, "all"); C.wait(3); C.escape(); C.wait(3); assert(not up(), "seen in the window")
ns.open("ses"); rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); C.wait(3); ns.State.set("page", "ses"); C.wait(3); SlashCmdList.MURGOLD("rec"); C.wait(3)
same(ns.State.page, "ses"); assert(not up()); C.escape(); C.wait(1); assert(up(), "after the window"); ns.open("ses"); C.wait(1); assert(not up()); C.escape(); C.wait(3); assert(not up())

-- The question at the entrance takes its place
world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); farm(5000, 60); assert(up())
world.kind = "party"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); assert(has("Commencer un farm en solo %?") and not up())
C.press("Non merci")

-- An error in the panel: the farm is stopped and kept, and the next one starts
world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3)
local count, was = #MurgoldDB.runs, ns.Farms.numbers
rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); C.wait(3); ns.Farms.numbers = function() error("broken") end
SlashCmdList.MURGOLD("rec"); assert(not pcall(C.wait, 1), "the panel did fail"); C.wait(3); C.wait(3); -- told once
    same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, count + 1)
SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current(), "the next one"); ns.Farms.numbers = was

-- Also the very first one: nothing half empty stays, and the next farm has its panel
fresh(); was = ns.Farms.numbers; rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); C.wait(3); ns.Farms.numbers = function() error("broken") end
SlashCmdList.MURGOLD("rec"); assert(not pcall(C.wait, 1)); assert(not up()); C.wait(3); ns.Farms.numbers = was; farm(5000, 60); assert(up() and has(money(5000)))

-- The repairs are on the page of the farm too
farm(5000, 60, 229); C.wait(1); C.press("Voir le farm"); assert(C.line("Réparations " .. money(229) .. " non déduites"), table.concat(C.texts(), "\n")); assert(select(3, C.find(money(229))).number, "in the font of numbers")

-- An error of another addon in the chat keeps neither the prices nor the panel away
fresh(); local chatted, read, asked = DEFAULT_CHAT_FRAME.AddMessage, ns.Prices.read, 0
rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 5000); run.items[1] = run.items[1] or { link = "item:1" }; C.wait(3)
DEFAULT_CHAT_FRAME.AddMessage = function() error("chat") end; ns.Prices.read = function(...) asked = asked + 1; return read(...) end
assert(not pcall(SlashCmdList.MURGOLD, "rec")); DEFAULT_CHAT_FRAME.AddMessage, ns.Prices.read = chatted, read; C.wait(1); assert(up()); assert(asked > 0, "the prices were read")

-- Nor does an error while reading the repairs
fresh(); rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 5000); run.repair = 40; C.wait(3); ns.Wear.read = function() error("wear") end
SlashCmdList.MURGOLD("rec"); C.wait(2); assert(up() and has(money(40))); C.press("Fermer")

-- On the page of the farm, the repairs, a note and the usual gold take the place of the last enemies
fresh(USUAL); rec(); run = ns.Recorder.current(); for i = 1, 12 do MurgoldDB.npc[i] = "Foe" .. i; ns.Run.add(run, 1, ns.Run.source(run, i), 0, 1000 * i) end
C.wait(400); SlashCmdList.MURGOLD("rec"); C.wait(1); C.wait(1); C.press("Voir le farm"); run.items = { { link = T.link(10, "Bâton"), vendor = 5 } }
local function foes() ns.Run.changed(run); ns.Window.draw(); local count = 0; for _, text in ipairs(C.texts()) do if text:find("^Foe") then count = count + 1 end end return count end
run.repair = 0; same(foes(), 8); run.repair = 40; same(foes(), 7)

print("ok")

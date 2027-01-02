-- The panel with the result of a farm that was just stopped. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world, chat = T.C, T.same, T.has, T.world, T.chat
local ns
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local function up() return MurgoldResult ~= nil and ns.Skin.here(MurgoldResult) end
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
fresh(); farm(5000, 3600, 229); assert(has("Pas encore assez de farms ici pour comparer") and has("Réparations, non déduites") and has(money(229)))
fresh({ 0, 0, 0 }); farm(5000, 3600); assert(has("Pas encore assez de farms ici pour comparer"), "nothing to divide by")
fresh(USUAL); farm(5000, 200); assert(has("Moins de 5 min : trop peu pour une moyenne") and not has("Par heure"))
fresh(USUAL); farm(5000, 300); assert(has("Par heure") and has("40 % de moins que d'habitude ici") and has(money(60000)))
fresh(USUAL); Auctionator = nil; farm(5000, 3600); assert(has("Or via vendeur") and has("Par heure") and has("95 % de moins que d'habitude ici") and not has("HV", MurgoldResult), "compared at vendor prices"); Auctionator = T.shop; C.wait(1); ns.Run.changed({}); C.wait(1); assert(has("L'addon de prix n'était pas chargé : pas de prix HV%.") and has("Or via vendeur") and not has("Par heure"), "an addon that comes later says nothing about this farm")

-- It stays over the open window: another choice of price addon there changes its amounts too
fresh(USUAL); rec(); do
    local run = ns.Recorder.current(); run.items = { { link = T.link(10, "Dent"), ah = 90000, vendor = 30000 } }; C.wait(3600); ns.Run.add(run, 1, ns.Run.source(run, 8127), 1, 1); ns.open(); rec(); C.wait(1); run.items[1].ah, run.items[1].vendor = 90000, 30000; ns.Run.changed(run); C.wait(1)
    assert(has("Or estimé avec HV", MurgoldResult) and has(money(85500), MurgoldResult)); MurgoldDB.prices = "tsm"; C.wait(1); same(ns.Sources.kind(), "vendor"); assert(has("Or via vendeur", MurgoldResult) and has(money(30000), MurgoldResult) and not has(money(85500), MurgoldResult), table.concat(C.texts(MurgoldResult), " | ")); MurgoldDB.prices = nil; C.wait(1); assert(has(money(85500), MurgoldResult))
end
-- The colour of the answer, the auction gold and not the vendor one, and the space under the last line, with or without repairs
local function color(text) local _, _, w = C.find(text, 1, MurgoldResult); return table.concat(w.tint, " ", 1, 3) end
local function space(text) local a, b = C.box(select(3, C.find(text, 1, MurgoldResult))), C.box(select(3, C.find("Fermer", 1, MurgoldResult)).parent); return b[2] - a[2] - a[4] / 2 end
fresh(USUAL); farm(122000, 3600); same(color("22 %% de mieux.*"), table.concat(ns.Skin.color.up, " ", 1, 3)); local gap = space("22 %% de mieux.*"); local p, b = C.box(MurgoldResult), C.box(select(3, C.find("Fermer")).parent); assert(math.abs(p[2] + p[4] - b[2] - b[4] - 18) < .01)
fresh(USUAL); rec(); local two = ns.Recorder.current(); C.wait(3600); two.items = { { link = T.link(10, "Dent"), vendor = 5000, ah = 82000 } }; ns.Run.add(two, 1, ns.Run.source(two, 8127), 1, 1); two.repair = 229; local read = ns.Prices.read; ns.Prices.read = function() return true end; SlashCmdList.MURGOLD("rec"); C.wait(1); ns.Prices.read = read
same(color("22 %% de moins.*"), table.concat(ns.Skin.color.down, " ", 1, 3)); assert(has(money(77900)) and not has(money(5000)), "less the 5 % of the auction house"); assert(math.abs(space("Réparations, non déduites") - gap) < 8, "the buttons go down with the repairs")
fresh(); farm(5000, 3600); same(color("Pas encore assez .*"), table.concat(ns.Skin.color.body, " ", 1, 3), "no answer: quiet")

-- Behind the title the place of the farm, inside the thin line of the panel: the picture of the dungeon, or the map of the zone, never both
local function pictures()
    local list = {}
    C.each(function(w)
        if w.kind == "Texture" and w:IsVisible() and (tostring(w.file):find("LFG") or type(w.file) == "number") then
            local p, b = C.box(MurgoldResult), C.box(w); list[#list + 1] = tostring(w.file)
            assert(b[1] >= p[1] + 2 - .01 and b[2] >= p[2] + 2 - .01 and b[1] + b[3] <= p[1] + p[3] - 2 + .01 and b[2] + b[4] <= p[2] + 64 + .01, "in the head")
        end
    end, MurgoldResult)
    table.sort(list); return list
end
local LFG = "Interface\\LFGFrame\\UI-LFG-BACKGROUND-"
local function outside(map) -- a farm in the open world
    world.kind, world.id = "none", nil; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); rec(); local of = ns.Recorder.current(); of.zones = { [map] = 60 }
    ns.Run.add(of, 1, ns.Run.source(of, 8127), 0, 500); C.wait(3); of.zones = { [map] = 60 }; SlashCmdList.MURGOLD("rec"); C.wait(1); assert(up())
end
fresh(); farm(5000, 60); same(table.concat(pictures()), LFG .. "Uldaman"); assert(has("Farm terminé"))
outside(1446); local seen = pictures(); assert(#seen >= 4 and seen[1]:find("^1446"), #seen)
outside(1449); assert(pictures()[1]:find("^1449"), "another zone"); world.kind, world.id = "party", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); C.wait(1); C.press("Non merci"); farm(5000, 60); same(table.concat(pictures()), LFG .. "Uldaman", "the map is gone")
-- A dungeon without a picture, and an error of the game: the panel is whole
world.id = 999; farm(5000, 60); same(#pictures(), 0); assert(has("Uldaman") and has("Fermer"))
C.expects = true; local each = ns.MapArt.each; ns.MapArt.each = function() error("no map") end; C.reported = {}; outside(1446); same(#C.reported, 1); for _ = 1, 3 do ns.Run.changed(MurgoldDB.runs[#MurgoldDB.runs]); C.wait(1) end; same(#C.reported, 1, "told once, whatever draws it again"); assert(has("Or estimé avec HV") and has("Fermer") and #pictures() == 0); ns.MapArt.each, C.reported = each, {}; C.expects = nil

-- Where the bar was put
fresh(); MurgoldDB.bar = { "TOPLEFT", "TOPLEFT", 100, -200 }; T.load(true); ns = T.ns(); C.wait(5); farm(5000, 60); same(C.box(MurgoldResult)[1], 100); same(C.box(MurgoldResult)[2], 200)

-- Dragged like the farm bar: the place they share is saved, and the small bar stands there after it. Escape in the middle of a drag keeps the place. Its buttons still work
do
    local function slot() return MurgoldResult.points.TOPLEFT.rel end
    local function drag(x, y) MurgoldResult.scripts.OnDragStart(MurgoldResult); slot().moved = { "TOPLEFT", "TOPLEFT", x, y } end
    local function mini() for _, w in ipairs(UIParent.kids) do if w.free and w.bag and w:IsShown() then return C.box(w) end end end
    local function at(x, y) local b = C.box(MurgoldResult); same(b[1], x); same(b[2], y) end
    fresh(); farm(5000, 60); C.wait(1); drag(40, -30); MurgoldResult.scripts.OnDragStop(MurgoldResult); same(table.concat(MurgoldDB.bar, " "), "TOPLEFT TOPLEFT 40 -30"); at(40, 30)
    C.press("Fermer"); assert(not up()); C.wait(1); assert(not MurgoldResult:IsShown()); same(mini()[1], 40); farm(5000, 60); at(40, 30); C.wait(1)
    drag(70, -50); C.escape(); C.wait(0); assert(not up()); C.wait(1); assert(not MurgoldResult:IsShown()); same(table.concat(MurgoldDB.bar, " "), "TOPLEFT TOPLEFT 70 -50"); C.wait(1); same(mini()[1], 70)
    farm(5000, 60); C.wait(1); drag(90, -60); MurgoldResult.scripts.OnDragStop(MurgoldResult); at(90, 60); C.press("Voir le farm"); assert(not up() and ns.State.run == MurgoldDB.runs[#MurgoldDB.runs]); C.escape()
    -- The first result of a login comes while the farm bar is dragged: it does not put the bar back
    fresh(); rec(); C.wait(1); local bar = select(3, C.find("Stop")).parent.parent; local held = bar.points.TOPLEFT.rel
    bar.scripts.OnDragStart(bar); held.ClearAllPoints = function() error("put back in the middle of a drag") end; held.moved = { "TOPLEFT", "TOPLEFT", 55, -66 }
    ns.Run.add(ns.Recorder.current(), 1, ns.Run.source(ns.Recorder.current(), 8127), 0, 500); rec(); C.wait(1); held.ClearAllPoints = nil; assert(up()); same(table.concat(MurgoldDB.bar, " "), "TOPLEFT TOPLEFT 55 -66"); at(55, 66); C.wait(1); C.press("Fermer"); assert(not up())
    -- Stopped before the farm bar was there: all of it stays on the screen, not only the width of the small bar
    C.wait(2); assert(slot().clamp[2] < 0); ns.Recorder.start(); local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); ns.Recorder.stop(); C.wait(.1); assert(up()); same(MurgoldResult.w, 425); same(slot().clamp[2], 425 - 410)
    -- Down to the lower edge with its whole height, also after a drawing that changes it; the small bar and the farm bar take that back
    local function high() return 42 - C.box(MurgoldResult)[4] end
    local place, was = slot(), high(); assert(was < -150); same(place.clamp[4], was); run.repair = 229; ns.Run.changed(run); C.wait(1); assert(up() and high() < was, "a line more"); same(place.clamp[4], high()); same(place.clamp[2], 15)
    C.press("Fermer"); C.wait(1); assert(mini()); same(place.clamp[4], 0); assert(place.clamp[2] < 0)
    farm(5000, 60); same(place.clamp[4], high()); rec(); C.wait(1); assert(not up() and has("Stop")); same(place.clamp[4], 0); same(place.clamp[2], select(3, C.find("Stop")).parent.parent.w - 410); SlashCmdList.MURGOLD("rec"); C.wait(1)
end

-- Items the game had not loaded: said, then the panel follows their price
fresh(USUAL); rec(); local run = ns.Recorder.current(); C.wait(3600); run.items = { { link = T.link(10, "Dent") }, { link = T.link(11, "Bâton") }, { link = T.link(12, "Coffre") } }; for item, count in ipairs({ 1, 1, 1 }) do ns.Run.add(run, 1, ns.Run.source(run, 8127), item, count) end; ns.Run.add(run, 2, ns.Run.source(run, "other"), 3, -1) -- the chest is open
SlashCmdList.MURGOLD("rec"); C.wait(1); assert(has("2 objets sans prix, non comptés"))
run.items[1].vendor = 122000; ns.Run.changed(run); C.wait(1); assert(has("1 objet sans prix, non compté")); run.items[2].ah = 500; ns.Run.changed(run); C.wait(1); assert(not has("1 objet sans prix, non compté"), "it has an auction price, and is counted"); MurgoldDB.prices = "tsm"; C.wait(1); assert(has("1 objet sans prix, non compté"), "not at vendor prices"); MurgoldDB.prices = nil; C.wait(1); run.items[2].ah, run.items[2].vendor = nil, 0; ns.Run.changed(run); C.wait(1); assert(has("22 %% de mieux.*"))

-- No loot: nothing but its line in chat
fresh(); local lines = #chat; farm(nil, 60); assert(not up()); same(chat[#chat], "Murgold : farm sans butin, non gardé."); same(#chat, lines + 2)
-- Loot: one line, no amount
farm(5000, 60); same(chat[#chat], "Murgold : farm terminé, Uldaman, 1 min."); same(#chat, lines + 4)

-- It stays: time, a fight, a loading screen. It goes: its button, Escape, the next farm, a /reload
C.wait(600); world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); assert(up()); C.press("Fermer"); assert(not up()); C.wait(5); assert(not up(), "closed for good")
farm(5000, 60); C.wait(1); C.escape(); C.wait(0); assert(not up()); C.wait(5); assert(not up() and not MurgoldResult:IsShown(), "Escape too")
-- The game closes its windows by itself: that is not the player. After each of these Escape still closes the result, and one that something else took does not
for name, act in pairs({ screen = function() C.fire("PLAYER_ENTERING_WORLD", false, false) end, death = function() C.fire("PLAYER_DEAD") end, fear = function() C.fire("PLAYER_CONTROL_LOST") end, altz = function() UIParent:Hide(); C.wait(1); UIParent:Show() end,
    back = function() UIParent:Hide(); C.wait(1); C.escape(); assert(UIParent:IsShown()) end, untold = function() MurgoldResult.shown = false; C.wait(.1) end, panel = CloseAllWindows }) do
    farm(5000, 60); C.wait(1); act(); C.wait(0); assert(up(), name); C.wait(3); assert(up() and has("Farm terminé"), name); local all = CloseAllWindows; CloseAllWindows = function() end; ToggleGameMenu(); CloseAllWindows = all; C.wait(.1); assert(up(), name .. ": an Escape for something else")
    C.escape(); C.wait(0); assert(not up(), name); C.wait(5); assert(not up() and not MurgoldResult:IsShown(), name .. ": closed for good")
end
farm(5000, 60); C.wait(1); MurgoldResult.shown = false; ns.Result.hide(); C.wait(1); assert(not up(), "closed while it was hidden")
farm(5000, 60); rec(); C.wait(1); assert(not up() and has("Stop")); C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(5); assert(not up(), "no loot: the old one does not come back")
farm(5000, 60); T.load(false); ns = T.ns(); C.wait(5); assert(not has("Voir le farm"))

-- The second click of a double click on Stop farm presses nothing
fresh(); farm(5000, 60); C.press("Voir le farm"); C.press("Fermer"); assert(up() and not MurgoldWindow); C.wait(1); assert(up()); C.press("Fermer"); assert(not up())
farm(5000, 60); C.wait(1); C.press("Voir le farm"); assert(not up()); assert(MurgoldWindow:IsShown()); same(ns.State.run, MurgoldDB.runs[#MurgoldDB.runs]); same(ns.State.page, "all"); same(ns.State.tab, "sum")
-- Also when a graph was large, or a question open, at the last look in the window
C.escape(); farm(5000, 60); ns.State.big, ns.State.ask = true, true; C.wait(1); C.press("Voir le farm"); assert(not ns.State.big and not ns.State.ask); assert(has("Or au cours du farm"))

-- The window is open: the panel shows at once and over it, whatever the window has, and the window stays as it was. Open or close the window, the panel stays until it is closed
do
    local function over(why) assert(up() and MurgoldWindow:IsShown(), why); C.wait(1); MurgoldResult:ClearAllPoints(); MurgoldResult:SetPoint("TOPLEFT", MurgoldWindow, "TOPLEFT", 40, -40); C.press("Fermer"); assert(not up() and MurgoldWindow:IsShown(), why .. ": its button is over the window") end
    rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); C.wait(60); ns.State.farm(run); C.wait(3); rec(); C.wait(1); same(ns.State.run, run); over("the window has this farm"); C.wait(1)
    ns.open("all"); farm(5000, 60); C.wait(1); same(ns.State.run, run); over("the window has another farm"); C.wait(1)
    for _, page in ipairs({ "ses", "gold", "opts" }) do ns.open(page); farm(5000, 60); C.wait(1); same(ns.State.page, page); over(page); C.wait(1) end
    farm(5000, 60); C.wait(1); MurgoldWindow:Hide(); C.wait(3); assert(up(), "the window is closed"); ns.open("ses"); C.wait(3); assert(up(), "the window is opened"); C.wait(600); assert(up(), "ten minutes later")
    -- A click on the window brings it to the front of its layer: the panel is in the one above
    MurgoldWindow:SetFrameLevel(700); C.wait(1); over("the window came to the front"); farm(5000, 60); C.wait(1); over("the next one"); farm(5000, 60); C.wait(1); C.wait(1); assert(up())
    -- Prices that come late are in it too
    rec(); run = ns.Recorder.current(); run.items = { { link = T.link(10, "Dent") } }; run.from[1] = { npc = 1, looted = 1 }; ns.Run.add(run, 1, 1, 1, 1); rec(); C.wait(1); assert(has("1 objet sans prix, non compté", MurgoldResult)); run.items[1].vendor = 5000; ns.Run.changed(run); C.wait(1); assert(up() and not has("1 objet sans prix.*", MurgoldResult)); farm(5000, 60); C.wait(1)
    -- Its button opens the farm in the open window
    C.press("Voir le farm"); assert(not up()); same(ns.State.page, "all"); same(ns.State.run, MurgoldDB.runs[#MurgoldDB.runs]); C.wait(1)
    -- Its farm is deleted in the window: the panel goes, and so does one that was about to come. Another farm deleted leaves it
    farm(5000, 60); C.wait(1); ns.State.farm(MurgoldDB.runs[#MurgoldDB.runs - 1]); ns.State.delete(); C.wait(1); assert(up(), "another one"); ns.State.farm(MurgoldDB.runs[#MurgoldDB.runs]); ns.State.delete(); C.wait(1); assert(not up(), "deleted"); C.wait(3); assert(not up())
    rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); ns.Recorder.stop(); assert(ns.Recorder.done == run); ns.Farms.delete(run); C.wait(1); assert(not up(), "deleted before it came"); C.wait(3); assert(not up())
    -- The next farm takes its place; without loot there is none
    farm(5000, 60); C.wait(1); assert(up()); rec(); C.wait(1); assert(not up()); rec(); C.wait(1); assert(not up()); MurgoldWindow:Hide(); C.wait(3); assert(not up())
end

-- The question at the entrance takes its place
world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); farm(5000, 60); assert(up())
world.kind = "party"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); assert(has("Commencer un farm en solo %?") and not up())
C.wait(1); C.press("Non merci")

-- An error in the panel: the farm is stopped and kept, and the next one starts
world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3)
local count, was = #MurgoldDB.runs, ns.Farms.numbers
rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); C.wait(3); ns.Farms.numbers = function() error("broken") end
C.expects = true; SlashCmdList.MURGOLD("rec"); C.reported = {}; C.wait(1); same(#C.reported, 1, "the panel did fail"); C.wait(3); C.wait(3); C.expects = nil -- told once
    same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, count + 1)
SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current(), "the next one"); ns.Farms.numbers = was

-- Also the very first one: nothing half empty stays, and the next farm has its panel
fresh(); was = ns.Farms.numbers; rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); C.wait(3); ns.Farms.numbers = function() error("broken") end
C.expects = true; C.reported = {}; SlashCmdList.MURGOLD("rec"); C.wait(1); same(#C.reported, 1); assert(not up()); C.wait(3); ns.Farms.numbers = was; farm(5000, 60); assert(up() and has(money(5000))); C.expects = nil

-- The repairs are on the page of the farm too
farm(5000, 60, 229); C.wait(1); C.press("Voir le farm"); assert(C.line("Réparations " .. money(229)) and C.line(", il reste " .. money(4771)), table.concat(C.texts(), "\n")); assert(select(3, C.find(money(229))).number, "in the font of numbers")

-- An error of another addon in the chat keeps neither the prices nor the panel away
fresh(); local chatted, read, asked = DEFAULT_CHAT_FRAME.AddMessage, ns.Prices.read, 0
rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 5000); run.items[1] = run.items[1] or { link = "item:1" }; C.wait(3)
DEFAULT_CHAT_FRAME.AddMessage = function() error("chat") end; ns.Prices.read = function(...) asked = asked + 1; return read(...) end
C.expects = true; C.reported = {}; SlashCmdList.MURGOLD("rec"); assert(#C.reported > 0, "the game is told"); C.reported = {}; DEFAULT_CHAT_FRAME.AddMessage, ns.Prices.read = chatted, read; C.expects = nil; C.wait(1); assert(up()); assert(asked > 0, "the prices were read")

-- Nor does an error while reading the repairs
fresh(); rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 5000); run.repair = 40; C.wait(3); ns.Wear.read = function() error("wear") end
SlashCmdList.MURGOLD("rec"); C.wait(2); assert(up() and has(money(40))); C.wait(1); C.press("Fermer")

-- The dungeons left this hour, after a farm in a dungeon: nothing while three are left, a line for two and one, a band in red for none
local LEFT, NEXT = "Donjons restants cette heure", "Prochain donjon dans .*"
local function after(count, minutes) world.kind, world.id = "party", 70; fresh(); T.entered(count, minutes); farm(5000, 3600); T.entered(count, minutes); C.wait(1) end
local function gap(text) local a, b = C.box(select(3, C.find(text, 1, MurgoldResult))), C.box(select(3, C.find("Fermer", 1, MurgoldResult)).parent); return b[2] - a[2] - a[4] / 2 end
for count = 0, 2 do after(count); assert(up() and not has(LEFT, MurgoldResult) and not has(NEXT, MurgoldResult), count) end
for left = 2, 1, -1 do
    after(5 - left); assert(not has(NEXT, MurgoldResult)); local _, y = C.find(LEFT, 1, MurgoldResult); local x, same_, w = C.find(tostring(left), 1, MurgoldResult); same(same_, y, "one line"); local p = C.box(MurgoldResult); assert(math.abs(C.box(w)[1] + C.box(w)[3] - p[1] - p[3] + 24) < .01, "at the right edge")
end
local line = gap(LEFT); local high = MurgoldResult:GetHeight()
after(5); assert(not has(LEFT, MurgoldResult)); local _, _, words = C.find("Prochain donjon dans ~12 min", 1, MurgoldResult); same(table.concat(words.tint, " ", 1, 3), table.concat(ns.Skin.color.down, " ", 1, 3)); assert(math.abs(gap(NEXT) - line) < 12 and MurgoldResult:GetHeight() > high, "the panel grows with it")
local ground = 0; C.each(function(w) if w.kind == "Texture" and w:IsVisible() and w.h == 28 and w.w == 3 then ground = ground + 1 end end, MurgoldResult); same(ground, 2, "the band of the answer and this one")
-- While the panel is open: a minute less, then one is left
C.wait(60); assert(has("Prochain donjon dans ~11 min", MurgoldResult)); C.wait(11 * 60); assert(has(LEFT, MurgoldResult) and has("1", MurgoldResult) and not has(NEXT, MurgoldResult)); C.wait(20 * 60); assert(up() and not has(LEFT, MurgoldResult)); C.press("Fermer")
-- Not after a farm in the open world
fresh(); outside(1446); T.entered(5); C.wait(2); ns.Run.changed({}); C.wait(1); assert(up() and not has(NEXT, MurgoldResult)); T.entered(4); ns.Run.changed({}); C.wait(1); assert(not has(LEFT, MurgoldResult)); C.press("Fermer")

-- A guess: the sign before the number or the minutes, both in light orange, and why in a tooltip. The panel is dragged from there too. A time has the sign also when its number is known: in red, with another reason
local function warned() -- the sign: its box and its colour
    local found; C.each(function(w) if w.kind == "Texture" and w:IsVisible() and w.coord and w.coord[3] == .5 and tostring(w.file):find("Glyphs") then assert(not found, "one sign"); found = w end end, MurgoldResult); return found
end
local function tint(w) return table.concat(w.tint, " ", 1, 3) end
local DOUBT = table.concat(ns.Skin.color.few, " ", 1, 3)
for _, one in ipairs({ { 3, "2" }, { 5, "Prochain donjon dans ~12 min" } }) do
    after(one[1]); T.entered(one[1], nil, true); C.wait(1)
    local x, y, w = C.find(one[2], 1, MurgoldResult); local sign, b = C.box(warned()), C.box(w); same(tint(w), DOUBT); same(tint(warned()), DOUBT); same(sign[1] + sign[3] + 4 <= b[1] + 1, true, "before it"); assert(math.abs(sign[2] + sign[4] / 2 + ns.Skin.art.sign - y) < .01, "on its line")
    local area = C.move(x, y); same(area.wash:IsShown(), false); assert(T.tooltip():find(one[1] == 3 and "^WoW ne donne pas ce nombre" or "a manqué des donjons")); local at = MurgoldDB.bar; area.scripts.OnDragStart(area); area.scripts.OnDragStop(area); assert(MurgoldDB.bar ~= at, "dragged from there"); MurgoldDB.bar = nil; C.move(1, 1)
    T.entered(one[1]); C.wait(1); if one[1] == 3 then same(warned(), nil, "known meanwhile") else same(tint(warned()), table.concat(ns.Skin.color.down, " ", 1, 3)); C.move(x, y); assert(T.tooltip():find("à partir de ta sortie")); C.move(1, 1) end; C.press("Fermer")
end

print("ok")

-- The languages: which one, plurals, numbers and dates, and saved data that is the same in all of them. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world, farm = T.C, T.same, T.has, T.world, T.farm
local ns
local function use(language, save) C.locale = language; C.reported, MurgoldDB, MurgoldWindow, MurgoldResult = {}, save, nil, nil; T.load(true); ns = T.ns(); C.wait(2) end
local function in_(expected, call, ...) for language, text in pairs(expected) do use(language); same(C.plain(call(...)), text, language) end end

-- French, German, and English for every other client. A text without translation is in English
in_({ frFR = "Annuler", deDE = "Abbrechen", enUS = "Cancel", enGB = "Cancel", esES = "Cancel", ruRU = "Cancel" }, function() return ns.L("Cancel") end)
in_({ frFR = "Démarrer", deDE = "Farm starten", enUS = "Start farm" }, function() return ns.L("Start farm") end)
in_({ frFR = "New 5", deDE = "New 5", enUS = "New 5" }, function() return ns.L("New %1", 5) end)
C.hidden.deDE = true; use("deDE"); same(ns.L("Cancel"), "Cancel", "hidden"); C.hidden = {}
-- Values in any order, once each; a "%" of the text or of a value is only a sign. A value that misses is an error: no question with a hole in it
use("deDE"); ns.LocaleDe["%1 then %2"] = "%2 nach %1, 5 %"; same(ns.L("%1 then %2", "%2", "b%1"), "b%1 nach %2, 5 %"); assert(not pcall(ns.L, "%1 then %2", "a")); same(ns.L("%1 then %2"), "%2 nach %1, 5 %", "as it is, for Blocks.sentence")
-- One or several: 0 is singular in French only
for language, words in pairs({ frFR = "0 mort,1 mort,2 morts", enUS = "0 deaths,1 death,2 deaths", deDE = "0 Tode,1 Tod,2 Tode" }) do use(language); local list = {}; for i = 0, 2 do list[i + 1] = ns.P(i, "%1 death", "%1 deaths") end; same(table.concat(list, ","), words) end

-- Numbers, times and dates
in_({ frFR = "3g 04s", enUS = "3g 04s", deDE = "3g 04s" }, function() return ns.Prices.money(30400) end)
in_({ frFR = "1s 5c", enUS = "1s 5c", deDE = "1s 5k" }, function() return ns.Prices.money(105) end)
in_({ frFR = "4 min", enUS = "4 min", deDE = "4 Min." }, function() return ns.Text.duration(299) end); in_({ frFR = "5 min", enUS = "5 min", deDE = "5 Min." }, function() return ns.Text.duration(300) end)
in_({ frFR = "25 min", enUS = "25 min", deDE = "25 Min." }, function() return ns.Text.duration(1500) end)
in_({ frFR = "1 h 05", enUS = "1h 05m", deDE = "1:05 Std." }, function() return ns.Text.duration(3900) end)
in_({ frFR = "1er mars", enUS = "1 Mar", deDE = "1. März" }, function() return ns.Text.day(time({ year = 2026, month = 3, day = 1, hour = 12 })) end)
in_({ frFR = "21 déc.", enUS = "21 Dec", deDE = "21. Dez." }, function() return ns.Text.day(time({ year = 2026, month = 12, day = 21, hour = 12 })) end)
in_({ frFR = "Murgold : a", enUS = "Murgold: a", deDE = "Murgold: a" }, function() ns.Text.say("a"); return T.chat[#T.chat] end)
in_({ frFR = "Créature #5", enUS = "Creature #5", deDE = "Kreatur #5" }, function() return ns.Read.npcName(5) end)
for language, text in pairs({ frFR = "0,5g", enUS = "0%.5g", deDE = "0,5g" }) do use(language); ns.open("all"); ns.State.farm(farm(1, "Tanaris", "world", 9, 3600, { ev = { 60, 1, 0, 12000 } })); assert(has(text), "on the axis of a graph"); MurgoldWindow:Hide() end
-- The search: without accents, umlauts or ß
use("deDE"); same(ns.Text.plain("Größe Übel"), ns.Text.plain("grosse ubel"))

-- A save is the same whatever the language: places without a name, the boss the game hides, the offers
local function text(value) if type(value) ~= "table" then return tostring(value) end local keys, list = {}, {}; for key in pairs(value) do keys[#keys + 1] = key end; table.sort(keys, function(a, b) return tostring(a) < tostring(b) end); for i, key in ipairs(keys) do list[i] = tostring(key) .. "=" .. text(value[key]) end return "{" .. table.concat(list, ",") .. "}" end
local STILL, LEFT, LEFTNOW, DEAD = "Ton farm est toujours en cours.\nLe continuer ou l'arrêter ?", "Tu es sorti du donjon.\nArrêter le farm ?", "Tu es sorti du donjon.\nArrêter le farm, ou le mettre en pause ?", "|cffffd100Le boss|r est mort.\nSi c'était le dernier boss, ramasse ton butin, puis clique Stop farm."
local function played(language)
    C.now, world.kind, world.name, world.zone = 1000, "party", nil, nil
    use(language); local list = {}
    SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); same(run.place, "Donjon"); C.wait(60); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500)
    ns.Offers.boss(run, 5, 99); list[1] = run.offer; T.load(true); ns = T.ns(); C.wait(5); list[2] = ns.Recorder.current().offer
    SlashCmdList.MURGOLD("rec"); C.wait(5); world.kind = "none"; SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current().place, "Monde ouvert")
    return text(MurgoldDB) .. table.concat(list, "|")
end
local french = played("frFR"); same(played("enUS"), french); same(played("deDE"), french); assert(french:find("Donjon") and french:find(DEAD, 1, true), french)
world.kind, world.name, world.zone = "none", "Kalimdor", "Tanaris"

-- And one of a French client opens in the others, with their words
for language, words in pairs({ enUS = { "Dungeon", "Open world", "Your previous farm is still paused.\nKeep it or stop it?", "You left the dungeon.\nStop the farm, or pause it?", "The boss is dead.\nIf it was the last boss, take your loot, then click Stop farm.", "Ukorz, the final boss, is dead.\nTake your loot. Nothing left to kill? Click Stop farm." },
    deDE = { "Dungeon", "Offene Welt", "Deine letzte Farm ist noch pausiert.\nBehalten oder beenden?", "Du hast den Dungeon verlassen.\nFarm beenden oder pausieren?", "Der Boss ist tot.\nWar das der letzte Boss, hol dir deine Beute und klicke dann auf Stop farm.", "Ukorz, der Endboss, ist tot.\nHol dir deine Beute. Nichts mehr zu töten? Klicke auf Stop farm." },
    frFR = { "Donjon", "Monde ouvert", "Ton farm précédent est toujours en pause.\nLe garder ou l'arrêter ?", LEFTNOW, (C.plain(DEAD):gsub("clique Stop", "clique sur Stop")), "Ukorz, le boss final, est mort.\nRamasse ton butin. Plus rien à tuer ? Clique sur Stop farm." } }) do
    use(language); local mine = { farm(1, "Donjon", "dungeon", 9, 3600), farm(2, "Monde ouvert", "world", 5, 3600), farm(3, "Tanaris", "world", 3, 3600) }; MurgoldDB.runs = mine; local before = text(mine)
    ns.open("all"); assert(has(words[1]) and has(words[2]) and has("Tanaris")); for _, page in ipairs({ "all", "places", "world", "mobs", "ses" }) do ns.State.set("page", page); if language ~= "frFR" then assert(not has(".*Donjon.*") and not has(".*Monde ouvert.*"), page) end end
    same(text(mine), before, "drawn, not changed"); MurgoldWindow:Hide()
    SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); C.wait(5)
    for i, offer in ipairs({ STILL, LEFT, DEAD, "|cffffd100Ukorz|r, le boss final, est mort.\nRamasse ton butin. Plus rien à tuer ? Clique Stop farm." }) do run.offer = offer; C.wait(1); assert(has(words[i + 2]), words[i + 2]); same(run.offer, offer) end
    run.offer = "Boss final mort. Arrêter ?"; C.wait(1); assert(has(run.offer), "of an older version: as it is")
    same(C.reported[1], nil)
end

-- A dungeon without a name, in English from its entrance to the question before its farm is deleted
use("enUS"); local said = #T.chat
local function english(where) assert(has("Dungeon") or has(".*“Dungeon”.*"), where); assert(not has(".*Donjon.*"), where) end
C.now, world.kind, world.name, world.zone = C.now + 60, "party", nil, nil; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(2); assert(has("Start a solo farm?")); english("the question at the entrance")
C.wait(1); C.press("Start farm"); local run = ns.Recorder.current(); same(run.place, "Donjon"); C.wait(60); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); C.wait(1); english("the bar")
C.press("Stop"); C.wait(1); assert(MurgoldResult:IsShown()); english("the result"); MurgoldResult:Hide()
for i = said + 1, #T.chat do assert(not T.chat[i]:find("Donjon"), T.chat[i]) end; same(T.chat[#T.chat], "Murgold: farm ended, Dungeon, 1 min.")
ns.open("ses"); ns.State.grow("gold"); C.wait(1); english("the large graph"); ns.State.grow(); C.wait(1); MurgoldWindow:Hide()
ns.open("all"); ns.State.farm(MurgoldDB.runs[1]); ns.State.set("ask", true); assert(has("Delete the farm “Dungeon” from .*")); english("the question before it is deleted"); same(C.reported[1], nil)
print("ok")

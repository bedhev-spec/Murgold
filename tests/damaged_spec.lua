-- A save that was damaged, by hand or by a bug: the farm in progress still comes back and can be stopped. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has = T.C, T.same, T.has
local ns

local function fresh() MurgoldDB = nil; T.load(true); ns = T.ns(); C.wait(5) end
local function loot() local run = ns.Recorder.current(); run.items[1] = { link = T.link(10, "Bâton"), vendor = 1000, ah = 5000 }; ns.Run.add(run, 1, ns.Run.source(run, 8127), 1, 1) end

-- Each part of the farm gone, or of another type
for _, key in ipairs({ "seconds", "clock", "party", "repair", "zones", "items", "from", "ev", "boss", "path", "start", "kind", "place" }) do for _, bad in ipairs({ "gone", true, "other" }) do
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(5); local why = key .. ", " .. tostring(bad)
    C.fire("PLAYER_LOGOUT"); local farm = MurgoldDB.active["Player-1"]
    if bad == "gone" then farm[key] = nil elseif bad == true then farm[key] = true else farm[key] = type(farm[key]) == "table" and 7 or {} end
    T.load(true); ns = T.ns(); C.wait(3); assert(ns.Recorder.current(), why); assert(has("Stop"), why)
    assert(ns.Recorder.current().paused, why); ns.Recorder.current().kind = "world"; SlashCmdList.MURGOLD("pause"); assert(not ns.Recorder.current().paused, why .. ": goes on"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.wait(3); C.press("Stop"); same(ns.Recorder.current(), nil, why); same(next(MurgoldDB.active), nil, why); same(#MurgoldDB.runs, 1, why .. ": kept")
    ns.open("all"); same(ns.Run.totals(MurgoldDB.runs[1]).vendor, (key == "items" or key == "from" or key == "ev") and 50000 or 51000, why); MurgoldWindow:Hide()
end end
-- A wrong time inside a part: in the save, then while the farm runs
for _, part in ipairs({ "zones", "party" }) do
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(5); C.fire("PLAYER_LOGOUT"); MurgoldDB.active["Player-1"][part] = { [1] = {}, [1446] = {} }
    T.load(true); ns = T.ns(); C.wait(3); assert(has("Stop"), part); C.press("Stop"); same(ns.Recorder.current(), nil, part); same(#MurgoldDB.runs, 1, part .. ": kept")
    C.wait(3); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); ns.Recorder.current()[part] = { [1] = {}, [1446] = {} }; C.expects = true; C.press("Stop"); C.expects = nil; assert(has("Farm terminé") and has("Fermer"), "its result, without the picture of the place"); same(ns.Recorder.current(), nil, part .. ", running"); same(#MurgoldDB.runs, 2, part .. ", running: kept")
end
-- No farm at all in its place, or no list: the next one starts and stops
for _, save in ipairs({ { active = { ["Player-1"] = true } }, { active = 7, runs = true, sessions = "" }, 7 }) do
    fresh(); MurgoldDB = save; T.load(true); ns = T.ns(); C.wait(3); same(ns.Recorder.current(), nil); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(2); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, 1); same(MurgoldDB.runs[1].id, 1)
end
-- The last saved farm has no number: the new one is kept all the same
for _, id in ipairs({ false, "x" }) do
    fresh(); MurgoldDB.runs = { T.farm(id or nil, "Tanaris", "world", 9, 3600) }; SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(1); SlashCmdList.MURGOLD("rec"); same(#MurgoldDB.runs, 2, "kept"); same(MurgoldDB.runs[2].id, 2)
end

-- The deaths of a farm older than their count, or a wrong count: none, half a count would mislead
for _, count in ipairs({ false, "x" }) do
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.fire("PLAYER_LOGOUT"); MurgoldDB.active["Player-1"].deaths = count or nil
    T.load(true); ns = T.ns(); C.wait(3); same(ns.Recorder.current().deaths, nil); SlashCmdList.MURGOLD("pause"); assert(not ns.Recorder.current().paused); C.fire("PLAYER_DEAD"); same(ns.Recorder.current().deaths, nil); C.press("Stop"); same(#MurgoldDB.runs, 1)
end

-- A farm in progress that is whole comes back as it was: only its clock tells the /reload
do
    local function text(value)
        if type(value) ~= "table" then return tostring(value) end
        local keys = {}; for key in pairs(value) do keys[#keys + 1] = key end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        for i, key in ipairs(keys) do keys[i] = tostring(key) .. "=" .. text(value[key]) end
        return "{" .. table.concat(keys, " ") .. "}"
    end
    fresh(); T.world.at = { .4, .5 }; SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.fire("BOSS_KILL", 5, "Chef"); C.fire("PLAYER_DEAD"); C.wait(9); C.fire("PLAYER_LOGOUT")
    local farm = MurgoldDB.active["Player-1"]; assert(#farm.path == 1 and #farm.boss == 1 and farm.deaths == 1 and next(farm.zones)); local before = text(farm)
    ns.Run.mend(farm, "Player-1", 1); same(text(farm), before, "whole"); T.world.at = nil
end
-- A saved farm or session without its times is kept, and every page opens
for _, bad in ipairs({ "gone", "x" }) do
    fresh(); local one, two = T.farm(1, "Durotar", "world", 9, 3600), T.farm(2, "Tanaris", "world", 5, 3600); if bad == "gone" then bad = nil end; one.start, one.stop = bad, bad
    MurgoldDB.runs = { one, two }; MurgoldDB.sessions = { { rules = 1, guid = "Player-1", who = "Leeroy", start = bad, stop = bad, days = {}, gold = {}, from = 5, to = 9 } }; MurgoldDB.open["Player-2"] = { rules = 1, guid = "Player-2", who = "Jaina", start = bad, stop = bad, days = {}, gold = {}, from = 5, to = 9 }; C.fire("PLAYER_LOGOUT"); C.reported = {}
    T.load(true); ns = T.ns(); C.wait(3); for _, page in ipairs({ "all", "world", "ses" }) do ns.open(page); assert(MurgoldWindow:IsShown(), page); C.wait(3); MurgoldWindow:Hide() end
    same(#C.reported, 0, "no error"); same(#MurgoldDB.runs, 2, "kept"); same(MurgoldDB.sessions[1].to, 9, "kept"); same(#MurgoldDB.sessions, 2); same(MurgoldDB.sessions[2].quiet, true, "what the login before saw")
end
-- A kill without its id or its time, or no kill at all, in a finished farm and in one in progress: the kills stay, and every page opens
for _, bad in ipairs({ { t = 500, name = "Chef" }, { t = 500, id = {}, name = "Chef" }, { id = 448, name = "Chef" }, { t = "x", id = 448, name = "Chef" }, 7, "list" }) do
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.fire("PLAYER_LOGOUT")
    local function kills() return bad == "list" and 7 or { { t = 400, id = 5, name = "Herod" }, type(bad) == "table" and { t = bad.t, id = bad.id, name = bad.name } or bad } end
    MurgoldDB.runs = { T.farm(1, "Monastère", "dungeon", 9, 3600, { boss = kills() }), T.farm(2, "Monastère", "dungeon", 5, 3600, { boss = kills() }) }; MurgoldDB.active["Player-1"].boss = kills(); C.reported = {}
    T.load(true); ns = T.ns(); C.wait(3); local left = bad == "list" and 0 or bad == 7 and 1 or 2
    for _, run in ipairs({ MurgoldDB.runs[1], MurgoldDB.runs[2], (ns.Recorder.current()) }) do same(#run.boss, left, "kills"); same(#ns.Finds.bosses(run), left); ns.Finds.story(run, 5); if left > 0 then same(run.boss[1].id, 5); same(run.boss[1].t, 400) end end
    ns.Finds.together(MurgoldDB.runs)
    for _, page in ipairs({ "all", "dungeon" }) do ns.open(page); assert(MurgoldWindow:IsShown(), page); C.wait(3); MurgoldWindow:Hide() end
    ns.State.farm(MurgoldDB.runs[1]); ns.open("all"); C.wait(3); if left == 2 then assert(has("Chef.*", MurgoldWindow), "its page") end; MurgoldWindow:Hide()
    C.press("Stop farm"); same(#MurgoldDB.runs, 3, "kept"); same(#C.reported, 0, "no error")
end
-- Kills without their id, also after the next login: two bosses stay two, and one killed twice stays one, whose loot counts once
for _, id in ipairs({ false, 448 }) do for _, place in ipairs({ 1, 2 }) do
    fresh(); local chef = { { t = 500, name = "Chef" }, { t = 1500, name = "Chef" } }; chef[place].id = id or nil
    MurgoldDB.npc[3975] = "Chef"
    MurgoldDB.runs = { T.farm(1, "Monastère", "dungeon", 9, 3600, { boss = { { t = 300 }, { t = 400, name = "Herod" }, chef[1], chef[2] }, from = { { npc = 3975, looted = 2 } }, ev = { 510, 1, 0, 70, 1510, 1, 0, 9 } }) }
    for _ = 1, 2 do
        T.load(true); ns = T.ns(); C.wait(3); local lines, run = {}, MurgoldDB.runs[1]
        for _, one in ipairs(ns.Finds.sources(run)) do lines[#lines + 1] = one.name .. one.kills .. ":" .. one.ah end
        table.sort(lines); same(table.concat(lines, " "), "Boss1:0 Chef2:79 Herod1:0"); same(select(2, ns.Finds.story(run, 5)), 0, "nothing twice")
        if id then same(run.boss[3].id, id); same(run.boss[4].id, id) end
    end
end end
-- What is no farm or session, behind a hole or under a name: it goes, and the others get their times. A session without its line of gold has an empty one
do
    fresh(); local two = T.farm(2, "Tanaris", "world", 5, 3600); two.start = nil; MurgoldDB.runs = { T.farm(1, "Durotar", "world", 9, 3600), nil, 7, two, x = 7 }
    MurgoldDB.sessions = { { rules = 1, guid = "Player-1", who = "Leeroy", start = 5, stop = 4000, days = { { earned = { loot = 4 }, spent = {} } }, from = 5, to = 9 }, x = 7 }; C.fire("PLAYER_LOGOUT"); C.reported = {}
    T.load(true); ns = T.ns(); C.wait(3); same(MurgoldDB.runs.x, nil); same(two.start, two.stop); for _, page in ipairs({ "all", "ses" }) do ns.open(page); assert(MurgoldWindow:IsShown()); C.wait(3); MurgoldWindow:Hide() end
    local bare; for _, one in ipairs(MurgoldDB.sessions) do if one.start == 5 then bare = one end end; ns.open("ses"); ns.State.set("ses", bare); C.wait(3); assert(has("Leeroy.*", MurgoldWindow)); T.another(); C.press("Toutes ses sessions"); C.wait(3); MurgoldWindow:Hide(); same(#C.reported, 0)
end
-- A damaged session in progress: the gold of the new one is right from the first change, after a login and after a /reload
for _, bad in ipairs({ {}, { start = 1, stop = "x", days = {}, gold = {} }, { start = 1, stop = 1, gold = {} }, { start = 1, stop = 1, days = { 7 }, gold = {} }, { start = 1, stop = 1, days = {} }, { start = 1, stop = 1, days = {}, gold = {}, from = "x", to = 5 }, { start = 1, stop = 1, days = {}, gold = {}, from = 5, to = {} }, { start = 1, stop = 1, days = {}, gold = {}, from = {}, to = {} }, { start = 1, stop = 1, days = {}, gold = {}, to = 5 } }) do for _, login in ipairs({ true, false }) do
    fresh(); T.change(1000); C.fire("PLAYER_LOGOUT"); if bad.stop == 1 then bad.stop = time() end; MurgoldDB.open["Player-1"] = bad; C.reported = {}
    C.expects = true; T.load(login, not login); ns = T.ns(); C.wait(3); T.change(700); T.change(50); C.wait(3); same(ns.Purse.sum((ns.Purse.totals(ns.Purse.current()))), 750, tostring(login)); assert(#C.reported <= 1); C.expects = nil
end end
-- A number that no clock gives
for _, seconds in ipairs({ -90, 1 / 0, 0 / 0 }) do
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.fire("PLAYER_LOGOUT"); MurgoldDB.active["Player-1"].seconds = seconds
    T.load(true); ns = T.ns(); C.wait(3); assert(has("Stop")); local run = ns.Recorder.current(); assert(run.seconds >= 0 and run.seconds < 60, tostring(seconds)); C.press("Stop"); same(#MurgoldDB.runs, 1, "kept")
end
-- One wrong entry inside a part: no error at login, while it runs, at Stop, nor in the window
for part, bad in pairs({ items = 7, from = 7, boss = 7, path = 7, ev = "x", clock = {} }) do
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.fire("PLAYER_LOGOUT"); local list = MurgoldDB.active["Player-1"][part]; list[math.max(#list, 1)] = bad
    T.load(true); ns = T.ns(); T.world.at = { .4, .5 }; C.wait(1); SlashCmdList.MURGOLD("pause"); assert(not ns.Recorder.current().paused, part .. ": goes on"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.fire("BOSS_KILL", 5, "Chef"); C.wait(4); ns.open("all"); C.press("Stop"); C.wait(3)
    same(#MurgoldDB.runs, 1, part .. ": kept"); ns.open("all"); assert(has("Tanaris", MurgoldWindow), part); T.world.at = nil; MurgoldWindow:Hide()
end
-- The route breaks while the farm runs: only the route is lost
fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); ns.Recorder.current().path = { { map = 1446, {} } }; C.press("Stop"); same(#MurgoldDB.runs, 1); same(MurgoldDB.runs[1].path, nil); assert(MurgoldDB.runs[1].items[1].vendor); C.wait(1); ns.open("all"); assert(has("Tanaris", MurgoldWindow)); MurgoldWindow:Hide()
-- The name and the level of the character: none is better than a wrong one
fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.fire("PLAYER_LOGOUT"); MurgoldDB.active["Player-1"].who, MurgoldDB.active["Player-1"].level = {}, true
T.load(true); ns = T.ns(); C.wait(3); same(ns.Recorder.current().who, nil); same(ns.Recorder.current().level, nil); C.press("Stop"); ns.open("all"); assert(has("Tanaris", MurgoldWindow)); MurgoldWindow:Hide()
-- Something else than a farm in the list: it goes, the farms around it stay, and the next one is kept
fresh(); MurgoldDB.runs = { T.farm(1, "Tanaris", "world", 9, 3600), 7, T.farm(2, "Durotar", "world", 5, 3600), "x" }; T.load(true); ns = T.ns(); C.wait(3); same(#MurgoldDB.runs, 2); same(MurgoldDB.runs[2].place, "Durotar")
SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.press("Stop"); same(#MurgoldDB.runs, 3); same(MurgoldDB.runs[3].id, 3)

-- An event that points to nothing: the loot of that farm goes, the bar and the next farm are right
fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.fire("PLAYER_LOGOUT"); MurgoldDB.active["Player-1"].ev[3] = 9
T.load(true); ns = T.ns(); C.wait(5); C.wait(1); C.press("Reprendre"); same(ns.Recorder.current().paused, nil); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.wait(3); C.press("Stop"); same(#MurgoldDB.runs, 1); same(ns.Run.totals(MurgoldDB.runs[1]).vendor, 50000)
-- A name in place of a number of players
fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.fire("PLAYER_LOGOUT"); MurgoldDB.active["Player-1"].party.x = 5
T.load(true); ns = T.ns(); C.wait(3); same(ns.Recorder.current().party.x, nil); C.press("Stop")
-- A damaged session in progress: at most one error, then the next ones are kept
for _, bad in ipairs({ 7, true, {} }) do
    C.expects = true; fresh(); C.fire("PLAYER_LOGOUT"); MurgoldDB.open["Player-1"] = bad; pcall(T.load, true); ns = T.ns(); C.wait(5); T.change(500); C.wait(100); C.fire("PLAYER_LOGOUT"); C.expects = nil
    T.load(true); ns = T.ns(); C.wait(5); same(#MurgoldDB.sessions, 1, "the session after the damaged one"); ns.open("ses"); MurgoldWindow:Hide()
end
fresh(); C.fire("PLAYER_LOGOUT"); MurgoldDB.open["Player-1"] = 7; T.load(false); ns = T.ns(); C.wait(5); T.change(500); assert(type(MurgoldDB.open["Player-1"]) == "table", "a /reload too")
fresh(); MurgoldDB.sessions = { 7 }; MurgoldDB.sales = { "x" }; MurgoldDB.links = "x"; T.load(true); ns = T.ns(); C.wait(3); same(#MurgoldDB.sales, 0); same(#MurgoldDB.sessions, 1); same(MurgoldDB.sessions[1].quiet, true, "only what the login before saw"); same(type(MurgoldDB.links), "table"); ns.open("ses"); MurgoldWindow:Hide()

-- A page that fails in the middle: nothing of the farm before stays under the new name, and a click there changes nothing. The error is told once
do
    local one = T.farm(1, "Durotar", "world", 90, 3600, { items = { { link = T.link(77, "Dague rare", "0070dd"), vendor = 5, ah = 7770000, age = 1 } }, ev = { 60, 1, 0, 12345, 200, 1, 1, 1 }, from = { { npc = 999, looted = 4 } } })
    fresh(); MurgoldDB.runs = { one, T.farm(2, "Tanaris", "world", 50, 3600) }; MurgoldDB.runs[2].path = { { map = 1446, t = 0, 1, "a", 2 } }; C.reported, C.expects = {}, true; T.load(true); ns = T.ns(); C.wait(5); ns.State.farm(one); ns.open(); ns.State.set("tab", "loot"); C.wait(1); same(#C.reported, 0)
    local x, y = C.find("Dague rare", 1, MurgoldWindow); local gold = ns.Run.totals(one).ah; C.press("Tanaris"); C.wait(1); same(ns.State.run.place, "Tanaris"); same(#C.reported, 1); assert(not has("Dague rare", MurgoldWindow)); C.click(x, y); same(ns.Run.totals(one).ah, gold, "the other farm")
    C.wait(30); same(#C.reported, 1, "told once"); assert(has("Résumé", MurgoldWindow), "its title and tabs are there"); ns.State.set("run", one); C.wait(1); assert(has("Dague rare", MurgoldWindow))
    -- The same when the title above it fails, and when nothing of the right side can be worked out. Then all is well again
    local two, who, own = MurgoldDB.runs[2], ns.Text.who, ns.State.own; two.path = {}; ns.Run.changed(two); ns.Text.who = function(of) if of == two and debug.traceback():find("Detail") then error("title") end return who(of) end
    C.press("Tanaris"); C.wait(1); assert(not has("Dague rare", MurgoldWindow) and has("Résumé", MurgoldWindow), "under a title that failed"); C.click(x, y); same(ns.Run.totals(one).ah, gold); ns.Text.who = who; ns.State.set("run", one); C.wait(1); assert(has("Dague rare", MurgoldWindow))
    ns.State.own = function() error("no side") end; ns.State.set("page", "ses"); C.wait(1); assert(not has("Dague rare", MurgoldWindow), "no right side"); ns.State.own = own; ns.State.set("page", "all"); C.wait(1); assert(has("Dague rare", MurgoldWindow), "again")
    -- The large graph of a farm that fails
    ns.State.set("tab", "sum"); ns.State.grow(); C.wait(1); assert(has("Durotar.*", MurgoldWindow) and has("Réduire")); local graph = ns.FarmPage.graph; ns.State.grow(); C.wait(1); ns.State.set("run", two); ns.FarmPage.graph = function() error("no graph") end; C.wait(1); ns.State.grow(); C.wait(1)
    assert(has("Réduire")); local title; C.each(function(w) if w.kind == "FontString" and w.size == 25 and w.text:find("Durotar") then title = w.text end end, MurgoldWindow); same(title, nil, "no title of the other farm"); ns.FarmPage.graph = graph; ns.State.set("big", false); MurgoldWindow:Hide(); C.expects = nil; C.reported = {}
end

-- A finished farm without its loot, and the lists by gold and by place. Delete takes the farm it asked about and no other, also when the button is pressed again
do
    local function five() local list = {}; for i, place in ipairs({ "Durotar", "Tanaris", "Un'Goro", "Silithus", "Winterspring" }) do list[i] = T.farm(i, place, "world", 60 - 10 * i, 3600) end; list[1].items = nil; return list end
    local function bin() local right; C.each(function(w) if w.kind == "Button" and w.icon and w.w == 27 and w:IsVisible() and (not right or C.box(w)[1] > C.box(right)[1]) then right = w end end, MurgoldWindow); local b = C.box(right); C.click(b[1] + 13, b[2] + 13) end
    fresh(); MurgoldDB.runs = five(); C.expects = true; T.load(true); ns = T.ns(); C.wait(5); ns.open("all"); C.wait(1); ns.State.farm(MurgoldDB.runs[3]); C.wait(1); C.press("Or %(HV%)"); C.wait(1); bin(); C.wait(1)
    assert(has("Supprimer le farm « Un'Goro ».*", MurgoldWindow)); local x, y = C.find("Supprimer", 1, MurgoldWindow); C.click(x, y); same(#MurgoldDB.runs, 4); assert(not has("Supprimer le farm.*", MurgoldWindow), "the question goes at once")
    for _ = 1, 3 do C.wait(1); C.click(x, y) end; same(#MurgoldDB.runs, 4, "one farm, not one for each press"); for _, run in ipairs(MurgoldDB.runs) do assert(run.place ~= "Un'Goro") end; MurgoldWindow:Hide()
    -- The lists of farms cannot be worked out: what the player clicked on still opens
    ns.State.farm(MurgoldDB.runs[2]); ns.open(); assert(MurgoldWindow:IsShown() and has("Tanaris", MurgoldWindow), "View farm"); MurgoldWindow:Hide()
    ns.open("all"); ns.State.search("all", "tan"); C.wait(1); MurgoldWindow:Hide(); ns.open(); assert(MurgoldWindow:IsShown(), "after a search"); same(ns.State.find.all, nil); MurgoldWindow:Hide()
    local places, mobs = ns.Dungeons.list, ns.State.mobs; ns.Dungeons.list = function() error("broken") end; ns.State.mobs = ns.Dungeons.list; ns.open("all"); C.press("Donjons"); same(ns.State.page, "places"); ns.State.set("mob", 8127); same(ns.State.page, "mobs")
    ns.Dungeons.list, ns.State.mobs = places, mobs; MurgoldWindow:Hide()
    -- No list at all: the question goes too, and the window opens
    local list, newest = ns.Farms.list, ns.Farms.newest; ns.open("all"); ns.State.set("ask", true); x, y = C.find("Supprimer", 1, MurgoldWindow); ns.Farms.list = function() error("broken") end
    for _ = 1, 3 do C.click(x, y); C.wait(1) end; same(#MurgoldDB.runs, 3); assert(not ns.State.ask); local kept = false; for _, run in ipairs(MurgoldDB.runs) do kept = kept or run == ns.State.run end; assert(kept, "the deleted farm is not on the page"); MurgoldWindow:Hide(); ns.State.run, ns.Farms.newest = nil, ns.Farms.list; ns.open(); assert(MurgoldWindow:IsShown(), "no newest farm")
    ns.Farms.list, ns.Farms.newest = list, newest; MurgoldWindow:Hide()
    -- The same for a session
    local first, all = ns.State.firstSession, {}; for i = 1, 4 do all[i] = { rules = 1, guid = "Player-1", who = "Leeroy", start = time() - i * 100000, stop = time() - i * 100000 + 3600, from = 5, to = 9, gold = {}, days = {} } end
    MurgoldDB.sessions = all; ns.open("ses"); ns.State.set("ses", all[2]); ns.State.set("ask", true); x, y = C.find("Supprimer", 1, MurgoldWindow); ns.State.firstSession = function() error("broken") end
    for _ = 1, 3 do C.click(x, y); C.wait(1) end; same(#MurgoldDB.sessions, 3, "one session, not one for each press"); assert(not ns.State.ask); ns.State.firstSession = first
    C.expects = nil; C.reported = {}; MurgoldWindow:Hide()
end

print("ok")

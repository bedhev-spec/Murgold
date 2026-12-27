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
    T.load(true); ns = T.ns(); C.wait(3); assert(ns.Recorder.current(), why); assert(has("Stop farm"), why)
    C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.wait(3); C.press("Stop farm"); same(ns.Recorder.current(), nil, why); same(next(MurgoldDB.active), nil, why); same(#MurgoldDB.runs, 1, why .. ": kept")
    ns.open("all"); same(ns.Run.totals(MurgoldDB.runs[1]).vendor, (key == "items" or key == "from" or key == "ev") and 50000 or 51000, why); MurgoldWindow:Hide()
end end
-- A wrong time inside a part: in the save, then while the farm runs
for _, part in ipairs({ "zones", "party" }) do
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(5); C.fire("PLAYER_LOGOUT"); MurgoldDB.active["Player-1"][part] = { [1] = {}, [1446] = {} }
    T.load(true); ns = T.ns(); C.wait(3); assert(has("Stop farm"), part); C.press("Stop farm"); same(ns.Recorder.current(), nil, part); same(#MurgoldDB.runs, 1, part .. ": kept")
    C.wait(3); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); ns.Recorder.current()[part] = { [1] = {}, [1446] = {} }; C.press("Stop farm"); same(ns.Recorder.current(), nil, part .. ", running"); same(#MurgoldDB.runs, 2, part .. ", running: kept")
end
-- No farm at all in its place, or no list: the next one starts and stops
for _, save in ipairs({ { active = { ["Player-1"] = true } }, { active = 7, runs = true, sessions = "" }, 7 }) do
    fresh(); MurgoldDB = save; T.load(true); ns = T.ns(); C.wait(3); same(ns.Recorder.current(), nil); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(2); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, 1); same(MurgoldDB.runs[1].id, 1)
end
-- The last saved farm has no number: the new one is kept all the same
for _, id in ipairs({ false, "x" }) do
    fresh(); MurgoldDB.runs = { T.farm(id or nil, "Tanaris", "world", 9, 3600) }; SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(1); pcall(SlashCmdList.MURGOLD, "rec"); same(#MurgoldDB.runs, 2, "kept"); same(MurgoldDB.runs[2].id, 2)
end

-- The deaths of a farm older than their count, or a wrong count: none, half a count would mislead
for _, count in ipairs({ false, "x" }) do
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.fire("PLAYER_LOGOUT"); MurgoldDB.active["Player-1"].deaths = count or nil
    T.load(true); ns = T.ns(); C.wait(3); same(ns.Recorder.current().deaths, nil); C.fire("PLAYER_DEAD"); same(ns.Recorder.current().deaths, nil); C.press("Stop farm"); same(#MurgoldDB.runs, 1)
end

print("ok")

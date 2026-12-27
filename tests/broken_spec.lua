-- What another addon, or one broken part of the window, may do to the rest. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has = T.C, T.same, T.has
local ns
local function fresh() MurgoldDB = nil; T.load(true); ns = T.ns(); C.wait(5) end

-- The chat raises an error: each session is still kept once, and a farm starts and stops
fresh(); T.change(1000); C.wait(100); C.fire("PLAYER_LOGOUT"); C.wait(3600)
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function() error("chat") end; C.reported = {}
T.load(true); ns = T.ns(); C.wait(5); assert(#C.reported > 0, "the game is told")
for _ = 1, 3 do C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(5) end
T.change(500); SlashCmdList.MURGOLD("rec"); C.wait(2); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.wait(2); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, 1); C.fire("PLAYER_LOGOUT")
DEFAULT_CHAT_FRAME.AddMessage = add; C.reported = {}
same(#MurgoldDB.sessions, 1, "yesterday, once"); local today = ns.Purse.totals(MurgoldDB.open["Player-1"]); same(ns.Purse.sum(today), 500, "today")

-- An unknown reason in the save has a name
same(ns.Purse.rows({ later = 5 }, 1)[1].name, "Autre")

-- The gold of the character cannot be read at login: asked again, without waiting for a change
MurgoldDB = nil; local read = GetMoney; GetMoney = function() end; T.load(true); ns = T.ns(); GetMoney = read; C.wait(6); same(ns.Purse.current().from, GetMoney())

-- A /reload without Auctionator: the farm in progress has no price of before, as at Stop
fresh(); SlashCmdList.MURGOLD("rec"); C.wait(2); local run = ns.Recorder.current(); run.items[1] = { link = T.link(10, "Dague"), vendor = 1000, ah = 100000 }; ns.Run.add(run, 1, ns.Run.source(run, 7272), 1, 1); C.wait(2); assert(has("9g 50s"), "with it")
C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(3); same(ns.Run.totals(ns.Recorder.current()).ah, 95000, "with Auctionator it stays")
C.fire("PLAYER_LOGOUT"); local kept = Auctionator; Auctionator = nil; T.load(false); ns = T.ns(); C.wait(3); assert(not has("9g 50s") and has("10s"), "the bar"); same(ns.Run.totals(ns.Recorder.current()).ah, 1000); Auctionator = kept

-- One part of the window fails when it is drawn or built: only that part is missing, and the farm can be stopped
for _, part in ipairs({ { "Question", "draw" }, { "Search", "draw" }, { "State", "settle" }, { "List", "draw" }, { "Detail", "draw" }, { "Large", "draw" }, { "SettingsPage", "draw" }, { "List", "build" }, { "Detail", "build" }, { "Large", "build" }, { "SettingsPage", "build" } }) do
    fresh(); MurgoldDB.runs = { T.farm(1, "Durotar", "world", 9, 3600) }; SlashCmdList.MURGOLD("rec"); C.wait(1); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.wait(1)
    local home, why = ns[part[1]], table.concat(part, "."); home[part[2]] = function() error("broken") end; C.reported = {}
    ns.open("all"); assert(#C.reported > 0, why .. ": the game is told")
    if part[1] ~= "List" then assert(has("Durotar", MurgoldWindow), why .. ": the list") end
    if part[1] ~= "Detail" then assert(has("Or au cours du farm", MurgoldWindow), why .. ": the detail") end
    assert(has("D'après.*", MurgoldWindow) or has("Prix HV.*", MurgoldWindow), why .. ": the bottom line")
    if part[1] ~= "SettingsPage" then ns.State.set("page", "opts"); assert(has("Apparence", MurgoldWindow), why .. ": the settings") end
    C.press("Stop farm"); same(ns.Recorder.current(), nil, why); same(#MurgoldDB.runs, 2, why); MurgoldWindow:Hide()
end
C.reported = {}

print("ok")

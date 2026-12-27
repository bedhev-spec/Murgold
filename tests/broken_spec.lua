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

print("ok")

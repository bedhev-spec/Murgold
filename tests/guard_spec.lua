-- An error is told to the game once: at 1,000, of all addons together, the game offers to turn all of them off. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior. tools outside the repository break every function one by one.
local T = dofile("tests/window_support.lua")
local C, same, has = T.C, T.same, T.has
local ns
local SECRET = {}; C.hidden[SECRET] = true
local function fresh() MurgoldDB = nil; T.load(true); ns = T.ns(); C.wait(5); C.reported = {} end
C.expects = true

-- What goes in and comes out is untouched; an error gives false and is told once, however often it comes, and the next call is tried again
fresh()
local got, calls, bad = nil, 0, true
ns.guard(function(...) got = table.pack(...) end)(1, nil, "three", nil); same(got.n, 4); same(got[3], "three")
local ok, a, b = ns.try(function(x) return x, x + 1 end, 5); same(ok, true); same(a, 5); same(b, 6)
local part = ns.guard(function() calls = calls + 1; if bad then error("one part") end end)
for _ = 1, 500 do part() end
same(calls, 500, "tried each time"); same(#C.reported, 1); assert(C.reported[1]:find("one part")); same((ns.try(error, "again")), false); same(#C.reported, 2)
bad = false; part(); same(calls, 501); same(#C.reported, 2)

-- A text that is another one each time stops at 20, one that the game hides is told once too; after a login it starts again
fresh()
for i = 1, 60 do ns.try(error, "number " .. i) end; same(#C.reported, 20)
fresh(); for _ = 1, 9 do ns.try(error, SECRET) end; same(#C.reported, 1)

-- Parts that the game calls again and again: the farm bar, the widget, a graph under the mouse, an event. The others go on
fresh(); ns.Recorder.start(); C.wait(2); assert(has("Stop"))
local place = ns.Text.place; ns.Text.place = function() error("no place") end; for _ = 1, 600 do C.wait(1) end; assert(#C.reported >= 1 and #C.reported <= 3, #C.reported); assert(ns.Recorder.current(), "the farm goes on")
ns.Text.place = place; C.wait(2); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil)
fresh(); local length = ns.Purse.length; ns.Purse.length = function() error("no length") end; for _ = 1, 600 do C.wait(.1) end; same(#C.reported, 1, "the widget"); ns.Purse.length = length
fresh(); local read = GetMoney; GetMoney = function() error("no gold") end; for _ = 1, 50 do C.fire("PLAYER_MONEY"); C.wait(1) end; assert(#C.reported >= 1 and #C.reported <= 3, #C.reported); GetMoney = read

print("ok")

-- The widget, the farm bar and the result of a farm stand in one place: what goes fades out while the next one fades in. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world = T.C, T.same, T.has, T.world
local ns
local function find(what) for _, w in ipairs(UIParent.kids) do if what(w) then return w end end end
local function mini() return find(function(w) return w.free and w.bag end) end
local function bar() return find(function(w) return w.farms and w.place end) end
local function here(w) return w ~= nil and ns.Skin.here(w) end
local function comes(w, why) assert(here(w) and w.arrival:IsPlaying() and not (w.departure and w.departure:IsPlaying()), (why or "") .. ": does not come") end
local function goes(w, why) assert(w:IsShown() and not here(w) and w.departure:IsPlaying() and not w.arrival:IsPlaying(), (why or "") .. ": does not go") end
local function gone(w, why) assert(not w:IsShown(), (why or "") .. ": still there") end
local function looks() for _, ticker in ipairs(C.tickers) do if ticker.every == .1 then ticker.fn() end end end -- within a tenth of a second
local function fresh(theme)
    world.kind, world.name, world.id, MurgoldDB, MurgoldResult = "none", "Kalimdor", 1, { v = 1, theme = theme }, nil
    T.load(true); ns = T.ns(); C.wait(5); C.reported = {}
end
local function rec() C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(1) end
local plays
local function loot() local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); C.wait(1) end

for _, theme in ipairs({ "forever", "modern" }) do
    -- Stop: the result comes in the same moment. Close: the widget does
    fresh(theme); rec(); loot(); gone(mini()); C.press("Stop"); goes(bar(), "Stop"); comes(MurgoldResult, "Stop"); assert(not here(mini())); C.wait(1); gone(bar(), "Stop"); assert(here(MurgoldResult) and not here(mini()))
    C.press("Fermer"); goes(MurgoldResult, "Close"); comes(mini(), "Close"); C.wait(1); gone(MurgoldResult, "Close"); assert(here(mini()))
end
-- Nothing that goes can still be used
rec(); loot(); local x, y = C.find("Stop"); C.press("Stop"); local runs = #MurgoldDB.runs; local stop, more = bar().kids, bar().more; for _, one in ipairs(stop) do if one.scripts and one.scripts.OnClick then one.scripts.OnClick(one) end end; more.scripts.OnClick(more)
same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, runs); same(MurgoldDB.graph, nil); C.click(x, y); same(ns.Recorder.current(), nil); assert(here(MurgoldResult)); C.wait(1)

-- Escape hides a panel at once: this one comes back to fade out. Escape again in that moment ends it, and is not for the menu of the game
assert(C.escape()); assert(MurgoldResult:IsShown()); C.wait(0); goes(MurgoldResult, "Escape"); comes(mini(), "Escape"); assert(C.escape()); gone(MurgoldResult, "twice"); assert(not C.escape() and here(mini())); C.wait(1); gone(MurgoldResult); assert(here(mini()))
rec(); loot(); C.press("Stop"); C.wait(1); assert(C.escape() and C.escape()); C.wait(0); goes(MurgoldResult, "Escape, the second time"); C.wait(1); gone(MurgoldResult)
-- A fade that the client stopped never ends by itself: what was going is hidden all the same, each of the three, and can come again
rec(); loot(); C.press("Stop"); bar().departure:Stop(); C.wait(.6); gone(bar(), "stopped"); C.wait(1); C.press("Fermer"); MurgoldResult.departure:Stop(); C.wait(.6); gone(MurgoldResult, "stopped"); assert(here(mini()))
C.wait(5); C.move(C.find("0c")); assert(mini().tip:IsShown()); ns.Recorder.start(); ns.MiniBar.refresh(); assert(not mini().tip:IsShown(), "what it tells goes at once"); mini().departure:Stop(); C.move(1, 1); C.wait(.6); gone(mini(), "stopped"); loot(); C.press("Stop"); C.wait(1); assert(here(MurgoldResult)); C.press("Fermer"); C.wait(1); assert(here(mini()))

-- Without loot there is no result: the widget comes. A farm stopped by the macro goes at the next look, with what comes
rec(); C.press("Stop"); goes(bar(), "no loot"); comes(mini(), "no loot"); C.wait(1); gone(bar())
rec(); loot(); SlashCmdList.MURGOLD("rec"); looks(); goes(bar(), "the macro"); comes(MurgoldResult, "the macro"); assert(not here(mini())); C.wait(1)
-- The next farm starts while the result is there
ns.Recorder.start(); looks(); goes(MurgoldResult, "the next farm"); comes(bar(), "the next farm"); assert(not here(mini())); C.wait(1); gone(MurgoldResult); assert(here(bar()) and has("Stop"))
-- A farm starts while the bar of the last one still fades: it stays
C.press("Stop"); ns.Recorder.start(); ns.Bar.refresh(); comes(bar(), "again"); plays = bar().arrival.plays; C.wait(1); assert(here(bar()) and has("Stop")); same(bar().arrival.plays, plays, "not hidden and shown again"); C.wait(5); C.press("Stop"); ns.Recorder.start(); ns.Bar.refresh(); C.wait(.4); ns.Recorder.stop(); ns.Bar.refresh(); C.wait(.15); goes(bar(), "its second fade is not cut short"); C.wait(1); ns.Recorder.start(); C.wait(1); gone(mini())
-- With the window open the result waits: the widget comes, and the result once the window is closed
loot(); ns.open("ses"); C.press("Stop"); goes(bar(), "the window"); comes(mini(), "the window"); C.wait(1); assert(not here(MurgoldResult)); MurgoldWindow:Hide(); looks(); comes(MurgoldResult, "the window is closed"); assert(not here(mini())); C.wait(1)

-- The question at a dungeon takes the place of the result: the widget does not show in between
MurgoldDB.noAutoStart = true; plays = mini().arrival.plays; world.kind, world.name, world.id = "party", "Zul'Farrak", 209; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(.5); C.wait(1.6); assert(has("Non merci")); assert(not here(MurgoldResult)); looks(); same(mini().arrival.plays, plays); assert(not here(mini()))
C.wait(1); C.press("Non merci"); C.wait(1); assert(here(mini()))

-- The interface is hidden in the middle of a fade, or before it: nothing that was going is there when it comes back
world.kind, world.name, world.id = "none", "Kalimdor", 1
rec(); loot(); C.press("Stop"); goes(bar()); UIParent:Hide(); UIParent:Show(); gone(bar(), "hidden in the fade"); assert(here(MurgoldResult), "nor does it close what stays"); C.wait(1)
UIParent:Hide(); ns.Result.hide(); gone(MurgoldResult, "hidden before the fade"); UIParent:Show(); C.wait(1); gone(MurgoldResult); assert(here(mini()))
rec(); UIParent:Hide(); ns.Recorder.stop(); ns.Bar.refresh(); gone(bar(), "hidden before Stop"); UIParent:Show(); C.wait(1)

-- A fade that cannot be made: the bar goes at once, and what comes is there
C.expects = true; fresh(); rec(); loot(); local made = bar().CreateAnimationGroup; bar().CreateAnimationGroup = function() error("gone") end; C.press("Stop"); gone(bar(), "without a fade"); assert(here(MurgoldResult)); same(#C.reported, 1); bar().CreateAnimationGroup = made
-- An error in the result takes neither the way of the bar nor the widget
fresh(); rec(); loot(); ns.PlaceArt.strip = nil; local duration = ns.Text.duration; ns.Text.duration = function() error("broken") end; C.press("Stop"); goes(bar(), "an error in the result"); C.wait(1); gone(bar()); assert(here(mini()) and #C.reported >= 1); ns.Text.duration = duration; C.expects = nil

print("ok")

-- How wide the farm bar is: as what it shows, from one least size up to the one of the panels below it. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world = T.C, T.same, T.has, T.world
local ns
local least, MOST = 352, 425
local function bar() return select(3, C.find("Stop")).parent.parent end
local function rec() C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(1) end
-- This farm has this name, lasted this long and gave this much; the session has so many farms, with their gold and time.
local farming, all
local function state(place, seconds, copper, count, gold, spent)
    local run, now = ns.Recorder.current()
    run.place, run.seconds, run.ev = place, run.seconds + seconds - now, {}
    ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, copper)
    all = count and { count, gold, spent }
    ns.Run.past = ns.Run.past + 1 -- as after a farm was deleted: looked at now, not in ten seconds
    ns.Bar.refresh()
end
local function login(theme)
    MurgoldDB = { v = 1, theme = theme }; T.load(true); ns = T.ns(); C.wait(1)
    farming = ns.Sessions.farming
    ns.Sessions.farming = function(...) if all then return unpack(all) end return farming(...) end
    all, C.mouse = nil, nil; rec()
end
-- The width, after a look at both lines: room in the middle, the buttons right after the amounts, the left edge where it was.
local left
local function look(why)
    C.frame(.2) -- the end of its way
    local b, box = bar(), C.box(bar())
    local function wide(part) return math.ceil(part:GetStringWidth()) end
    local end_ = box[1] + box[3]
    same(box[1], left or box[1], why); left = box[1]
    local m = C.box(b.more); same(m[1] + m[3] / 2, end_ - 88, why); same(m[3], ns.Skin.art.more, why); assert(m[1] + m[3] <= end_ - 69 and m[1] >= end_ - 109, why .. ": beside Stop and the amounts"); for _, part in ipairs({ b.gold, b.rate }) do local at = C.box(part); assert(math.abs(at[1] + at[3] - end_ + 109) < .01, why) end
    local first = C.box(b.time)[1] - C.box(b.sign)[1] - 16
    local second = end_ - 109 - wide(b.rate) - (b.armor:IsShown() and C.box(b.armor)[1] + C.box(b.armor)[3] or C.box(b.farms)[1] + wide(b.farms))
    local gap = box[3] < MOST and 18 or 12
    assert(first >= gap - .01 and second >= gap - .01, ("%s: %.1f and %.1f between both sides"):format(why, first, second))
    assert(C.box(b.place)[1] + C.box(b.place)[3] + 23 + 12 <= C.box(b.time)[1] + .01 and (box[3] == MOST or C.wide(b.place) <= b.place.w), why .. ": the room of the name")
    assert(C.box(b.swap)[1] + C.box(b.swap)[3] <= C.box(b.more)[1], why .. ": the name takes the clicks of a button")
    same(b.points.TOPLEFT.rel.clamp[2], box[3] - 410, why .. ": the room at the edge of the screen")
    return box[3], math.min(first, second)
end

for _, theme in ipairs({ "forever", "modern" }) do
    left = nil; world.gear = { [5] = { T.link(21, "Plastron"), 100, 100 } }; login(theme)
    -- One size for all that is small: a session that just began, one with four farms, a farm with a short name
    state("Durotar", 1425, 34567, 4, 124456, 5025); same(look("a short name"), least, theme)
    MurgoldDB.barSession = true; ns.Bar.refresh(); assert(has("1:23:45") and has("4 farms")); same(look("four farms"), least, theme)
    rec(); rec(); state("Durotar", 20, 109, 1, 109, 20); assert(has("00:20") and has("1 farm")); same(look("a new session"), least, theme)

    -- Longer amounts make it wider, by what they need. Shorter ones do not make it narrower: Stop stays where it is
    state("Durotar", 20, 109, 12, 123456789, 360000); local wide, gap = look("much gold"); assert(wide > least and wide < MOST and gap < 21, wide) -- each text is rounded up
    state("Durotar", 20, 109, 1, 109, 20); same(look("less again"), wide)
    -- The farm has its own width, and both come back after a click. The next farm begins with the least
    MurgoldDB.barSession = nil; ns.Bar.refresh(); same(look("this farm"), least); MurgoldDB.barSession = true; ns.Bar.refresh(); same(look("the session again"), wide)
    rec(); rec(); state("Durotar", 20, 109, 1, 109, 20); same(look("the next farm"), least)
    -- The second line counts too, with the armor: a short time and much gold per hour
    rec(); rec(); state("Durotar", 20, 109, 128, 123456789, 400); wide, gap = look("the second line"); assert(wide > least and wide < MOST and gap < 21, wide)
    -- A pause moves nothing
    state("Durotar", 1425, 34567, 128, 3456789, 360000); wide = look("before the pause"); ns.Recorder.flip(); ns.Bar.refresh(); assert(has("En pause")); same(look("a pause"), wide); ns.Recorder.flip(); ns.Bar.refresh()

    -- A long name needs more, up to the width of the panels; then it is cut, and the name of the session cannot be clicked over the button
    rec(); rec(); MurgoldDB.barSession = nil; state("Monastère écarlate", 20, 109, 1, 109, 20); wide = look("a dungeon"); assert(wide > least and wide < MOST, wide)
    state("Monastère écarlate", 1425, 34567, 4, 124456, 5025); wide = look("a dungeon, later"); assert(wide <= MOST); same(C.plain(bar().place.text), "Monastère écarlate"); assert(C.wide(bar().place) <= bar().place.w, "not cut")
    rec(); rec(); state("Les Maleterres de l'Ouest et de l'Est", 1, 1, 1, 1, 1); same(look("cut"), MOST); MurgoldDB.barSession = true; ns.Bar.refresh(); same(look("the session of a long name"), least)

    -- As wide as what hangs below it, for as long as it does, and with the same edges
    local function below(panel, why) same(look(why), MOST); local a, b = C.box(bar()), C.box(panel); same(b[1], a[1], why); same(b[3], a[3], why) end
    local function graph() return select(3, C.find("Or par heure de chaque farm")).parent.parent end
    MurgoldDB.graph = true; ns.Bar.refresh(); below(graph(), "the graph"); MurgoldDB.graph = nil; ns.Bar.refresh(); same(look("closed"), least)
    ns.Recorder.current().offer = "Fini ?"; C.wait(1); C.wait(1); below(select(3, C.find("Continuer")).parent.parent, "a question"); MurgoldDB.graph = true; ns.Bar.refresh(); below(graph(), "both"); C.press("Continuer"); MurgoldDB.graph = nil; ns.Bar.refresh(); same(look("answered"), least)
    -- Never narrower under the mouse: a second click on the button of the graph opens it again, and does not stop the farm
    local function press(x, y) C.click(x, y); C.layout() end
    rec(); rec(); state("Durotar", 20, 109, 1, 109, 20); C.move(1, 1); C.wait(1); same(look("before the graph"), least); local more = C.box(bar().more); local x, y = more[1] + 11, more[2] + 11; press(x, y); assert(MurgoldDB.graph); C.wait(1); same(look("opened"), MOST)
    more = C.box(bar().more); x = more[1] + 11; press(x, y); assert(not MurgoldDB.graph); same(look("closed under the mouse"), MOST); C.wait(1); same(look("still there"), MOST); press(x, y); assert(MurgoldDB.graph and ns.Recorder.current(), "a second click"); C.wait(1); press(x, y)
    C.move(1, 1); C.wait(1); same(look("the mouse has left"), least)

    -- It goes there in the time of a fade, wider and narrower, and a look at the farm meanwhile does not begin again
    local function now() return C.box(bar())[3] end
    local function goes(from, to, why)
        local last, first = from, nil
        for i = 1, 4 do C.frame(.05); if i == 2 then ns.Bar.refresh() end; local at = now(); assert(to > from and at > last or to < from and at < last, why .. " " .. at); first, last = first or at, at; same(bar().points.TOPLEFT.rel.clamp[2], at - 410, "its room at the edge") end
        same(last, to, why); assert(first ~= to, why .. ": not at once"); same(bar().scripts.OnUpdate, nil, why)
    end
    MurgoldDB.graph = true; ns.Bar.refresh(); same(now(), least); goes(least, MOST, "opened"); MurgoldDB.graph = nil; ns.Bar.refresh(); goes(MOST, least, "closed")
    -- The mouse comes while it gets narrower: it stops, and goes on once the mouse has left
    MurgoldDB.graph = true; ns.Bar.refresh(); C.frame(.2); MurgoldDB.graph = nil; ns.Bar.refresh(); C.frame(.05); local half = now(); local b = C.box(bar()); C.mouse = { b[1] + 150, b[2] + 4 }; C.frame(.05); same(now(), half, "not one step more"); C.frame(.3); same(now(), half); C.wait(1); same(now(), half, "under the mouse"); C.move(1, 1); C.wait(1); C.frame(.2); same(now(), least)
    -- What is longer has its room at once; a farm that starts has its width at once
    MurgoldDB.barSession = nil; rec(); rec(); state("Durotar", 20, 109, 1, 109, 20); same(now(), least); state("Monastère écarlate", 20, 109, 1, 109, 20); assert(now() > least, "a longer name")
    MurgoldDB.graph = true; ns.Bar.refresh(); C.frame(.05); rec(); rec(); MurgoldDB.graph = nil; state("Durotar", 20, 109, 1, 109, 20); C.wait(1); same(look("the next farm, in the middle of it"), least)
    -- A longer name in the same moment as the graph: its room at once, the rest in time
    rec(); rec(); state("Durotar", 20, 109, 1, 109, 20); C.frame(.2); same(now(), least); MurgoldDB.graph = true; state("Monastère écarlate", 20, 109, 1, 109, 20); assert(now() > least and now() < MOST, now()); assert(C.wide(bar().place) <= bar().place.w, "the name is cut"); C.frame(.2); same(now(), MOST); MurgoldDB.graph = nil; ns.Bar.refresh(); C.frame(.2)
    -- The farm stops in the middle of it: the result keeps its room at the lower edge
    MurgoldDB.graph = true; ns.Bar.refresh(); C.frame(.05); ns.Recorder.stop(); ns.Bar.refresh(); MurgoldDB.graph = nil; local slot = MurgoldResult.points.TOPLEFT.rel; local low = slot.clamp[4]; assert(low < 0, low); for _ = 1, 4 do C.frame(.1) end; same(slot.clamp[4], low); rec(); state("Durotar", 20, 109, 1, 109, 20); MurgoldDB.barSession = true
    -- Nor when the game hides where the mouse is. The next farm begins small, also with the mouse there
    MurgoldDB.graph = true; ns.Bar.refresh(); C.frame(.2); MurgoldDB.graph = nil; C.hidden.hidden = true; bar().IsMouseOver = function() return "hidden" end; ns.Bar.refresh(); C.frame(.2); same(bar().w, MOST, "not known"); bar().IsMouseOver, C.hidden.hidden = nil, nil; C.move(x, y); ns.Bar.refresh(); same(look("still wide"), MOST)
    rec(); C.move(x, y); rec(); state("Durotar", 20, 109, 1, 109, 20); same(look("the next farm, under the mouse"), least); C.move(1, 1)
    same(ns.Plot.BAR.width, MOST - 12, "the plot fills its panel")

    -- An error in the numbers: the name of the farm is on top again, and has all the room
    ns.Recorder.current().place = "Les Maleterres de l'Ouest et de l'Est"; C.expects = true; ns.Sessions.farming = function() error("broken") end; pcall(C.wait, 11); pcall(C.wait, 1); C.expects = nil
    assert(has("Les Maleterres.*") and not has("Session")); local b = bar(); same(b.w, MOST); same(b.points.TOPLEFT.rel.clamp[2], MOST - 410, "Stop stays on the screen"); assert(C.box(b.sign)[1] + 16 + 12 <= C.box(b.time)[1] + .01, "over the time")
    C.press("Stop"); C.wait(1)
end

print("ok")

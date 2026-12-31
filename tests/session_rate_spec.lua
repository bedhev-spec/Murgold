-- The farm bar: this farm or, after a click, the session. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, world = T.C, T.same, T.has, T.tooltip, T.world
local ns
local function login(real) T.load(real); ns = T.ns(); C.wait(1) end
local function toggle() C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(1) end
local function loot(copper) local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, copper); C.wait(1) end
-- The farm lasts exactly this long, and is still in progress.
local function last(seconds) local _, now = ns.Recorder.current(); assert(seconds > now); C.wait(seconds - now) end
local function says(farms, rate) assert(has("Session") and has(farms), "not " .. farms); assert(has(rate), "not " .. rate) end

-- Farms of before the login never count
login(true); MurgoldDB.barSession = true; MurgoldDB.runs = { T.farm(1, "Tanaris", "world", 5, 1800), T.farm(2, "Uldaman", "dungeon", 3, 1800) }

-- The first farm: no average before 5 minutes, then the one of this farm
local function about() C.move(1, 1); local box = T.at("1 farm"); C.move(box[1] + 3, box[2] + 3); return tooltip() end
local function ABOUT(own, farms, all, view, prices)
    return ("Or par heure, aux prix %s | Ce farm = %s | Session, %s = %s |   | %sLe temps entre deux farms ne compte pas. | Clique pour voir %s."):format(prices or "HV", own, farms, all, own == "—" and "Moins de 5 minutes : trop peu pour une moyenne. | " or "", view or "ce farm")
end
toggle(); says("1 farm", "— / h"); same(about(), ABOUT("—", "1 farm", "—")); loot(30000); last(299); says("1 farm", "— / h"); last(300); says("1 farm", "env. 36g 00s / h"); same(tooltip(), ABOUT("36g 00s", "1 farm", "36g 00s"), "with the mouse still there"); C.move(1, 1); last(500); says("1 farm", "env. 21g 60s / h"); assert(not has("1 farms")); last(595) -- 600 once stopped

-- The second one: both together, also on top, without the time between them
toggle(); C.wait(5000); toggle(); assert(has("2 farms") and has("3g 00s") and has("10:01")); last(10); loot(60000); last(600); says("2 farms", "env. 27g 00s / h"); assert(has("20:00") and has("9g 00s"))
-- A click shows this farm alone, at once: its place, time, gold and gold per hour. Another click, the session again. The mouse still there reads the new text
local function press(text) local b = T.at(text); return C.click(b[1] + 3, b[2] + 3) end
local function farm2(why) assert(has("Tanaris") and has("Farm 2") and has("10:00") and has("6g 00s") and has("env%. 36g 00s / h"), why); assert(not has("Session") and not has("2 farms"), why); same(MurgoldDB.barSession, nil, why) end
local function both(why) assert(has("Session") and has("2 farms") and has("20:00") and has("9g 00s") and has("env%. 27g 00s / h"), why); assert(not has("Tanaris") and not has("Farm 2"), why); same(MurgoldDB.barSession, true, why) end
press("2 farms"); farm2("a click"); same(tooltip(), ABOUT("36g 00s", "2 farms", "27g 00s", "la session")); press("Farm 2"); both("a second one"); same(tooltip(), ABOUT("36g 00s", "2 farms", "27g 00s")); press("20:00"); farm2("on the time"); press("Tanaris"); both("on the name")
-- A drag moves the bar and changes nothing, nor does the right button
local frame = press("2 farms"); farm2("before the drag"); frame.scripts.OnMouseDown(frame, "LeftButton"); frame.scripts.OnDragStart(frame); frame.scripts.OnDragStop(frame); frame.scripts.OnMouseUp(frame, "LeftButton"); C.layout(); farm2("a drag"); frame.scripts.OnMouseDown(frame, "RightButton"); frame.scripts.OnMouseUp(frame, "RightButton"); farm2("the right button")
-- A soft light under the mouse says that the text can be clicked: not over a button, and not when the bar left with the mouse on it
local function lit(text) local b = T.at(text); C.move(b[1] + 3, b[2] + 3); return frame.light:IsVisible() end
C.move(1, 1); assert(not frame.light:IsVisible()); assert(lit("Farm 2") and lit("Tanaris") and lit("10:00") and lit("env%. 36g 00s / h")); assert(not lit("Stop")); assert(lit("Farm 2")); C.move(1, 1); assert(not frame.light:IsVisible())
-- In a pause too: the farm is still paused
ns.Recorder.flip(); ns.Bar.refresh(); press("Farm 2"); assert(has("Session") and has("20:00") and has("En pause") and ns.Recorder.current().paused); press("2 farms"); assert(has("Tanaris") and has("En pause")); press("Farm 2"); C.wait(1); ns.Recorder.flip(); ns.Bar.refresh(); C.move(1, 1); both("after the pause")
-- A price that changes in a finished farm counts at the next look
local done = MurgoldDB.runs[#MurgoldDB.runs]; same(done.seconds, 600); done.items[1] = { link = T.link(10, "Bâton"), vendor = 100, ah = 63158 }; done.ev[3], done.ev[4] = 1, 1; ns.Run.changed(done); C.wait(0); C.wait(1); last(610); says("2 farms", "env. 35g 70s / h")

-- A farm of another character that ends meanwhile, for example from another window of the game, is left out
local other = T.farm(9, "Uldaman", "dungeon", 0, 600); other.guid, other.stop = "Player-2", time(); MurgoldDB.runs[#MurgoldDB.runs + 1] = other; C.wait(10); assert(has("2 farms")); table.remove(MurgoldDB.runs)

-- A farm without auction prices is left out: its vendor gold would pull the average down. No Auctionator now: both count, at vendor prices, and the tooltip says so
done.noAH = true; C.wait(1); last(630); says("1 farm", "env. 34g 28s / h")
local shop = Auctionator; Auctionator = nil; C.wait(1); assert(has("2 farms"), "at once, not at the next ten seconds"); C.wait(9); says("2 farms", "env. " .. C.plain(ns.Prices.money((100 + 60000) / (600 + 640) * 3600)) .. " / h"); local line = T.at("2 farms"); C.move(line[1] + 3, line[2] + 3); assert(tooltip():find("^Or par heure, aux prix vendeur | "), tooltip()); done.noAH = nil
Auctionator = shop; C.wait(10); says("2 farms", "env. 34g .*"); assert(tooltip():find("^Or par heure, aux prix HV | "), "with the mouse still there"); C.move(1, 1); C.wait(10); assert(has("2 farms") and not GameTooltip.shown, "no tooltip comes back")

-- It stops at the first farm of before the login
local asked, totals = 0, ns.Run.totals; ns.Run.totals = function(run) asked = asked + 1; assert(run ~= MurgoldDB.runs[1] and run ~= MurgoldDB.runs[2]); return totals(run) end; C.wait(10); assert(asked > 0); ns.Run.totals = totals
local old = MurgoldDB.runs[1]; local ended = old.stop; old.stop = time(); C.wait(10); assert(has("2 farms"), "the ones before it are not looked at"); old.stop = ended

-- A /reload goes on with the session, and with what the player chose to see
C.fire("PLAYER_LOGOUT"); login(false); assert(has("Session") and has("2 farms"))
-- A new login starts again; the farm in progress counts as a whole
C.fire("PLAYER_LOGOUT"); C.now = C.now + 4000; login(true); last(700); says("1 farm", "env. 30g 85s / h")
-- It ends in this session: it still counts, with all its time: 6g in 705 seconds, and 300 more without gold
toggle(); toggle(); last(300); says("2 farms", "env. 21g 49s / h")
-- A farm without loot is not kept, so it counts no more
toggle(); toggle(); assert(has("2 farms"))

-- Calm: the same for 10 seconds of farm, also after a loot, while the gold and the time on top follow at once
local function rate() for _, text in ipairs(C.texts()) do if text:find("^env%. .* / h$") then return text end end end
last(20); local was = rate(); assert(was); loot(70000); assert(has("13g 00s") and has("12:06"), "6g in 705 seconds before"); same(rate(), was); last(29); same(rate(), was); last(30); assert(rate() ~= was)
-- The next farm does not wait for it
last(35); toggle(); toggle(); assert(has("3 farms")); loot(100); toggle(); toggle(); assert(has("4 farms"), "also after one of less than 10 seconds")

-- Before the session is known: the farm in progress alone
ns.Purse.current = function() end; C.wait(10); assert(has("1 farm"))
-- It fails: the bar and its Stop are there all the same
toggle(); ns.Sessions.farming = function() error("broken") end; C.wait(5); pcall(SlashCmdList.MURGOLD, "rec"); assert(not pcall(C.wait, 1)); assert(has("Stop") and has("Tanaris") and has("00:0%d") and not has("Session"), "the farm stays on top"); pcall(C.press, "Stop"); same(ns.Recorder.current(), nil)
-- And the line is back as soon as it works again
C.wait(5); pcall(SlashCmdList.MURGOLD, "rec"); pcall(C.wait, 1); ns.Recorder.current().offer = "Fini ?"; pcall(C.wait, 1); assert(has("Fini %?") and has("Continuer"), "the offer comes all the same"); ns.Sessions.farming = function() return 7, 0, 0 end; C.wait(1); assert(has("Session") and has("7 farms"))
-- Never chosen: the farm. The second click of a double click that started it changes nothing
MurgoldDB = nil; login(true); C.wait(5); SlashCmdList.MURGOLD("rec"); ns.Bar.refresh(); press("Farm 1"); same(MurgoldDB.barSession, nil, "too early"); assert(has("Farm 1") and has("Tanaris") and not has("Session")); C.wait(1); press("Farm 1"); same(MurgoldDB.barSession, true); frame = C.over; assert(frame.light:IsVisible()); toggle(); assert(not frame.light:IsShown(), "gone with the bar")

print("ok")

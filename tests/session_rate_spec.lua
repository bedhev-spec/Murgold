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
    return ("Or par heure, aux prix %s | Ce farm = %s | Session, %s = %s |   | %sLe temps entre deux farms ne compte pas. | Clique sur le nom pour voir %s."):format(prices or "HV", own, farms, all, own == "—" and "Moins de 5 minutes : trop peu pour une moyenne. | " or "", view or "ce farm")
end
toggle(); says("1 farm", "— / h"); same(about(), ABOUT("—", "1 farm", "—")); loot(30000); last(299); says("1 farm", "— / h"); last(300); says("1 farm", "env. 36g 00s / h"); same(tooltip(), ABOUT("36g 00s", "1 farm", "36g 00s"), "with the mouse still there"); C.move(1, 1); last(500); says("1 farm", "env. 21g 60s / h"); assert(not has("1 farms")); last(595) -- 600 once stopped

-- The second one: both together, also on top, without the time between them
toggle(); C.wait(5000); toggle(); assert(has("2 farms") and has("3g 00s") and has("10:01")); last(10); loot(60000); last(600); says("2 farms", "env. 27g 00s / h"); assert(has("20:00") and has("9g 00s"))
-- A click on the name shows this farm alone, at once: its place, time, gold and gold per hour. Another click, the session again. The mouse still there reads the new text
local function press(text) local b = T.at(text); return C.click(b[1] + 3, b[2] + 3) end
local function farm2(why) assert(has("Tanaris") and has("Farm 2") and has("10:00") and has("6g 00s") and has("env%. 36g 00s / h"), why); assert(not has("Session") and not has("2 farms"), why); same(MurgoldDB.barSession, nil, why) end
local function both(why) assert(has("Session") and has("2 farms") and has("20:00") and has("9g 00s") and has("env%. 27g 00s / h"), why); assert(not has("Tanaris") and not has("Farm 2"), why); same(MurgoldDB.barSession, true, why) end
press("Session"); farm2("a click"); same(tooltip(), ABOUT("36g 00s", "2 farms", "27g 00s", "la session")); press("Tanaris"); both("a second one"); same(tooltip(), ABOUT("36g 00s", "2 farms", "27g 00s"))
-- Not beside the name
for _, text in ipairs({ "2 farms", "20:00", "9g 00s", "env%. 27g 00s / h" }) do press(text); both(text) end; assert(tooltip():find("^Or par heure"), "the same tooltip on the rest of the bar")
-- The sign is part of the name: right after it, in its own colour. Under the mouse both light up, and no longer when the bar leaves
local swap = press("Session"); farm2("before the drag"); local bar, sign = swap.parent, swap.kids[1]
local function tinted(w, name) return w.tint[1] == ns.Skin.color[name][1] and w.tint[3] == ns.Skin.color[name][3] end
local function lit(on) assert(tinted(sign, on and "text" or "swap") and tinted(bar.place, on and "text" or "title")) end
lit(true); C.move(1, 1); lit(false); assert(not tooltip()); same(sign.coord[1], .75); same(sign.coord[3], .375)
local name, mark = C.box(bar.place), C.box(sign); same(mark[1], name[1] + math.ceil(bar.place:GetStringWidth()) + 7); C.click(mark[1] + 8, mark[2] + 8); both("on the sign"); C.click(C.box(sign)[1] + 8, mark[2] + 8); farm2("again")
-- A drag moves the bar and changes nothing, nor does the right button
swap.scripts.OnMouseDown(swap, "LeftButton"); swap.scripts.OnDragStart(swap); swap.scripts.OnDragStop(swap); swap.scripts.OnMouseUp(swap, "LeftButton"); C.layout(); farm2("a drag"); swap.scripts.OnMouseDown(swap, "RightButton"); swap.scripts.OnMouseUp(swap, "RightButton"); farm2("the right button")
-- Nor a right click in the middle of a drag, nor a press that ends beside the name. The next click works
swap.scripts.OnMouseDown(swap, "LeftButton"); swap.scripts.OnDragStart(swap); swap.scripts.OnMouseDown(swap, "RightButton"); swap.scripts.OnMouseUp(swap, "RightButton"); swap.scripts.OnMouseUp(swap, "LeftButton"); swap.scripts.OnDragStop(swap); C.layout(); farm2("a right click in a drag")
swap.scripts.OnMouseDown(swap, "LeftButton"); swap.scripts.OnMouseUp(swap, "LeftButton", false); farm2("let go beside it"); press("Tanaris"); both("the next click"); press("Session"); farm2("and back")
-- A long name is cut before the sign, and the sign before the time
local run = ns.Recorder.current(); run.place = "Les Maleterres de l'Ouest et de l'Est"; ns.Bar.refresh(); name, mark = C.box(bar.place), C.box(sign); same(mark[1], name[1] + name[3] + 7); assert(mark[1] + mark[3] + 12 <= C.box(bar.time)[1] + .01, "the time"); assert(name[3] > 60); local x, y = mark[1] + 12, mark[2] + 8; C.click(x, y); assert(has("Session")); C.click(x, y); assert(not has("Session"), "a second click in the same place, where Session does not reach"); MurgoldDB.barSession = true; ns.Bar.refresh(); C.layout(); same(C.box(sign)[1], name[1] + math.ceil(bar.place:GetStringWidth()) + 7, "right after Session"); MurgoldDB.barSession, run.place = nil, "Tanaris"; ns.Bar.refresh()
-- Nor does it miss when the time and the gold of the session are longer, and leave the name less room
do
    local long = T.farm(8, "Tanaris", "world", 0, 90000, { ev = { 1, 1, 0, 999999999 } }); long.stop = time(); MurgoldDB.runs[#MurgoldDB.runs + 1] = long; ns.Run.changed(long); run.place = "Les Maleterres de l'Ouest et de l'Est"; ns.Bar.refresh()
    local was = C.box(sign); C.click(was[1] + 12, was[2] + 8); assert(has("Session")); assert(C.box(bar.time)[1] < was[1] + 12, "the sign was where the time is now"); C.click(was[1] + 12, was[2] + 8); assert(not has("Session"), "the second click misses")
    table.remove(MurgoldDB.runs); ns.Run.changed(long); run.place = "Tanaris"; ns.Bar.refresh()
end
-- In a pause too: the farm is still paused
ns.Recorder.flip(); ns.Bar.refresh(); press("Tanaris"); assert(has("Session") and has("20:00") and has("En pause") and ns.Recorder.current().paused); press("Session"); assert(has("Tanaris") and has("En pause")); press("Tanaris"); C.wait(1); ns.Recorder.flip(); ns.Bar.refresh(); C.move(1, 1); both("after the pause")
-- The seconds of the farm in progress are those that are given: what it holds is a little older
local now = ns.Recorder.current(); same(select(3, ns.Sessions.farming(now, 1000)), 1600); same(select(3, ns.Sessions.farming()), 600)
-- A price that changes in a finished farm counts at the next look
local done = MurgoldDB.runs[#MurgoldDB.runs]; same(done.seconds, 600); done.items[1] = { link = T.link(10, "Bâton"), vendor = 100, ah = 63158 }; done.ev[3], done.ev[4] = 1, 1; ns.Run.changed(done); C.wait(0); C.wait(1); last(610); says("2 farms", "env. 35g 70s / h")

-- A farm of another character that ends meanwhile, for example from another window of the game, is left out
local other = T.farm(9, "Uldaman", "dungeon", 0, 600); other.guid, other.stop = "Player-2", time(); MurgoldDB.runs[#MurgoldDB.runs + 1] = other; C.wait(10); assert(has("2 farms")); table.remove(MurgoldDB.runs)

-- A farm without auction prices is left out: its vendor gold would pull the average down. No Auctionator now: both count, at vendor prices, and the tooltip says so
done.noAH = true; C.wait(1); last(630); says("1 farm", "env. 34g 28s / h")
local shop = Auctionator; Auctionator = nil; C.wait(1); assert(has("2 farms"), "at once, not at the next ten seconds"); C.wait(9); says("2 farms", "env. " .. C.plain(ns.Prices.money((100 + 60000) / (600 + 640) * 3600)) .. " / h"); local line = T.at("2 farms"); C.move(line[1] + 3, line[2] + 3); assert(tooltip():find("^Or par heure, aux prix vendeur | "), tooltip()); done.noAH = nil
Auctionator = shop; C.wait(10); says("2 farms", "env. 34g .*"); assert(tooltip():find("^Or par heure, aux prix HV | "), "with the mouse still there"); C.move(1, 1); C.wait(10); assert(has("2 farms") and not GameTooltip.shown, "no tooltip comes back")

-- It stops at the first farm of before the login
local asked, totals = 0, ns.Run.totals; local older; ns.Run.totals = function(run) asked, older = asked + 1, older or run == MurgoldDB.runs[1] or run == MurgoldDB.runs[2]; return totals(run) end; C.wait(10); assert(asked > 0 and not older); ns.Run.totals = totals
local old = MurgoldDB.runs[1]; local ended = old.stop; old.stop = time(); C.wait(10); assert(has("2 farms"), "the ones before it are not looked at"); old.stop = ended

-- A /reload goes on with the session, and with what the player chose to see
C.fire("PLAYER_LOGOUT"); login(false); assert(has("Session") and has("2 farms"))
-- A new login starts again; the farm in progress counts as a whole once it goes on
C.fire("PLAYER_LOGOUT"); C.now = C.now + 4000; login(true); SlashCmdList.MURGOLD("pause"); same(ns.Recorder.current().paused, nil); last(700); says("1 farm", "env. 30g 85s / h")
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
C.expects = true; toggle(); ns.Sessions.farming = function() error("broken") end; C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(1); assert(#C.reported > 0); assert(has("Stop") and has("Tanaris") and has("00:0%d") and not has("Session"), "the farm stays on top"); C.expects = nil
-- Without the numbers of the last one, and a long name is still cut before the sign and the time
run = ns.Recorder.current(); run.place = "Les Maleterres de l'Ouest et de l'Est"; pcall(ns.Bar.refresh); C.layout(); bar = select(3, C.find("Stop")).parent.parent; assert(not has("%d+ farms?") and not has("Farm %d+") and not has(".* / h")); name, mark = C.box(bar.place), C.box(bar.swap.kids[1]); same(mark[1], name[1] + name[3] + 7); assert(mark[1] + mark[3] + 12 <= C.box(bar.time)[1] + .01, "cut"); C.move(name[1] + 3, name[2] + 3); same(tooltip(), nil); C.move(1, 1)
pcall(C.press, "Stop"); same(ns.Recorder.current(), nil)
-- And the line is back as soon as it works again
C.wait(5); pcall(SlashCmdList.MURGOLD, "rec"); pcall(C.wait, 1); ns.Recorder.current().offer = "Fini ?"; pcall(C.wait, 1); assert(has("Fini %?") and has("Continuer"), "the offer comes all the same"); ns.Sessions.farming = function() return 7, 0, 0 end; C.wait(1); assert(has("Session") and has("7 farms"))
-- Never chosen: the farm. The second click of a double click that started it changes nothing
MurgoldDB = nil; login(true); C.wait(5); SlashCmdList.MURGOLD("rec"); ns.Bar.refresh(); press("Tanaris"); same(MurgoldDB.barSession, nil, "too early"); assert(has("Farm 1") and has("Tanaris") and not has("Session")); C.wait(1); swap = press("Tanaris"); same(MurgoldDB.barSession, true); bar, sign = swap.parent, swap.kids[1]; lit(true); toggle(); lit(false)
-- A farm deleted while another one is paused leaves the session at once
MurgoldDB = nil; login(true); MurgoldDB.barSession = true; toggle(); loot(30000); last(600); toggle(); toggle(); loot(10000); ns.Recorder.flip(); C.wait(1); assert(has("2 farms") and has("4g 00s")); ns.Farms.delete(MurgoldDB.runs[1]); C.wait(1); assert(ns.Recorder.current().paused and has("1 farm") and has("1g 00s") and not has("2 farms"))


-- An item that arrives in a pause: the tooltip follows
MurgoldDB = nil; login(true); toggle(); loot(30000); last(600); ns.Recorder.flip(); C.wait(1); press("Tanaris"); press("Session"); assert(tooltip():find("Ce farm = 18g 00s", 1, true), tooltip()); loot(30000); assert(tooltip():find("Ce farm = 36g 00s", 1, true), tooltip()); C.move(1, 1); ns.Recorder.flip()
-- A damaged farm of this session is left out, and the session can still be shown
toggle(); toggle(); loot(10000); toggle(); toggle(); loot(20000); C.wait(10); press("Tanaris"); assert(has("Session") and has("3 farms") and has("9g 00s")); C.reported = {}
MurgoldDB.runs[1].ev = nil; ns.Run.changed(MurgoldDB.runs[1]); C.wait(1); assert(has("2 farms") and has("3g 00s")); MurgoldDB.runs[2].seconds = nil; ns.Run.changed(MurgoldDB.runs[2]); C.wait(1); assert(has("1 farm") and has("2g 00s")); toggle(); MurgoldDB.runs[3].clock = { 0, "x" }; toggle(); loot(10000); assert(has("1 farm") and has("1g 00s") and has("Stop"), "its clock"); press("Session"); assert(has("Farm 1")); same(#C.reported, 0)
-- The switch cannot be made: the bar is whole without it and about the farm, also when the session was chosen, and at the next farm. Told once
for _, one in ipairs({ { ns = "Slot", "click" }, { "CreateFrame" } }) do
    MurgoldDB = nil; login(true); C.wait(5); MurgoldDB.barSession, MurgoldDB.graph = true, true; local home = one.ns and ns[one.ns] or _G; local was = home[one[1]]; C.reported = {}
    local failed; home[one[1]] = function(kind, name, parent, template) if one.ns or not failed and parent and parent.about and parent.halted and not template then failed = true; error("broken") end return was(kind, name, parent, template) end
    for farm = 1, 2 do
        C.expects = true; toggle(); loot(10000); ns.Recorder.current().offer = "Fini ?"; last(300); C.wait(1); C.expects = nil
        assert(has("Stop") and has("Tanaris") and has("Farm " .. farm) and has("env%. .* / h") and has("Fini ?") and has("Or au cours du farm") and not has("Session"), one[1]); same(#C.reported, 1, one[1])
        ns.Recorder.current().place = "Les Maleterres de l'Ouest et de l'Est"; ns.Bar.refresh(); C.layout(); local wide = C.box(select(3, C.find("Les Maleterres.*"))); assert(wide[1] + wide[3] + 12 <= C.box(select(3, C.find("Stop")).parent.parent.time)[1] + .01, "cut without the sign")
        C.press("Stop"); same(ns.Recorder.current(), nil); C.wait(1)
    end
    home[one[1]] = was
end
-- A width that cannot be read: the numbers and the question are there
C.expects = true; MurgoldDB = nil; login(true); toggle(); loot(10000); bar = select(3, C.find("Stop")).parent.parent; bar.place.GetStringWidth = function() error("hidden") end; ns.Recorder.current().offer = "Fini ?"; last(300); C.wait(1); assert(has("Farm 1") and has("env%. .* / h") and has("Fini ?")); press("Tanaris"); assert(has("Session")); bar.place.GetStringWidth = nil; C.expects = nil
-- No width from the first farm on, with the session chosen before: a click still goes back
MurgoldDB = nil; login(true); MurgoldDB.barSession = true; local label = ns.Skin.label; ns.Skin.label = function(...) local one = label(...); one.GetStringWidth = function() error("hidden") end; return one end
C.expects = true; toggle(); assert(has("Session")); press("Session"); assert(not has("Session") and has("Tanaris")); press("Tanaris"); assert(has("Session")); ns.Skin.label = label; C.expects = nil

-- Real logins in which no gold comes or goes: the session stays only when a farm was recorded in it, not while one is paused
do
    MurgoldDB = nil; login(true)
    local function again() C.wait(600); C.fire("PLAYER_LOGOUT"); C.wait(20); login(true) end
    local function pause(on) C.wait(5); SlashCmdList.MURGOLD("pause"); same(ns.Recorder.current().paused, on) end
    local function kept(count, why) -- and the first one, quiet, for the gold of that day
        same(#MurgoldDB.sessions, count + 1, why); same(MurgoldDB.sessions[1].quiet, true)
        for i = 2, count + 1 do local of = MurgoldDB.sessions[i]; same(of.quiet, nil); same(#ns.Sessions.farms(of), 1, why .. ": its page shows the farm") end
    end
    again(); again(); kept(0, "nothing"); toggle(); again(); kept(0, "a farm without loot"); pause(nil); loot(500); again(); kept(1, "a farm in progress"); pause(nil); again(); kept(2, "it goes on"); again(); again(); kept(2, "paused by the login, and nobody said that it goes on")
    pause(nil); pause(true); again(); kept(3, "paused in this one"); again(); again(); again(); kept(3, "paused all the time"); pause(nil); again(); kept(4, "goes on again"); pause(nil); toggle(); again(); kept(5, "stopped in this one"); again(); kept(5, "after it")
end

print("ok")

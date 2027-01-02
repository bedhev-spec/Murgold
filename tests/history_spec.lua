-- The gold of a character over time: periods, bars, the line of what was owned. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, HOUR = T.C, T.same, T.has, T.tooltip, T.HOUR
local DAY, ME = 24 * HOUR, "Player-1"
local ns, now

local function key(at) return tonumber(date("%Y%m%d", at)) end
local function moment(...) local y, m, d, h = ...; return time({ year = y, month = m, day = d, hour = h or 12 }) end
-- One hour long, everything earned and spent on its first day
local function session(guid, at, from, up, down, more)
    local one = { rules = 1, guid = guid, who = guid == ME and "Rexxar Mok'Nathal" or "Jaina", start = at, stop = at + HOUR, from = from, to = from + up - down, gold = {}, days = { [key(at)] = { earned = { loot = up }, spent = { repair = down } } } }
    for name, value in pairs(more or {}) do one[name] = value end
    return one
end
-- The addon at a moment, with saved sessions; the session in progress began then and has 100g.
local function at(moment_, ...)
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, nil, nil, {}, nil
    GameTooltip:Hide()
    C.clock = moment_ - C.now
    MurgoldDB = { v = 1, theme = "forever" } -- the places below are the ones of this theme
    T.load(true); ns = T.ns(); now = time()
    T.gold(1000000 - GetMoney()); ns.Purse.current().from, ns.Purse.current().to = 1000000, 1000000
    MurgoldDB.sessions = { ... }; T.another() -- the page itself; switch_spec checks who has it
end
local function read(span, all) return ns.History.read(not all and ns.Purse.current() or nil, span) end
local function shape(of) return #of.bars .. " " .. of.unit end
local function ups(of) local list = {}; for i, one in ipairs(of.bars) do list[i] = one.up end return table.concat(list, " ") end

assert(time and date)
-- Nothing but the session in progress: one bar, a flat line, whatever the period
at(moment(2026, 12, 26)); for _, one in ipairs(ns.History.PERIODS) do local of = read(one[1]); same(shape(of), "1 day", one[1]); same(#of.points, 0); same(of.open, 1000000); same(of.close, 1000000); same(of.count, 1); assert(of.length >= 1) end

-- A period never begins before the first session; days, then weeks, then months
local function oldest(days) at(moment(2026, 12, 26), session(ME, moment(2026, 12, 26 - days), 0, 10, 0)) end
oldest(9); for _, one in ipairs(ns.History.PERIODS) do same(shape(read(one[1])), ({ today = "1 day", week = "7 day" })[one[1]] or "10 day", one[1]) end
oldest(30); same(shape(read("month")), "30 day"); same(shape(read("year")), "31 day"); oldest(31); same(shape(read("year")), "5 week"); same(shape(read("month")), "30 day")
oldest(181); same(shape(read("quarter")), "13 week"); same(shape(read("year")), "26 week"); oldest(184); same(shape(read("year")), "27 week"); same(shape(read("six")), "27 week"); oldest(185); same(shape(read("year")), "7 month")
oldest(1000); same(shape(read("month")), "30 day"); same(shape(read("quarter")), "13 week"); same(shape(read("six")), "27 week"); same(shape(read("year")), "13 month", "from the day itself, so the first month is a part"); same(shape(read("week")), "7 day"); same(shape(read("half")), "15 day")

-- Every day is in one bar: the first and the last of a period, the day before it is not. In a year: a change of year, of month, of clock
for _, today in ipairs({ moment(2026, 12, 26), moment(2027, 1, 1, 0), moment(2028, 2, 29, 23), moment(2027, 3, 31), moment(2027, 10, 31, 1) }) do
    local list, d = {}, date("*t", today)
    for back = 800, 1, -1 do list[#list + 1] = session(ME, moment(d.year, d.month, d.day - back), #list, 1, 0) end
    at(today, unpack(list)); ns.Purse.current().from, ns.Purse.current().to = 800, 800
    local month, quarter, year = read("month"), read("quarter"), read("year")
    same(ups(month), ("1 "):rep(29) .. "0", "one a day"); same(ups(quarter), ("7 "):rep(12) .. "6"); 
    for _, one in ipairs({ { read("six"), 6 }, { year, 12 } }) do -- from the same day, six or twelve months before
        local first, days = moment(d.year, d.month - one[2], d.day, 0), {}
        for _, of in ipairs(list) do
            if of.start >= first then
                local bar = 1; for i, b in ipairs(one[1].bars) do if key(of.start) >= b.key then bar = i end end; days[bar] = (days[bar] or 0) + 1
            end
        end
        same(one[1].from, first); for i, b in ipairs(one[1].bars) do same(b.up, days[i] or 0, one[2] .. " months, bar " .. i) end
    end
    same(ns.Purse.sum(month.earned), 29); same(month.count, 30); same(quarter.bars[13].key, key(moment(d.year, d.month, d.day - 6)))
    for _, of in ipairs({ month, quarter, year, read("week"), read("half"), read("six") }) do for i = 2, #of.bars do assert(of.bars[i].key > of.bars[i - 1].key) end; same(of.from + of.length, time()) end
end

-- What was owned: from the first gold that is known; each session ends on what the character had; what changed with the addon off is there too
local today = moment(2026, 12, 26)
at(today, session(ME, today - 10 * DAY, 200000, 50000, 10000), session("Player-2", today - 8 * DAY, 30000, 5000, 0), session(ME, today - 5 * DAY, 400000, 0, 100000))
local one, all = read("year"), read("year", true)
same(one.open, 200000); same(one.close, 1000000); same(one.count, 3); same(one.seconds, 2 * HOUR); same(#one.points, 8)
local values = {}; for i = 2, #one.points, 2 do values[#values + 1] = one.points[i] end; same(table.concat(values, " "), "240000 400000 300000 1000000")
same(one.points[1], HOUR); same(one.points[3], 5 * DAY); same(one.points[5], 5 * DAY + HOUR); same(one.points[7], 10 * DAY)
same(all.open, 230000, "a character is there from the start, its first session is not a gain"); same(all.close, 1035000); same(all.count, 4); same(all.earned.loot, 55000); same(all.earned.gap, 860000, "changed with the addon off"); same(ns.Purse.sum(all.spent), 110000)
-- Only a part of it: it opens on what was owned then
MurgoldDB.sessions[1].start, MurgoldDB.sessions[1].stop, MurgoldDB.sessions[1].days = today - 60 * DAY, today - 60 * DAY + HOUR, { [key(today - 60 * DAY)] = MurgoldDB.sessions[1].days[key(today - 10 * DAY)] }
one = read("month"); same(one.open, 240000); same(one.count, 2); same(next(one.earned) and one.earned.loot, 0); same(#one.points, 6)
-- Without a known amount, or with a character that the game hides
MurgoldDB.sessions = { session(ME, today - 3 * DAY, 0, 7, 0) }; MurgoldDB.sessions[1].from, MurgoldDB.sessions[1].to = nil, nil; one = read("year"); same(one.open, 1000000); same(one.earned.loot, 7)
MurgoldDB.sessions = { session(ME, today - 3 * DAY, 500000, 0, 0) }; ns.Purse.current().guid = nil; same(read("year", true).close, 500000, "not counted twice"); same(read("year").close, 1000000, "alone, it is known"); ns.Purse.current().guid = ME
-- By character: one whose gold is not known has what it earned and no more; one that the game hides is nobody
MurgoldDB.sessions = { session("Player-2", today - 5 * DAY, 0, 7, 2), session("Player-2", today - 3 * DAY, 0, 1, 0), session(nil, today - 2 * DAY, 0, 9, 0), session("Player-3", today - 4 * DAY, 500, 20, 0) }; for i = 1, 2 do MurgoldDB.sessions[i].from, MurgoldDB.sessions[i].to = nil, nil end
all = read("year", true); local two, three = all.people["Player-2"], all.people["Player-3"]; same(two.earned.loot, 8); same(two.spent.repair, 2); same(two.open, nil); same(two.close, nil); same(two.first, today - 5 * DAY); same(two.ses, MurgoldDB.sessions[2])
same(three.open, 500); same(three.close, 520); same(all.earned.loot, 28); same(all.close, 1000520); same(all.movers[1], "Player-3"); same(all.movers[2], 520); local count = 0; for _ in pairs(all.people) do count = count + 1 end; same(count, 3)
same(all.bars[1].by["Player-2"].earned.loot, 7); same(all.bars[2].by["Player-3"].earned.loot, 20); same(all.bars[2].by["Player-2"], nil); same(all.bars[4].by, nil); same(read("year").people, nil, "one character: nothing to split")
-- The clock of the computer was ahead, then right again: the first session is still the oldest one, and what each one had never goes below nothing
MurgoldDB.sessions = { session(ME, today + 30 * DAY, 100, 7, 0) }; all = read("year", true); same(all.people[ME].first, ns.Purse.current().start); same(all.people[ME].ses, ns.Purse.current())
MurgoldDB.sessions = { session("Player-3", today - 50 * DAY, 900, 0, 0), session("Player-2", today - 40 * DAY, 1000, 200, 0, { stop = today - 5 * DAY, days = { [key(today - 10 * DAY)] = { earned = { loot = 200 }, spent = {} } } }), session("Player-3", today - 39 * DAY, 0, 0, 0) }; all = read("month", true); assert(#all.movers > 0)
for i = 1, #all.movers, 2 do assert(all.movers[i + 1] >= 0); if all.movers[i] == "Player-2" then same(all.movers[i + 1], 1200) end end; same(all.people["Player-2"].close, 1200); same(all.people["Player-3"].open, 0)

-- A session dated after today, from a clock that was ahead
MurgoldDB.sessions = { session("Player-2", today + 40 * DAY, 100, 7, 0) }; for _, span in ipairs(ns.History.PERIODS) do one = ns.History.read(MurgoldDB.sessions[1], span[1]); same(shape(one), "1 day"); same(one.bars[1].up, 7); same(one.close, 107) end
MurgoldDB.sessions = { session(ME, today - 9 * DAY, 100, 7, 0), session(ME, today + 40 * DAY, 200, 7, 0) }; one = read("year"); assert(#one.points > 4); for i = 1, #one.points, 2 do assert(one.points[i] <= one.length, "inside the graph") end
-- The gold is not known yet: a dash and no line, also when it was large
MurgoldDB.sessions = {}; ns.Purse.current().from, ns.Purse.current().to = nil, nil; ns.open(); C.press("Toutes ses sessions"); one = read("year"); same(one.open, nil); same(one.close, nil)
assert(has("—") and has("Or à la déconnexion") and not has("Or du personnage") and has("Par jour")); ns.State.graph = "gold"; ns.State.set("big", true); assert(has("Réduire")); ns.State.set("big", false); C.escape(); ns.Purse.current().from, ns.Purse.current().to = 1000000, 1000000

-- The order of the list: sessions of another character are saved later than they were played
MurgoldDB.sessions = { session(ME, today - 9 * DAY, 0, 1, 0), session(ME, today - 2 * DAY, 0, 2, 0), session("Player-2", today - 5 * DAY, 0, 3, 0) }; MurgoldDB.open["Player-3"] = session("Player-3", today - 4 * DAY, 0, 4, 0)
local order = {}; for i, of in ipairs(ns.Sessions.list()) do order[i] = of.days[key(of.start)] and of.days[key(of.start)].earned.loot or "now" end; same(table.concat(order, " "), "now 2 4 3 1"); MurgoldDB.open["Player-3"] = nil

-- In the window: the character first, over a year; then all of them, and a shorter time
at(today, session("Player-2", today - 400 * DAY, 30000, 0, 0), session(ME, today - 70 * DAY, 200000, 300000, 0), session(ME, today - 3 * DAY, 500000, 100000, 20000))
ns.open(); C.press("Toutes ses sessions"); local State = ns.State; same(State.span, "month", "as on My gold"); T.period("1 an")
assert(has("Rexxar Mok'Nathal", MurgoldWindow) and has("Période") and has("Or du personnage") and has("Par semaine") and has("3 sessions · 2 h 00 de jeu") and has("%+80g 00s") and has("Non enregistré") and C.line("%+19g 00s par heure") and has("Or à la déconnexion") and C.line("20g 00s au début"), table.concat(C.texts(), "\n"))
T.period("30 jours"); assert(has("Par jour") and has("%+50g 00s") and has("2 sessions · 1 h 00 de jeu") and C.line("50g 00s au début")); T.period("1 an")
C.press("Tous les personnages"); assert(has("Tous les personnages") and has("Or de tes personnages") and has("Par mois") and has("3 sessions · 2 h 00 de jeu")); T.period("3 mois"); assert(has("Par semaine")); T.period("1 an"); C.wait(1); C.press("Revenir à la session")
-- The period: one button that ends where the page ends, a click counts on all of it
local function box(text) return C.box(select(3, C.find(text))) end
do
    local word, shut, key_ = box("Période"), box("1 an"), C.box(select(3, C.find("Résultat", 3)))
    local left, right = shut[1] - 14, key_[1] + key_[3] + 5; assert(word[1] + word[3] + 14 < left); local middle = word[2] + word[4] / 2 -- the key stands 5 inside its band
    for _, x in ipairs({ left + 2, right - 2 }) do for _, y in ipairs({ middle - 10, middle + 10 }) do C.click(x, y); same(State.menu, true, x .. " " .. y); C.escape(); same(State.menu, false); assert(MurgoldWindow:IsShown()) end end
    C.click(left - 3, middle); C.click(right + 3, middle); same(State.menu, false, "beside it")
    -- The list: all the names, the one that is used at the end; each works, and stays when the list closes another way
    local function names() local n = 0; for _, one in ipairs(ns.History.PERIODS) do if C.find(C.plain(one[2]), 1, select(3, C.find("Période")).parent.parent) then n = n + 1 end end return n end
    local function open() C.wait(1); C.click(left + 2, middle); same(State.menu, true); same(names(), 7) end
    same(names(), 1); for _, one in ipairs(ns.History.PERIODS) do T.period(one[2]); same(State.span, one[1]); same(names(), 1) end
    open(); C.click(word[1] + 2, middle); same(State.menu, false, "a click beside the list"); same(State.span, "year")
    -- Another session, page or tab closes it; so does the way to all characters, where a period is chosen too
    open(); C.press("Mon or"); same(State.menu, false); C.press("Sessions"); same(names(), 1)
    open(); C.press("Tous les personnages"); same(State.all, true); same(State.menu, false); open(); C.wait(30); same(State.menu, true, "it stays while time passes"); C.press("Revenir à la session"); same(State.all, false); same(State.sesTab, "days"); same(State.menu, false)
    open(); State.set("ses", State.ses); same(State.menu, false); same(State.sesTab, "one"); C.press("Toutes ses sessions")
    -- It covers a graph: the second click of a double click on a name does not enlarge it, a later one does
    T.period("30 jours"); C.wait(1); open(); local b = box("1 an"); local x, y = b[1] + 3, b[2] + 21; C.click(x, y); C.click(x, y); same(State.span, "year"); same(State.big, false, "a double click"); C.wait(1); C.click(x, y); same(State.big, true, "the graph is under that name"); State.grow(); C.wait(1)
    -- Nothing new is made when it opens again
    open(); C.escape(); local made = C.made; for _ = 1, 3 do open(); C.escape() end; same(C.made, made); C.wait(1)
end
-- All characters: a button over the list, that turns into the way back. The list keeps its sessions, none of them is lit.
local function lit() local n = 0; C.each(function(w) if w.cells and w.on then n = n + 1 end end); return n end
C.move(C.find("Tous les personnages")); assert(tooltip():find("^Tous les personnages | L'or gagné et dépensé par tous tes personnages"), tooltip()); same(lit(), 1); T.period("30 jours")
C.wait(1); C.press("Tous les personnages"); same(State.all, true); same(lit(), 0); assert(has("3 sessions") and not has("Cette session") and not has("Toutes ses sessions") and has("Or réel de tous tes personnages, ensemble%.") and has("Revenir à la session")); assert(not has("Tous les personnages", nil) or not C.find("Tous les personnages", 2), "only the title of the page")
C.press("Revenir à la session"); same(State.all, true, "the second click of a double click"); C.wait(1); T.period("1 an")
-- Who has the gold: the richest first, together what is shown as owned now
local rich, poor = select(2, C.find("Rexxar Mok'Nathal")), select(2, C.find("Jaina")); assert(has("Par personnage") and rich < poor and has("103g 00s") and has("3g 00s"), table.concat(C.texts(), "\n"))
C.move(C.find("Revenir à la session")); assert(tooltip():find("Montre à nouveau la session choisie", 1, true)); C.move(1, 1)
-- Back to the session and to the tab it had; the other side of the switch does it too, on the first tab. Nothing to delete meanwhile.
local bins = 0; C.each(function(w) if w.kind == "Button" and C.box(w)[3] == 27 then bins = bins + 1 end end); same(bins, 0)
C.press("Revenir à la session"); same(State.all, false); same(State.sesTab, "days"); same(lit(), 1); C.wait(1); C.press("Tous les personnages"); C.press("Autres personnages"); same(State.all, false); same(State.sesTab, "one"); same(State.ses.who, "Jaina"); same(lit(), 1); C.wait(1); C.press("Tous les personnages"); C.wait(1); C.press("Revenir à la session"); same(State.ses.who, "Jaina"); same(State.sesTab, "one")
-- It stays on over another page, a closed window and the large graph; the last session of the others is deleted: no button, nobody else
C.wait(1); C.press("Tous les personnages"); C.press("Tous les farms"); assert(not has("Revenir à la session")); C.press("Sessions"); assert(has("Par personnage")); State.set("big", true); C.escape(); same(State.big, false); same(State.all, true); C.escape(); ns.open(); assert(has("Par personnage"))
local view; C.each(function(w) if w.kind == "ScrollFrame" then view = w end end); C.wheel(view, -1); assert(view.offset > 0); C.wait(1); C.press("Revenir à la session"); same(view.offset, 0, "another page starts at its top"); C.wait(1); C.press("Tous les personnages")
local jaina = table.remove(MurgoldDB.sessions, 1); ns.Window.draw(); same(State.all, false); assert(not has("Tous les personnages") and not has("Revenir à la session")); table.insert(MurgoldDB.sessions, 1, jaina); C.wait(1)
-- Whose name the game hides, and an open session with nothing in it, are no other character
MurgoldDB.sessions[1].guid = nil; ns.Window.draw(); assert(not has("Tous les personnages")); MurgoldDB.sessions[1].guid = "Player-2"; ns.State.set("ses", ns.Purse.current()); C.press("Toutes ses sessions")
MurgoldDB.open["Player-3"] = { rules = 1, guid = "Player-3", who = "Thrall", start = today, stop = today, gold = {}, days = {} }; local all_ = MurgoldDB.sessions; MurgoldDB.sessions = {}; assert(ns.Purse.empty(MurgoldDB.open["Player-3"])); ns.Window.draw(); assert(not has("Tous les personnages"))
do -- Also after an hour; one with a farm is
    local of, runs = MurgoldDB.open["Player-3"], MurgoldDB.runs; of.stop = today + 3600; ns.Window.draw(); assert(ns.Purse.empty(of) and not has("Tous les personnages"))
    MurgoldDB.runs = { T.farm(1, "Durotar", "world", 0, 60, { guid = "Player-3", start = today + 60, stop = today + 120, clock = { 0, today + 60 } }) }; ns.Window.draw(); assert(not ns.Purse.empty(of) and has("Tous les personnages")); MurgoldDB.runs = runs
end
MurgoldDB.open["Player-3"] = nil
MurgoldDB.sessions = { all_[1] }; ns.Window.draw(); assert(has("Tous les personnages"), "the character of now and one other"); MurgoldDB.sessions = all_; ns.Window.draw()
-- From one long page to the other: at its top, and the line under the tabs goes with them
local function under() local _, y = C.find("Période"); local n = 0; C.each(function(w) local b = w.kind == "Texture" and w.w == 380 and w.h == 1 and C.box(w); if b and math.abs(b[2] - y - 47) < 1 then n = n + 1 end end); return n end
same(under(), 1); C.wheel(view, -1); assert(view.offset > 0); C.wait(1); C.press("Tous les personnages"); same(view.offset, 0); same(under(), 0); C.wait(1); C.press("Revenir à la session"); same(State.sesTab, "days"); C.wait(1)
-- The mouse: what was owned at that moment, before the first change too; the days of a bar
local function over(title, part, down) local _, y = C.find(title); local p = T.plot(title); C.move(p[1] + part * p[3], y + down); return tooltip() end
assert(over("Or du personnage", .01, 60):find("Or = 50g 00s", 1, true), tooltip()); assert(over("Or du personnage", .5, 60):find("Or = 50g 00s", 1, true)); assert(over("Or du personnage", .98, 60):find("Or = 58g 00s", 1, true), tooltip()); assert(tooltip():find("2026", 1, true))
-- In a window that is made smaller the tooltip stays 16 px beside the mouse: its place counts in its own scale
do
    over("Or du personnage", .5, 60); local f = GameTooltip.owner; f.GetEffectiveScale, GameTooltip.GetEffectiveScale = function() return .25 end, function() return .5 end -- the interface is smaller too
    C.mouse = { (f:GetLeft() + 100) * .25, 1080 - (f:GetTop() - 30) * .25 }; C.frame(.02); local at = GameTooltip.points.TOPLEFT; same(at.rel, f); same(at.x, 100 * .5 + 16); same(at.y, -30 * .5 - 16); f.GetEffectiveScale, GameTooltip.GetEffectiveScale = nil, nil
end
T.period("30 jours"); assert(over("Or du personnage", .02, 60):find("Or = 50g 00s", 1, true), "before the first change: " .. tooltip()); T.period("1 an")
same(over("Par semaine", .999, 60), "Du 20 déc. 2026 au 26 déc. 2026 | Gagné = 52g 00s | Dépensé = 2g 00s | Résultat = +50g 00s"); C.press("Tous les personnages"); same(over("Par mois", .999, 60), "déc. 2026 | Rexxar Mok'Nathal = +50g 00s |     Non enregistré = +42g 00s |     Pièces ramassées = +10g 00s |     Réparations = -2g 00s", "who, and why"); C.wait(1); C.press("Revenir à la session")
-- Large: the one that was clicked, with the button or on the graph
local function grow(title) local x, y, label = C.find(title); C.click(x + label:GetStringWidth() / 2 + 14, y) end
local function large(title) local found = false; C.each(function(w) if w.text == title and C.box(w)[1] < C.box(MurgoldWindow)[1] + 300 then found = true end end); return has("Réduire") and found end -- the small ones stay behind it, further right
grow("Par semaine"); assert(large("Par semaine") and not large("Or du personnage") and has("Depuis le 17 oct. 2026"))
do -- its card ends below the button, its key and its plot inside it
    local button, key, wide = select(3, C.find("Réduire")).parent, 0, 0; local b = C.box(button)
    C.each(function(w) if w.text == "Résultat" then key = math.max(key, C.box(w)[1] + C.box(w)[3]) elseif w.kind == "Texture" and w.h == 1 and (w.w or 0) > 900 and w.w < 1070 then wide = math.max(wide, C.box(w)[1] + C.box(w)[3]) end end, button.parent); same(key, b[1] + b[3] - 12); assert(wide > b[1] + b[3] - 24 and wide <= b[1] + b[3] - 12, wide - b[1] - b[3])
end
C.wait(1); C.press("Réduire"); same(State.big, false); C.wait(1)
grow("Or du personnage"); assert(large("Or du personnage") and not large("Par semaine") and has("100g 00s")); C.wait(1); C.press("Réduire"); C.wait(1)
local x, y = C.find("Par semaine"); C.click(x + 100, y + 70); assert(large("Par semaine")); C.wait(1); C.press("Réduire"); C.wait(1); x, y = C.find("Or du personnage"); C.click(x + 100, y + 70); assert(large("Or du personnage")); C.wait(1); C.press("Réduire")
-- Another character through one of its sessions; its last known gold
C.press("Autres personnages"); same(State.ses.who, "Jaina"); assert(has("Or à la déconnexion")); C.press("Toutes ses sessions"); assert(has("Or à la déconnexion") and has("0 session · 0 min de jeu") and has("Pas d'or gagné ni dépensé%.") and has("3g 00s", nil), "older than the period"); C.press("Cette session")

-- A session that began the evening before a period: only what came after midnight counts, on its own day
local before, first = moment(2026, 11, 26, 23), moment(2026, 11, 27, 1)
at(today, session(ME, today - 60 * DAY, 0, 0, 0), session(ME, before, 100, 0, 0, { stop = first, to = 1000, gold = { 60, 600, 5400, 900 }, days = { [key(before)] = { earned = { loot = 600 }, spent = {} }, [key(first)] = { earned = { loot = 300 }, spent = {} } } }))
one = read("month"); same(one.earned.loot, 300); same(one.bars[1].up, 300); same(one.open, 700, "owned at midnight"); same(one.count, 2); same(one.seconds, HOUR, "played since midnight"); same(one.points[1], 1800); same(one.points[2], 1000)
-- The first evening: the line moves when the gold does, not only at the end
at(today); local live = ns.Purse.current(); C.wait(5 * HOUR); live.gold, live.to = { 1800, 400000, 7200, 900000 }, 1900000; one = read("year"); same(one.open, 1000000); same(table.concat(one.points, " "), "1800 1400000 7200 1900000"); same(one.close, 1900000)

-- The axes. A wide range starts at 0, a narrow one does not and has marks enough; the line starts at what was owned, not at 0
local color = ns.Skin.color
local function marks() local list = {}; C.each(function(w) if w.kind == "FontString" and w.font == 11 and w.text:find("^%-?%d+g?$") then list[#list + 1] = w.text end end, MurgoldWindow); return " " .. table.concat(list, " ") .. " " end
local function yellow() local list = {}; C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == color.coin[1] and w.color[2] == color.coin[2] and w.color[3] == color.coin[3] and (w.w == 2 or w.h == 2) then list[#list + 1] = C.box(w) end end, MurgoldWindow); return list end
at(today, session(ME, today - 20 * DAY, 800000, 40000, 0), session(ME, today - 9 * DAY, 840000, 160000, 0)); ns.open(); C.press("Toutes ses sessions")
assert(marks():find(" 80g 85g 90g 95g 100g ", 1, true), marks()); local _, top = C.find("Or du personnage"); for _, b in ipairs(yellow()) do assert(b[2] > top + 15 and b[2] + b[4] < top + 160, "inside") end
at(today, session(ME, today - 19 * DAY, 100000, 40000, 0)); ns.open(); C.press("Toutes ses sessions"); assert(marks():find(" 0 50g 100g ", 1, true), marks())
-- The bars: never wide, the last one named; a first evening shows hours
local function widest() local wide = 0; C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == color.gain[1] and w.color[2] == color.gain[2] and w.h ~= 9 then wide = math.max(wide, w.w) end end, MurgoldWindow); return wide end; same(widest(), 7); assert(select(2, table.concat(C.texts(), "\n"):gsub("26 déc%.", "")) >= 2, "today ends both graphs")
at(today, session(ME, today - 29 * DAY, 100000, 40000, 0)); ns.open(); C.press("Toutes ses sessions"); same(#ns.State.history.bars, 30); local p_ = T.plot("Par jour"); assert(widest() == 7 and widest() < p_[3] / 30, "the most bars there are do not touch: " .. widest())
at(today); C.wait(7200); ns.open(); C.press("Toutes ses sessions"); assert(has("12:00") and has("13:00") and has("14:00"), table.concat(C.texts(), "\n"))

-- Days of a few silver fill the graph too, with silver on the axis; from 1g on the axis is in gold
do
    local function tallest(up, down)
        at(today, session(ME, today - DAY, 1000000 - up + down, up, down)); ns.open(); C.press("Toutes ses sessions"); local high, marks = 0, {}
        C.each(function(w) if w.kind == "Texture" and w.color and w.h ~= 9 and w.w == 7 and (w.color[1] == color.gain[1] and w.color[2] == color.gain[2] or w.color[1] == color.loss[1] and w.color[2] == color.loss[2]) then high = math.max(high, w.h) end end, MurgoldWindow)
        C.each(function(w) if w.kind == "FontString" and w.text:find("^%-?%d+[gs]$") then marks[w.text] = true end end, MurgoldWindow)
        return high, marks
    end
    local full = tallest(10000, 0); assert(full > 50, full)
    for _, one in ipairs({ { 3000, 0 }, { 0, 3000 }, { 150, 20 } }) do assert(math.abs(tallest(one[1], one[2]) - full) < 1, one[1]) end
    local _, marks = tallest(3000, 3000); assert(marks["20s"] or marks["25s"] or marks["30s"], "silver"); assert(tallest(20, 0) < full / 2 and tallest(20, 0) > 0, "a few copper stay small")
    local high; high, marks = tallest(0, 0); same(high, 0); assert(marks["1g"], "nothing yet")
    assert(tallest(500000, 0) > full * 1.5, "with much gold the empty side stays small")
    high, marks = tallest(50000, 100); assert(marks["5g"] or marks["4g"], "gold")
end

-- Everything is inside its graph, for young and old saves, small and large; no two names of an axis touch
for _, days in ipairs({ 0, 1, 2, 5, 12, 29, 45, 100, 200, 500, 1500 }) do
    local list, gold = {}, 0
    for back = days, 1, -math.max(1, math.floor(days / 60)) do local up, down = back * 7919 % 90000, back * 104729 % 70000; if gold + up < down then down = 0 end; list[#list + 1] = session(ME, today - back * DAY, gold, up, down); gold = gold + up - down end
    at(today, unpack(list)); ns.Purse.current().from = gold; ns.open(); C.press("Toutes ses sessions")
    for _, graph in ipairs({ "gold", "bars" }) do for _, big in ipairs({ false, true }) do
        State = ns.State; State.graph = graph; State.set("big", big)
        local title = graph == "gold" and "Or du personnage" or C.find("Par jour") and "Par jour" or C.find("Par semaine") and "Par semaine" or "Par mois"
        local tx, ty, label; for i = 1, big and 2 or 1 do tx, ty, label = C.find(title, i) end; local left = tx - label:GetStringWidth() / 2; local right, low, high = left + (big and 1064 or 380), big and 490 or 160, ty
        local names = {}
        C.each(function(w)
            local b = (w.kind == "Texture" and w.color or w.kind == "FontString" and w.text ~= "") and C.box(w)
            if b and b[2] > high + 12 and b[2] < high + low and b[1] >= left - 1 and b[1] < right then
                assert(b[1] + b[3] <= right + 1, days .. " " .. graph .. ": past the right side " .. tostring(w.text))
                if w.kind == "FontString" and w.text:find("%a%a") and not w.text:find("|c") and b[2] > high + (big and 460 or 125) then names[#names + 1] = b end
            end
        end, label.parent)
        table.sort(names, function(p, q) return p[1] < q[1] end)
        for i = 2, #names do if math.abs(names[i][2] - names[i - 1][2]) < 5 then assert(names[i - 1][1] + names[i - 1][3] + 3 <= names[i][1], days .. " " .. graph .. (big and " large" or "") .. ": names touch") end end
    end end
    State.set("big", false)
end

-- Thousands of gold that hardly move: the amounts of the axis need room, and the mouse still finds its place
for _, owned in ipairs({ 24999500, 50001000, 123456789 }) do
    at(today, session(ME, today - 9 * DAY, owned, 900, 0)); ns.Purse.current().from, ns.Purse.current().to = owned + 900, owned + 900; ns.open(); C.press("Toutes ses sessions")
    local tx, ty, label = C.find("Or du personnage"); local left, seen, axis = tx - label:GetStringWidth() / 2 - 7, 0, nil
    C.each(function(w) if w.kind == "FontString" and w.text:find("^%d[%d,]*g$") and w.font == 11 then local b = C.box(w); if b[2] > ty and b[2] < ty + 160 then seen, axis = seen + 1, b[1] + b[3]; assert(b[1] >= left, w.text .. " is cut") end end end)
    assert(seen >= 3); local line = 1e9; for _, b in ipairs(yellow()) do line = math.min(line, b[1]) end; assert(line >= axis, "the line starts after them")
    C.move(line + 1, ty + 60); assert(tooltip():find("17 déc. 2026", 1, true), tooltip()); C.move(5, 5); C.move(left + 2, ty + 60); assert(tooltip() and tooltip():find("17 déc. 2026", 1, true), "the whole graph answers")
end

-- All characters: the totals of what was earned and spent show their copper too
do
    at(today, session("Player-2", today - DAY, 1000000, 10000, 10056)); ns.open(); C.press("Toutes ses sessions"); C.press("Tous les personnages")
    assert(C.find("1g 00s 00c", 1, MurgoldWindow) and C.find("1g 00s 56c", 1, MurgoldWindow), table.concat(C.texts(), "\n"))
end

-- Gold that still waits for its reason is not in the result: the amounts follow the result that is drawn, not the gold
do
    at(today); local live = ns.Purse.current()
    live.from, live.to = 2221980, 2221980
    live.days = { [key(today)] = { earned = { loot = 20000 }, spent = { repair = 20056 } } }; ns.Purse.booked = ns.Purse.booked + 1
    ns.open(); ns.Window.draw()
    for _, page in ipairs({ "Toutes ses sessions", "Cette session" }) do
        C.press(page); assert(C.find("222g 19s 80c", 2, MurgoldWindow) and C.line("222g 19s 80c au début"), page .. ": " .. table.concat(C.texts(), "\n"))
    end
end

-- The same in the list of the sessions, in its line and in the sum of its section. Not from 1000g on: there is no room
do
    for _, one in ipairs({ { 10000000 - 1, 10000000 - 57, "+56c", "999g 99s 99c", "999g 99s 43c" }, { 20000, 20056, "-56c", "2g 00s 00c", "2g 00s 56c" }, { 20000, 20100, "-1s", "2g 00s", "2g 01s" }, { 12345678, 12345622, "+56c", "1234g 56s", "1234g 56s" } }) do
        at(today); ns.Purse.current().days = { [key(today)] = { earned = { loot = one[1] }, spent = { repair = one[2] } } }; ns.Purse.booked = ns.Purse.booked + 1; ns.open("ses"); ns.Window.draw()
        local lines, n = {}, 0; C.each(function(w) if w.kind == "FontString" and w:IsVisible() and w.text and w.text ~= "" then local b = C.box(w); local y = math.floor(b[2] + b[4] / 2 + .5); lines[y] = lines[y] or {}; table.insert(lines[y], { C.plain(w.text), b }) end end, MurgoldWindow)
        for _, all in pairs(lines) do
            table.sort(all, function(a, b) return a[2][1] < b[2][1] end)
            for i = 1, #all - 2 do if all[i][1] == one[4] and all[i + 1][1] == one[5] and all[i + 2][1] == one[3] then
                n = n + 1; for k = math.max(i, 2), i + 2 do assert(all[k - 1][2][1] + all[k - 1][2][3] + 8 <= all[k][2][1], one[3] .. ": too close, " .. all[k - 1][1] .. " and " .. all[k][1]) end
            end end
        end
        same(n, 2, one[3] .. ": the line and the sum of its section")
    end
end
-- A result under 1g with copper: the amounts it comes from show their copper, so they do not contradict it. A result of 0 is not a gain
do
    local function plain(text) return (C.plain(text)) end
    for _, one in ipairs({ { 20056, "222g 19s 24c", "222g 19s 80c au début", "Gagné = 2g 00s 00c | Dépensé = 2g 00s 56c | Résultat = -56c", "down", { "2g 00s 00c", "2g 00s 56c" } },
        { 20100, "222g 18s", "222g 19s au début", "Gagné = 2g 00s | Dépensé = 2g 01s | Résultat = -1s", "down" }, { 20000, "222g 19s", "222g 19s au début", "Gagné = 2g 00s | Dépensé = 2g 00s | Résultat = 0c", "text", { "2g 00s" } } }) do
        at(today); local live = ns.Purse.current()
        live.from, live.to = 2221980, 2221980 + 20000 - one[1]
        live.days = { [key(today)] = { earned = { loot = 20000 }, spent = { repair = one[1] } } }; ns.Purse.booked = ns.Purse.booked + 1
        ns.open(); ns.Window.draw()
        local function shows() -- the two figures of the page, over all its sessions and for this one
            assert(C.line(one[3]), table.concat(C.texts(), "\n")); assert(C.find(one[2], 1, MurgoldWindow), table.concat(C.texts(), "\n"))
        end
        C.press("Toutes ses sessions"); shows()
        local _, y = C.find("Par jour"); local p = T.plot("Par jour"); C.move(p[1] + p[3] / 2, y + 60); assert(plain(tooltip()):find(one[4], 1, true), tooltip()); C.move(1, 1)
        C.press("Cette session"); shows()
        if one[6] then for _, total in ipairs(one[6]) do assert(C.find(total, 1, MurgoldWindow), total .. ": " .. table.concat(C.texts(), "\n")) end end
        if one[5] == "text" then local figure; C.each(function(w) if w.kind == "FontString" and w.font == ns.Skin.art.figure and C.plain(w.text) == "0c" then figure = figure or w end end, MurgoldWindow); for i = 1, 3 do same(figure.tint[i], ns.Skin.color.text[i], "the colour of a result of 0") end end
    end
end

-- Another character that was only there for 40 seconds: its gold counts when nothing else tells it, or when it changed since its last session
do
    local BANK = "Player-7"
    local function visit(to, ...) -- the bank was here a moment ago, with these sessions before
        at(today, ...); MurgoldDB.open[BANK] = { rules = 1, guid = BANK, who = "Jaina", start = today - 100, stop = today - 60, from = to, to = to, gold = {}, days = {} }
        ns.Sessions.deleted = ns.Sessions.deleted + 1; ns.open(); ns.State.page = "ses"; ns.Window.draw()
        return read("month", true).close, #ns.Sessions.list(), ns.Sessions.several() and has("Tous les personnages")
    end
    local function long(days, gold) return session(BANK, today - days * DAY, gold, 0, 0) end
    local function look(why, close, lines, all, ...) local a, b, c = visit(...); same(a, close, why); same(b, lines, why); same(c, all, why) end
    look("only seen for a moment", 1000000 + 500, 2, true, 500)
    look("its gold is not known", 1000000, 1, false, nil)
    look("its gold changed", 1000000 + 500, 4, true, 500, long(9, 500), long(5, 300))
    look("its last session knows it", 1000000 + 300, 3, true, 300, long(9, 500), long(5, 300))
    look("its gold is not known now", 1000000 + 300, 3, true, nil, long(9, 500), long(5, 300))
    look("a 0 may only mean that the game was not ready", 1000000 + 300, 3, true, 0, long(9, 500), long(5, 300))
    look("nor does a 0 make a line for a new character", 1000000, 1, false, 0)
    -- The same with real logins, one after the other: never a line for each visit
    local guid, name, purse = UnitGUID, GetUnitName, GetMoney; local me, owned = ME, { [ME] = 123400, [BANK] = 9990000 }
    function UnitGUID() return me end; function GetUnitName() return me end; function GetMoney() return owned[me] end
    local function play(who, seconds) C.fire("PLAYER_LOGOUT"); C.wait(20); me = who; T.load(true); ns = T.ns(); C.wait(seconds) end
    MurgoldDB = nil; T.load(true); C.wait(1); play(ME, 300)
    for visits = 1, 3 do play(BANK, 40); play(ME, 300); same(read("month", true).close, 123400 + 9990000, "visit " .. visits); same(#ns.State.sessions(), 1); same(#MurgoldDB.sessions, visits == 1 and 1 or 2, "one each"); assert(ns.Sessions.several()) end
    UnitGUID, GetUnitName, GetMoney = guid, name, purse
end
-- A second character is emptied while the addon is off: after a visit of a minute its gold is not counted any more. That visit has no line, and is not counted
do
    local BANK = "Player-7"
    local me, owned = ME, { [ME] = 100000, [BANK] = 5000000 }
    function UnitGUID() return me end; function GetUnitName() return me end; function GetMoney() return owned[me] end
    local function login(who) C.fire("PLAYER_LOGOUT"); C.timers = {}; C.wait(20); me = who; T.load(true); ns = T.ns() end -- nothing runs on after a logout
    local function play(who, seconds, gain) login(who); C.wait(6); if gain then owned[who] = owned[who] + gain; C.fire("PLAYER_MONEY") end; C.wait(seconds) end
    local function all() ns.Sessions.deleted = ns.Sessions.deleted + 1; return ns.History.read(nil, "month").close end
    local function lines() ns.State.ses = nil; ns.State.turn("others"); local list = ns.State.sessions(); for _, of in ipairs(list) do assert(of.guid ~= me) end; ns.State.ses = nil; return #list end
    local function quiet() local count = 0; for _, of in ipairs(MurgoldDB.sessions) do if of.guid == BANK and of.quiet then count = count + 1 end end return count end
    MurgoldDB = nil; T.load(true); C.wait(1); play(ME, 600); play(BANK, 600, 100); play(ME, 600); same(all(), 5100100); same(lines(), 1)
    owned[ME], owned[BANK] = owned[ME] + owned[BANK], 0
    play(BANK, 30); play(ME, 600); same(all(), 10100200, "a 0 after half a minute may be the game that was not ready"); same(quiet(), 0)
    for i = 1, 2 do play(BANK, 3600); play(ME, 600); same(all(), 5100100, "emptied, visit " .. i); same(lines(), 1); same(quiet(), i - 1, "one for all of them"); same(ns.History.read(nil, "month").count, 2, "counted: those with a line") end
    same(ns.History.read(nil, "month").people[BANK].ses.quiet, nil, "its line opens a session that is in the list")
    for i = 1, 2 do play(BANK, 30); play(ME, 600); same(all(), 5100100, "short visits after it, " .. i); same(lines(), 1); same(quiet(), 1) end
    for i = 1, 2 do login(BANK); C.wait(2); play(ME, 600); same(all(), 5100100, "gone before the game told its gold, " .. i); same(lines(), 1); same(quiet(), 1) end
    play(BANK, 600, 700); play(ME, 600); same(all(), 5100800, "gold again"); same(lines(), 2); play(BANK, 30); play(ME, 600); same(all(), 5100800)
    owned[ME], owned[BANK] = owned[ME] + owned[BANK], 0; play(BANK, 30); play(ME, 600); same(all(), owned[ME] + 700, "what was known of before does not hold for the gold that came after it")
    -- One that was only ever seen, without a change: a login that is over before the game is ready, or where it says 0, hides nothing
    play(BANK, 600); owned["Player-9"] = 7000000; play("Player-9", 600); play(ME, 600); local total = all(); same(total, owned[ME] + owned[BANK] + 7000000)
    owned["Player-9"] = 0; login("Player-9"); C.wait(2); play(ME, 600); same(all(), total, "not ready"); play("Player-9", 30); play(ME, 600); same(all(), total, "a 0 for half a minute")
    owned["Player-9"] = 7000300; play("Player-9", 30); play(ME, 600); same(all(), total + 300, "more, sent with the addon off"); owned["Player-9"] = 0; play("Player-9", 90); play(ME, 600); same(all(), total - 7000000, "a 0 for longer than a minute")
    -- Nothing but quiet ones of the others: the switch has one line to show
    MurgoldDB = nil; me, owned[BANK] = ME, 300; T.load(true); C.wait(6); for i = 1, 3 do play(BANK, 600); play(ME, 600); same(quiet(), i == 1 and 0 or 1); same(lines(), 1); assert(ns.Sessions.several()) end
    -- Chosen on the page of all characters, a quiet one has its line beside those of the others, until another one is chosen
    owned["Player-6"] = 400; play("Player-6", 600, 50); play(ME, 600); same(lines(), 1, "the one with gold"); local one = ns.History.read(nil, "month").people[BANK].ses; same(one.quiet, true)
    ns.State.ses = one; local list = ns.State.sessions(); same(#list, 2); assert(list[1] == one or list[2] == one); for _, of in ipairs(list) do if of ~= one then ns.State.ses = of end end; same(#ns.State.sessions(), 1); ns.State.ses = nil
    -- A character goes with its last line: its quiet ones go too. While it has another line they stay, and those of the character being played always do
    for _, last in ipairs({ "quiet", "gold" }) do
        MurgoldDB = nil; me, owned[ME], owned[BANK] = ME, 100000, 700; T.load(true); C.wait(6); play(BANK, 600, 100); play(ME, 600, 5); owned[BANK] = 900; play(BANK, 600); play(ME, 600, 5); play(BANK, 600, last == "gold" and 30 or nil); play(ME, 600, 5); local own = 0; for _, of in ipairs(MurgoldDB.sessions) do own = own + (of.guid == ME and 1 or 0) end
        same(quiet(), 1); same(all(), owned[ME] + owned[BANK]); ns.Sessions.delete(MurgoldDB.sessions[2]); if last == "gold" then same(quiet(), 1, "another line is left"); same(all(), owned[ME] + owned[BANK]); ns.Sessions.delete(MurgoldDB.open[BANK]) end
        same(quiet(), 0); same(MurgoldDB.open[BANK], nil); same(ns.Sessions.several(), false); same(all(), owned[ME], last); same(#MurgoldDB.sessions, own, "his own stay")
        for i = #MurgoldDB.sessions, 1, -1 do if not MurgoldDB.sessions[i].quiet then ns.Sessions.delete(MurgoldDB.sessions[i]) end end; same(#MurgoldDB.sessions, 1, "his own quiet one stays, without any line"); same(MurgoldDB.sessions[1].guid, ME)
    end
    MurgoldDB = nil; me, owned[BANK] = ME, 700; T.load(true); C.wait(6); for _ = 1, 2 do play(BANK, 600, 100); play(ME, 600) end; owned[BANK] = 1500; play(BANK, 600); play(ME, 600); play(BANK, 600); play(ME, 600); same(quiet(), 1); same(lines(), 2)
    ns.Sessions.delete(MurgoldDB.sessions[#MurgoldDB.sessions - 1]); same(lines(), 1); same(quiet(), 1, "another finished one is left"); same(all(), owned[ME] + 1500)
    -- 1.3.0 takes a quiet one back after a /reload, gives it gold, and does not know the key: it has its line again
    MurgoldDB.sessions = { { rules = 1, guid = BANK, who = BANK, start = time() - 900, stop = time() - 300, from = 1, to = 91, gold = {}, quiet = true, days = { [20261230] = { earned = { loot = 90 }, spent = {} } } }, { rules = 1, guid = BANK, who = BANK, start = time() - 200, stop = time() - 100, from = 91, to = 91, gold = {}, quiet = true, days = {} } }
    MurgoldDB.open[BANK] = { rules = 1, guid = BANK, who = BANK, start = time() - 90, stop = time() - 50, from = 91, to = 99, gold = {}, quiet = true, days = { [20261230] = { earned = { loot = 8 }, spent = {} } } }
    play(ME, 10); same(MurgoldDB.sessions[1].quiet, nil); same(MurgoldDB.sessions[2].quiet, true); same(MurgoldDB.open[BANK].quiet, nil, "the last one, too"); same(lines(), 2)
    -- Two others with nothing but quiet ones: both have a line, whichever is chosen
    MurgoldDB = nil; me, owned[BANK], owned["Player-5"] = ME, 300, 500; T.load(true); C.wait(6); play(BANK, 600); play("Player-5", 600); play(ME, 600); same(lines(), 2); ns.State.turn("others"); assert(ns.State.ses and ns.State.ses.quiet); same(#ns.State.sessions(), 2); ns.State.ses = nil
    -- Gold that came while the addon was off is counted on the day it was first seen, and not again on each day without gold after it. Also after the very first visit
    for _, first in ipairs({ true, false }) do
        C.now = C.now + (15 - date("*t", time()).hour) % 24 * 3600 -- not over midnight
        owned[ME] = 1000000; MurgoldDB = nil; me = ME; T.load(true); ns = T.ns(); C.wait(6); if not first then owned[ME] = 1010000; C.fire("PLAYER_MONEY") end; C.wait(600); local start = owned[ME]; owned[ME] = start + 500000
        for day = 1, 9 do
            C.now = C.now + DAY; play(ME, 900); local today, week = ns.History.read(ns.Purse.current(), "today"), ns.History.read(ns.Purse.current(), "week")
            same(today.earned.gap or 0, day == 1 and 500000 or 0, "today, day " .. day); same(today.open, day == 1 and start or start + 500000); same(today.close, start + 500000); same(week.earned.gap or 0, day <= 7 and 500000 or 0, "7 days, day " .. day)
            same(#ns.State.sessions(), first and 1 or 2, "lines"); same(#MurgoldDB.sessions, day == 1 and 1 or 2); same(ns.History.read(ns.Purse.current(), "month").count, first and 1 or 2)
        end
    end
    -- One that never had gold has no line, however long it is played
    owned["Player-8"] = 0; local lines = #ns.Sessions.list(); for i = 1, 2 do play("Player-8", 600); play(ME, 600) end; for _, of in ipairs(ns.Sessions.list()) do assert(of.guid ~= "Player-8") end
end
print("ok")

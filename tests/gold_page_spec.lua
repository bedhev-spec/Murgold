-- "My gold", the page of the character that is played. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, tooltip, farm, HOUR = T.C, T.same, T.tooltip, T.farm, T.HOUR
local function has(text) local _, _, title = C.find("Meilleurs farms"); return T.has(text, title and title.parent) end -- on this page: the list below it is still there
local DAY, ME = 24 * HOUR, "Player-1"
local ns, now, MIDNIGHT

local function key(at) return tonumber(date("%Y%m%d", at)) end
local function session(guid, at, from, earned, spent)
    local one = { rules = 1, guid = guid, who = guid == ME and "Rexxar Mok'Nathal" or "Jaina", start = at, stop = at + HOUR, from = from, to = from, gold = {}, days = { [key(at)] = { earned = earned, spent = spent } } }
    for _, copper in pairs(earned) do one.to = one.to + copper end
    for _, copper in pairs(spent) do one.to = one.to - copper end
    return one
end
-- The addon with saved sessions and farms. The session in progress has 100g.
local function start(sessions, runs, login)
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, nil, nil, {}, nil
    GameTooltip:Hide(); MurgoldDB = { v = 1 }; T.load(login ~= false); ns = T.ns(); now = time()
    T.gold(1000000 - GetMoney()); local me = ns.Purse.current(); if me.to then me.from, me.to = 1000000, 1000000 end
    MurgoldDB.sessions, MurgoldDB.runs = sessions, runs or {}
    ns.open("gold")
end
local function page() return ns.State.page end
-- The amount of the line at the top that is right under its name, and its text widget
local function under(name)
    local _, _, title = C.find("Meilleurs farms"); local word = select(3, C.find(name, 1, title.parent)); local a, text, widget = C.box(word)
    C.each(function(w) local b = w ~= word and w.kind == "FontString" and w.text ~= "" and C.box(w); if b and not widget and math.abs(b[1] - a[1]) < .5 and b[2] > a[2] and b[2] < a[2] + 40 then text, widget = C.plain(w.text), w end end, title.parent)
    return text, widget
end
local LINE = { "Or au départ", "Gagné", "Dépensé", "Résultat", "Or maintenant" }
local function line() local list = {}; for i, name in ipairs(LINE) do list[i] = under(name) end; return table.concat(list, " | ") end
local function twice(text) local _, _, title = C.find("Meilleurs farms"); return C.find(text, 2, title.parent) end
local errors, strict = 0, CallErrorHandler; function CallErrorHandler(e) errors = errors + 1; strict(e) end
now = time()
local function run(id, place, kind, days, seconds, gold, more)
    more = more or {}; more.ev, more.start, more.stop = { 60, 1, 0, gold }, now - days * DAY, now - days * DAY + seconds; return farm(id, place, kind, 0, seconds, more)
end

-- It opens first, and the window comes back on the page it had
start({}); C.escape(); ns.State.page = load_page; SlashCmdList.MURGOLD(""); same(page(), "gold"); assert(has("Meilleurs farms")); C.press("Donjons"); C.escape(); SlashCmdList.MURGOLD(""); same(page(), "places"); C.escape()
-- The statement adds up, and every reason is there with its share, on one scale for both sides
start({ session(ME, now - 40 * DAY, 0, { loot = 77 }, {}), session("Player-2", now - 4 * DAY, 5000000, { loot = 990000 }, {}), session(ME, now - 9 * DAY, 77, { auction = 600000, loot = 199900, quest = 100 }, { repair = 100000 }) })
assert(has("Rexxar Mok'Nathal") and has("Session en cours · %d+ min")); do local mark; C.each(function(w) if w.kind == "Frame" and w.anim then assert(not mark); mark = w end end, select(3, C.find("Meilleurs farms")).parent); assert(mark.anim:IsPlaying(), "the record mark") end
assert(has("30 jours") and has("Depuis le 23 août %d+") and under("Or au départ") == "77c", "at the start"); assert(has("%+109g 99s") and has("%-10g 00s") and has("100g 00s"), table.concat(C.texts(), "|"))
same(C.box(select(3, C.find("Ventes HV")))[1] - C.box(select(3, C.find("Quêtes")))[1], 1, "V has no free pixel at its left"); assert(has("Ventes HV") and has("55 %%") and has("Pièces ramassées") and has("18 %%") and has("Quêtes") and has("< 1 %%") and has("Réparations") and has("100 %%")); assert(not has("99g 00s"), "nothing of another character")
assert(has("Non enregistré") and has("27 %%"), "gold that changed between two sessions"); C.move(C.find("Non enregistré")); assert(tooltip():find("désactivé", 1, true)); C.move(1, 1)
do
    local wide = {}; C.each(function(w) if w.kind == "Texture" and w.color and w.sub == 0 and (w.color[4] == .4 or w.color[4] == .25) then wide[#wide + 1] = w.w end end); table.sort(wide)
    same(#wide, 5); same(math.floor(wide[5] / wide[3] * 100 + .5), 300, "two bars, 60g and 20g"); assert(math.abs(wide[5] / wide[2] - 6) < .01, "60g earned, 10g spent"); same(wide[1], 3, "never nothing")
    local room = 0; C.each(function(w) if w.kind == "Texture" and w.color and w.sub == -2 and w.h < 40 then room = math.max(room, w.w) end end, select(3, C.find("Meilleurs farms")).parent); same(wide[5], room, "the largest one fills its line")
end
same(ns.Purse.rows({ gap = 900, loot = 5 }, 1)[2].key, "gap", "without a reason: last, also when it is the most")
-- The other periods; the choice is saved, and an unknown one is the first choice
for _, one in ipairs({ { "week", "7 jours", "%+29g 99s" }, { "half", "15 jours", "%+109g 99s" }, { "quarter", "3 mois", "%+110g 00s" }, { "six", "6 mois", "%+110g 00s" }, { "year", "1 an", "%+110g 00s" } }) do
    T.period(one[2]); same(MurgoldDB.period, one[1]); assert(has("100g 00s") and has(one[3]), one[1] .. ": " .. table.concat(C.texts(), "|")); same(errors, 0, one[1])
end
T.period("7 jours"); same(MurgoldDB.period, "week"); same(select(2, table.concat(C.texts(), "|"):gsub("Rien", "")), 1, "nothing spent"); assert(has("Non enregistré") and not has("Ventes HV")); assert(has("Du .* à aujourd'hui")); T.period("1 an"); assert(has("Enregistré depuis le .*"))
MurgoldDB.period = "decade"; ns.Window.draw(); same(MurgoldDB.period, "decade"); assert(has("Du .* à aujourd'hui")); T.period("30 jours"); same(MurgoldDB.period, "month")
-- Today: from midnight, or from the first gold that is known when that is later. What was earned yesterday evening is not in it
do
    local clock, saved = C.clock, MurgoldDB; local noon = date("*t", now); noon = time({ year = noon.year, month = noon.month, day = noon.day, hour = 12 }); C.clock = C.clock + noon - now; now = noon
    start({ session(ME, noon - 26 * HOUR, 300000, { loot = 200000 }, {}), session(ME, noon - 8 * HOUR, 500000, { quest = 600000 }, { repair = 100000 }) }, { run(1, "Uldaman", "dungeon", 1, 3600, 100000), run(2, "Durotar", "world", .2, 1800, 100000) })
    T.period("Aujourd'hui"); same(MurgoldDB.period, "today"); assert(has("Aujourd'hui"))
    assert(twice("Aujourd'hui") and under("Or au départ") == "50g 00s" and has("%+60g 00s") and has("%-10g 00s") and has("%+50g 00s") and has("100g 00s"), table.concat(C.texts(), "|")); assert(has("Durotar") and not has("Uldaman"), "the farms of today"); assert(not has("Du .* à aujourd'hui") and not has("Enregistré depuis .*") and twice((C.plain(ns.Text.date(now)):gsub("%p", "%%%0"))), "the date of today, in the line and over the graph")
    same(under("Or maintenant"), "100g 00s")
    T.period("7 jours"); assert(under("Or au départ") == "30g 00s" and has("%+80g 00s") and has("Uldaman")); same(under("Or maintenant"), "100g 00s", "the same for every period"); T.period("Aujourd'hui"); C.press("Gagné et dépensé"); C.press("Or au fil du temps"); same(errors, 0)
    -- The best farms begin at midnight, also on the days when the clock changes
    local best, asked, from = ns.Best.of, nil, ns.History.since; ns.Best.of = function(guid, since) asked = since; return best(guid, since) end
    for _, day in ipairs({ { 2026, 3, 29 }, { 2026, 10, 25 }, { 2026, 11, 1 }, { 2026, 7, 14 } }) do ns.History.since = function() return time({ year = day[1], month = day[2], day = day[3], hour = 12 }) end; asked = nil; ns.Window.draw(); same(date("%Y-%m-%d %H:%M", asked), ("%d-%02d-%02d 00:00"):format(day[1], day[2], day[3])) end
    ns.Best.of, ns.History.since = best, from
    start({ session(ME, noon - 2 * HOUR, 700000, { quest = 300000 }, {}) }); T.period("Aujourd'hui"); assert(has("70g 00s") and has("%+30g 00s"), "the first gold that is known"); T.period("30 jours"); assert(has("70g 00s")); same(errors, 0)
    C.clock = clock; now = time(); start({ session(ME, now - 40 * DAY, 0, { loot = 77 }, {}), session("Player-2", now - 4 * DAY, 5000000, { loot = 990000 }, {}), session(ME, now - 9 * DAY, 77, { auction = 600000, loot = 199900, quest = 100 }, { repair = 100000 }) })
end
-- The two graphs, and their mouse; a click opens nothing
do
    local x, y = C.find("Or au fil du temps"); C.move(x + 400, y + 100); assert(tooltip():find("Or = ", 1, true), tooltip()); C.click(x + 400, y + 100); same(ns.State.big, false)
    C.press("Gagné et dépensé"); C.move(x + 401, y + 100); assert(tooltip():find("Dépensé = ", 1, true), tooltip()); assert(has("Résultat", nil)); C.press("Or au fil du temps"); C.move(1, 1)
end
-- Gold that comes while the page is open
T.change(12345); assert(has("101g 23s")); assert(has("Autre")); same(errors, 0)

-- The best farms: of this character, in the period
local other = { guid = "Player-2" }
start({ session(ME, now - 100 * DAY, 1000000, {}, {}) }, {
    run(1, "Uldaman", "dungeon", 50, 3600, 9000000), run(2, "Uldaman", "dungeon", 20, 3600, 100000), run(3, "Uldaman", "dungeon", 19, 3600, 200000), run(4, "Uldaman", "dungeon", 18, 3600, 300000),
    run(5, "Gnomeregan", "dungeon", 10, 3600, 800000), run(6, "Zul'Farrak", "dungeon", 9, 3600, 5000000, { guid = "Player-2" }), run(7, "Uldaman", "dungeon", 8, 200, 900000), run(8, "Gnomeregan", "dungeon", 8, 3600, 900000, { noAH = true }),
    run(9, "Tanaris", "world", 7, 600, 900000), run(10, "Durotar", "world", 6, 900, 50000), run(11, "Tanaris", "world", 5, 3600, 150000), run(12, "Azshara", "world", 4, 3600, 7000000, { guid = "Player-2" }),
})
assert(has("Meilleur donjon") and has("Uldaman") and has("Seul · 3 farms") and has("20g 00s"), "the median of three, not one lucky farm: " .. table.concat(C.texts(), "|"))
do for i = 1, 4 do MurgoldDB.runs[i].instance = 70 end; MurgoldDB.runs[10].zones = { [1411] = 900 }; ns.Window.draw(); local seen, shades = 0, 0; C.each(function(w) if w.kind == "Texture" and w:IsVisible() then if tostring(w.file):find("BACKGROUND%-Uldaman") then seen = seen + 1 end; if w.gradient then shades = shades + 1 end end end, MurgoldWindow); same(seen, 1, "its picture"); same(shades, 2, "a shade on both") end
assert(has("Durotar") and has(".* · 15 min") and not has("Azshara") and not has("Tanaris"), "from 15 minutes"); C.move(C.find("Uldaman")); assert(tooltip():find("Ce personnage", 1, true)); C.move(1, 1)
C.press("Uldaman"); same(page(), "places"); same(ns.State.place, ns.Run.spot(MurgoldDB.runs[1])); C.press("Mon or"); C.press("Durotar"); same(page(), "all"); same(ns.State.run, MurgoldDB.runs[10]); C.press("Mon or")
T.period("15 jours"); assert(has("Gnomeregan") and has("Seul · trop peu de farms")); T.period("7 jours"); assert(has("Période sans farm d'au moins 5 min%.") and has("Durotar")); T.period("3 mois"); assert(has("Uldaman") and has("Seul · 4 farms"))
do -- a dungeon with wings: only its name, a boss after it has no room. A click still opens that wing
    local was = MurgoldDB.runs; local list = {}; for i = 1, 3 do list[i] = run(i, "Monastère écarlate", "dungeon", 4 - i, 3600, 400000, { instance = 189, boss = { { t = 9, id = 2779, name = "Hérod" } } }) end
    MurgoldDB.runs = list; ns.Run.changed(list[1]); ns.Window.draw(); assert(has("Monastère écarlate") and has("Seul · 3 farms") and not has(".*Hérod.*"), table.concat(C.texts(), "|"))
    for _, one in ipairs(list) do one.party = { [5] = one.seconds } end; ns.Run.changed(list[1]); ns.Window.draw(); assert(has("Monastère écarlate") and has("En groupe · 3 farms") and not has(".*Hérod.*"), "in a group")
    C.wait(1); C.press("Monastère écarlate"); same(ns.State.page, "places"); assert(has("Monastère écarlate, Hérod")); MurgoldDB.runs = was; ns.Run.changed(was[1]); C.wait(1); C.press("Mon or"); ns.Window.draw(); assert(has("Meilleur donjon") and has("Uldaman"))
end
-- The list of periods: over the page, from the button, and gone after a choice, a click beside it, the button again, Escape (which keeps the window), another page or the cross
do
    local State = ns.State; T.period("30 jours"); C.wait(1)
    local function names() local n = 0; for _, one in ipairs(ns.History.PERIODS) do if has(C.plain(one[2])) then n = n + 1 end end return n end
    local function open() C.wait(1); C.press("30 jours"); same(State.menu, true); same(names(), 7) end
    same(names(), 1, "closed"); open(); same(select(3, C.find("30 jours")).tint[1], ns.Skin.color.picked[1], "the chosen one")
    local text, ground = C.box(select(3, C.find("30 jours"))), 0; C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == ns.Skin.color.rich[1] and w.color[2] == ns.Skin.color.rich[2] then local b = C.box(w); if b[4] > 20 and b[1] < text[1] and b[1] + b[3] > text[1] + text[3] and b[2] < text[2] and b[2] + b[4] > text[2] + text[4] then ground = ground + 1 end end end, select(3, C.find("30 jours")).parent); same(ground, 1, "the ground of the chosen one")
    C.click(C.find("Meilleur donjon")); same(names(), 1, "beside it"); same(page(), "gold"); open(); C.press("30 jours", 2); same(names(), 7, "a double click on the button"); C.wait(1); C.press("30 jours", 2); same(names(), 1, "the button")
    open(); C.escape(); assert(MurgoldWindow:IsShown()); same(names(), 1, "Escape"); C.escape(); assert(not MurgoldWindow:IsShown(), "the second one closes the window"); ns.open()
    open(); C.press("Mon or"); same(names(), 1, "its own page"); open(); C.press("Donjons"); C.press("Mon or"); same(names(), 1, "another page")
    open(); local cross; C.each(function(w) if w.normal == "RedButton-Exit" or w.kind == "Button" and w.w == 36 and w.h == 36 then cross = C.box(w) end end); C.click(cross[1] + 10, cross[2] + 10); assert(not MurgoldWindow:IsShown(), "the cross closes the window at once"); ns.open(); same(names(), 1)
    -- The second click of a double click on a name does not open the farm that was under it
    open(); local x, y = C.find("1 an"); C.click(x, y); C.click(x, y); same(MurgoldDB.period, "year"); same(page(), "gold"); T.period("30 jours"); C.wait(1)
    -- It stays open while time passes, and nothing new is made when it opens again
    open(); C.wait(30); same(names(), 7); C.escape(); local made = C.made; for _ = 1, 3 do open(); C.escape() end; same(C.made, made); C.wait(1)
end
-- A best farm that is deleted
T.period("30 jours"); C.press("Durotar"); ns.State.set("ask", true); C.press("Supprimer"); C.press("Mon or"); assert(has("Tanaris") and not has("Durotar"))
same(errors, 0)

-- The game tells who it is a while after a login in a dungeon; the map of a zone comes late; one farm of the save is damaged
do
    local real, me = UnitGUID, nil; UnitGUID = function(unit) if unit == "player" and not me then return nil end return real(unit) end
    start({}); assert(has("Le jeu cache ton personnage ici.*") and not has("Aucun farm.*") and not has("Seuls les farms.*"), "no word about farms it cannot know"); me = true; C.wait(15); assert(not has("Le jeu cache ton personnage ici.*") and MurgoldDB.open["Player-1"], "known without a loading screen"); UnitGUID = real
    local art, asked = C_Map.GetMapArtLayers, 0; C_Map.GetMapArtLayers = function() end; start({}, { farm(1, "Durotar", "world", 5, 3600, { zones = { [1446] = 3600 } }) })
    C_Map.GetMapArtLayers = function(...) asked = asked + 1; return art(...) end; ns.Window.draw(); ns.Window.draw(); C_Map.GetMapArtLayers = art; same(asked, 1, "painted when it is there, once")
    -- An error in the picture takes nothing else with it
    C.expects = true; C_Map.GetMapArtLayers = function() error("no map") end; start({}, { farm(1, "Durotar", "world", 5, 3600, { zones = { [1446] = 3600 } }) }); assert(has("Durotar") and has("Meilleur farm en monde ouvert")); same(#C.reported, 1); C_Map.GetMapArtLayers = art; C.expects = nil; C.reported = {}
    MurgoldDB.runs[1].seconds = nil; ns.Run.changed(MurgoldDB.runs[1]); errors = 0; C.expects = true; ns.Window.draw(); C.expects = nil; assert(errors > 0 and has("Or au fil du temps") and has("Enregistré depuis le .*"), "only the best farms are missing"); errors = 0
end

-- An error on the page before its list was ever drawn: the list opens and its choice counts
start({}); C.expects = true; ns.Graph.gold = function() error("no graph") end; C.press("30 jours"); C.press("1 an"); same(MurgoldDB.period, "year"); same(ns.State.menu, false); assert(errors > 0); errors = 0; C.expects = nil

-- A small result: the amounts it comes from show their copper. The gold of now is that of now, whatever the period
do
    local function set(from, earned, spent, before)
        start(before or {}); local me = ns.Purse.current()
        me.from, me.to = from, from + earned - spent
        me.days = { [key(now)] = { earned = { loot = earned }, spent = { repair = spent } } }; ns.Purse.booked = ns.Purse.booked + 1; ns.Window.draw()
    end
    local function sizes() local list = {}; for i, name in ipairs(LINE) do list[i] = select(2, under(name)).font end; return table.concat(list, " ") end
    set(2221980, 984, 1040, { session(ME, now - 10 * DAY, 2121980, { quest = 100000 }, {}) })
    T.period("Aujourd'hui"); same(line(), "222g 19s 80c | +9s 84c | -10s 40c | -56c | 222g 19s 24c"); same(sizes(), "20 20 20 20 27", "21 and 28, as this theme has them")
    assert(twice("Aujourd'hui") and not has("Depuis le .*"), "the date alone under today")
    T.period("30 jours"); same(line(), "212g 19s | +10g 09s | -10s 40c | +9g 99s | 222g 19s"); assert(twice("30 jours") and has("Depuis le .*"), table.concat(C.texts(), "|"))
    -- Nothing: 0 is neither a gain nor a loss
    set(2221900, 0, 0); T.period("Aujourd'hui"); same(line(), "222g 19s | 0c | 0c | 0c | 222g 19s")
    for _, name in ipairs({ "Gagné", "Dépensé", "Résultat" }) do local _, w = under(name); for i = 1, 3 do same(w.tint[i], ns.Skin.color.text[i], name) end end
    -- Too wide for its cell, with the letters as wide as in the fonts: all four get a smaller size
    C.letters = dofile("tests/letters.lua"); set(0, 1999999999, 1999999900); same(line(), "0c | +199999g 99s 99c | -199999g 99s 00c | +99c | 99c"); same(sizes():sub(1, 11), "16 16 16 16", "17, as this theme has it"); C.letters = nil
    same(errors, 0)
    start({ session(ME, now - 40 * DAY, 0, { loot = 77 }, {}), session("Player-2", now - 4 * DAY, 5000000, { loot = 990000 }, {}), session(ME, now - 9 * DAY, 77, { auction = 600000, loot = 199900, quest = 100 }, { repair = 100000 }) })
end

-- Nothing yet: a character of this minute
start({}); for _, name in ipairs({ "Gagné", "Dépensé", "Résultat" }) do local page = select(3, C.find("Meilleurs farms")).parent; local x, y = C.find(name, 1, page); local seen; C.each(function(w) if w.kind == "FontString" and w.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == "0c" then local b = C.box(w); seen = seen or b[2] > y and b[2] < y + 45 and math.abs(b[1] + b[3] / 2 - x) < 60 end end, page); assert(seen, name .. " is 0c") end; assert(has("Rien") and has("Période sans farm d'au moins 5 min%.") and has("Période sans farm d'au moins 15 min%.") and has("Enregistré depuis le .*")); local hour = ns.Text.hour(MurgoldDB.open["Player-1"].start); assert(has(hour) and not C.find(hour, 2, select(3, C.find("Meilleurs farms")).parent), "the hour once"); C.press("Gagné et dépensé"); assert(has("Pas d'or gagné ni dépensé%.")); C.press("Or au fil du temps"); same(errors, 0)
-- Its gold is not known, then it is 0
do
    local real = GetMoney; GetMoney = function() return 0 end; UIParent.kids, C.frames, C.tickers, C.timers, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, {}, nil; MurgoldDB = { v = 1 }
    ns = nil; T.load(true); ns = T.ns(); ns.open("gold"); if not ns.Purse.current().to then assert(has("—") and has("Le jeu n'a pas encore montré ton or%."), table.concat(C.texts(), "|")); same(line(), "— | 0c | 0c | 0c | —", "gold not known") end; C.press("Gagné et dépensé"); C.press("Or au fil du temps"); C.wait(6); C.wait(6); assert(ns.Purse.current().to == 0 and not has("—")); same(errors, 0); GetMoney = real
end
-- Hidden by the game: this session alone, and the page says so
start({ session(ME, now - 3 * DAY, 0, { loot = 5000 }, {}) }, { run(1, "Uldaman", "dungeon", 2, 3600, 100000) }); ns.Purse.current().guid = nil; ns.Window.draw(); assert(has("Le jeu cache ton personnage ici : .*") and not has("Uldaman") and not has("Pièces ramassées")); same(errors, 0)

-- Other pages come back whole, and a farm that starts leaves the page
C.press("Sessions"); assert(not has("Meilleurs farms") and has("Or maintenant")); C.press("Mon or"); assert(has("Meilleurs farms")); C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(2); same(page(), "gold"); assert(has("Meilleurs farms")); same(errors, 0)
start({ session(ME, now - DAY, 1010000, {}, { repair = 10000 }) }); do local text, w = under("Résultat"); same(text, "-1g 00s"); same(w.tint[1], ns.Skin.color.down[1], "a loss in its colour") end
print("ok")

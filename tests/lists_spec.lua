-- The lists in sections, in the window: folding, by date or by place, paging, and what opens a closed section. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm, HOUR = T.C, T.same, T.has, T.farm, T.HOUR
local ns, State
local HV, MONTH = "Or %(HV%)", "Septembre 2026"

local function again(saved) MurgoldDB = saved; T.load(not saved); ns = T.ns(); State = ns.State end
local function open(runs, theme) C.wait(1); again(nil); MurgoldDB.theme = theme; MurgoldDB.runs = runs; ns.Run.changed(runs); C.wait(600); ns.open(); State.run = nil end
local function names() local list = {}; C.each(function(w) if w.kind == "Button" and w.cells then list[#list + 1] = C.plain(w.name.text) end end, MurgoldWindow); return table.concat(list, " ") end
-- The texts of a band, from left to right: its arrow is not a text when it is open
local function band(name, index)
    local _, y, w = C.find(name, index or 1, MurgoldWindow); if not w then return end
    local list = {}; C.each(function(one) if one.kind == "FontString" and one.text ~= "" and math.abs(C.box(one)[2] + C.box(one)[4] / 2 - y) < 6 and C.box(one)[1] < C.box(MurgoldWindow)[1] + 860 and C.box(one)[1] > C.box(MurgoldWindow)[1] + 185 then list[#list + 1] = one end end, MurgoldWindow)
    table.sort(list, function(a, b) return C.box(a)[1] < C.box(b)[1] end); for i, one in ipairs(list) do list[i] = C.plain(one.text) end; return table.concat(list, " | ")
end
local function fold(name) C.wait(1); C.press(name) end
local function on() local n = 0; C.each(function(w) if w.cells and w.on then n = n + 1 end end, MurgoldWindow); return n end
local function field() local found; C.each(function(w) if w.kind == "EditBox" then found = w end end); return found end
local money = function(copper) return C.plain(ns.Prices.money(copper)) end
local function runs()
    return { farm(1, "Alpha", "world", 200, 3600, { ev = { 60, 1, 0, 10000 } }), farm(2, "Beta", "dungeon", 190, 1800, { ev = { 60, 1, 0, 20000 } }), farm(3, "Gamma", "world", 50, 3600, { ev = { 60, 1, 0, 30000 } }),
        farm(4, "Alpha", "world", 40, 3600, { ev = { 60, 1, 0, 50000 }, noAH = true }), farm(5, "Delta", "world", 5, 3600, { ev = { 60, 1, 0, 40000 } }) }
end

for _, theme in ipairs({ "modern", "forever" }) do
    open(runs(), theme); C.press("Tous les farms"); same(names(), "Delta Alpha Gamma Beta Alpha", theme); assert(has("5 farms") and has("1 sur 1"))
    -- A band says how many farms and what they gave: per hour from the sums, without the farm that has no auction price
    same(band("Récent"), "Récent | 1 farm | " .. money(40000) .. " | " .. money(40000)); same(band("Cette semaine"), "Cette semaine | 2 farms | " .. money(30000) .. " | " .. money(30000)); same(band(MONTH), MONTH .. " | 2 farms | " .. money(30000) .. " | " .. money(20000)); assert(not has("Dernière heure"))
    -- Closed: its lines go, the rest stays and moves up. Open again: as before
    local open_ = band("Cette semaine"); local _, y = C.find(MONTH); fold("Cette semaine"); same(names(), "Delta Beta Alpha"); same(band("Cette semaine"), "› | " .. open_); assert(has("5 farms")); local _, up = C.find(MONTH); same(y - up, 2 * 56)
    C.press("Cette semaine"); same(names(), "Delta Alpha Gamma Beta Alpha"); same(band("Cette semaine"), open_); local _, back = C.find(MONTH); same(back, y)
    -- All closed: only the bands, and the detail still shows a farm
    for _, name in ipairs({ "Récent", "Cette semaine", MONTH }) do fold(name) end; same(names(), ""); assert(has("1 sur 1") and has("Or estimé avec HV")); for _, name in ipairs({ "Récent", "Cette semaine", MONTH }) do fold(name) end; same(names(), "Delta Alpha Gamma Beta Alpha")
end

-- The whole band is the button; the line that comes under the mouse is not chosen by the second click of a double click
do
    local chosen = State.run; State.farm(MurgoldDB.runs[5]); fold("Récent"); chosen = State.run; local _, y = C.find("Cette semaine"); local x = C.box(MurgoldWindow)[1]
    C.wait(1); C.press("Récent"); same(names(), "Delta Alpha Gamma Beta Alpha"); C.press("Récent"); C.click(x + 600, y); same(State.run, chosen, "too soon"); C.wait(1)
    for _, place in ipairs({ 205, 500, 850 }) do local _, at = C.find(MONTH); local was = names(); C.wait(1); C.click(x + place, at); assert(names() ~= was, place); C.wait(1); _, at = C.find(MONTH); C.click(x + place, at); same(names(), was) end
end
-- A band pressed, the list drawn again, released: the section that was pressed
open(runs()); C.press("Tous les farms"); do local over = C.move(C.find("Récent")); over.scripts.OnMouseDown(over); SlashCmdList.MURGOLD("rec"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or"); C.wait(2); C.wait(2); assert(has("Dernière heure")); over.scripts.OnClick(over); assert(State.closed("recent") and not State.closed("hour")); SlashCmdList.MURGOLD("rec") end

-- A column orders inside the sections; the lit choice brings the newest first back, and is not lit less
open(runs()); C.press("Tous les farms"); C.press(HV); same(names(), "Delta Gamma Alpha Beta Alpha", "no price is last"); C.press(HV); same(names(), "Delta Gamma Alpha Alpha Beta"); assert(T.picked(select(3, C.find("Par date"))) and not T.picked(select(3, C.find("Par lieu")))); C.press("Par date"); same(names(), "Delta Alpha Gamma Beta Alpha"); same(State.sort, "date")

-- By place: each its own band with all its farms, a dungeon with how it was farmed. Kept for this page alone, also after a /reload
C.wait(1); C.press("Par lieu"); same(names(), "Delta Alpha Alpha Gamma Beta"); same(band("Beta", 2), "Beta | ·  seul | 1 farm | " .. money(20000) .. " | " .. money(40000)); same(select(1, band("Gamma")), "Gamma | 1 farm | " .. money(30000) .. " | " .. money(30000)); assert(not has("Récent"))
fold("Gamma"); C.press("Monde ouvert"); same(names(), "Delta Alpha Gamma Alpha", "by date there"); C.press("Tous les farms"); same(names(), "Delta Alpha Alpha Beta", "still by place, and closed")
same(MurgoldDB.group.all, "place"); same(MurgoldDB.group.world, nil); again(MurgoldDB); C.wait(1); ns.open(); C.press("Tous les farms"); same(names(), "Delta Alpha Alpha Gamma Beta", "by place, all open"); assert(T.picked(select(3, C.find("Par lieu"))))
-- What a damaged save may have there
for _, bad in ipairs({ 5, "x", { all = 5, world = {}, places = "zone" }, { all = "date" } }) do MurgoldDB.group = bad; C.press("Monde ouvert"); C.press("Tous les farms"); same(names(), "Delta Alpha Gamma Beta Alpha"); C.press("Donjons"); assert(State.dungeons()); C.press("Tous les farms"); C.wait(1); C.press("Par lieu"); same(MurgoldDB.group.all, "place"); C.wait(1); C.press("Par date") end

-- What is still the same acts at each press, however quick: an arrow, a section
do
    local many = {}; for i = 1, 25 do many[i] = farm(i, "Old" .. i, "world", 300 + i, 3600) end; open(many); C.press("Tous les farms"); C.press("›"); C.press("›"); same(State.at, 3); C.press("‹"); C.press("‹"); same(State.at, 1)
    local was = names(); C.press(MONTH); same(names(), ""); C.press(MONTH); same(names(), was)
end
-- A farm chosen elsewhere opens its section, on its page; a search that would hide it is emptied, another one stays
do
    local many = runs(); for i = 6, 25 do many[i] = farm(i, "Old" .. i, "world", 300 + i, 3600) end; open(many); C.press("Tous les farms"); assert(has("1 sur 4") and band(MONTH .. ""):find("22 farms", 1, true)); C.press("›"); assert(band(MONTH):find("22 farms  ·  suite", 1, true), band(MONTH))
    -- Closed from its second page: back to where its band is
    C.wait(1); C.press("›"); same(State.at, 3); C.press(MONTH); assert(has("1 sur 1") and has("Récent")); C.wait(1); C.press("Récent"); C.wait(1)
    State.farm(many[20]); assert(names():find("Old20") and not has("1 sur 1")); same(on(), 1); assert(State.closed("recent"), "only its own")
    State.search("all", "alpha"); same(names(), "Alpha Alpha"); State.farm(many[1]); same(State.find.all, "alpha"); same(on(), 1); State.farm(many[20]); same(State.find.all, nil); same(field():GetText(), ""); assert(names():find("Old20")); same(on(), 1)
    -- A farm that starts: the search, the closed section and the chosen farm stay. Chosen, its section opens and the search is over
    C.wait(1); State.search("all", "old"); State.fold("hour"); assert(State.closed("hour")); SlashCmdList.MURGOLD("rec"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or"); C.wait(2); C.wait(2); same(State.find.all, "old"); assert(State.closed("hour") and State.run == many[20]); State.farm((ns.Recorder.current())); same(State.at, 1); same(State.find.all, nil); same(on(), 1); assert(has("Dernière heure") and State.run == ns.Recorder.current())
    -- Its own section closed by the player while it goes on: it stays closed at the next loot
    C.wait(1); C.press("Dernière heure"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or"); C.wait(2); C.wait(2); same(on(), 0); assert(State.closed("hour")); C.wait(1); C.press("Dernière heure"); same(on(), 1); C.press("Stop farm"); assert(not ns.Recorder.current())
    -- A delete goes on with the newest farm that the search finds, or with the newest one
    C.wait(1); State.search("all", "old"); State.farm(many[21]); State.set("ask", true); C.press("Supprimer"); same(State.run.place, "Old6"); same(on(), 1); State.search("all", "gamma"); State.farm(many[3]); State.set("ask", true); C.press("Supprimer"); assert(has("Aucun farm trouvé.") and State.run.start > many[1].start); State.search("all", ""); C.wait(1)
    State.farm(MurgoldDB.runs[1]); C.press("Par lieu"); State.set("run", MurgoldDB.runs[4]); same(on(), 1)
end

-- Double clicks: the order of a column stays when the list is arranged, and what comes under the button of a question is not chosen
open(runs()); C.press("Tous les farms"); C.press(HV); C.press("Par lieu"); C.press("Par lieu"); same(State.sort, "gold"); C.wait(1); C.press("Par lieu"); same(State.sort, "date")
C.wait(1); C.press("Par date"); C.wait(1); State.farm(MurgoldDB.runs[1]); State.set("ask", true); C.press("Supprimer"); do local chosen, x, y = State.run, C.find("Gamma"); C.click(x, y); same(State.run, chosen, "too soon"); C.wait(1); C.click(x, y); same(State.run.place, "Gamma") end
-- A farm without loot that enters a dungeon: the page and the chosen farm stay, whatever was searched or closed elsewhere
for _, hide in ipairs({ function() State.search("all", "gamma") end, function() State.fold("hour") end }) do
    T.world.kind, T.world.zone = "none", "Tanaris"; open(runs()); C.press("Tous les farms"); hide(); C.press("Monde ouvert"); SlashCmdList.MURGOLD("rec"); C.wait(3); local live, chosen = ns.Recorder.current(), State.run; same(State.page, "world"); same(on(), 1); assert(chosen ~= live)
    T.world.kind, T.world.name, T.world.id = "party", "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); ns.open(); C.wait(3); C.wait(3); same(ns.Recorder.current(), live); same(live.kind, "dungeon"); same(State.page, "world"); same(State.run, chosen); same(on(), 1); SlashCmdList.MURGOLD("rec"); T.world.kind, T.world.name, T.world.id = "none", "Kalimdor", 1; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3)
end

-- A farm that starts or stops outside the window, then a click before the next drawing: the click counts
for _, page in ipairs({ { "Sessions", "ses" }, { "Mon or", "gold" }, { "Ennemis", "mobs" }, { "Donjons", "places" } }) do open(runs()); C.press("Tous les farms"); C.wait(2); SlashCmdList.MURGOLD("rec"); C.press(page[1]); C.wait(3); same(State.page, page[2]); SlashCmdList.MURGOLD("rec") end
open(runs()); C.press("Tous les farms"); C.wait(2); SlashCmdList.MURGOLD("rec"); C.press("Gamma"); C.wait(3); same(State.run.place, "Gamma"); same(on(), 1); C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or"); State.farm(ns.Recorder.current()); C.wait(3); SlashCmdList.MURGOLD("rec"); C.press("Butin"); C.wait(3); same(State.tab, "loot")
-- The same for a section, a session, a column of the enemies, all characters and the result panel; a graph is the one of the chosen farm
do
    local function begin(page) open(runs()); C.press(page); C.wait(2); SlashCmdList.MURGOLD("rec") end
    begin("Tous les farms"); fold("Dernière heure"); C.wait(3); assert(State.closed("hour"), "folded"); SlashCmdList.MURGOLD("rec")
    -- the section of the new farm, closed before: the click opens it; on a page that has not the new farm, it folds what it showed; a column turns round
    begin("Tous les farms"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or"); C.wait(3); SlashCmdList.MURGOLD("rec"); C.wait(3); State.folded.all = { hour = true }; State.changed(); C.wait(3); SlashCmdList.MURGOLD("rec"); C.press("Dernière heure"); assert(ns.Recorder.current() and not State.closed("hour"), "opened"); C.wait(3); assert(not State.closed("hour")); SlashCmdList.MURGOLD("rec")
    begin("Tous les farms"); C.wait(1); SlashCmdList.MURGOLD("rec"); C.wait(3); State.order("sort", "gold", false); C.wait(3); SlashCmdList.MURGOLD("rec"); State.order("sort", "gold", true); C.wait(3); same(State.back.sort, true); SlashCmdList.MURGOLD("rec"); State.order("sort", "date", false); C.wait(3)
    -- the period of "Mon or", the graph of the dungeons, the search
    begin("Mon or"); C.press("30 jours"); C.press("7 jours"); same(MurgoldDB.period, "week"); same(State.menu, false); same(State.page, "gold"); C.wait(3); same(State.page, "gold"); SlashCmdList.MURGOLD("rec"); MurgoldDB.period = nil
    open(runs()); C.press("Mon or"); C.press("30 jours"); same(State.menu, true); SlashCmdList.MURGOLD("rec"); C.wait(3); same(State.page, "gold", "a farm starts"); same(State.menu, true); C.press("Mon or"); same(State.menu, false); SlashCmdList.MURGOLD("rec")
    begin("Donjons"); State.showGraph(false); C.wait(3); same(State.page, "places"); same(MurgoldDB.noGraph, true); SlashCmdList.MURGOLD("rec"); C.wait(1); State.showGraph(true)
    begin("Donjons"); C.press("Farm par farm"); C.wait(3); same(State.page, "places"); same(MurgoldDB.byFarm, true); SlashCmdList.MURGOLD("rec"); MurgoldDB.byFarm = nil
    begin("Réglages"); C.press("Forever"); C.wait(3); same(State.page, "opts"); same(MurgoldDB.theme, "forever"); SlashCmdList.MURGOLD("rec"); MurgoldDB.theme = nil
    open(runs()); C.press("Réglages"); C.press("Forever"); C.wait(2); function InCombatLockdown() return true end; SlashCmdList.MURGOLD("rec"); C.press("Recharger"); C.wait(3); same(State.page, "opts"); function InCombatLockdown() return false end; SlashCmdList.MURGOLD("rec"); MurgoldDB.theme = nil -- "Recharger" is refused in a fight
    begin("Sessions"); State.search("ses", "z"); C.wait(3); same(State.page, "ses"); same(State.find.ses, "z"); SlashCmdList.MURGOLD("rec"); C.wait(1); State.search("ses", "")
    begin("Tous les farms"); State.search("all", "z"); C.wait(3); same(State.page, "all"); same(State.find.all, "z"); SlashCmdList.MURGOLD("rec"); C.wait(1); State.search("all", "")
    begin("Sessions"); State.set("ses", ns.Purse.current()); C.wait(3); same(State.page, "ses"); SlashCmdList.MURGOLD("rec")
    begin("Ennemis"); State.order("mobSort", "name", false); C.wait(3); same(State.page, "mobs"); same(State.mobSort, "name"); SlashCmdList.MURGOLD("rec"); State.order("mobSort", "gold", false)
    begin("Sessions"); MurgoldDB.sessions[1] = { rules = 1, guid = "Player-2", who = "Thrall", start = T.start - 100, stop = T.start, from = 0, to = 0, gold = {}, days = {} }; State.everyone(true); C.wait(3); same(State.page, "ses"); same(State.all, true); SlashCmdList.MURGOLD("rec"); C.wait(1); State.everyone(false)
    begin("Tous les farms"); State.farm(MurgoldDB.runs[1]); C.wait(3); same(State.run, MurgoldDB.runs[1]); same(on(), 1); SlashCmdList.MURGOLD("rec")
    begin("Tous les farms"); local chosen = State.run; State.grow("gold"); same(State.big, true); same(State.run, chosen); assert(chosen ~= ns.Recorder.current()); C.wait(1); State.grow(); C.wait(1); SlashCmdList.MURGOLD("rec"); C.wait(3)
end
-- The second click of a double click on "Annuler" chooses no line under it
open(runs()); C.press("Tous les farms"); State.farm(MurgoldDB.runs[1]); C.wait(1); State.set("ask", true); do local x, y = C.find("Annuler"); C.click(x, y); same(State.ask, false); C.click(x, y); same(State.run, MurgoldDB.runs[1]) end C.wait(1)
State.set("ask", true); State.set("ask", false); State.fold("hour"); assert(not State.closed("hour"), "nor folds a section"); C.wait(1); State.fold("hour"); assert(State.closed("hour")); C.wait(1); State.fold("hour"); C.wait(1)
-- A farm dropped without loot: a closed section stays closed
open(runs()); C.press("Tous les farms"); fold("Récent"); SlashCmdList.MURGOLD("rec"); C.wait(3); assert(State.closed("recent")); SlashCmdList.MURGOLD("rec"); C.wait(3); same(State.run.place, "Delta"); assert(State.closed("recent")); same(on(), 0)
-- Closed and opened again after a search: on the page of the chosen one, for farms, sessions and dungeons
do
    local many = {}; for i = 1, 25 do many[i] = farm(i, "F" .. i, "dungeon", 300 + i, 3600) end; open(many); for _, one in ipairs({ { "Tous les farms", "all", "f20" }, { "Donjons", "places", "f20" }, { "Sessions", "ses", "28/08" } }) do
        if one[2] == "ses" then for i = 1, 25 do local from = T.start - (300 + 24 * i) * HOUR; MurgoldDB.sessions[i] = { rules = 1, guid = "Player-1", who = "Rexxar", start = from, stop = from + 1800, from = 0, to = 5, gold = {}, days = { [tonumber(date("%Y%m%d", from))] = { earned = { loot = 5 }, spent = {} } } } end end
        C.press(one[1]); State.search(one[2], one[3]); C.wait(1); C.each(function(w) if w.cells and not one.row then one.row = w end end, MurgoldWindow); assert(names() ~= "", one[1]); C.click(C.box(one.row)[1] + 5, C.box(one.row)[2] + 5); same(on(), 1); same(State.at, 1); C.escape(); ns.open(); same(State.find[one[2]], nil); same(on(), 1, one[1]); assert(State.at > 1)
    end
end

-- Dungeons: by place the lines and their graph, by date each farm with its own page
open({ farm(1, "Uldaman", "dungeon", 200, 3600), farm(2, "Uldaman", "dungeon", 30, 3600), farm(3, "Tanaris", "world", 20, 3600), farm(4, "Scholomance", "dungeon", 10, 3600) }); C.press("Donjons"); assert(T.picked(select(3, C.find("Par lieu"))) and State.dungeons()); same(#names(), #"Uldaman Scholomance")
C.press("Par date"); same(names(), "Scholomance Uldaman Uldaman"); assert(has("3 farms") and has("Récent") and has("Cette semaine") and has("Or estimé avec HV") and has("Or au cours du farm")); same(State.run, MurgoldDB.runs[4]); C.press(names():match("%S+$"), 2) ; assert(State.page == "places")
State.farm(MurgoldDB.runs[3]); C.press("Donjons"); same(State.run, MurgoldDB.runs[4], "one that is in the list"); same(on(), 1)
C.wait(1); State.set("place", ns.Run.spot(MurgoldDB.runs[1])); assert(State.dungeons() and T.picked(select(3, C.find("Par lieu"))), "a dungeon opened from a farm"); same(MurgoldDB.group.places, "place")
C.wait(1); C.press("Par date"); State.set("ask", true); C.press("Supprimer"); same(names(), "Uldaman Uldaman"); same(State.page, "places"); for _ = 1, 2 do State.set("ask", true); C.press("Supprimer") end; same(names(), ""); same(on(), 0); assert(has("Aucun donjon%. Termine.*")); C.press("Par lieu"); assert(has("Aucun donjon%. Termine.*"))

-- Sessions: by date only, with the sums of a section; the switch keeps the characters
do
    local function session(ago, who, guid, up, down) local from = T.start - ago * HOUR; return { rules = 1, guid = guid, who = who, start = from, stop = from + 1800, from = 1000, to = 1000 + up - down, gold = { 60, up - down }, days = { [tonumber(date("%Y%m%d", from))] = { earned = { loot = up }, spent = { repair = down } } } } end
    open({}); MurgoldDB.sessions = { session(40, "Rexxar Mok'Nathal", "Player-1", 100, 900), session(30, "Rexxar Mok'Nathal", "Player-1", 200, 0), session(18, "Jaina", "Player-2", 5000, 0) }; ns.Window.draw(); C.press("Sessions")
    assert(has("Dernière heure") and not has("Par date") and not has("Par lieu")); same(band("Cette semaine"), "Cette semaine | 2 sessions | " .. money(300) .. " | " .. money(900) .. " | " .. C.plain(ns.Prices.signed(-600)))
    fold("Cette semaine"); C.press("Autres personnages"); assert(has("Récent")); same(on(), 1); C.press("Ce personnage"); assert(State.closed("week")); State.set("ses", MurgoldDB.sessions[1]); assert(not State.closed("week")); same(on(), 1)
    -- The next one after a delete: its section opens
    C.wait(1); fold("Dernière heure"); State.set("ses", MurgoldDB.sessions[2]); State.set("ask", true); C.press("Supprimer"); same(State.ses, ns.Purse.current()); assert(not State.closed("hour")); same(on(), 1)
    -- A result is green, red, or white when nothing is left of it: in its line and in the one of its section
    for _, one in ipairs({ { 1, "up" }, { -1, "down" }, { 0, "text" } }) do
        MurgoldDB.sessions = { session(18, "Rexxar Mok'Nathal", "Player-1", 100, 100 - one[1]) }; ns.Window.draw()
        local amount, _, line = C.plain(ns.Prices.signed(one[1])), C.find("Récent", 1, MurgoldWindow); local seen = 0
        C.each(function(w) if w.kind == "FontString" and w:IsVisible() and C.plain(w.text) == amount and C.box(w)[2] > line - 12 and C.box(w)[2] < line + 56 and C.box(w)[1] < C.box(MurgoldWindow)[1] + 860 then seen = seen + 1; for i = 1, 3 do same(w.tint[i], ns.Skin.color[one[2]][i], amount .. ", " .. seen) end end end, MurgoldWindow)
        same(seen, 2, amount)
    end
end
-- Drawn again and again, folded, by place: nothing new is made
do local function round() for _, page in ipairs({ "Tous les farms", "Monde ouvert", "Donjons", "Sessions" }) do C.press(page); if page ~= "Sessions" then C.wait(1); C.press("Par lieu"); C.wait(1); C.press("Par date") end end; State.fold("hour"); State.fold("hour"); C.wait(2) end; open(runs()); round(); round(); local made = C.made; for _ = 1, 4 do round() end; same(C.made, made) end
same(#C.reported, 0)
-- Without sections too, the first row stays free of the line under the names of the columns
for _, name in ipairs({ "Ennemis", "Donjons" }) do
    open({ farm(1, "Uldaman", "dungeon", 20, 3600), farm(2, "Tanaris", "world", 10, 3600) }); C.press(name); if name == "Donjons" then C.wait(1); C.press("Par lieu") end
    local under, first; C.each(function(w) if w.kind == "Texture" and w.h == 1 and w.w == 658 then under = math.min(under or 1e9, C.box(w)[2]) elseif w.cells then first = math.min(first or 1e9, C.box(w)[2]) end end, MurgoldWindow)
    same(first - under - 1, 3, name)
end
-- A line that cannot be drawn does not stop the arrows: the first page is the end, and the next one can be reached
do
    local runs = {}; for i = 1, 30 do runs[i] = farm(i, "Uldaman", "dungeon", 12 * (31 - i), 3600) end
    open(runs); C.press("Tous les farms"); C.wait(1); C.press("›"); same(State.at, 2); runs[30].seconds = nil; ns.Run.changed(runs[30])
    C.expects = true; for _ = 1, 3 do C.press("‹") end; assert(#C.reported > 0); same(State.at, 1); assert(has("1 sur .*")); C.press("›"); same(State.at, 2); C.reported = {}; C.expects = nil
end
-- Beside the title of the dungeons, and only there: how many are left this hour, on its middle, in its colour. By date it takes the place of the number of farms, but not of what a search found
local function beside(text) for index = 1, 9 do local _, y = C.find(text, index, MurgoldWindow); if y and math.abs(y - select(2, C.find("Donjons", 2, MurgoldWindow))) < 4 then return true end end return false end
for _, theme in ipairs({ "modern", "forever" }) do
    open(runs(), theme); again(MurgoldDB); same(ns.Skin.theme, theme == "forever" and theme or nil); ns.open(); C.press("Donjons"); C.wait(1); C.press("Par lieu"); C.wait(1); assert(not has("·") and not has(".* cette heure"), "no dungeon yet")
    for _, one in ipairs({ { 1, "4 restants cette heure", "enough" }, { 2, "3 restants cette heure", "enough" }, { 3, "2 restants cette heure", "few" }, { 4, "1 restant cette heure", "few" }, { 5, "prochain dans ~12 min", "none" } }) do
        T.entered(one[1]); ns.Window.draw(); local x, y, w = C.find(one[2], 1, MurgoldWindow); assert(x, one[2]); same(table.concat(w.tint, " ", 1, 3), table.concat(ns.Skin.color[one[3]], " ", 1, 3), one[2])
        local title, dot = C.box(select(3, C.find("Donjons", 2, MurgoldWindow))), C.box(select(3, C.find("·", 1, MurgoldWindow))); local b = C.box(w)
        same(title[2] + title[4] / 2 - y, theme == "forever" and 0 or 1); assert(math.abs(title[2] + title[4] / 2 - dot[2] - dot[4] / 2 - (theme == "forever" and 1 or 2)) < .01, "the dot"); assert(title[1] + title[3] < dot[1] and dot[1] + dot[3] < b[1], "title, dot, words")
    end
    C.press("Par date"); T.entered(0); ns.Window.draw(); assert(beside("1 farm") and not beside("·")); T.entered(5); ns.Window.draw(); assert(beside("prochain dans ~12 min") and beside("·") and not beside("1 farm"))
    local b = C.box(field()); C.click(b[1] + 60, b[2] + 15); C.type("bet"); assert(beside("1 farm") and not beside("prochain dans .*")); field():SetText(""); assert(beside("prochain dans ~12 min") and not beside("1 farm"))
    C.wait(1); C.press("Par lieu"); C.click(b[1] + 60, b[2] + 15); C.type("bet"); assert(beside("prochain dans ~12 min"), "the dungeons themselves have no number"); field():SetText(""); C.wait(1); C.press("Par date")
    C.wait(5); assert(has("prochain dans ~12 min")); C.wait(60); assert(has("prochain dans ~11 min"), "a minute later, without a click")
    for _, name in ipairs({ "Tous les farms", "Monde ouvert", "Ennemis", "Sessions" }) do C.press(name); assert(not has("prochain dans .*", MurgoldWindow), name) end
end
-- A guess: the sign of a warning before the words, in light orange, and why in a tooltip. From the start, without a dungeon
for _, theme in ipairs({ "modern", "forever" }) do
    open(runs(), theme); again(MurgoldDB); ns.open(); C.press("Donjons"); C.wait(1); C.press("Par lieu"); C.wait(1)
    for _, one in ipairs({ { 0, "5 restants cette heure" }, { 1, "4 restants cette heure" }, { 5, "prochain dans ~12 min" } }) do
        T.entered(one[1], nil, true); ns.Window.draw(); local x, y, w = C.find(one[2], 1, MurgoldWindow); assert(x, one[2]); same(table.concat(w.tint, " ", 1, 3), table.concat(ns.Skin.color.few, " ", 1, 3))
        local sign; C.each(function(g) if g.kind == "Texture" and g:IsVisible() and g.coord and g.coord[3] == .5 and tostring(g.file):find("Glyphs") then sign = g end end, MurgoldWindow); local s, d, b = C.box(sign), C.box(select(3, C.find("·", 1, MurgoldWindow))), C.box(w)
        assert(d[1] + d[3] < s[1] and s[1] + s[3] < b[1] and math.abs(s[2] + s[4] / 2 + (theme == "forever" and 0 or 1) - y) < .01, "dot, sign, words")
        for _, at in ipairs({ x, s[1] + 5 }) do same(C.move(at, y).wash:IsShown(), false, "nothing lights up: a click does nothing"); assert(T.tooltip() and T.tooltip():find(one[1] < 5 and "^WoW ne donne pas ce nombre" or "a manqué des donjons"), "why") end; C.move(1, 1)
    end
    T.entered(1); ns.Window.draw(); local x, y = C.find("4 restants cette heure", 1, MurgoldWindow); C.move(x, y); same(T.tooltip(), nil, "known: nothing to explain"); C.move(1, 1)
    T.entered(5); ns.Window.draw(); local a, b = C.find("prochain dans ~12 min", 1, MurgoldWindow); C.move(a, b); assert(T.tooltip():find("à partir de ta sortie"), "a time is never sure"); C.move(1, 1)
    C.press("Ennemis"); C.wait(1); local lit = 0; C.each(function(w) if w.wash and w:IsVisible() then same(w.wash:IsShown(), true, "the same part used for something else"); lit = lit + 1 end end, MurgoldWindow); assert(lit > 1); C.press("Donjons"); C.wait(1)
end

print("ok")

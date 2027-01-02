-- The window: lists, detail, graphs, delete. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, tooltip, farm, HOUR, start, seconds, change, AH, VENDOR = T.C, T.same, T.has, T.at, T.tooltip, T.farm, T.HOUR, T.start, T.seconds, T.change, T.AH, T.VENDOR
local ns
local function load_(login) T.load(login); ns = T.ns() end

-- Nothing saved: the window is only made when it is asked for, and every page can be opened
load_(true); same(MurgoldWindow, nil); C.wait(2); same(MurgoldWindow, nil)
SlashCmdList.MURGOLD(""); assert(MurgoldWindow:IsShown()); assert(has("1 session") and has("Rexxar Mok'Nathal", MurgoldWindow)); assert(C.line("— par heure"), "less than 5 minutes")
C.press("Tous les farms"); assert(has("0 farm") and has("Aucun farm%. Appuie sur Démarrer pour commencer%.")); C.press("Donjons"); C.press("Monde ouvert"); C.press("Sessions")
assert(not has("Toutes ses sessions") and not has("Cette session"), "My gold has them"); T.another(); C.press("Toutes ses sessions"); assert(has("Période") and not has("Tous les personnages"), "there is only one"); C.press("Cette session")
C.escape(); assert(not MurgoldWindow:IsShown()); assert(not C.escape())
-- As large as drawn on a 16:9 screen without a UI scale, smaller on one that has not its width
for screen, scale in pairs({ [1366] = 1, [1229] = 1229 / 1330, [1024] = 1024 / 1330 }) do UIParent.GetWidth, UIParent.GetHeight = function() return screen end, function() return 768 end; ns.open(); same(MurgoldWindow.w, 1300); same(MurgoldWindow.scale, scale, screen); C.escape() end; UIParent.GetWidth, UIParent.GetHeight = nil, nil

-- Farms and sessions of two characters
C.fire("PLAYER_LOGOUT")
MurgoldDB.npc = { [8127] = "Antu'sul", [7272] = "Zombie de Zul'Farrak" }
MurgoldDB.runs = {
    farm(1, "Tanaris", "world", 200, 3600, { ev = { 60, 1, 0, 60000 } }), farm(2, "Tanaris", "world", 150, 3600, { ev = { 60, 1, 0, 10000 } }), farm(3, "Tanaris", "world", 100, 1800, { ev = { 60, 1, 0, 10000 } }),
    farm(4, "Zul'Farrak", "dungeon", 90, 3600, { boss = { { t = 300, id = 595, name = "Theka" }, { t = 3000, id = 600, name = "Ukorz Scalpessable" } } }),
    farm(5, "Uldaman", "dungeon", 80, 200, { ev = { 60, 1, 0, 700 } }), farm(6, "Uldaman", "dungeon", 70, 3600, { noAH = true }),
    farm(7, "Tanaris", "world", 60, 3600, { ev = { 60, 1, 0, 40000 } }), farm(8, "Tanaris", "world", 50, 7200, { party = { [1] = 10, [5] = 7190 } }), farm(9, "Gnomeregan", "dungeon", 40, 3600, { who = "Jaina", guid = "Player-2" }),
}
local function day(ago) return tonumber(date("%Y%m%d", start - ago * HOUR)) end
MurgoldDB.sessions = { { rules = 1, guid = "Player-1", who = "Rexxar Mok'Nathal", start = start - 91 * HOUR, stop = start - 88 * HOUR, from = GetMoney() + 10000, to = GetMoney(), gold = { 600, 20000, 7200, -10000 },
    days = { [day(91)] = { earned = { loot = 20000 }, spent = { repair = 25000, flight = 5000 } } } } }
MurgoldDB.open["Player-2"] = { rules = 1, guid = "Player-2", who = "Jaina", start = start - 41 * HOUR, stop = start - 38 * HOUR, from = 0, to = 50000, gold = { 60, 50000 }, days = { [day(41)] = { earned = { auction = 50000 }, spent = {} } } }
MurgoldDB.open["Player-1"] = nil
load_(true); seconds(600); change(12000); change(-2000); ns.open()
do -- what was earned and spent, side by side, over the whole width
    local lines = {}; C.each(function(w) if w.kind == "Texture" and w.h == 1 and (w.w == ns.Blocks.WIDTH or w.w == (ns.Blocks.WIDTH - 25) / 2) and w.layer ~= "BACKGROUND" then local b = C.box(w); lines[w.w] = lines[w.w] or {}; table.insert(lines[w.w], { b[1], b[1] + b[3] }) end end, MurgoldWindow)
    same(#lines[177.5], 2); same(lines[177.5][1][1], lines[380][1][1]); same(lines[177.5][2][2], lines[380][1][2]); assert(lines[177.5][2][1] > lines[177.5][1][2] + 20)
end

-- Sessions: the newest first, with the amounts of each
local older = C.plain(ns.Text.when(MurgoldDB.sessions[1].start))
assert(has("2 sessions") and has("Ce personnage") and not has("Jaina")); same(at("-1g 00s")[2] > at("+1g 00s")[2], true); assert(at(older)[2] > at("Maintenant")[2])
local x = at("1g 20s"); assert(has("20s") and x[1] < at("20s")[1], "earned, then spent")
assert(has("En cours · 10 min") and has("Or maintenant") and has("250g 85s") and C.line("249g 85s au début") and C.line("+5g 94s par heure"), table.concat(C.texts(), "\n"))
-- Another one: its own numbers and reasons, largest first
C.press(older); do local of = ns.State.ses; local line = of.line; of.line = "60,-20000"; ns.Window.draw(); assert(has("%-2g"), "the axis of a loss alone is in gold too"); of.line = line; ns.Window.draw() end assert(has("-1g 00s", nil) and has("Or à la déconnexion") and C.line("-33s 33c par heure")); assert(at("Réparations")[2] < at("Vols")[2]); assert(has("2g 50s") and has("50s") and has("Pièces ramassées"))
-- Its graph has the farm of that time
C.press("Autres personnages"); assert(has("1 session") and has("Jaina") and has("Ventes HV") and has("Farm enregistré") and has("Rien"))

-- The mouse on the graph: time, gold, farm
local gx, gy = C.find("Depuis la connexion"); C.move(gx + 100, gy + 80); assert(tooltip():find("Depuis la connexion = +5g 00s", 1, true) and tooltip():find("Farm = Gnomeregan", 1, true), tooltip()); C.move(1, 1); same(tooltip(), nil)

-- Over time, all characters or one
C.press("Toutes ses sessions"); C.press("Tous les personnages"); assert(has("+5g 00s", nil)); assert(has("Résultat", nil) and has("D'où vient l'or")); assert(has("7g 00s") or has("8g 20s"), "all"); C.wait(1); C.press("Revenir à la session"); assert(has("5g 00s") and not has("8g 20s")); C.press("Cette session")

-- Farms: newest first, as many on a page as fit with their sections
C.press("Tous les farms"); assert(has("9 farms") and has("1 sur 2")); same(#C.texts() > 0, true); assert(at("Gnomeregan")[2] < at("Uldaman")[2])
assert(not has("Theka")); C.press("›"); assert(has("2 sur 2")); assert(not C.press("›").enabled); C.press("‹"); assert(has("1 sur 2")); assert(not C.press("‹").enabled)
-- By gold, by gold per hour: what has no number is last
C.press("Or %(HV%)"); C.press("›"); assert(has("—"), "no auction price"); C.press("HV par heure"); assert(has("1 sur 2"), "a new order starts at the first page"); C.press("›"); same(select(2, C.find("Uldaman")) ~= nil, true); C.press("Par date")

-- Two farms with the same order by date, gold and gold per hour: a second click on a column turns the list round, and its arrow
do
    local saved, names, turned = MurgoldDB.runs, nil, ns.Skin.glyph
    local function order() names = {}; C.each(function(w) if w.kind == "Button" and w.cells then names[#names + 1] = w.name.text end end) return table.concat(names, " ") end
    local up; ns.Skin.glyph = function(texture, name, tint, upsideDown) if name == "down" and tint == "title" then up = upsideDown or false end return turned(texture, name, tint, upsideDown) end
    MurgoldDB.runs = { T.farm(1, "Old", "world", 50, 3600, { ev = { 60, 1, 0, 100 } }), T.farm(2, "New", "world", 40, 3600, { ev = { 60, 1, 0, 900 } }), T.farm(3, "None", "world", 60, 3600, { noAH = true }) }
    ns.Run.changed(saved[1]); C.press("Sessions"); C.press("Tous les farms"); same(order(), "New Old None"); same(up, nil, "no arrow by date")
    for _, column in ipairs({ "Or %(HV%)", "HV par heure" }) do
        C.press(column); same(order(), "New Old None"); same(up, false); C.press(column); same(order(), "Old New None", "no number is last both ways"); same(up, true)
    end
    C.press("Par date"); same(order(), "New Old None", "the lit choice brings the newest first back"); same(ns.State.sort, "date"); assert(not ns.State.back.sort); C.press("Par date"); same(order(), "New Old None", "and does nothing then")
    C.press("Or %(HV%)"); C.press("Or %(HV%)"); C.press("HV par heure"); same(up, false, "another column starts the usual way"); C.press("Par date")
    -- Equal amounts: the newest first, both ways. A farm opened from elsewhere is on the page that shows it
    MurgoldDB.runs = {}; for i = 1, 9 do MurgoldDB.runs[i] = T.farm(i, "Same" .. i, "world", 100 - i, 3600, { ev = { 60, 1, 0, 100 } }) end; ns.Run.changed(saved[1])
    C.press("Or %(HV%)"); assert(order():find("^Same9 Same8")); C.press("Or %(HV%)"); assert(order():find("^Same9 Same8"))
    C.press("Par date"); C.press("Sessions"); ns.State.farm(MurgoldDB.runs[1]); assert(has("2 sur 2")); assert(order():find("Same1$"))
    ns.Skin.glyph, MurgoldDB.runs = turned, saved; ns.Run.changed(saved[1]); ns.State.run = nil; ns.Window.draw()
end

-- A dungeon: the numbers, what the total does not say, enemies with a bar as long as their gold
C.press("Monde ouvert"); assert(has("5 farms") and not has("Uldaman")); C.press("Tous les farms"); C.press("Zul'Farrak")
local function money(copper) return C.plain(ns.Prices.money(copper)) end
assert(has(money(AH)) and has(money(VENDOR)) and C.line(money(AH) .. " par heure") and C.line("dont 1g 00s en pièces")); local seen = 0; for i = 1, 9 do local _, _, w = C.find("1g 00s", i); if w then seen = seen + 1; assert(w.number, "in the font of numbers") end end; assert(seen > 0 and not select(3, C.find("en pièces")).number, "its words not"); assert(has("1 objet sans prix HV, au prix vendeur")); assert(not has(".*habituel ici"))
assert(has("Boss et meilleurs objets") and not has("Meilleures trouvailles")); gx, gy = C.find("Or au cours du farm"); C.move(gx + 200, gy + 60); assert(tooltip():find("HV = ", 1, true) and tooltip():find("Vendeur = ", 1, true)); C.move(at("HV")[1], 1)
C.press("Butin"); assert(at("Qui a rapporté")[2] < at("Antu'sul")[2] and at("Antu'sul")[2] < at("Zombie de Zul'Farrak")[2] and at("Zombie de Zul'Farrak")[2] < at("Récolte et coffres")[2] and C.line("Zombie de Zul'Farrak × 9"))
local bars = {}; C.each(function(w) if w.kind == "Texture" and w.color and w.color[4] == .32 then bars[#bars + 1] = C.box(w) end end)
same(#bars, 4); same(bars[1][3], 380, "the best one fills the line"); same(math.floor(bars[2][3] + .5), math.max(1, math.floor(380 * 1400 / 105000 + .5))); same(bars[3][3], 1, "a boss without loot"); for i, name in ipairs({ "Antu'sul", "Zombie de Zul'Farrak", "Theka", "Ukorz Scalpessable" }) do local t = at(name); assert(math.abs(t[2] + t[4] / 2 - bars[i][2] - 11) < 1, "behind its name") end; C.press("Résumé")
-- Less than five minutes, and Auctionator not there
C.press("Uldaman", 2); assert(C.line("— par heure")); C.move(C.line("— par heure")); same(tooltip(), "Moins de 5 minutes : trop peu pour une moyenne."); C.press("Uldaman"); assert(has("—") and has(money(VENDOR))); C.move(C.line("— par heure")); same(tooltip(), "L'addon de prix n'était pas chargé : pas de prix HV."); assert(not has("1 objet sans prix.*"))
-- The usual gold of a place: farms before this one, alone
C.press("Monde ouvert"); C.press("Tanaris", 2); assert(C.line("2g 00s habituel ici"), table.concat(C.texts(), "\n")); C.move(C.line("2g 00s habituel ici")); same(tooltip(), "Médiane de tes 3 farms précédents ici, seul."); C.press("Tanaris"); assert(not has(".*habituel ici"), "in a group")

-- Loot: a click counts an item at the vendor price in this farm, another one takes it back
C.press("Tous les farms"); C.press("Zul'Farrak"); C.press("Butin"); assert(has("Bâton") and C.line("Dent × 2") and has("Pièces")); assert(at("Bâton")[2] < at("Pièces")[2]); assert(has("HV 9g 50s · vendeur 10s") and has("vendeur 7s l'unité, pas de prix HV") and has("vendeur 50c"))
C.press("Bâton"); assert(has("vendeur 10s, HV ignoré") and has(money(VENDOR))); same(MurgoldDB.runs[4].items[1].atVendor, true); same(MurgoldDB.runs[6].items[1].atVendor, nil, "only this farm"); C.press("Résumé"); assert(has("1 objet au prix vendeur, à ta demande") and has("1 objet sans prix HV, au prix vendeur"))
C.press("Butin"); C.press("Bâton"); same(MurgoldDB.runs[4].items[1].atVendor, nil); assert(has(money(AH)))
local before = #MurgoldDB.runs; C.click(C.line("Dent × 2")); same(#MurgoldDB.runs, before); C.press("Résumé")

-- The large graph takes the place of the list; its names and last amounts; Escape or the button brings the list back
local function grow() local a, b, t = C.find("Or au cours du farm"); C.click(a + t:GetStringWidth() / 2 + 14, b) end
grow(); assert(has("Réduire") and has("Theka") and has("Ukorz Scalpessable") and has("Vendeur", nil)); assert(has("Bâton %+9g 50s"), "the biggest find")
local rx, ry = C.find("Gnomeregan"); local on = C.under(rx, ry)[1]; assert(on.kind ~= "Button" or not on.scripts.OnClick or C.box(on)[3] > 900, "the list below takes no click")
C.escape(); assert(MurgoldWindow:IsShown() and not has("Réduire")); C.wait(1); grow(); C.press("Réduire"); assert(not has("Réduire")); C.click(gx + 200, gy + 60); assert(has("Réduire"), "a click on the small graph"); C.press("Tous les farms"); assert(not has("Réduire"), "a menu entry closes it")

-- Delete: asks first, and nothing behind takes a click
C.press("Tous les farms"); C.press("Zul'Farrak")
local function bin() C.now = C.now + 1; for _, w in ipairs(C.frames) do if w.kind == "Button" and w:IsVisible() and C.box(w)[3] == 27 then local b = C.box(w); C.click(b[1] + 13, b[2] + 13); return true end end end
assert(bin()); assert(has("Supprimer le farm « Zul'Farrak » du .* %?")); C.click(C.find("Gnomeregan")); assert(has("Supprimer le farm « Zul'Farrak » du .* %?")); C.press("Annuler"); assert(not has("Annuler")); same(#MurgoldDB.runs, 9)
bin(); C.escape(); assert(MurgoldWindow:IsShown() and not has("Annuler")); same(#MurgoldDB.runs, 9); bin(); C.press("Supprimer"); same(#MurgoldDB.runs, 8); for _, run in ipairs(MurgoldDB.runs) do assert(run.id ~= 4) end; assert(has("8 farms") and not has("Zul'Farrak")); assert(has("Gnomeregan", nil))
C.press("Sessions"); C.press("Ce personnage"); assert(not bin(), "not the session in progress"); C.press("Autres personnages"); C.press("Jaina"); bin(); assert(has("Supprimer la session de Jaina du .* %?")); C.press("Supprimer"); assert(has("2 sessions")); same(MurgoldDB.open["Player-2"], nil); same(#MurgoldDB.runs, 8, "the farms stay")

-- A farm from the window: the page stays. Chosen, it is followed, whatever stops it
C.press("Donjons"); C.wait(5); C.move(C.find("Démarrer")); assert(tooltip():find("^Démarrer | "), tooltip()); C.press("Démarrer"); same(ns.State.page, "places"); assert(has("Stop farm") and not has("Démarrer")); C.press("Tous les farms"); ns.State.set("run", (ns.Recorder.current())); assert(has("Tous les farms", nil) and has("9 farms") and has("En cours", nil) and has("Rien pour l'instant")); assert(has("Stop farm") and not has("Démarrer")); assert(not bin(), "not a farm in progress")
C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or, 2 Argent"); C.wait(2); assert(has("1g 02s")); C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(2); assert(has("Démarrer") and has("9 farms") and bin()); C.press("Annuler"); same(#MurgoldDB.runs, 9)
-- Stopped without loot: it is gone, and the page shows another one
C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(2); assert(has("10 farms")); ns.State.set("run", (ns.Recorder.current())); assert(has("En cours · .*")); C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(2); assert(has("9 farms") and ns.State.run.id and not has("En cours · .*"))
-- A question on the screen is not drawn over while the time goes
bin(); C.wait(2); assert(has("Annuler")); C.escape(); C.escape(); assert(not MurgoldWindow:IsShown()); ns.open(); assert(not has("Annuler"))
-- Closed with the button while the large graph is open: closed at once, and small at the next opening
grow(); local close; C.each(function(w) if w.normal == "RedButton-Exit" or w.kind == "Button" and w.w == 36 and w.h == 36 then close = C.box(w) end end); C.click(close[1] + 12, close[2] + 12); assert(not MurgoldWindow:IsShown()); ns.open(); assert(not has("Réduire"))

-- Open but quiet: drawn at a change, or once in ten seconds for the time. Closed: never.
local drawn, draw = 0, ns.Window.draw
ns.Window.draw = function() drawn = drawn + 1; draw() end
local function draws(why, count, fn) C.wait(10 - C.now % 10); drawn = 0; fn(); same(drawn, count, why) end
draws("quiet", 0, function() C.wait(2); C.wait(2) end); draws("only the time", 1, function() C.wait(8); C.wait(2); C.wait(2) end); draws("gold", 1, function() T.gold(5); C.wait(2); C.wait(2) end)
SlashCmdList.MURGOLD("rec"); draws("coin of a farm", 1, function() C.fire("CHAT_MSG_MONEY", "Vous ramassez 3 Cuivre"); C.wait(2); C.wait(2) end); C.escape(); draws("closed", 0, function() C.wait(12) end); SlashCmdList.MURGOLD("rec"); ns.open(); ns.Window.draw = draw
C.press("Tous les farms"); bin(); C.press("Supprimer")

-- Drawn again and again: nothing new is made
T.another(); local made; for round = 0, 5 do for _, one in ipairs({ "Sessions", "Toutes ses sessions", "Cette session", "Tous les farms", "Butin", "Résumé", "Par lieu", "Par date" }) do C.press(one) end C.wait(2); if round == 0 then made = C.made end end; same(C.made, made, "frames, textures and texts are used again")
-- Every text stays inside the window
C.each(function(w) if w.kind == "FontString" and w.text ~= "" then local b = C.box(w); local m = C.box(MurgoldWindow); assert(b[1] >= m[1] - 1 and b[1] + b[3] <= m[1] + m[3] + 1 and b[2] >= m[2] - 1 and b[2] + b[4] <= m[2] + m[4] + 1, "outside: " .. C.plain(w.text)) end end, MurgoldWindow)

-- The place of the window is kept
local handle; for _, w in ipairs(C.frames) do if w.scripts.OnDragStart and w:IsVisible() and w.parent == MurgoldWindow then handle = w end end
handle.scripts.OnDragStart(); MurgoldWindow.moved = { "TOPLEFT", "TOPLEFT", 40, -30 }; handle.scripts.OnDragStop(); same(MurgoldDB.window[1], "TOPLEFT"); C.fire("PLAYER_LOGOUT"); load_(false); ns.open(); same(C.box(MurgoldWindow)[1], 40); same(C.box(MurgoldWindow)[2], 30)

-- The first farm starts while the window is closed on an empty page: it is open when the window comes back
MurgoldDB = nil; T.load(true); C.wait(5); T.ns().open(); C.press("Donjons"); C.press("Tous les farms"); C.escape(); SlashCmdList.MURGOLD("rec"); C.wait(3); T.ns().open(); assert(T.has("Meilleures trouvailles") and T.has("Or au cours du farm") and not T.has("0 min"), "no time twice under a young graph")

-- A double click on "Réduire", which is over the delete button, asks nothing; a click later does
C.wait(2); SlashCmdList.MURGOLD("rec"); MurgoldDB.runs = { T.farm(1, "Tanaris", "world", 4, 3600), T.farm(2, "Durotar", "world", 3, 3600) }; T.ns().Run.changed(MurgoldDB.runs[1]); C.wait(3); C.press("Tous les farms"); C.press("Tanaris")
T.ns().State.grow(); local rx, ry = C.find("Réduire"); C.click(rx + 24, ry); C.click(rx + 24, ry); assert(not T.has("Supprimer le farm.*") and not T.has("Réduire")); C.wait(1); C.click(rx + 24, ry); assert(T.has("Supprimer le farm.*"))
-- A double click does one thing. On a farm in the page of a session it opens the farm, also where the graph of that farm comes
do
    local ns, runs, over = T.ns(), {}, nil; local State = ns.State; C.wait(1); State.set("ask", false); C.escape(); local was = MurgoldDB.runs
    for i = 1, 12 do runs[i] = T.farm(i, "F" .. i, "world", 50 - 2 * i, 3600) end; MurgoldDB.runs = runs; ns.Run.changed(runs[1])
    local session = { rules = 1, guid = "Player-1", who = "Rexxar Mok'Nathal", start = T.start - 50 * T.HOUR, stop = T.start - 20 * T.HOUR, from = 0, to = 0, gold = {}, days = {} }; table.insert(MurgoldDB.sessions, session); ns.open()
    local function line(i) C.wait(1); State.set("page", "ses"); State.set("ses", session); C.wait(1); local x, y = C.find("F" .. i .. " .*"); C.click(x, y); T.same(State.run, runs[i]); T.same(State.page, "all"); return x, y end
    for i = 1, 12 do
        local x, y = line(i); C.click(x, y); T.same(State.big, false, "F" .. i); C.wait(1); C.click(x, y); if State.big then over = i end
    end
    -- Later it acts, and a click that was refused does not make that longer; at another spot it acts at once
    local x, y = line(assert(over, "a farm where the graph comes")); C.wait(.4); C.click(x, y); T.same(State.big, false, "after .4"); C.wait(.2); C.click(x, y); T.same(State.big, true, "after .6")
    x, y = line(over); C.click(x + 20, y); T.same(State.big, true, "beside it")
    -- On the large graph it only makes it small: no farm of the list behind it is chosen, and no section closed
    C.press("Réduire"); State.farm(runs[11]); C.wait(1)
    for _, name in ipairs({ "F12", "Cette semaine" }) do
        x, y = C.find(name); if name ~= "F12" then y = y + 10; local band = C.box(C.under(x, y)[1]); assert(y < band[2] + band[4], "still on the line of the section") end -- where the plot is over it
        State.grow("gold"); C.wait(1); C.click(x, y); T.same(State.big, false, name); C.click(x, y); T.same(State.run, runs[11], name); assert(C.find("F12"), "still open"); C.wait(1)
    end
    C.click(x, y); assert(not C.find("F12"), "a click later"); C.wait(1); C.click(x, y); C.wait(1)
    MurgoldDB.runs = was; table.remove(MurgoldDB.sessions); ns.Run.changed(was[1]); State.farm(was[1]); C.wait(1); State.set("ask", true)
end
-- A farm starts and stops while the question is open: the menu says what is true
C.wait(1); SlashCmdList.MURGOLD("rec"); C.wait(3); assert(C.find("Stop farm") and C.find("Stop") and not C.find("Démarrer"), "in progress"); C.wait(1); SlashCmdList.MURGOLD("rec"); C.wait(3); assert(C.find("Démarrer") and not C.find("Stop.*")); C.press("Annuler")
-- Another farm took the place of the one drawn: Stop farm in the window stops it at the first click
SlashCmdList.MURGOLD("rec"); C.wait(3); T.ns().Recorder.stop(); T.ns().Recorder.start(); C.press("Stop farm", 1); assert(not T.ns().Recorder.current(), "the first click")
C.wait(3); T.ns().Recorder.start(); C.press("Démarrer"); assert(T.ns().Recorder.current(), "Start farm never stops one"); C.wait(3); T.ns().Recorder.stop()
-- Started here or while the window was closed, then stopped from the bar before the next look: the button is right within 2 s
C.wait(1); C.press("Démarrer"); C.wait(1); T.ns().Recorder.stop(); C.wait(2); assert(C.find("Démarrer") and not C.find("Stop.*"), "started here")
C.wait(10 - GetTime() % 10); C.escape(); T.ns().Recorder.start(); T.ns().open(); C.now = C.now + 1; T.ns().Recorder.stop(); C.wait(2); assert(C.find("Démarrer") and not C.find("Stop.*"), "started while closed")
-- The mouse button goes down on the row of a farm that is dropped before it goes up
C.wait(3); T.ns().Recorder.start(); local gone = T.ns().Recorder.current(); C.wait(3); T.ns().Recorder.stop(); C.wait(3); T.ns().State.set("run", gone); C.wait(3); assert(T.ns().State.run ~= gone and T.ns().State.run.id)
-- The first drawing fails: nothing stays over the window
C.expects = true; T.load(true); C.wait(5); T.ns().Menu.draw = function() error("broken") end; pcall(T.ns().open); assert(not T.has("Annuler") and not T.has("Réduire")); C.expects = nil

-- A double click on the cross closes the window and presses nothing below it: not Stop nor the dot of the farm bar, not the dot of the widget, nor a setting of its first look. A click later does
do
    local function below(target) -- what shares the place of the bar moves, until the middle of that button is under the cross
        C.wait(2); T.ns().open("ses"); local cross; C.each(function(w) if w.kind == "Button" and w.w == 36 and w.h == 36 then cross = C.box(w) end end, MurgoldWindow)
        local b, slot = C.box(target.button), target.slot; local at = C.box(slot); slot.points = { TOPLEFT = { rel = UIParent, to = "TOPLEFT", x = at[1] + cross[1] + 18 - b[1] - b[3] / 2, y = -(at[2] + cross[2] + 18 - b[2] - b[4] / 2) } }
        C.wait(1); local x, y = cross[1] + 18, cross[2] + 18; C.click(x, y); assert(not MurgoldWindow:IsShown()); same(C.click(x, y), target.button, "under the cross"); return x, y
    end
    local function login(save) save.v, save.theme = 1, "modern"; MurgoldDB = save; T.load(true); C.wait(1); C.wait(5) end
    local function dot(w) for _, kid in ipairs(w.kids) do if kid.kind == "Button" and kid.w == 28 then return kid end end end
    local run = function() return (T.ns().Recorder.current()) end
    login({}); T.ns().Recorder.start(); C.wait(2); local stop = select(3, C.find("Stop")).parent; local bar = stop.parent; local slot = bar.points.TOPLEFT.rel
    local x, y = below({ button = stop, slot = slot }); assert(run(), "Stop"); C.wait(1); C.click(x, y); assert(not run(), "a click later")
    C.wait(2); T.ns().Recorder.start(); C.wait(2); x, y = below({ button = dot(bar), slot = slot }); assert(not run().paused, "the dot of the bar"); C.wait(1); C.click(x, y); assert(run().paused); T.ns().Recorder.stop()
    local mini; login({}); C.each(function(w) if w.free and w.bag then mini = w end end); slot = mini.points.LEFT.rel
    x, y = below({ button = dot(mini), slot = slot }); assert(not run(), "the dot of the widget"); C.wait(1); C.click(x, y); assert(run()); T.ns().Recorder.stop()
    T.world.unseen = true; login({}); T.world.unseen = nil; C.each(function(w) if w.free and w.bag then mini = w end end); slot = mini.points.LEFT.rel; local box = select(3, C.find("Y afficher l'armure")).parent
    x, y = below({ button = box, slot = slot }); same(MurgoldDB.miniArmor, nil, "a setting"); C.wait(1); C.click(x, y); same(MurgoldDB.miniArmor, true)
end

-- The clock of the computer is set back during a session: its line stays in the graph
for _, back in ipairs({ 300, 3000, 7200 }) do
    MurgoldDB = nil; T.load(true); C.wait(3000); T.change(400); C.clock = C.clock - back; C.wait(20); T.change(50000); C.wait(20); T.ns().open("ses"); T.ns().State.grow()
    local win = C.box(MurgoldWindow); C.each(function(w) if w.kind == "Texture" and w.color then local b = C.box(w); assert(b[3] >= 0 and b[1] >= win[1] - 1 and b[1] + b[3] <= win[1] + win[3] + 1, back .. ": " .. b[1] .. " " .. b[3]) end end, MurgoldWindow)
    C.escape(); C.escape(); C.clock = C.clock + back
end

assert(tostring(MurgoldMinimapButton.kids[1].file):find("Media\\Minimap$"), "a picture of its own")
print("ok")

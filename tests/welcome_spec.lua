-- The welcome: once for each character, the first time the window opens, with who tells the prices. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world = T.C, T.same, T.has, T.world
local ns
world.first = true
local THANKS, CHOSEN, NONE = "Merci d'utiliser Murgold", "a été choisi pour les prix HV%.", "Tu n'as pas d'addon d'HV pris en charge%. Installes%-en un pour avoir les prix HV : nous recommandons Auctionator%."
local function login(save) MurgoldDB = save; C.reported = {}; T.load(true); ns = T.ns(); C.wait(5) end
local function shown() return has(THANKS) end
-- The name of the addon, bold and gold, and the sentence behind it on the same line.
local function told(name)
    local gold = select(3, C.find(name, 1, select(3, C.find(THANKS)).parent.parent))
    if not gold or not has(CHOSEN) then return false end
    local a, b, tint = C.box(gold), C.box(select(3, C.find(CHOSEN))), ns.Skin.color.coin
    for i = 1, 3 do same(gold.tint[i], tint[i], "gold") end
    if ns.Skin.theme == "forever" then assert(gold.shadow[1] == .8 and gold.dark[1] == tint[1], "bold with the font of the game") else assert(gold.file:find("SemiBold"), "bold") end
    return math.abs(b[1] - a[1] - a[3] - 4) < .01 and math.abs(b[2] + b[4] / 2 - a[2] - a[4] / 2) < .01 and has("Tu peux en changer dans les réglages%.")
end
-- The buttons of the panel: "Réglages" is also in the menu. They count a click half a second after it came.
local function press(name)
    local panel = select(3, C.find(THANKS)).parent.parent
    C.wait(1); C.click(C.find(name, 1, panel))
end

for _, theme in ipairs({ "murgold", "forever" }) do
    -- Not before the window opens. Then once: not at the next opening, nor after a /reload or a login
    login({ v = 1, theme = theme == "forever" and theme or nil }); assert(not shown()); same(next(MurgoldDB.welcomed), nil, "nothing is saved before")
    ns.open(); assert(shown() and told("Auctionator") and not has(NONE), theme); same(MurgoldDB.welcomed["Player-1"], true)
    press("OK"); assert(not shown() and MurgoldWindow:IsShown(), "the window stays"); same(ns.State.page, "ses", "and its page")
    C.escape(); ns.open(); assert(not shown()); C.escape()
    for _, kind in ipairs({ true, false }) do C.fire("PLAYER_LOGOUT"); T.load(kind); ns = T.ns(); C.wait(5); ns.open(); assert(not shown(), theme) end
    same(#C.reported, 0)
end

-- Seen counts, not answered: a /reload with the panel open
login(); ns.open(); assert(shown()); C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(5); ns.open(); assert(not shown())
-- A click that was for what was there before is no answer, each time it comes
login(); ns.open(); for _ = 1, 2 do C.press("OK"); assert(shown(), "at once"); C.wait(1); C.escape(); assert(not shown()); ns.State.set("hello", true) end; press("OK"); assert(not shown())
-- Settings: the page of the settings, without the panel
login(); ns.open(); press("Réglages"); assert(not shown()); same(ns.State.page, "opts"); assert(has("Prix de l'HV"), "the tab with the prices")
-- From the options of the game it opens on the settings: there too
login(); ns.open("opts"); assert(shown()); press("Réglages"); assert(not shown()); same(ns.State.page, "opts")
-- The second click of a double click there chooses nothing in the settings below, by a name or by a box
for _, button in ipairs({ "OK", "Réglages" }) do
    login(); ns.open("opts"); ns.State.optTab = "farms"; press(button); C.press("Auctioneer"); C.press("Noter mes buffs et consommables pendant un farm"); same(MurgoldDB.prices, nil, button); same(MurgoldDB.noBuffs, nil, button)
    C.wait(1); C.press("Auctioneer"); C.press("Noter mes buffs et consommables pendant un farm"); same(MurgoldDB.prices, "auctioneer", button); same(MurgoldDB.noBuffs, true, button)
end
-- Escape closes it first, then the window. The cross closes both, for good
login(); ns.open(); C.escape(); assert(not shown() and MurgoldWindow:IsShown()); C.escape(); same(MurgoldWindow:IsShown(), false)
login(); ns.open(); local cross; C.each(function(w) if w.normal == "RedButton-Exit" or w.kind == "Button" and w.w == 36 and w.h == 36 then cross = C.box(w) end end); C.click(cross[1] + 10, cross[2] + 10); same(MurgoldWindow:IsShown(), false); ns.open(); assert(not shown())
-- It never stops the player: a farm starts and stops beside it, and each page of the menu opens and sends it away
login(); ns.open(); C.press("Démarrer"); assert(ns.Recorder.current()); C.wait(5); local sx, sy = C.find("Stop farm", 1, MurgoldWindow); C.click(sx, sy); same(ns.Recorder.current(), nil)
for _, page in ipairs({ { "Mon or", "gold" }, { "Sessions", "ses" }, { "Tous les farms", "all" }, { "Donjons", "places" }, { "Monde ouvert", "world" }, { "Ennemis", "mobs" }, { "Réglages", "opts" } }) do
    login(); ns.open(); assert(shown()); C.press(page[1]); same(ns.State.page, page[2]); assert(not shown(), page[1]); C.escape(); same(MurgoldWindow:IsShown(), false, "one Escape")
end
-- The second click of a double click on OK does not fold the section below it
login({ v = 1, runs = { T.farm(1, "Tanaris", "world", 1, 600) } }); ns.open("all"); local key = select(4, ns.State.sections())[1].key; press("OK"); ns.State.fold(key); assert(not ns.State.closed(key)); C.wait(1); ns.State.fold(key); assert(ns.State.closed(key))
-- The delete question goes over it
login({ v = 1, runs = { T.farm(1, "Tanaris", "world", 1, 600) } }); ns.open("all"); ns.State.set("run", MurgoldDB.runs[1]); ns.State.hello = true; ns.State.set("ask", true)
local over, under = select(3, C.find("Supprimer")).parent, select(3, C.find("OK")).parent; assert(over:GetFrameLevel() > under:GetFrameLevel()); C.escape(); assert(not shown() and #MurgoldDB.runs == 1)

-- Who tells the prices: nobody, another addon, the one that was chosen but is not there
local all = C.addons
C.addons = {}; login(); ns.open(); assert(shown() and has(NONE)); press("OK"); assert(not shown())
C.addons, TSM_API = { TradeSkillMaster = true }, { GetCustomPriceValue = function() end, ToItemString = function() end }; login(); ns.open(); assert(told("TSM"))
C.addons = all; login({ v = 1, prices = "tsm" }); ns.open(); assert(shown() and has("TSM introuvable : pas de prix HV%. Choisis Automatique ou installe%-le%.") and not has(NONE) and not has(CHOSEN))
TSM_API = nil

-- Another character sees it too, once; the first one does not see it again
login(); ns.open(); assert(shown()); press("OK")
for _, one in ipairs({ { "Player-2", true }, { "Player-1", false }, { "Player-2", false } }) do
    C.fire("PLAYER_LOGOUT"); world.me = one[1]; T.load(true); ns = T.ns(); C.wait(5); ns.open(); same(shown(), one[2], one[1])
end
world.me = "Player-1"
-- The game hides the character: not now, and not lost
login(); C.hidden["Player-1"] = true; ns.open(); assert(not shown()); same(next(MurgoldDB.welcomed), nil); C.escape(); C.hidden = {}; ns.open(); assert(shown()); same(#C.reported, 0)
-- A save of before, also one with another type there: once, and nothing else changes
for _, old in ipairs({ true, "x", 1 }) do login({ v = 1, runs = { T.farm(1, "Tanaris", "world", 1, 600) }, welcomed = old }); ns.open(); assert(shown()); same(MurgoldDB.welcomed["Player-1"], true); same(#MurgoldDB.runs, 1); C.escape(); C.escape(); ns.open(); assert(not shown()) end

-- An error in it: the window works, and the first Escape closes it
for _, part in ipairs({ "build", "draw" }) do
    C.expects = true; login(); ns.Welcome[part] = function() error("broken") end; ns.open(); assert(#C.reported > 0, part); assert(not shown() and has("Démarrer", MurgoldWindow), part); C.expects = nil
    if part == "build" then C.escape(); same(MurgoldWindow:IsShown(), false, part) end
end
C.expects = true; login(); ns.Sources.now = function() error("broken") end; ns.open(); assert(not shown()); C.reported = {}; C.escape(); same(MurgoldWindow:IsShown(), false); C.expects = nil

-- An error later, while it is shown: it goes at the next drawing, and one Escape closes the window
C.expects = true; login(); ns.open(); assert(shown()); ns.Sources.chosen = function() error("broken") end; ns.Window.draw(); assert(not shown() and #C.reported > 0); C.escape(); same(MurgoldWindow:IsShown(), false); C.expects = nil
-- An error after a click on its buttons: it is gone all the same
C.expects = true; for _, name in ipairs({ "OK", "Réglages" }) do login(); ns.open(); ns.State.set = function() error("broken") end; pcall(press, name); assert(not shown(), name); C.wait(30); assert(not shown(), name) end; C.expects = nil
-- Its mark is no table any more, by a command in the chat: no panel, but the window
C.expects = true; login(); MurgoldDB.welcomed = nil; ns.open(); assert(#C.reported > 0 and not shown() and MurgoldWindow:IsShown() and has("Démarrer", MurgoldWindow)); C.escape(); same(MurgoldWindow:IsShown(), false); C.expects = nil
-- As the question at a dungeon: a band with the picture and the title, the words, two buttons over the whole width; over the middle of the window
login(); ns.open(); local title = select(3, C.find(THANKS)); local panel = title.parent.parent; local p, w = C.box(panel), C.box(MurgoldWindow)
same(p[3], 390); assert(math.abs(p[1] + p[3] / 2 - w[1] - w[3] / 2) < 1 and math.abs(p[2] + p[4] / 2 - w[2] - w[4] / 2) < 1, "in the middle")
local logo; C.each(function(x) if tostring(x.file):find("Murgold\\Media\\Icon", 1, true) then logo = C.box(x) end end, panel); same(logo[3], 44); assert(logo[2] >= p[2] + 2 and logo[2] + logo[4] <= p[2] + 54 and logo[1] + logo[3] < C.box(title)[1], "the logo, in the band and clear of the title")
local no, yes = C.box(select(3, C.find("Réglages", 1, panel)).parent), C.box(select(3, C.find("OK", 1, panel)).parent)
same(no[1] - p[1], 18); same(p[1] + p[3] - yes[1] - yes[3], 18); same(yes[3], 173); same(no[3], 173); same(p[2] + p[4] - yes[2] - yes[4], 16)
local text, name = C.box(select(3, C.find("Tu peux en changer.*"))), C.box(select(3, C.find("Auctionator", 1, panel))); assert(math.abs(name[2] - p[2] - 70) < .01 and text[2] >= name[2] + name[4] and yes[2] - text[2] - text[4] >= 16)

print("ok")

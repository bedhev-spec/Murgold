-- Bad moments: the bar, a macro or the time acts between two drawings of the window. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm, tooltip, HOUR, start = T.C, T.same, T.has, T.farm, T.tooltip, T.HOUR, T.start
local ns
local function fresh()
    MurgoldDB = nil
    T.load(true)
    ns = T.ns()
    for i = 1, 3 do MurgoldDB.runs[i] = farm(i, "F" .. i, i == 3 and "dungeon" or "world", 100 - i * 10, 3600, { ev = { 60, 1, 0, 10000 } }) end
    ns.open()
end
local function rec() C.wait(5); SlashCmdList.MURGOLD("rec") end
local function coin() C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or, 2 Argent") end
local function choose() ns.State.set("run", (ns.Recorder.current())) end

-- Dropped without loot while the window was closed: not in the detail
fresh(); C.press("Tous les farms"); rec(); C.wait(2); choose(); C.escape(); rec(); ns.open(); same(ns.State.run, MurgoldDB.runs[3]); C.escape(); rec(); ns.open(); same(ns.State.run, MurgoldDB.runs[3], "one in progress changes no page"); rec()
fresh(); C.press("Tous les farms"); rec(); C.wait(2); choose(); local live = ns.State.run; same(live, (ns.Recorder.current())); C.escape(); ns.open(); same(ns.State.run, live, "still in progress: still shown"); rec()

-- Gold comes first, its reason up to 2 seconds later: the totals follow at once, not at the next ten seconds
fresh(); C.wait(10 - C.now % 10 + .5); T.gold(700); C.fire("PLAYER_MONEY"); C.wait(.5); C.wait(2); C.wait(2); assert(ns.Purse.totals(ns.Purse.current()).other == 700 and has("+7s"), table.concat(C.texts(), " / "))

-- The button still says what was true before the macro or the bar: the click only shows the truth
fresh(); C.wait(2); rec(); C.now = C.now + 1.2; assert(has("Démarrer")); C.press("Démarrer"); assert(ns.Recorder.current() and has("Stop farm")); C.wait(5); coin()
ns.Recorder.stop(); C.now = C.now + 1.2; C.press("Stop farm"); same(ns.Recorder.current(), nil); assert(has("Démarrer")); same(#MurgoldDB.runs, 4); C.wait(5); C.press("Démarrer"); assert(ns.Recorder.current()); C.wait(5); C.press("Stop farm"); same(ns.Recorder.current(), nil)

-- No Auctionator: no auction result, during the farm as after it
local shop = Auctionator; Auctionator = nil
fresh(); C.press("Tous les farms"); C.wait(5); C.press("Démarrer"); choose(); coin(); C.wait(400); local function vendor() local sum, _, gold = ns.Farms.numbers(ns.State.run); return gold == sum.vendor and has("L'addon de prix n'est pas chargé : farms comparés aux prix vendeur%.") and not has("Prix HV .*") end; assert(vendor()); C.press("Stop farm"); assert(vendor())
local x, y = C.find("Or au cours du farm"); C.move(x + 180, y + 60); assert(tooltip():find("Vendeur = 1g 02s", 1, true) and not tooltip():find("HV", 1, true), tooltip()); assert(not has("HV") and has("Vendeur", nil)); C.press("Butin"); assert(has("Total au vendeur") and not has("Total, taxe .*")); C.press("Résumé")
Auctionator = shop; C.press("F3"); assert(has("Prix HV du .*") and select(3, ns.Farms.numbers(ns.State.run)) == 10000)

-- A character whose GUID the game hides: its own gold, not everybody's
T.world.me = nil; fresh()
MurgoldDB.sessions[1] = { rules = 1, guid = "Player-2", who = "Jaina", start = start - 40 * HOUR, stop = start - 38 * HOUR, gold = {}, days = { [tonumber(date("%Y%m%d", start - 40 * HOUR))] = { earned = { auction = 50000 }, spent = {} } } }
MurgoldDB.sessions[2] = { rules = 1, guid = "Player-3", who = "Thrall", start = start - 30 * HOUR, stop = start - 29 * HOUR, gold = {}, days = {} }
T.another(); C.press("Toutes ses sessions"); same(ns.State.all, false); same(ns.Purse.sum(ns.State.history.earned), 0); C.press("Tous les personnages"); same(ns.Purse.sum(ns.State.history.earned), 50000); T.world.me = "Player-1"

-- The tooltip under the mouse says what a click does now, and goes with its reason
fresh(); MurgoldDB.runs[1] = farm(1, "Zul'Farrak", "dungeon", 5, 3600, { ev = { 600, 1, 1, 1 } }); C.press("Tous les farms"); C.press("Zul'Farrak"); C.press("Butin"); C.press("Bâton"); same(tooltip(), "[Bâton] | Compté au prix vendeur.\nClique pour revenir au prix HV."); C.press("Bâton"); same(tooltip(), "[Bâton] | Clique pour compter cet objet au prix vendeur.")
-- An item without an auction price has its tooltip and no click; coin has nothing; and when the game cannot show an item, the words are there
ns.Run.add(MurgoldDB.runs[1], 700, 1, 2, 2); ns.Run.add(MurgoldDB.runs[1], 700, 1, 0, 5); ns.Window.draw(); C.move(C.line("Dent × 2")); same(tooltip(), "[Dent]"); C.click(C.line("Dent × 2")); same(MurgoldDB.runs[1].items[2].atVendor, nil); C.move(C.find("Pièces")); same(tooltip(), nil)
-- The game loads the item while the mouse is on it, or knows nothing of it: the words of Murgold stay
do
    C.move(1, 1); C.move(C.find("Bâton")); local whole = tooltip(); assert(whole:find("Bâton") and whole:find("Clique pour compter cet objet")); C.loaded(); same(tooltip(), whole)
    C.move(1, 1); for _, item in ipairs(ns.State.run.items) do C.unknown[item.link] = true end; C.move(C.find("Bâton")); assert(GameTooltip:IsShown()); assert(tooltip():find("^Clique pour compter cet objet")); C.unknown = {}; C.move(1, 1)
end
local shown = GameTooltip.SetHyperlink; function GameTooltip.SetHyperlink() error("client") end; C.move(C.find("Bâton")); same(tooltip(), "Clique pour compter cet objet au prix vendeur."); C.move(C.line("Dent × 2")); same(tooltip(), nil); GameTooltip.SetHyperlink = shown
fresh(); C.wait(200); C.move(C.line("— par heure")); assert(tooltip()); C.wait(200); assert(not C.line("— par heure")); same(tooltip(), nil)

-- Pressed, drawn again, released: the item that was pressed
fresh(); C.press("Tous les farms"); C.wait(5); C.press("Démarrer"); choose(); coin(); local run = ns.State.run
run.items = { { link = T.link(10, "Bâton"), vendor = 1, ah = 1000 }, { link = T.link(11, "Epée"), vendor = 1, ah = 90000 } }; ns.Run.add(run, 1, 1, 1, 1); C.press("Butin"); C.wait(10)
local b = C.move(C.find("Bâton")); b.scripts.OnMouseDown(b); ns.Run.add(run, 2, 1, 2, 1); C.wait(2); b.scripts.OnClick(b); same(run.items[1].atVendor, true); same(run.items[2].atVendor, nil); C.wait(5); C.press("Stop farm")

-- Started at the door of a dungeon, then in: the page of the open world stays, with the farm of before
fresh(); C.press("Monde ouvert"); C.wait(5); C.press("Démarrer"); same(ns.State.page, "world"); local chosen = ns.State.run; assert(chosen ~= ns.Recorder.current()); T.world.kind, T.world.name, T.world.id = "party", "Zul'Farrak", 209
C.fire("PLAYER_ENTERING_WORLD", false, false); ns.open(); C.wait(3); C.wait(10); same(ns.Recorder.current().kind, "dungeon"); same(ns.State.run, chosen); same(ns.State.page, "world"); assert(not has("En cours · .*")); T.world.kind, T.world.name, T.world.id = "none", "Kalimdor", 1

-- An old session that is in no list any more takes nothing with it
fresh(); local mine = MurgoldDB.open["Player-1"]; ns.Sessions.delete({ guid = "Player-1", start = 1 }); same(MurgoldDB.open["Player-1"], mine)

-- The last page disables its button under the mouse: not lit when it comes back
for i = 4, 12 do MurgoldDB.runs[i] = farm(i, "F" .. i, "world", 90 - i, 3600, { ev = { 60, 1, 0, 10000 } }) end; C.press("Tous les farms"); local next_ = C.press("›"); same(next_.enabled, false); same(next_.over, false)

-- A row pressed, the order changed by a drawing, released: the farm that was pressed
fresh(); MurgoldDB.runs[1].place = "Tanaris"; C.wait(5); C.press("Démarrer"); C.press("Tous les farms"); C.press("Par lieu"); C.press("Or %(HV%)"); local first = C.move(C.find(".*" .. C.plain(ns.Text.when(MurgoldDB.runs[1].start)) .. ".*")); assert(first.sub.text:find("1 h 00", 1, true)); first.scripts.OnMouseDown(first); for _ = 1, 9 do coin(); C.wait(2) end
assert(not first.sub.text:find("1 h 00", 1, true), "the farm in progress is first now"); first.scripts.OnClick(first); same(ns.State.run, MurgoldDB.runs[1]); C.press("Par lieu"); same(ns.State.sort, "date"); C.press("Par date")

-- Start farm goes away under the mouse: not lit when it comes back
local begin = C.press("Stop farm"); same(begin.over, false); C.wait(5); begin = C.press("Démarrer"); same(begin.over, false); C.wait(5); choose()
shop = Auctionator; Auctionator = nil; run = ns.State.run; run.items = { { link = T.link(10, "Bâton"), vendor = 5 } }; run.from[1] = { npc = 1, looted = 1 }; ns.Run.add(run, 1, 1, 1, 1); C.press("Résumé"); C.wait(10); assert(not has(".*sans prix HV.*")); Auctionator = shop; C.wait(1); ns.Window.draw(); assert(has("1 objet sans prix HV, au prix vendeur"))

-- A list back to front stays so when a farm starts
fresh(); C.press("Tous les farms"); C.press("Or %(HV%)"); C.press("Or %(HV%)"); assert(ns.State.back.sort); rec(); C.wait(5); assert(ns.State.back.sort and has("En cours.*"))

-- A column pressed, a farm that starts, released: the order that the column promised
fresh(); C.press("Tous les farms"); C.press("Or %(HV%)"); local head = C.move(C.find("HV par heure")); head.scripts.OnMouseDown(head); rec(); C.wait(5); head.scripts.OnClick(head); same(ns.State.sort, "rate"); assert(not ns.State.back.sort)
fresh(); C.press("Tous les farms"); C.press("Or %(HV%)"); C.press("Or %(HV%)"); head = C.move(C.find("Or %(HV%)")); head.scripts.OnMouseDown(head); rec(); C.wait(5); head.scripts.OnClick(head); assert(not ns.State.back.sort, "it was back to front when pressed")

print("ok")

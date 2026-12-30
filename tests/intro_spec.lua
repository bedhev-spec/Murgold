-- The first time the widget shows: what it is, its options, keep it or hide it. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, world, link = T.C, T.same, T.has, T.tooltip, T.world, T.link
local TITLE, KEEP, HIDE, ARMOR, BAGS = "Le widget de Murgold", "Le garder", "Le masquer", "Y afficher l'armure", "Y afficher la place dans les sacs"
local SHIFT, NAME = "Commence un farm%. Maj%+clic sur le bouton de la minicarte marche toujours%.", "Afficher le widget quand aucun farm n'est en cours"
local ns, combat
function InCombatLockdown() return combat or false end
world.unseen = true
local function login(save) if save then MurgoldDB = save end; C.reported = {}; T.load(true); ns = T.ns(); C.wait(1) end
local function new(theme) login({ v = 1, theme = theme }) end
local function mini() for _, w in ipairs(UIParent.kids) do if w.free and w.bag then return w end end end
local function shown() local w = mini(); return w ~= nil and w:IsShown() and w.here == true end
local function notice() return (select(3, C.find(TITLE))) end
local function panel() for _, w in ipairs(mini().kids) do if w.yes then return w end end end
local function slot() return mini().points.LEFT.rel end
local function checked(name) local n = 0; C.each(function(w) if w.kind == "Line" or tostring(w.atlas):find("^checkmark") then n = n + 1 end end, select(3, C.find(name, 1, panel())).parent); return n > 0 end
local function over(text) C.move(1, 1); C.move(C.find(text)); return tooltip() end
local function rec() C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(1); C.wait(1) end -- the second one: the widget has faded out
local function dot() for _, w in ipairs(mini().kids) do if w.kind == "Button" and not w.yes then local b = C.box(w); return C.click(b[1] + b[3] / 2, b[2] + b[4] / 2) end end end

for _, theme in ipairs({ "forever", "modern" }) do
    -- With the widget at the first login, under it, and everything inside
    new(theme); assert(shown() and notice() and has(SHIFT) and has("Montre ton or depuis la connexion.*")); same(MurgoldDB.miniSeen, nil)
    local bar, box = C.box(mini()), C.box(panel()); same(box[1], bar[1]); same(box[2], bar[2] + bar[4] + 20); same(box[3], 390)
    local last = box[2]; for _, text in ipairs({ TITLE, SHIFT, "Montre ton or depuis la connexion.*", ARMOR, BAGS, KEEP }) do local b = C.box(select(3, C.find(text, 1, panel()))); assert(b[2] >= last and b[1] >= box[1] + 18 and b[1] + b[3] <= box[1] + box[3] - 18, text); last = b[2] + b[4] end
    local yes, no = C.box(panel().yes), C.box(panel().no); same(yes[4], 36); same(no[4], 36); assert(yes[3] > 2 * no[3], "the main one is wide"); same(no[1], box[1] + 18); same(yes[1] + yes[3], box[1] + 390 - 18); same(yes[2] + yes[4], box[2] + box[4] - 16)
    same(over(KEEP), "Tu peux le masquer plus tard dans Murgold > Réglages."); same(over(HIDE), "Tu peux le réafficher dans Murgold > Réglages."); C.move(1, 1); same(tooltip(), nil)
    -- What the widget tells under the mouse comes to the same place: not yet
    mini().scripts.OnEnter(mini()); assert(not mini().tip:IsShown()); mini().scripts.OnLeave(mini())

    -- Its options: both empty, on the widget at once, and the page of the settings follows; the other way too
    world.gear = { [5] = { link(21, "Plastron"), 80, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1)
    assert(not checked(ARMOR) and not checked(BAGS) and not mini().armor:IsShown()); C.press(ARMOR); same(MurgoldDB.miniArmor, true); assert(checked(ARMOR) and not checked(BAGS) and mini().armor:IsShown()); C.press(BAGS); same(MurgoldDB.miniBags, true); assert(checked(BAGS) and mini().free:IsShown())
    C.press(ARMOR); same(MurgoldDB.miniArmor, nil); assert(not checked(ARMOR) and not mini().armor:IsShown() and notice()); C.press(BAGS); same(MurgoldDB.miniBags, nil)
    ns.open("opts"); local card = T.card
    local function ticked() local n = 0; C.each(function(w) if w.kind == "Line" or tostring(w.atlas):find("^checkmark") then n = n + 1 end end, select(3, C.find(ARMOR, 1, MurgoldWindow)).parent); return n > 0 end
    assert(not ticked()); panel().armor.scripts.OnClick(panel().armor); assert(ticked(), "the page"); select(3, C.find(ARMOR, 1, MurgoldWindow)).parent.scripts.OnClick(); same(MurgoldDB.miniArmor, nil); assert(not checked(ARMOR), "the panel"); C.escape(); world.gear = nil

    -- Kept: it goes, the widget stays, and it never comes back, nor for another character
    C.press(KEEP); same(MurgoldDB.miniSeen, true); same(MurgoldDB.noMini, nil); assert(not notice() and shown()); C.wait(1); assert(not notice()); mini().scripts.OnEnter(mini()); assert(mini().tip:IsShown(), "what it tells is back"); mini().scripts.OnLeave(mini())
    rec(); C.press("Stop farm"); C.wait(1); assert(shown() and not notice()); world.me = "Player-2"; login(); assert(shown() and not notice()); world.me = "Player-1"
    -- Hidden: both go, and the settings bring the widget back alone
    new(theme); ns.open("opts"); assert(T.checked(NAME)); panel().no.scripts.OnClick(); same(MurgoldDB.noMini, true); same(MurgoldDB.miniSeen, true); assert(not shown() and not notice() and not T.checked(NAME)); C.press(NAME); assert(shown() and not notice()); C.escape()
    same(C.reported[1], nil)
end

-- No answer: it comes again, at the next login too
new(); login(); assert(notice()); same(MurgoldDB.miniSeen, nil)
-- The settings hide the widget: that is an answer
ns.open("opts"); C.press(NAME); assert(not shown()); C.press(NAME); assert(shown() and not notice()); same(MurgoldDB.miniSeen, true); C.escape()
login({ v = 1, noMini = true }); assert(not shown() and not notice()); same(MurgoldDB.miniSeen, true, "hidden before this version")
-- Its red dot too; a farm started another way is none: the panel makes room and comes back
new(); C.wait(5); dot(); assert(ns.Recorder.current()); same(MurgoldDB.miniSeen, true); C.wait(1); assert(not notice()); C.press("Stop farm"); C.wait(1); assert(shown() and not notice())
new(); rec(); assert(has("Stop farm") and not notice()); same(MurgoldDB.miniSeen, nil); C.press("Stop farm"); C.wait(1); assert(shown() and notice())
-- The question at a dungeon and the result of a farm are at that place
world.kind, world.name, world.id = "party", "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.now = C.now + 2; C.wait(0); assert(has("Non merci") and not notice()); C.press("Non merci"); C.wait(1); assert(notice()); world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3)
rec(); local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 30000); C.press("Stop farm"); C.wait(1); assert(MurgoldResult:IsShown() and not notice()); C.wait(60); C.press("Fermer"); C.wait(1); assert(notice())

-- Never first in a fight, and the widget waits with it; a fight that begins later changes nothing. A state that the game hides counts as a fight
combat = true; new(); assert(not shown() and not notice()); C.wait(60); assert(not shown()); combat = "hidden"; C.hidden.hidden = true; C.wait(1); assert(not shown()); C.hidden.hidden = nil; combat = false; C.wait(1); assert(shown() and notice()); combat = true; C.wait(1); assert(shown() and notice())
rec(); C.press("Stop farm"); C.wait(1); assert(not shown(), "it would come back in the fight"); combat = false; C.wait(1); assert(notice()); C.press(KEEP); combat = true; login(); assert(shown(), "known: at once"); combat = false

-- Without the minimap button nothing is said of it
new(); MurgoldDB.noMinimap = true; C.wait(1); assert(has("Commence un farm%.") and not has(SHIFT)); MurgoldDB.noMinimap = nil; C.wait(1); assert(has(SHIFT))

-- Above the widget near the bottom of the screen, and below again
local kept = slot().points; slot().points = { BOTTOM = { rel = UIParent, to = "BOTTOM", x = 0, y = 5 } }; C.wait(1); local bar, box = C.box(mini()), C.box(panel()); same(box[2] + box[4], bar[2] - 20); same(box[1], bar[1]); slot().points = kept; C.wait(1); same(C.box(panel())[2], C.box(mini())[2] + 59)
-- As wide as it is at the edge of the screen; the widget alone after it. Dragged by the panel too
same(slot().clamp[2], 390 - 410); panel().scripts.OnDragStart(panel()); slot().moved = { "LEFT", "LEFT", 40, 7 }; panel().scripts.OnDragStop(panel()); same(table.concat(MurgoldDB.bar, " "), "LEFT LEFT 40 7"); C.press(KEEP); same(slot().clamp[2], mini().w - 410)

-- When it cannot be made or drawn, the widget is there all the same; the game is told once
login({ v = 1, miniSeen = true }); local tick = ns.Skin.tick; MurgoldDB.miniSeen, ns.Skin.tick = nil, function() error("gone") end; C.wait(1); C.wait(1); same(#C.reported, 1); assert(shown() and not notice()); same(slot().clamp[2], mini().w - 410); ns.Skin.tick = tick
new(); panel().bags.look = function() error("gone") end; C.wait(1); C.wait(1); same(#C.reported, 1); assert(shown() and not notice()); mini().scripts.OnEnter(mini()); assert(mini().tip:IsShown())

print("ok")

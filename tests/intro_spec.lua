-- The first time the widget shows: what it is, its options, keep it or hide it. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, world, link = T.C, T.same, T.has, T.tooltip, T.world, T.link
local TITLE, KEEP, HIDE, ARMOR, BAGS = "Le widget de Murgold", "Le garder", "Le masquer", "Y afficher l'armure", "Y afficher la place dans les sacs"
local SHIFT, NAME = "Commence un farm%. Maj%+clic sur le bouton de la minicarte marche toujours%.", "Afficher le widget quand aucun farm n'est en cours"
local ns, combat
function InCombatLockdown() return combat or false end
world.unseen = true
local function login(save) if save then MurgoldDB = save end; C.reported = {}; T.load(true); ns = T.ns(); C.wait(1); C.wait(1) end -- the second one: a click counts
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
    local ring, red; C.each(function(w) if tostring(w.file):find("Glyphs") then if w.w == 16 then ring = w elseif w.w == 8 then red = w end end end, panel()); for i = 1, 3 do same(ring.tint[i], ns.Skin.color.caption[i]); same(red.tint[i], ns.Skin.color.record[i], "the dot of the widget") end
    -- What the widget tells under the mouse comes to the same place: not yet
    mini().scripts.OnEnter(mini()); assert(not mini().tip:IsShown()); mini().scripts.OnLeave(mini())

    -- Its options: both empty, on the widget at once, and the page of the settings follows; the other way too
    world.gear = { [5] = { link(21, "Plastron"), 80, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1)
    assert(not checked(ARMOR) and not checked(BAGS) and not mini().armor:IsShown()); C.press(ARMOR); same(MurgoldDB.miniArmor, true); assert(checked(ARMOR) and not checked(BAGS) and mini().armor:IsShown()); C.press(BAGS); same(MurgoldDB.miniBags, true); assert(checked(BAGS) and mini().free:IsShown())
    C.press(ARMOR); same(MurgoldDB.miniArmor, nil); assert(not checked(ARMOR) and not mini().armor:IsShown() and notice()); C.press(BAGS); same(MurgoldDB.miniBags, nil)
    ns.open("opts"); local card = T.card
    local function ticked() local n = 0; C.each(function(w) if w.kind == "Line" or tostring(w.atlas):find("^checkmark") then n = n + 1 end end, select(3, C.find(ARMOR, 1, MurgoldWindow)).parent); return n > 0 end
    assert(not ticked()); C.wait(1); panel().armor.scripts.OnClick(panel().armor); assert(ticked(), "the page"); C.wait(1); select(3, C.find(ARMOR, 1, MurgoldWindow)).parent.scripts.OnClick(); same(MurgoldDB.miniArmor, nil); assert(not checked(ARMOR), "the panel"); C.escape(); world.gear = nil

    -- Kept: it goes, the widget stays, and it never comes back, nor for another character
    C.press(KEEP); same(MurgoldDB.miniSeen, true); same(MurgoldDB.noMini, nil); assert(not notice() and shown()); C.wait(1); assert(not notice()); mini().scripts.OnEnter(mini()); assert(mini().tip:IsShown(), "what it tells is back"); mini().scripts.OnLeave(mini())
    rec(); C.press("Stop"); C.wait(1); assert(shown() and not notice()); world.me = "Player-2"; login(); assert(shown() and not notice()); world.me = "Player-1"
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
new(); C.wait(5); dot(); assert(ns.Recorder.current()); same(MurgoldDB.miniSeen, true); C.wait(1); assert(not notice()); C.press("Stop"); C.wait(1); assert(shown() and not notice())
new(); rec(); assert(has("Stop") and not notice()); same(MurgoldDB.miniSeen, nil); C.press("Stop"); C.wait(1); assert(shown() and notice())
-- The question at a dungeon and the result of a farm are at that place
world.kind, world.name, world.id = "party", "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.now = C.now + 2; C.wait(0); assert(has("Non merci") and not notice()); C.wait(1); C.press("Non merci"); C.wait(1); assert(notice()); world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3)
rec(); local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 30000); C.press("Stop"); C.wait(1); assert(MurgoldResult:IsShown() and not notice()); C.wait(60); C.press("Fermer"); C.wait(1); assert(notice()); C.wait(1)

-- It comes under the mouse: the second click of a double click is no choice. The one after it is, with the mouse
new(); C.wait(5); for _, name in ipairs({ ARMOR, BAGS, HIDE, KEEP }) do
    ns.Recorder.start(); C.wait(1); C.wait(5); ns.Recorder.stop(); C.wait(.1); assert(notice(), name); C.now = C.now + .15; C.press(name); same(MurgoldDB.miniArmor, nil); same(MurgoldDB.miniBags, nil); same(MurgoldDB.miniSeen, nil, name); C.wait(5)
end
C.press(HIDE); same(MurgoldDB.noMini, true); assert(not shown())
-- A farm started another way: the panel and its light go at once, only the widget fades
new(); C.wait(5); ns.Recorder.start(); ns.MiniBar.refresh(); assert(mini():IsShown() and mini().departure:IsPlaying() and not panel():IsShown() and not notice()); C.wait(5); ns.Recorder.stop(); C.wait(1); C.wait(1); assert(notice()); same(C.reported[1], nil)

local function light_() local seen = false; C.each(function(w) if tostring(w.file):find("Spark") then seen = true end end); return seen end
-- Never in a fight, and the widget waits with it; both go when a fight begins, and come back after it. A state that the game hides counts as a fight
combat = true; new(); assert(not shown() and not notice()); C.wait(60); assert(not shown()); combat = false; C.hidden[false] = true; C.wait(1); assert(not shown(), "hidden"); C.hidden[false] = nil; C.wait(1); assert(shown() and notice()); combat = true; C.wait(1); assert(not shown() and not notice() and not light_()); same(MurgoldDB.miniSeen, nil); same(MurgoldDB.bar, nil)
rec(); assert(has("Stop")); C.press("Stop"); C.wait(1); assert(not shown()); combat = false; C.wait(1); assert(notice() and light_()); C.wait(1); C.press(KEEP); same(MurgoldDB.miniSeen, true); same(C.reported[1], nil); combat = true; C.wait(1); assert(shown(), "answered: a fight changes nothing"); login(); assert(shown(), "known: at once"); combat = false

-- Without the minimap button nothing is said of it
new(); MurgoldDB.noMinimap = true; C.wait(1); assert(has("Commence un farm%.") and not has(SHIFT)); MurgoldDB.noMinimap = nil; C.wait(1); assert(has(SHIFT))

-- Above the widget near the bottom of the screen, and below again
local kept = slot().points; slot().points = { BOTTOM = { rel = UIParent, to = "BOTTOM", x = 0, y = 5 } }; C.wait(1); local bar, box = C.box(mini()), C.box(panel()); same(box[2] + box[4], bar[2] - 20); same(box[1], bar[1]); slot().points = kept; C.wait(1); same(C.box(panel())[2], C.box(mini())[2] + 59)
-- As wide as it is at the edge of the screen; the widget alone after it. Dragged by the panel too
same(slot().clamp[2], 390 - 410); panel().scripts.OnDragStart(panel()); slot().moved = { "LEFT", "LEFT", 40, 7 }; panel().scripts.OnDragStop(panel()); same(table.concat(MurgoldDB.bar, " "), "LEFT LEFT 40 7"); C.press(KEEP); same(slot().clamp[2], mini().w - 410)

-- When it cannot be made or drawn, the widget is there all the same; the game is told once
C.expects = true; login({ v = 1, miniSeen = true }); local tick = ns.Skin.tick; MurgoldDB.miniSeen, ns.Skin.tick = nil, function() error("gone") end; C.wait(1); C.wait(1); same(#C.reported, 1); assert(shown() and not notice()); same(slot().clamp[2], mini().w - 410); ns.Skin.tick = tick; C.expects = nil
C.expects = true; new(); panel().bags.look = function() error("gone") end; C.wait(1); C.wait(1); same(#C.reported, 1); assert(shown() and not notice()); mini().scripts.OnEnter(mini()); assert(mini().tip:IsShown()); C.expects = nil


-- The stars on the widget, while the panel is there: nothing else shines
local SPARK = "Interface\\AddOns\\Murgold\\Media\\Spark"
local function light() for _, w in ipairs(mini().kids) do for _, kid in ipairs(w.kids) do for _, arm in ipairs(kid.kids) do if arm.file == SPARK then return w end end end end end
local function groups() local list = {}; for _, star in ipairs(light().kids) do list[#list + 1] = star.anim end; return list end
for _, theme in ipairs({ "forever", "modern" }) do
    new(theme); local shine = light(); assert(shine:IsVisible() and not shine.mouse and shine.level > mini().level and shine.level < panel().level)
    local all, bar, last = groups(), C.box(mini()), 0; same(#all, 3); same(#shine.kids, 3)
    for _, group in ipairs(all) do
        assert(group:IsPlaying()); same(group.looping, "REPEAT"); same(#group.steps, 2); local up, down = group.steps[1], group.steps[2]; same(up.from .. up.to .. down.from .. down.to, "0110"); same(up.order .. down.order, "12")
        assert(math.abs(up.before + up.seconds + down.seconds + down.after - 3.6) < 1e-9, "all at the same pace"); assert(up.before >= last, "one after the other"); last = up.before + up.seconds + down.seconds
        local b = C.box(group.owner); same(group.owner.alpha, 0, "not seen at rest"); local x, y = b[1] + b[3] / 2, b[2] + b[4] / 2; assert(x >= bar[1] and x <= bar[1] + bar[3] and (y == bar[2] or y == bar[2] + bar[4]), "on the edge")
        for _, arm in ipairs(group.owner.kids) do same(arm.blend, "ADD") end
    end
    local plays = all[2].plays; C.wait(5); same(all[2].plays, plays, "not begun again at each look")
    UIParent:Hide(); for _, group in ipairs(all) do assert(not group:IsPlaying()) end; UIParent:Show(); for _, group in ipairs(all) do assert(group:IsPlaying(), "again after Alt-Z") end
    rec(); assert(not shine:IsVisible()); C.press("Stop"); C.wait(1); assert(shine:IsVisible() and all[2]:IsPlaying()); C.wait(1); local stops = 0; for _, group in ipairs(all) do local stop = group.Stop; group.Stop = function(self) stops = stops + 1; stop(self) end end; C.press(KEEP); assert(not shine:IsShown() and shown()); same(stops, 3, "told to stop, not only hidden"); login(); same(light(), nil, "never made again")
end
-- Both in the middle of the screen. Kept, the widget stays there when the player never chose a place: it does not jump, and that is its place from now on
local function middle() local bar, box = C.box(mini()), C.box(panel()); same(box[1] + box[3] / 2, 960); assert(math.abs((bar[2] + box[2] + box[4]) / 2 - 540) <= 1, "as much above as below") end
local function top() local b = C.box(mini()); same(b[1], 960 - 205); same(b[2], 15.5) end
new(); middle(); same(MurgoldDB.bar, nil, "not saved"); C.wait(5); C.press(BAGS); C.press(BAGS); middle(); local plays, at = mini().arrival.plays, C.box(mini()); local function stays() for i = 1, 2 do same(C.box(mini())[i], at[i]) end end
C.press(KEEP); stays(); assert(MurgoldDB.bar); same(mini().arrival.plays, plays, "no fade"); C.wait(5); stays(); login(); stays(); rec(); same(C.box(select(3, C.find("Stop")).parent.parent)[1], at[1], "the farm bar too"); C.press("Stop"); C.wait(1); C.wait(1); stays()
mini().scripts.OnDragStart(mini()); slot().moved = { "TOP", "TOP", 3, -4 }; mini().scripts.OnDragStop(mini()); same(table.concat(MurgoldDB.bar, " "), "TOP TOP 3 -4", "until it is dragged")
-- A place that the player chose before is kept: in the middle first, then there
local HIS = { "LEFT", "LEFT", 40, 7 }; login({ v = 1, bar = { "BOTTOM", "BOTTOM", 0, 5 } }); MurgoldDB.miniSeen = true; C.wait(1); MurgoldDB.miniSeen = nil; ns.MiniBar.refresh(); middle(); same(C.box(panel())[2], C.box(mini())[2] + 59, "below it at the first look, also from the bottom of the screen"); login({ v = 1, bar = HIS }); middle(); local plays = mini().arrival.plays; C.press(KEEP); same(C.box(mini())[1], 40); same(MurgoldDB.bar, HIS); same(mini().arrival.plays, plays + 1, "it fades in there"); C.wait(5); same(mini().arrival.plays, plays + 1); login(); same(C.box(mini())[1], 40)
-- Every other way out of it: the farm bar, its result and the question at a dungeon are never in the middle, and the panel is there again after them
new(); C.wait(5); ns.Recorder.start(); ns.Bar.refresh(); local farm = select(3, C.find("Stop")).parent.parent; same(C.box(farm)[2], 14, "before the next look at the widget"); C.wait(1); C.wait(5); same(C.box(farm)[2], 14)
local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 30000); C.press("Stop"); C.wait(1); same(C.box(MurgoldResult)[2], 14); C.wait(60); C.press("Fermer"); C.wait(1); C.wait(1); middle(); ns.Recorder.start(); ns.Bar.refresh(); same(C.box(farm)[2], 14, "also a farm bar that was there before"); C.wait(1); C.wait(5); C.press("Stop"); C.wait(1); C.wait(1); middle(); C.wait(5); same(MurgoldDB.bar, nil); local at = C.box(mini()); dot(); C.wait(1); farm = C.box(farm); same(farm[1], at[1], "the farm bar takes its place, without a jump"); same(farm[2] + 1.5, at[2]); C.press("Stop"); C.wait(1); C.wait(1); same(C.box(mini())[2], at[2])
new(); C.press(HIDE); ns.open("opts"); C.press(NAME); C.escape(); top(); new(); ns.open("opts"); C.press(NAME); C.press(NAME); C.escape(); top()
-- Dragged there: it stays where it was let go, with the panel and after it
new(); panel().scripts.OnDragStart(panel()); slot().moved = { "LEFT", "LEFT", 60, 9 }; panel().scripts.OnDragStop(panel()); C.wait(1); same(C.box(mini())[1], 60); C.press(KEEP); same(C.box(mini())[1], 60); same(table.concat(MurgoldDB.bar, " "), "LEFT LEFT 60 9"); login(); same(C.box(mini())[1], 60)
-- When the panel fails, the widget is at its place
C.expects = true; new(); middle(); panel().bags.look = function() error("gone") end; C.wait(1); top(); same(#C.reported, 1); combat = true; C.wait(1); assert(shown(), "without the panel a fight changes nothing"); combat = false; C.expects = nil
-- One time: after any answer neither the panel nor its light comes back, whatever happens next
local function reload() C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(1); C.wait(1) end
local function screen() C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(1); C.wait(3) end
local function still(why)
    assert(shown() and not notice(), why); local shine = light(); assert(not shine or not shine:IsShown(), why .. ": its light")
    if shine then for _, group in ipairs((groups())) do assert(not group:IsPlaying(), why .. ": it moves") end end
end
for name, answer in pairs({ keep = function() C.press(KEEP) end, dot = function() C.wait(5); dot(); C.wait(1); C.press("Stop"); C.wait(1); C.wait(1) end,
    hide = function() C.press(HIDE); assert(not shown()); reload(); assert(not shown() and not notice()); ns.open("opts"); C.press(NAME); C.escape() end,
    settings = function() ns.open("opts"); C.press(NAME); C.press(NAME); C.escape() end }) do
    new(); assert(light():IsShown()); answer(); still(name); screen(); still(name .. ", loading screen"); rec(); C.press("Stop"); C.wait(1); C.wait(1); still(name .. ", farm")
    UIParent:Hide(); UIParent:Show(); C.wait(1); still(name .. ", Alt-Z"); reload(); still(name .. ", reload"); same(light(), nil, "not made"); screen(); still(name .. ", both"); login(); still(name .. ", login"); world.me = "Player-2"; login(); still(name .. ", other character"); world.me = "Player-1"
    same(C.reported[1], nil)
end
-- Also when a part of the widget fails at that moment
C.expects = true; for _, text in ipairs({ KEEP, HIDE }) do new(); local shine, target = light(), panel()[text == KEEP and "yes" or "no"]; local real = ns.Bar.refresh; mini().armor.look, ns.Bar.refresh = function() error("gone") end, function() error("gone") end; pcall(target.scripts.OnClick, target); same(MurgoldDB.miniSeen, true); assert(not notice() and not shine:IsShown(), text); ns.Bar.refresh = real end; C.expects = nil
-- Not answered: a loading screen or a /reload shows it again, once, with its light
new(); screen(); assert(notice() and light():IsShown()); reload(); assert(notice() and light():IsShown()); same((select(3, C.find(TITLE, 2))), nil); local lights = 0; C.each(function(w) if w.file == SPARK then lights = lights + 1 end end); same(lights, 9, "three stars of three arms")
-- Without them the panel is there all the same, and the game is told once
C.expects = true; login({ v = 1, miniSeen = true }); ns.Shine.new = function() error("gone") end; MurgoldDB.miniSeen = nil; C.wait(1); C.wait(1); C.wait(1); same(#C.reported, 1); assert(notice() and shown()); same(light(), nil); C.press(KEEP); assert(shown() and not notice()); C.expects = nil

-- The row of a setting shows what is saved and saves what it shows, also when the field turns the setting off
do
    login({ v = 1, miniSeen = true, miniBags = true }); local told = 0; local one = ns.Prompt.new(UIParent, { "OK", function() end }, { "", function() end }, 18); one:SetSize(390, 200); one:SetPoint("CENTER")
    local rule = ns.Prompt.rule(one, 390, ns.Prompt.row(one, 390)); local first = ns.Prompt.option(one, 390, "Sans farm", "noAutoStart", true, rule, function() told = told + 1 end); ns.Prompt.option(one, 390, "Les sacs", "miniBags", false, first)
    local function lit(name) return T.checked(name) end
    MurgoldDB.noAutoStart = nil; first.look(); assert(lit("Sans farm") and lit("Les sacs")); C.press("Sans farm"); same(MurgoldDB.noAutoStart, nil, "at once"); same(told, 0); C.wait(1)
    C.press("Sans farm"); C.press("Les sacs"); same(MurgoldDB.noAutoStart, true); same(MurgoldDB.miniBags, nil); assert(not lit("Sans farm") and not lit("Les sacs")); same(told, 1)
    C.press("Sans farm"); C.press("Les sacs"); same(MurgoldDB.noAutoStart, nil); same(MurgoldDB.miniBags, true); assert(lit("Sans farm") and lit("Les sacs")); one:Hide()
end

print("ok")

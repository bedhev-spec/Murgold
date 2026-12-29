-- The small bar of the session: what it shows, when it gives its place to a farm, its setting, its drag. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, world, link = T.C, T.same, T.has, T.tooltip, T.world, T.link
local ns
local function login(real, theme)
    if real then MurgoldDB = { v = 1, theme = theme } end
    C.reported = {}; T.load(real); ns = T.ns(); C.wait(1)
end
local function mini() for _, w in ipairs(UIParent.kids) do if w.free and w.bag then return w end end end
local function shown() local w = mini(); return w ~= nil and w:IsShown() end
local function text(part) local w = mini()[part]; return w:IsShown() and C.plain(w.text) or nil end
local function loot(gold) C.fire("CHAT_MSG_MONEY", ("Vous ramassez %d Or"):format(gold)); T.change(gold * 10000) end
local function last(seconds) C.wait(ns.Purse.current().start + seconds - time()) end
local function record() for _, w in ipairs(mini().kids) do if w.kind == "Button" then return w end end end
local function over(w) C.move(1, 1); local b = C.box(w); C.move(b[1] + b[3] / 2, b[2] + b[4] / 2); return tooltip() end
local function middle(w) local b = C.box(w); return b[1] + b[3] / 2, b[2] + b[4] / 2 end
local function click(w) return C.click(middle(w)) end
local function rec() C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(1) end

for _, theme in ipairs({ "forever", "modern" }) do
    world.gear = nil
    login(true, theme)
    -- There after the login, without a farm and without a click
    assert(shown()); same(text("gold"), "0c"); same(text("rate"), nil, "too early"); same(text("free"), "31"); assert(not mini().armor:IsShown() and mini().second:IsShown())
    local b = C.box(mini()); same(b[4], 36); same(b[2], 14); same(b[1] + b[3] / 2, C.box(UIParent)[1] + C.box(UIParent)[3] / 2)

    same(theme == "modern" and mini().kids[1].tint[4] or mini().ground[4], theme == "modern" and .9 or .5, "a little of the game shows through")

    -- The gold as it comes, the rate from 5 minutes on and then every 10 seconds
    loot(2); same(text("gold"), "+2g 00s"); last(299); same(text("rate"), nil); last(300); same(text("rate"), "24g 00s / h")
    last(309); same(text("rate"), "24g 00s / h", "calm"); last(600); same(text("rate"), "12g 00s / h"); loot(1); same(text("gold"), "+3g 00s", "at once")
    -- What has no known reason is in the gold and not in the rate; what is spent lowers the gold alone
    last(1200); same(text("rate"), "9g 00s / h"); T.change(50000); same(text("gold"), "+8g 00s"); T.change(-100000); same(text("gold"), "-2g 00s"); last(1800); same(text("rate"), "6g 00s / h")

    -- The armor and the bags, with their colours; what the game does not tell has no place
    local color = ns.Skin.color
    local function tint(w, name) for i = 1, 3 do same(w.tint[i], color[name][i], name) end end
    world.gear = { [5] = { link(21, "Plastron"), 92, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1); assert(mini().armor:IsShown() and has("92 %%")); tint(mini().armor.left, "fit")
    local wide = C.box(mini())[3]; world.gear[5][2] = 34; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1); tint(mini().armor.left, "tired"); same(over(mini().armor), "Durabilité de l'équipement |   | La plus basse : Plastron, 34 %")
    tint(mini().free, "muted"); world.free = 5; C.wait(1); tint(mini().free, "muted"); world.free = 4; C.wait(1); same(text("free"), "4"); tint(mini().free, "tired"); assert(C.box(mini())[3] < wide, "as wide as what it says")
    world.free = 0; C.wait(1); same(text("free"), "0"); world.free = "hidden"; C.hidden.hidden = true; C.wait(1); same(text("free"), nil); assert(not mini().bag:IsShown() and mini().second:IsShown()); world.gear = {}; C.fire("PLAYER_EQUIPMENT_CHANGED", 5, true); C.wait(1)
    assert(not mini().second:IsShown(), "no line before nothing"); world.free, C.hidden.hidden = nil, nil; C.wait(1); same(text("free"), "31")

    -- Every part after the one before, with the same room at both ends
    world.gear = { [5] = { link(21, "Plastron"), 100, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1)
    local box, x = C.box(mini()), nil
    for _, part in ipairs({ "first", "gold", "rate", "second", "armor", "bag", "free" }) do local at = C.box(mini()[part]); assert(not x or at[1] >= x + 4, part); x = at[1] + at[3]; same(at[2] + at[4] / 2, box[2] + box[4] / 2, part) end
    assert(math.abs(box[1] + box[3] - x - 14) <= 1)

    -- The tooltip: this session and nothing else
    local OLD = T.farm(1, "Tanaris", "world", 5, 1800); MurgoldDB.runs = { OLD }; ns.Run.changed(OLD)
    local HEAD, FOOT = "Ta session | Depuis la connexion = 30 min | Gagné = 8g 00s | Dépensé = 10g 00s | Par heure = 6g 00s |   | ", "Par heure : quêtes, pièces, ventes au vendeur et à l'HV.\nLe temps en ville compte. Pas le courrier ni les échanges."
    same(over(mini().gold), HEAD .. FOOT, "a farm of before the login is not in it")
    local x_, y_ = middle(mini().gold); same(C.move(x_, y_), mini()); loot(1); assert(tooltip():find("Gagné = 9g 00s", 1, true), "with the mouse still there"); C.move(1, 1); loot(1); same(tooltip(), nil, "it does not come back")

    -- The record button: gray, red under the mouse; it starts a farm and the farm bar takes the place at once
    local ring; for _, kid in ipairs(record().kids) do if kid.w == 16 then ring = kid end end
    tint(ring, "caption"); same(over(record()), "Start farm | Note ton farm jusqu'à Stop farm."); tint(ring, "record"); C.move(1, 1); tint(ring, "caption")
    C.move(middle(record())); click(record()); assert(ns.Recorder.current() and not shown() and has("Stop farm") and has("Tanaris")); tint(ring, "caption"); C.wait(60); assert(not shown())
    -- Stop: the result first, then the small bar again
    local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 30000); C.press("Stop farm"); ns.MiniBar.refresh(); assert(not shown(), "the result comes there"); C.wait(1); assert(MurgoldResult:IsShown() and not shown()); C.wait(60); assert(not shown())
    C.press("Fermer"); C.wait(1); assert(shown() and not has("Stop farm"))
    -- The farm of this session in the tooltip, as an estimate, and not in the gold
    local gold = text("gold"); assert(over(mini().gold):find("| 1 farm, estimation = ~3g 00s |", 1, true), tooltip()); same(gold, "0c"); C.move(1, 1)
    -- A farm without loot has no result
    rec(); assert(not shown()); C.press("Stop farm"); C.wait(1); assert(shown())
    -- The result waits for the window to close, the small bar does not
    rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); ns.open("ses"); C.press("Stop farm"); C.wait(1); assert(shown()); C.escape(); C.wait(1); assert(MurgoldResult:IsShown() and not shown()); MurgoldResult:Hide(); C.wait(1); assert(shown())
    same(C.reported[1], nil)
end

-- The question at a dungeon comes to the same place
world.kind, world.name, world.id = "party", "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.now = C.now + 2; C.wait(0)
assert(has("Non merci") and not shown()); C.press("Non merci"); C.wait(1); assert(shown()); world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3)

-- The setting: on for a new player, and only for this bar. A farm has its bar all the same
local NAME = "Afficher la petite barre quand aucun farm n'est en cours"
login(true); same(MurgoldDB.noMini, nil); ns.open("opts"); assert(T.checked(NAME) and shown()); C.press(NAME); same(MurgoldDB.noMini, true); assert(not T.checked(NAME) and not shown(), "at once")
C.wait(60); assert(not shown()); C.escape(); rec(); assert(has("Stop farm") and not shown(), "the farm bar"); C.press("Stop farm"); C.wait(1); assert(not has("Stop farm") and not shown())
login(false); assert(not shown(), "after a /reload"); same(mini(), nil, "never made"); rec(); assert(has("Stop farm")); C.press("Stop farm"); C.wait(1); ns.open("opts"); C.press(NAME); same(MurgoldDB.noMini, nil); assert(shown()); C.escape()

-- Dragged from anywhere, the record button too, without a farm. One place for both bars
local function drag(handle, frame, to) handle.scripts.OnDragStart(handle); frame.moved = to; handle.scripts.OnDragStop(handle) end
local function farmBar() return select(3, C.find("Stop farm")).parent.parent end
local function at(w) local point, _, screen, x, y = w:GetPoint(1); return table.concat({ point, screen, x, y }, " ") end
drag(mini(), mini(), { "LEFT", "LEFT", 40, 7 }); same(table.concat(MurgoldDB.bar, " "), "LEFT LEFT 40 7"); drag(record(), mini(), { "TOP", "TOP", 90, -60 }); same(table.concat(MurgoldDB.bar, " "), "TOP TOP 90 -60"); record().scripts.OnClick(record()); assert(not ns.Recorder.current(), "let go after a drag")
click(record()); assert(ns.Recorder.current(), "the next click"); C.wait(1); C.press("Stop farm"); C.wait(1); assert(shown())
rec(); same(at(farmBar()), "TOP TOP 90 -60"); drag(farmBar(), farmBar(), { "BOTTOM", "BOTTOM", 5, 9 }); C.press("Stop farm"); C.wait(1); same(at(mini()), "BOTTOM BOTTOM 5 9")
drag(mini(), mini(), { "RIGHT", "RIGHT", -3, 1 }); rec(); same(at(farmBar()), "RIGHT RIGHT -3 1", "a farm bar that was there before"); C.press("Stop farm"); C.wait(1)
login(false); same(at(mini()), "RIGHT RIGHT -3 1"); for _, w in ipairs({ mini().armor }) do assert(w.clicks == false, "no hole in it") end
-- Hidden in the middle of a drag, by a macro: it stays where it was let go
mini().scripts.OnDragStart(mini()); mini().moved = { "TOP", "TOP", 1, -2 }; rec(); same(table.concat(MurgoldDB.bar, " "), "TOP TOP 1 -2"); C.press("Stop farm"); C.wait(1)
-- A place that is damaged
MurgoldDB.bar = { "NOWHERE" }; login(false); same(at(mini()), "TOP TOP 0 -14"); same(MurgoldDB.bar, nil)

-- Rich: no silver from 1000g on; the tooltip has it
login(true); loot(999); same(text("gold"), "+999g 00s"); T.change(9999); same(text("gold"), "+999g 99s"); T.change(1); same(text("gold"), "+1000g"); last(3600); same(text("rate"), "999g 00s / h"); loot(500); last(3610); same(text("rate"), "1494g / h"); assert(over(mini().gold):find("Par heure = 1494g %d%ds"), tooltip()); C.move(1, 1)
T.change(-30000000); same(text("gold"), "-1500g")

-- Mail and trades are no income; quests and sales are
local session = ns.Purse.current(); for key in pairs(session.days) do session.days[key] = { earned = { quest = 1, loot = 20, merchant = 300, auction = 4000, mail = 50000, trade = 600000, other = 7000000, gap = 80000000 }, spent = { repair = 9 } } end; same(ns.Purse.income(session), 4321)

-- A /reload goes on with the session, a login starts another one
login(true); loot(3); C.fire("PLAYER_LOGOUT"); login(false); same(text("gold"), "+3g 00s"); world.gear = { [5] = { link(21, "Plastron"), 55, 100 } }; C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(1); assert(has("55 %%"), "without an event")
C.fire("PLAYER_LOGOUT"); C.now = C.now + 4000; T.load(true); ns = T.ns(); C.wait(1); same(text("gold"), "0c")

-- Without the number of the bags the rest is there. When its look fails it stays away, says it once, and the farm has its bar
local bags = C_Container; C_Container = nil; login(true); assert(shown() and text("gold") == "0c" and text("free") == nil); same(C.reported[1], nil); C_Container = bags; C.wait(1); same(text("free"), "31")
login(true); ns.MiniBar.refresh(); MurgoldDB.noMini = true; login(false); MurgoldDB.noMini = nil; local target = ns.Skin.target; ns.Skin.target = function() error("gone") end; C.wait(1); C.wait(1); same(#C.reported, 1); assert(not shown()); ns.Skin.target = target; rec(); assert(has("Stop farm")); C.press("Stop farm"); C.wait(1); same(#C.reported, 1)

print("ok")

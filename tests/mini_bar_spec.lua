-- The small bar of the session: what it shows, when it gives its place to a farm, its setting, its drag. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, world, link = T.C, T.same, T.has, T.tooltip, T.world, T.link
local ns
local function login(real, theme)
    if real then MurgoldDB = { v = 1, theme = theme, miniArmor = true, miniBags = true } end -- with all its parts; the default is looked at below
    C.reported = {}; T.load(real); ns = T.ns(); C.wait(1)
end
local function mini() for _, w in ipairs(UIParent.kids) do if w.free and w.bag then return w end end end
local function shown() local w = mini(); return w ~= nil and w:IsShown() and w.here == true end
local function slot() return mini().points.LEFT.rel end
-- What it tells under the mouse, or nothing: "name = amount | ..."
local function told()
    local tip, list = mini().tip, {}
    if not tip:IsShown() then return end
    local all = C.texts(tip); same(all[1], "Ta session"); assert(all[2]:find("^Par heure : quêtes"))
    for i = 3, #all, 2 do list[#list + 1] = all[i] .. " = " .. all[i + 1] end
    return table.concat(list, " | ")
end
local function overGold() C.move(1, 1); local b = C.box(mini().gold); same(C.move(b[1] + b[3] / 2, b[2] + b[4] / 2), mini()); return told() end
local function band() -- behind the farms in the tooltip: its box, or nothing
    local color, found = ns.Skin.color.farms, nil; for _, w in ipairs(mini().tip.kids) do if w.kind == "Texture" and w.shown and w.color and w.color[1] == color[1] and w.color[2] == color[2] and w.color[4] == 1 then assert(not found); found = C.box(w) end end; return found
end
local function topped() -- the lines in the colour of the panel's edge: the one on top of that band
    local edge, found = ns.Skin.color.frame, {}; for _, w in ipairs(mini().tip.kids) do if w.kind == "Texture" and w.shown and w.color and w.color[1] == edge[1] and w.color[2] == edge[2] then found[#found + 1] = w end end; return found
end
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
    assert(shown()); same(text("gold"), "0c"); same(text("rate"), "— / h", "too early"); same(text("free"), "31"); assert(not mini().armor:IsShown() and mini().second:IsShown())
    local b = C.box(mini()); same(b[4], 39); same(b[2], 15.5); same(b[1] + 205, C.box(UIParent)[1] + C.box(UIParent)[3] / 2, "where the farm bar begins")

    same(theme == "modern" and mini().kids[1].tint[4] or mini().ground[4], theme == "modern" and .9 or .5, "a little of the game shows through")
    if theme == "modern" then same(mini().tip.kids[1].tint[4], .9) else local rock; for _, kid in ipairs(mini().tip.kids) do if tostring(kid.file):find("Rock") then rock = kid end end; same(rock.alpha, .8) end

    local color = ns.Skin.color
    local function tint(w, name) for i = 1, 3 do same(w.tint[i], color[name][i], name) end end
    -- The gold as it comes, the rate from 5 minutes on and then every 10 seconds
    tint(mini().gold, "text"); loot(2); same(text("gold"), "+2g 00s"); tint(mini().gold, "plus"); last(299); same(text("rate"), "— / h"); last(300); same(text("rate"), "24g 00s / h")
    last(309); same(text("rate"), "24g 00s / h", "calm"); last(600); same(text("rate"), "12g 00s / h"); loot(1); same(text("gold"), "+3g 00s", "at once")
    -- What has no known reason is in the gold and not in the rate; what is spent lowers the gold alone
    last(1200); same(text("rate"), "9g 00s / h"); T.change(50000); same(text("gold"), "+8g 00s"); T.change(-100000); same(text("gold"), "-2g 00s"); tint(mini().gold, "down"); last(1800); same(text("rate"), "6g 00s / h")

    -- The armor and the bags, with their colours; what the game does not tell has no place
    world.gear = { [5] = { link(21, "Plastron"), 92, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1); assert(mini().armor:IsShown() and has("92 %%")); tint(mini().armor.left, "fit")
    local wide = C.box(mini())[3]; world.gear[5][2] = 34; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1); tint(mini().armor.left, "tired"); same(over(mini().armor), "Durabilité de l'équipement |   | La plus basse : Plastron, 34 %")
    for free, name in pairs({ [80] = "fit", [56] = "fit", [55] = "worn", [32] = "worn", [31] = "tired", [16] = "tired", [15] = "broken", [0] = "broken" }) do world.free = free; C.wait(0); same(text("free"), tostring(free)); tint(mini().free, name) end
    world.family, world.free = { [3] = 1, [4] = 32 }, 34; C.wait(0); tint(mini().free, "fit"); world.family, world.free = nil, 33; C.wait(0); tint(mini().free, "worn"); world.bags, world.free = {}, 32; C.wait(0); same(text("free"), "32"); tint(mini().free, "muted"); world.bags = { [0] = 16, 16, 16, 16, 16 }; C.wait(0); tint(mini().free, "worn"); world.bags = { [0] = 32 }; C.wait(0); same(text("free"), "32"); tint(mini().free, "fit") -- the sizes alone change
    world.bags, world.family = nil, { [2] = "hidden" }; C.hidden.hidden = true; C.wait(0); tint(mini().free, "muted"); world.bags, world.family = { [0] = 16, "hidden" }, nil; C.wait(0); tint(mini().free, "muted"); C.hidden.hidden = nil
    world.bags, world.free = nil, 4; C.wait(0); assert(C.box(mini())[3] < wide, "as wide as what it says")
    world.free = 0; C.wait(1); same(text("free"), "0"); world.free = "hidden"; C.hidden.hidden = true; C.wait(1); same(text("free"), nil); assert(not mini().bag:IsShown() and mini().second:IsShown()); world.gear = {}; C.fire("PLAYER_EQUIPMENT_CHANGED", 5, true); C.wait(1)
    assert(not mini().second:IsShown(), "no line before nothing"); world.free, C.hidden.hidden = nil, nil; C.wait(1); same(text("free"), "31")

    -- Every part after the one before, with the same room at both ends
    world.gear = { [5] = { link(21, "Plastron"), 100, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1)
    local box, x = C.box(mini()), nil
    for _, part in ipairs({ "first", "gold", "rate", "second", "armor", "bag", "free" }) do local at = C.box(mini()[part]); assert(not x or at[1] >= x + 4, part); x = at[1] + at[3]; same(at[2] + at[4] / 2, box[2] + box[4] / 2, part) end
    assert(math.abs(box[1] + box[3] - x - 14) <= 1)

    -- The tooltip: this session and nothing else
    local OLD = T.farm(1, "Tanaris", "world", 5, 1800); MurgoldDB.runs = { OLD }; ns.Run.changed(OLD)
    same(overGold(), "Depuis la connexion = 30 min | Gagné = 8g 00s | Dépensé = 10g 00s | Résultat = -2g 00s | Par heure = 6g 00s", "a farm of before the login is not in it"); same(tooltip(), nil); same(band(), nil); same(#topped(), 0, "no farm, no line")
    -- As wide as the bar and just below it; above when there is no room; its last text wraps inside
    local bar, tip = C.box(mini()), C.box(mini().tip); same(tip[1], bar[1]); same(tip[3], bar[3]); same(tip[2], bar[2] + bar[4] + 4)
    MurgoldDB.bar = { "BOTTOM", "BOTTOM", 0, 5 }; local kept = slot().points; slot().points = { BOTTOM = { rel = UIParent, to = "BOTTOM", x = 0, y = 5 } }; overGold(); bar, tip = C.box(mini()), C.box(mini().tip); same(tip[2] + tip[4], bar[2] - 4, "above"); slot().points, MurgoldDB.bar = kept, nil
    overGold(); loot(1); assert(told():find("Gagné = 9g 00s | Dépensé = 10g 00s | Résultat = -1g 00s", 1, true), "with the mouse still there"); world.free = 3; C.wait(1); same(C.box(mini().tip)[3], C.box(mini())[3], "it follows"); world.free = nil; C.move(1, 1); same(told(), nil); loot(1); same(told(), nil, "it does not come back")

    -- The record button: gray, red under the mouse; it starts a farm and the farm bar takes the place at once
    local ring; for _, kid in ipairs(record().kids) do if kid.w == 16 then ring = kid end end
    tint(ring, "caption"); same(over(record()), "Démarrer | Note ton farm jusqu'à Stop farm."); tint(ring, "record"); C.move(1, 1); tint(ring, "caption")
    C.move(middle(record())); click(record()); assert(ns.Recorder.current() and not shown() and has("Stop") and has("Tanaris")); tint(ring, "record"); C.wait(60); assert(not shown()); tint(ring, "caption")
    -- It fades out under the farm bar, that fades in at the same place, as high, with the red dot where the button was
    C.press("Stop"); C.wait(1); assert(shown()); C.wait(5); local before, button = C.box(mini()), { middle(record()) }; click(record()); assert(mini():IsShown() and not shown() and mini().departure:IsPlaying() and not mini().arrival:IsPlaying())
    local farm = select(3, C.find("Stop")).parent.parent; local after, light = C.box(farm), { middle(farm.light.mark) }; assert(farm.arrival:IsPlaying()); same(after[1], before[1]); same(after[4], 42); same(after[2] + 1.5, before[2], "as much above as below"); same(light[1], button[1]); same(light[2], button[2])
    C.wait(.3); assert(not mini():IsShown(), "gone"); C.wait(60)
    -- Stop: the result first, then the small bar again
    local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 30000); C.press("Stop"); ns.MiniBar.refresh(); assert(not shown(), "the result comes there"); C.wait(1); assert(MurgoldResult:IsShown() and not shown()); C.wait(60); assert(not shown())
    local result = C.box(MurgoldResult); same(result[1], C.box(slot())[1]); same(result[2], C.box(slot())[2]); assert(MurgoldResult.arrival:IsPlaying()); C.press("Fermer"); C.wait(1); assert(shown() and not has("Stop.*") and mini().arrival:IsPlaying())
    -- The farm of this session in the tooltip, as an estimate, and not in the gold
    local gold = text("gold"); assert(overGold():find(" | 1 farm = ~3g 00s | Dernier farm = ~3g 00s$"), told()); same(gold, "0c"); C.move(1, 1)
    -- And the latest one alone, at the price that farms are compared at. A band is behind both, and behind nothing else
    local sold = T.farm(2, "Tanaris", "world", 0, 600, { items = { { link = link(10, "Bâton"), vendor = 5000, ah = 20000 } }, ev = { 1, 1, 1, 1 } }); sold.stop = time(); sold.clock = { 0, sold.stop - 600 }; MurgoldDB.runs[#MurgoldDB.runs + 1] = sold; ns.Run.changed(sold)
    assert(overGold():find(" | 2 farms = ~4g 90s | Dernier farm = ~1g 90s$"), told())
    local ground, inside, panel = band(), {}, C.box(mini().tip); same(ground[1] - panel[1], 1, "up to the line around the panel"); same(panel[1] + panel[3] - ground[1] - ground[3], 1)
    same(#topped(), 1); local b = C.box(topped()[1]); same(("%d %d %d %d"):format(b[1] - ground[1], b[2] - ground[2], b[3] - ground[3], b[4]), "0 0 0 1", "on its top edge")
    local farms, round = ns.Skin.color.farms, 0; for _, w in ipairs(mini().tip.kids) do -- over the stone of Forever, under the round line of Murgold
        if w.kind == "Texture" and w.color and w.color[1] == farms[1] and w.color[2] == farms[2] then same(w.layer .. w.sub, "BACKGROUND2") elseif tostring(w.file):find("LedgerFlatEdge") then round = round + 1; same(w.layer .. w.sub, "BACKGROUND3") end
    end; same(round, ns.Skin.theme == "forever" and 0 or 1)
    for _, w in ipairs(mini().tip.kids) do if w.kind == "FontString" and w.shown then local b = C.box(w); if b[2] >= ground[2] + 2 and b[2] + b[4] <= ground[2] + ground[4] - 2 then inside[#inside + 1] = C.plain(w.text) else assert(b[2] + b[4] <= ground[2] - 2 or b[2] >= ground[2] + ground[4] + 2, w.text .. ": at the edge of the band") end end end
    same(table.concat(inside, "|"), "2 farms|~4g 90s|Dernier farm|~1g 90s"); same(panel[2] + panel[4] - ground[2] - ground[4], 1, "down to the foot")
    -- It is solid, and its words are lighter than the ones above
    for _, one in ipairs({ { "2 farms", "tip" }, { "Dernier farm", "tip" }, { "Par heure", "muted" }, { "Gagné", "muted" } }) do tint(select(3, C.find(one[1], 1, mini().tip)), one[2]) end
    -- A thin line between the title and the rows, as wide as they are
    do
        local color, found = ns.Skin.color.line, nil; for _, w in ipairs(mini().tip.kids) do if w.kind == "Texture" and w.shown and w.h == 1 and w.color and w.color[1] == color[1] and w.color[2] == color[2] then assert(not found); found = C.box(w) end end
        local title, first = C.box(select(3, C.find("Ta session", 1, mini().tip))), C.box(select(3, C.find("Depuis la connexion", 1, mini().tip))); assert(found[2] >= title[2] + title[4] + 4 and found[2] + 1 + 4 <= first[2], "free of both"); same(found[1], first[1]); same(found[3], panel[3] - 24)
    end
    -- The note about the gold per hour is right below that line, over the farms
    local hourly, note = C.box(select(3, C.find("Par heure", 1, mini().tip))), C.box(select(3, C.find("Par heure : quêtes.*", 1, mini().tip))); local under = note[2] - hourly[2] - hourly[4]; assert(under >= 0 and under < 8, under); assert(note[2] + note[4] + 8 <= ground[2], "free of the band"); C.move(1, 1)
    table.remove(MurgoldDB.runs); ns.Run.changed(sold)
    -- A farm without loot has no result
    rec(); assert(not shown()); C.press("Stop"); C.wait(1); assert(shown())
    -- The result waits for the window to close, the small bar does not
    rec(); run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); ns.open("ses"); C.press("Stop"); C.wait(1); assert(shown()); C.escape(); C.wait(1); assert(MurgoldResult:IsShown() and not shown()); MurgoldResult:Hide(); C.wait(1); assert(shown())
    same(C.reported[1], nil)
end

-- The question at a dungeon comes to the same place
world.kind, world.name, world.id = "party", "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.now = C.now + 2; C.wait(0)
assert(has("Non merci") and not shown()); C.wait(1); C.press("Non merci"); C.wait(1); assert(shown()); world.kind = "none"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3)

-- The setting: on for a new player, and only for this bar. A farm has its bar all the same
local NAME = "Afficher le widget quand aucun farm n'est en cours"
login(true); same(MurgoldDB.noMini, nil); ns.open("opts"); assert(T.checked(NAME) and shown()); C.press(NAME); same(MurgoldDB.noMini, true); assert(not T.checked(NAME) and not shown(), "at once")
C.wait(60); assert(not shown()); C.escape(); rec(); assert(has("Stop") and not shown(), "the farm bar"); C.press("Stop"); C.wait(1); assert(not has("Stop.*") and not shown())
login(false); assert(not shown(), "after a /reload"); same(mini(), nil, "never made"); rec(); assert(has("Stop")); C.press("Stop"); C.wait(1); ns.open("opts"); C.press(NAME); same(MurgoldDB.noMini, nil); assert(shown()); C.escape()

-- Its armor and its bags: each one can go, at once; the farm bar keeps its armor. Without effect, and gray, while the bar is hidden
world.gear = { [5] = { link(21, "Plastron"), 80, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1)
local ARMOR, BAGS = "Y afficher l'armure", "Y afficher la place dans les sacs"
ns.open("opts"); assert(T.checked(ARMOR) and T.checked(BAGS) and mini().armor:IsShown()); C.press(ARMOR); same(MurgoldDB.miniArmor, nil); assert(not T.checked(ARMOR) and not mini().armor:IsShown() and text("free") == "31")
C.press(BAGS); same(MurgoldDB.miniBags, nil); assert(text("free") == nil and not mini().bag:IsShown() and not mini().second:IsShown() and shown()); C.escape(); same(overGold():match("^Depuis la connexion"), "Depuis la connexion"); same(C.box(mini().tip)[3], C.box(mini())[3]); assert(C.box(mini())[3] >= 226, "the rows need this"); C.move(1, 1)
world.gear[5][2] = 70; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1); assert(not mini().armor:IsShown(), "nor with new damage"); rec(); assert(has("70 %%"), "the farm bar"); C.press("Stop"); C.wait(1); login(false); assert(shown() and not mini().armor:IsShown() and text("free") == nil)
ns.open("opts"); C.press(NAME); assert(not shown() and not T.card(ARMOR).mouse and not T.card(BAGS).mouse); C.press(NAME); assert(shown() and T.card(ARMOR).mouse); C.press(ARMOR); C.press(BAGS); same(MurgoldDB.miniArmor, true); same(MurgoldDB.miniBags, true); assert(mini().armor:IsShown() and text("free") == "31"); C.escape(); world.gear = nil

-- Shorter numbers make it narrower, but not under the mouse, while its window is read. Longer ones always have their room
for _, theme in ipairs({ "forever", "modern" }) do
    login(true, theme); local mine = ns.Purse.current()
    local function set(earned, spent)
        mine.start, mine.days = time() - 3600, { [20261229] = { earned = { loot = earned }, spent = { repair = spent } } }; ns.Purse.booked = ns.Purse.booked + 1; C.wait(.1)
        local wide, tip = C.box(mini())[3], mini().tip; if tip:IsShown() then same(C.box(tip)[3], wide) end; return wide
    end
    local long = set(123400, 0); same(text("gold"), "+12g 34s"); local short = set(0, 69); same(text("gold"), "-69c"); assert(short < long - 20, short)
    set(123400, 0); overGold(); same(set(0, 69), long); same(text("gold"), "-69c"); assert(set(9999500, 0) > long); local wide = set(9999500, 0); same(set(0, 69), wide)
    C.move(1, 1); set(0, 70); same(C.box(mini())[3], short, "after the mouse left")
end

-- A new player: the gold and its rate alone, the two boxes empty. Never narrower than what it tells; what is left of that room is at its end, so the rate is as near to the gold as with the other parts
MurgoldDB = nil; login(false); world.gear = { [5] = { link(21, "Plastron"), 80, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1); assert(shown() and not mini().armor:IsShown() and not mini().bag:IsShown() and not mini().second:IsShown()); same(text("free"), nil); same(text("gold") .. text("rate"), "0c— / h")
local function between() local a, b = C.box(mini().gold), C.box(mini().rate); return b[1] - a[1] - a[3] end
local near = between(); assert(near >= 14 and near < 15, near); same(C.box(mini())[3], 226); overGold(); same(C.box(mini().tip)[3], 226); C.move(1, 1)
ns.open("opts"); assert(not T.checked(ARMOR) and not T.checked(BAGS)); C.press(ARMOR); same(MurgoldDB.miniArmor, true); assert(mini().armor:IsShown() and has("80 %%")); C.press(BAGS); same(MurgoldDB.miniBags, true); same(text("free"), "31"); assert(C.box(mini())[3] > 226); same(between(), near); C.escape(); world.gear = nil

-- The rate stays calm: new gold is in the balance at once, in the rate at the next step of 10 seconds
do
    local mine = ns.Purse.current(); mine.start, mine.days = time() - 602, { [20261229] = { earned = {}, spent = {} } }; ns.Purse.booked = ns.Purse.booked + 1; C.wait(.1); same(text("rate"), "0c / h")
    mine.days[20261229].earned.loot = 100000; ns.Purse.booked = ns.Purse.booked + 1; C.wait(.1); assert(text("gold"):find("10g")); same(text("rate"), "0c / h"); C.wait(10); assert(text("rate") ~= "0c / h")
end

-- The bags are not read when they are not on the widget
do
    local on, real, reads = MurgoldDB.miniBags, C_Container, 0
    C_Container = setmetatable({}, { __index = function(_, name) reads = reads + 1; return real[name] end })
    MurgoldDB.miniBags = nil; C.wait(1); same(reads, 0); same(text("free"), nil); MurgoldDB.miniBags = true; C.wait(1); assert(reads > 0 and text("free"))
    C_Container, MurgoldDB.miniBags = real, on; C.wait(.1)
end

-- Dragged from anywhere, the record button too, without a farm. One place for both bars
local function drag(handle, to) handle.scripts.OnDragStart(handle); slot().moved = to; handle.scripts.OnDragStop(handle) end
local function farmBar() return select(3, C.find("Stop")).parent.parent end
local function at(w) local own = w.points.LEFT or w.points.TOPLEFT; same(own.x .. own.y, "00"); local point, _, screen, x, y = own.rel:GetPoint(1); return table.concat({ point, screen, x, y }, " ") end
drag(mini(), { "LEFT", "LEFT", 40, 7 }); same(table.concat(MurgoldDB.bar, " "), "LEFT LEFT 40 7"); drag(record(), { "TOP", "TOP", 90, -60 }); same(table.concat(MurgoldDB.bar, " "), "TOP TOP 90 -60"); record().scripts.OnClick(record()); assert(not ns.Recorder.current(), "let go after a drag")
click(record()); assert(ns.Recorder.current(), "the next click"); C.wait(1); C.press("Stop"); C.wait(1); assert(shown())
rec(); same(at(farmBar()), "TOP TOP 90 -60"); drag(farmBar(), { "BOTTOM", "BOTTOM", 5, 9 }); C.press("Stop"); C.wait(1); same(at(mini()), "BOTTOM BOTTOM 5 9")
drag(mini().armor, { "RIGHT", "RIGHT", -3, 1 }); rec(); same(at(farmBar()), "RIGHT RIGHT -3 1", "a farm bar that was there before"); C.press("Stop"); C.wait(1)
login(false); same(at(mini()), "RIGHT RIGHT -3 1");
-- Up to the right edge of the screen: its own width counts there, and that of the farm bar during a farm
same(slot().clamp[2], mini().w - 410); rec(); assert(farmBar().w < 410); same(slot().clamp[2], farmBar().w - 410); C.press("Stop"); C.wait(1); same(slot().clamp[2], mini().w - 410); assert(slot().mouse == false, "nothing invisible takes the mouse")
-- Back before it has faded out: it stays, with its own room at the edge
C.wait(5); ns.Recorder.start(); ns.MiniBar.refresh(); assert(not shown() and mini():IsShown()); same(slot().clamp[2], farmBar().w - 410); ns.Recorder.stop(); ns.Bar.refresh(); ns.MiniBar.refresh(); assert(shown()); same(slot().clamp[2], mini().w - 410); C.wait(.3); assert(shown(), "the fade does not hide it")
-- A farm stopped without its bar, before the next look of that bar: never two at the same place
local function big() for _, w in ipairs(UIParent.kids) do if w.farms and w.place then return w end end end
rec(); assert(big():IsShown()); ns.Recorder.stop(); ns.MiniBar.refresh(); assert(shown() and not big():IsShown())
rec(); local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); local farmBar_ = big(); ns.Recorder.stop(); for _, ticker in ipairs(C.tickers) do if ticker.every == .1 then ticker.fn() end end; assert(MurgoldResult:IsShown() and not farmBar_:IsShown() and not shown()); MurgoldResult:Hide(); C.wait(1); assert(shown())
-- The interface hidden during the fade: it does not stay
C.wait(5); ns.Recorder.start(); ns.MiniBar.refresh(); mini().departure:Stop(); C.wait(.1); assert(not mini():IsShown()); C.wait(5); C.press("Stop"); C.wait(1); assert(shown() and mini().tip.clamped)
-- A farm that starts while the interface is hidden: the widget is not over its bar when the interface is back
do
    local parent, seen = mini(), true; local visible = parent.IsVisible; parent.IsVisible = function(self) return seen and visible(self) end
    C.wait(5); seen = false; ns.Recorder.start(); ns.MiniBar.refresh(); assert(parent.departure:IsPlaying()); ns.MiniBar.refresh(); assert(not parent:IsShown()); parent.IsVisible, seen = nil, true; C.wait(5); C.press("Stop"); C.wait(1)
    C.wait(5); ns.Recorder.start(); ns.MiniBar.refresh(); ns.MiniBar.refresh(); assert(parent:IsShown() and parent.departure:IsPlaying(), "it fades to the end"); C.wait(1); assert(not parent:IsShown())
    C.wait(5); C.press("Stop"); C.wait(1); assert(shown())
end
-- Hidden in the middle of a drag, by a macro: it stays where it was let go
mini().scripts.OnDragStart(mini()); slot().moved = { "TOP", "TOP", 1, -2 }; rec(); C.wait(1); same(table.concat(MurgoldDB.bar, " "), "TOP TOP 1 -2"); C.press("Stop"); C.wait(1)
-- The same while the farm bar is made for the first time: nothing puts it back
login(true); mini().scripts.OnDragStart(mini()); local held = slot(); held.ClearAllPoints = function() error("put back in the middle of a drag") end; held.moved = { "TOP", "TOP", 3, -4 }; rec(); C.wait(1); held.ClearAllPoints = nil
same(at(farmBar()), "TOP TOP 3 -4"); same(table.concat(MurgoldDB.bar, " "), "TOP TOP 3 -4"); C.press("Stop"); C.wait(1)
-- A place that is damaged
MurgoldDB.bar = { "NOWHERE" }; login(false); same(at(mini()), "TOP TOP 0 -14"); same(MurgoldDB.bar, nil)

-- Rich: no silver from 1000g on; the tooltip has it
login(true); loot(999); same(text("gold"), "+999g 00s"); T.change(9999); same(text("gold"), "+999g 99s"); T.change(1); same(text("gold"), "+1000g"); last(3600); same(text("rate"), "999g 00s / h"); loot(500); last(3610); same(text("rate"), "1494g / h"); assert(overGold():find("Par heure = 1494g %d%ds"), told()); same(C.box(mini().tip)[3], C.box(mini())[3]); C.move(1, 1)
T.change(-30000000); same(text("gold"), "-1500g")

-- Mail and trades are no income; quests and sales are
local session = ns.Purse.current(); for key in pairs(session.days) do session.days[key] = { earned = { quest = 1, loot = 20, merchant = 300, auction = 4000, mail = 50000, trade = 600000, other = 7000000, gap = 80000000 }, spent = { repair = 9 } } end; same(ns.Purse.income(session), 4321)

-- A /reload goes on with the session, a login starts another one
login(true); loot(3); C.fire("PLAYER_LOGOUT"); login(false); same(text("gold"), "+3g 00s"); world.gear = { [5] = { link(21, "Plastron"), 55, 100 } }; C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(1); assert(has("55 %%"), "without an event")
C.fire("PLAYER_LOGOUT"); C.now = C.now + 4000; T.load(true); ns = T.ns(); C.wait(1); same(text("gold"), "0c")

-- Without the number of the bags the rest is there. When its look fails it stays away, says it once, and the farm has its bar
local bags = C_Container; C_Container = nil; login(true); assert(shown() and text("gold") == "0c" and text("free") == nil); same(C.reported[1], nil); C_Container = bags; C.wait(1); same(text("free"), "31")
C.expects = true; login(true); ns.MiniBar.refresh(); MurgoldDB.noMini = true; login(false); MurgoldDB.noMini = nil; local target = ns.Skin.target; ns.Skin.target = function() error("gone") end; C.wait(1); C.wait(1); same(#C.reported, 1); assert(not shown()); ns.Skin.target = target; rec(); assert(has("Stop")); C.press("Stop"); C.wait(1); same(#C.reported, 1); C.expects = nil

-- Beside a result under 1g with copper, what was earned and spent shows its copper
login(true); do
    local mine = ns.Purse.current()
    for _, one in ipairs({ { 20056, "Gagné = 2g 00s 00c | Dépensé = 2g 00s 56c | Résultat = -56c" }, { 20100, "Gagné = 2g 00s | Dépensé = 2g 01s | Résultat = -1s" } }) do
        mine.days = { [20261229] = { earned = { loot = 20000 }, spent = { repair = one[1] } } }; ns.Purse.booked = ns.Purse.booked + 1; C.wait(1)
        assert(overGold():find(one[2], 1, true), told()); C.move(1, 1)
    end
end

-- The dungeons left this hour, below a thin line between the session and the farms; nothing without one
login(true); do
    local function lines() local n, last = 0, nil; C.each(function(w) if w.kind == "Texture" and w.h == 1 and w:IsVisible() and w.color and w.color[1] == ns.Skin.color.line[1] and C.box(w)[3] == C.box(mini().tip)[3] - 24 then n, last = n + 1, C.box(w)[2] end end, mini().tip); return n, last end
    local function tint(words) local _, _, w = C.find(words, 1, mini().tip); return table.concat(w.tint, " ", 1, 3) end
    local function is(name) return table.concat(ns.Skin.color[name], " ", 1, 3) end
    assert(not overGold():find("onjon")); same(lines(), 1, "the one below the title")
    T.entered(1); C.move(1, 1); assert(overGold():find("| Donjons restants cette heure = 4$"), told()); same(tint("4"), is("text")); same(tint("Donjons restants cette heure"), is("muted"))
    local n, split = lines(); same(n, 2); local _, note = C.find("Par heure : quêtes.*", 1, mini().tip); local _, row = C.find("4", 1, mini().tip); assert(note < split and split < row)
    T.entered(5); C.move(1, 1); C.move(middle(mini().gold)); same(tint("dans ~12 min"), is("down")); same(tint("Prochain donjon"), is("down")); assert(has(".*à partir de ta sortie.*", mini().tip) and not has("WoW ne donne pas ce nombre.*", mini().tip)); T.entered(1); C.move(1, 1); overGold()
    rec(); ns.Run.add(ns.Recorder.current(), 1, ns.Run.source(ns.Recorder.current(), 8127), 0, 5000); rec(); ns.Result.hide(); C.wait(5); T.entered(3); assert(overGold():find("| Donjons restants cette heure = 2 | 1 farm.*| Dernier farm = "), told())
    local b = band(); local _, y = C.find("2", 1, mini().tip); assert(b[2] > y + 14, "above the band of the farms"); C.move(1, 1)
end
-- A guess: the sign and the number in light orange, and why in the same panel, as nobody can point at it
for _, theme in ipairs({ "forever", "modern" }) do
    login(true, theme); local function over() C.move(1, 1); C.move(middle(mini().gold)) end; local tip = mini().tip; local doubt = table.concat(ns.Skin.color.few, " ", 1, 3)
    for count, words in pairs({ [1] = "4", [5] = "dans ~12 min" }) do
        T.entered(count, nil, true); over(); local _, y, w = C.find(words, 1, tip); same(table.concat(w.tint, " ", 1, 3), doubt)
        local sign, signs = nil, 0; C.each(function(one) if one.kind == "Texture" and one:IsVisible() and one.coord and one.coord[3] == .5 then sign, signs = C.box(one), signs + 1 end end, tip); same(signs, 1); local b, whole = C.box(w), C.box(tip)
        assert(sign[1] + sign[3] <= b[1] and math.abs(sign[2] + sign[4] / 2 + ns.Skin.art.sign - y) < 1 and math.abs(b[1] + b[3] - whole[1] - whole[3] + 12) < .01, "before the number, at the right edge")
        local _, name = C.find(count == 1 and "Donjons restants" or "Prochain donjon", 1, tip); assert(math.abs(name - y) < 1.5, "one line"); local _, _, why = C.find(count == 1 and "WoW ne donne pas ce nombre.*" or ".*a manqué des donjons.*", 1, tip); local w_ = C.box(why); assert(w_[2] > y and w_[2] + w_[4] <= whole[2] + whole[4], "below it, inside")
    end
    T.entered(1); over(); assert(not has("WoW ne donne pas .*", tip)); C.move(1, 1)
end

print("ok")

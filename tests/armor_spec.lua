-- The armor on the farm bar: the most worn item, its colour, its tooltip and its place. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, world, link = T.C, T.same, T.has, T.tooltip, T.world, T.link
local ns
local function login(theme) MurgoldDB = { v = 1, theme = theme }; T.load(true); ns = T.ns(); C.wait(5) end
local function rec() SlashCmdList.MURGOLD("rec"); C.wait(1); C.wait(.3) end -- the small bar has faded out
local function wear(gear) world.gear = gear; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(1) end
-- The percent on the bar, the name of its colour and the icon, or nothing.
local function shown()
    local x, y, text = C.find("%d+ %%")
    if not x then return end
    local tint; for _, name in ipairs({ "fit", "worn", "tired", "broken" }) do if text.tint[1] == ns.Skin.color[name][1] and text.tint[2] == ns.Skin.color[name][2] then tint = name end end
    local icon = text.parent.icon; same(icon.tint[1], text.tint[1]); same(icon.tint[2], text.tint[2]); same(icon.coord[1], .75); same(icon.coord[3], .25)
    return text.text, tint, x, y, text
end
local function is(percent, tint) local a, b = shown(); same(a, percent); same(b, tint, percent) end

login("forever"); rec(); assert(has("Farm 1")); same(shown(), nil, "nothing worn")

-- Every limit of the colours; the most worn item counts, not the average
for left, tint in pairs({ [100] = "fit", [70] = "fit", [69] = "worn", [40] = "worn", [39] = "tired", [20] = "tired", [19] = "broken", [0] = "broken" }) do
    wear({ [1] = { link(20, "Casque"), 100, 100 }, [5] = { link(21, "Plastron"), left, 100 }, [16] = { link(22, "Hache"), 100, 100 } }); is(left .. " %", tint)
end
wear({ [5] = { link(21, "Plastron"), 29, 100 } }); is("29 %", "tired"); wear({ [5] = { link(21, "Plastron"), 139, 200 } }); is("69 %", "worn") -- 69.5: never rounded up to a better colour

-- A repair, an item taken off, items that cannot break, answers the game hides
wear({ [5] = { link(21, "Plastron"), 10, 100 }, [7] = { link(23, "Jambières"), 50, 100 } }); is("10 %", "broken")
world.gear[5] = nil; C.fire("PLAYER_EQUIPMENT_CHANGED", 5, true); C.wait(1); is("50 %", "worn"); wear({ [7] = { link(23, "Jambières"), 100, 100 } }); is("100 %", "fit")
wear({ [2] = { link(24, "Collier") }, [11] = { link(25, "Anneau"), 0, 0 } }); same(shown(), nil, "cannot break"); assert(not has(".* %%"))
issecretvalue = function(v) return v == "hidden" end; wear({ [5] = { "hidden", "hidden", "hidden" } }); same(shown(), nil); wear({ [5] = { "hidden", 30, 100 } }); is("30 %", "tired")

-- Its tooltip, that follows the item under the mouse; the gold per hour keeps its own
local function over() local _, _, x, y = shown(); C.move(1, 1); C.move(x, y); return tooltip() end
same(over(), "Durabilité de l'équipement |   | La plus basse : 30 %", "no name"); wear({ [5] = { link(21, "Plastron"), 25, 100 } }); same(tooltip(), "Durabilité de l'équipement |   | La plus basse : Plastron, 25 %", "the mouse did not move")
wear({}); same(tooltip(), nil, "hidden under the mouse"); wear({ [5] = { link(21, "Plastron"), 24, 100 } }); same(shown(), "24 %")
over(); wear({ [7] = { link(23, "Jambières"), 24, 100 } }); same(tooltip(), "Durabilité de l'équipement |   | La plus basse : Jambières, 24 %", "another item, as worn")
C.move(1, 1); world.gear = {}; C.fire("PLAYER_EQUIPMENT_CHANGED", 7, true); assert(over():find("Jambières, 24 %%$"), "taken off, and the bar not drawn again yet"); C.wait(1); same(tooltip(), nil)
C.move(1, 1); wear({ [5] = { link(21, "Plastron"), 23, 100 } }); same(tooltip(), nil, "it does not come back"); local _, _, _, _, text = shown(); local armor = text.parent; local slot = armor.parent.points.TOPLEFT.rel; assert(armor.mouse); armor.scripts.OnDragStart(armor); slot.moved = { "LEFT", "LEFT", 12, 3 }; armor.scripts.OnDragStop(armor); same(table.concat(MurgoldDB.bar, " "), "LEFT LEFT 12 3", "the bar is dragged from here too")
local at = T.at("Farm 1"); C.move(at[1] + 3, at[2] + 3); assert(tooltip():find("^Or par heure")); wear({ [5] = { link(21, "Plastron"), 22, 100 } }); assert(tooltip():find("^Or par heure")); C.move(1, 1)

-- The wear does not hurry the gold per hour: it still changes only every 10 seconds
local asked, farming = 0, ns.Sessions.farming; ns.Sessions.farming = function(...) asked = asked + 1; return farming(...) end
for left = 90, 81, -1 do world.gear = { [5] = { link(21, "Plastron"), left, 100 } }; C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(.5) end; assert(asked <= 1, asked); is("81 %", "fit"); ns.Sessions.farming = farming

-- An error in the gold per hour does not take the armor away
C.expects = true; ns.Sessions.farming = function() error("gone") end; pcall(C.wait, 10); wear = function(gear) world.gear = gear; C.fire("UPDATE_INVENTORY_DURABILITY"); pcall(C.wait, 1) end; C.expects = nil
wear({ [5] = { link(21, "Plastron"), 35, 100 } }); is("35 %", "tired"); ns.Sessions.farming = farming

-- An error in the armor takes nothing else away: the gold per hour, the offer, Stop farm.
local art, kinds = ns.Skin.glyph, 0; ns.Skin.glyph = function(texture, name, ...) if name == "armor" then error("gone") end return art(texture, name, ...) end
C.expects = true; wear({ [5] = { link(21, "Plastron"), 30, 100 } }); ns.Recorder.current().offer = "Le dernier boss est mort."; pcall(C.wait, 10); C.wait(1); assert(has(".*/ h") and has("Continuer") and has("Le dernier boss est mort%.")); ns.Skin.glyph = art; C.expects = nil
ns.Sessions.farming = function(...) kinds = kinds + 1; return farming(...) end
for _ = 1, 20 do pcall(C.wait, .5) end; assert(kinds <= 2, kinds); ns.Sessions.farming = farming; C.press("Stop"); same(ns.Recorder.current(), nil); rec()

-- After the farm the next one starts with what is worn then
C.wait(1); rec(); world.gear = { [5] = { link(21, "Plastron"), 100, 100 } }; C.wait(5); rec(); is("100 %", "fit"); rec()

-- The line never runs into the gold per hour, in both themes and with many farms
for _, theme in ipairs({ "forever", "modern" }) do for _, session in ipairs({ false, true }) do
    world.gear = { [5] = { link(21, "Plastron"), 100, 100 } }; login(theme); MurgoldDB.barSession = session or nil; rec()
    -- Stop and the button of the graph are in the middle of the height of the bar
    local stop = select(3, C.find("Stop")).parent; local bar, one, more = C.box(stop.parent), C.box(stop), C.box(stop.parent.more); same(one[4], theme == "forever" and 32 or 28, theme); same(more[4], theme == "forever" and 32 or 22); same(one[1] - more[1] - more[3], theme == "forever" and 3 or 8)
    for _, b in ipairs({ one, more }) do same(b[2] - bar[2], (bar[4] - b[4]) / 2, theme) end
    local rate = ns.Run.rate
    for _, case in ipairs({ { 1, false }, { 12, 292300 }, { 12, 1292300 }, { 128, 12923000 } }) do
        ns.Sessions.farming = function() return case[1], 1, 1 end; ns.Run.rate = function() return case[2] end; C.wait(10)
        local _, _, _, _, percent = shown(); local farms, gold, armor = select(3, C.find(session and "%d+ farms?" or "Farm %d+")), select(3, C.find(".*/ h")), percent.parent
        local a, b, c = C.box(farms), C.box(armor), C.box(gold)
        same(b[1], a[1] + a[3] + 12); assert(b[1] + b[3] + 10 <= c[1] + .01, theme .. " " .. case[1] .. " " .. tostring(case[2])); assert(C.box(percent)[1] + C.box(percent)[3] <= b[1] + b[3] + .01)
    end
    ns.Run.rate = rate; rec()
end end
-- It cannot be made: the farm bar goes on without it
C.expects = true; world.gear = nil; login(); local make = ns.Armor.new; ns.Armor.new = function() error("gone") end; pcall(rec); C.wait(400); C.wait(.3); assert(has(".*/ h") and not has("— / h") and has("Stop")); ns.Armor.new = make; C.press("Stop"); same(ns.Recorder.current(), nil); C.expects = nil

print("ok")

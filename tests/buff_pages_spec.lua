-- The buffs of a farm on its page, and on the page of a dungeon what they changed, in both looks. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm = T.C, T.same, T.has, T.farm
local broken, unknown = false, {}
C_Spell = { GetSpellInfo = function(id)
    if broken then error("no spell") end
    if not unknown[id] then return { name = "Aura " .. id, iconID = 135000 + id } end
end }

local ns
-- The pictures of spells that are on the screen, from left to right and from the top.
local function areas()
    local list = {}
    C.each(function(w) if w.show and w.link and tostring(w.link):find("^spell:") then list[#list + 1] = w end end, MurgoldWindow)
    table.sort(list, function(a, b) local one, two = C.box(a), C.box(b); if one[2] ~= two[2] then return one[2] < two[2] end return one[1] < two[1] end)
    return list
end
local function ids() local list = {}; for i, w in ipairs(areas()) do list[i] = w.link:match("%d+") end return table.concat(list, " ") end
local function pictured(file) local found; C.each(function(w) if w.file == file then found = true end end, MurgoldWindow) return found end
local function hover(area) local box = C.box(area); C.move(box[1] + 5, box[2] + 5); local text = T.tooltip(); C.move(1, 1); return text end
local function color(text, name)
    local label = select(3, C.find(text, 1, MurgoldWindow))
    for i = 1, 3 do same(label.tint[i], ns.Skin.color[name][i], text .. " in " .. name) end
end
local function money(copper) return C.plain(ns.Prices.money(copper)) end

local made = 0
local function ran(seconds, buffs, more)
    made = made + 1
    local list
    if buffs then
        list = {}
        for i, one in ipairs(buffs) do list[i] = type(one) == "table" and { id = one[1], t = one[2] } or { id = one, t = seconds } end
    end
    local all = { ev = { 60, 1, 0, 36000 }, party = { seconds }, buffs = list }
    for key, value in pairs(more or {}) do all[key] = value end
    return farm(made, "ZF", "dungeon", 500 - made, seconds, all)
end

for _, theme in ipairs({ "modern", "forever" }) do
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, nil, nil, {}, nil
    MurgoldDB = { v = 1, theme = theme == "forever" and theme or nil }
    T.load(true); ns = T.ns()
    local function runs(list) MurgoldDB.runs = list; ns.Run.changed(list) end
    local function show(run) ns.State.farm(run); ns.State.set("tab", "sum") end
    ns.open()

    -- The row of a finished farm, in the order of the list, each with the tooltip of the game and its part of the farm
    local run = ran(3600, { { 2, 3600 }, { 1, 2900 }, { 3, 181 } })
    runs({ run }); show(run)
    assert(has("Buffs"), theme); same(ids(), "2 1 3"); assert(pictured(135001) and pictured(135002) and pictured(135003))
    same(hover(areas()[2]), "[spell 1] | 81 % du farm"); same(hover(areas()[1]), "[spell 2] | 100 % du farm"); same(hover(areas()[3]), "[spell 3] | 5 % du farm")
    local first, last = C.box(areas()[1]), C.box(areas()[3]); same(first[3], 22); same(last[1] - first[1], 52); same(first[2], last[2])
    assert(first[2] > select(2, C.find("Buffs", 1, MurgoldWindow)) - 22 and first[2] < select(2, C.find("Buffs", 1, MurgoldWindow)))
    -- A damaged save: more than 12 entries, one longer than the farm
    local many = {}; for i = 1, 13 do many[i] = { id = i, t = 3600 } end; many[1].t = 99999
    run.buffs = many; ns.Run.changed(run); ns.Window.draw(); same(#areas(), 12); same(hover(areas()[1]), "[spell 1] | 100 % du farm")
    -- No row: nobody looked, an empty list, the setting off, a farm in progress
    for why, buffs in pairs({ ["nobody looked"] = false, ["none"] = {} }) do
        run.buffs = buffs or nil; ns.Run.changed(run); ns.Window.draw(); assert(not has("Buffs") and ids() == "", why)
    end
    run.buffs = { { id = 1, t = 3600 } }; ns.Window.draw(); same(ids(), "1")
    MurgoldDB.noBuffs = true; ns.Window.draw(); assert(not has("Buffs") and ids() == "", "the setting off"); MurgoldDB.noBuffs = nil; ns.Window.draw(); same(ids(), "1", "back at once")
    C.wait(5); SlashCmdList.MURGOLD("rec"); local live = ns.Recorder.current(); live.buffs = { { id = 1, t = 100 } }; show(live); assert(not has("Buffs") and ids() == "", "in progress"); C.wait(5); SlashCmdList.MURGOLD("rec")
    -- A spell that the game does not know, or a call that fails: the question mark, and the row stays
    unknown[1] = true; runs({ run }); show(run); same(ids(), "1"); assert(pictured(134400)); unknown[1] = nil
    broken = true; ns.Window.draw(); same(ids(), "1"); assert(pictured(134400)); broken = false

    -- The dungeon: 3 farms of 48 min with buff 1, 3 of 52 min with buff 2, 2 of 50 min; buff 3 is on one of each
    local farms = { ran(2880, { 1, 3, 4 }), ran(2880, { 1 }), ran(2880, { 1 }), ran(3120, { 2, 3 }), ran(3120, { 2 }), ran(3120, { 2 }), ran(3000, { 3 }), ran(3000, {}) }
    local function dungeon() runs(farms); ns.State.set("page", "places"); ns.State.set("place", ns.Run.spot(farms[1])) end
    local TITLE = "Un buff t'a fait gagner du temps %?"
    dungeon()
    assert(has(TITLE) and has("Durée habituelle"), table.concat(C.texts(), "\n"))
    assert(has("48 min avec %(3%) · 52 min sans %(5%)") and has("52 min avec %(3%) · 48 min sans %(5%)") and has("50 min avec %(3%) · 50 min sans %(5%)"), table.concat(C.texts(), "\n"))
    color("4 min plus rapide", "up"); color("4 min plus lent", "down"); color("pas de différence", "muted")
    same(ids(), "1 3 2"); assert(has("Aura 1") and has("Aura 2") and has("Aura 3") and pictured(135001))
    assert(has("1 autre buff : il faut 3 farms avec et 3 sans%."))
    local function y(text) return select(2, C.find(text, 1, MurgoldWindow)) end
    assert(y("D'habitude, sur tes 8 derniers farms%.") < y(TITLE) and y(TITLE) < y("Aura 1") and y("Aura 1") < y("pas de différence") and y("1 autre buff .*") < y(ns.L("Best finds here")), "between the notes and the finds")
    same(hover(areas()[1]), "[spell 1] | Or par heure avec : " .. money(45000) .. "\nSans : " .. money(36000 / 3120 * 3600) .. "\nUn simple indice : ton niveau et ton\néquipement changent aussi avec le temps.")
    farms[2].buffs[2] = { id = 5, t = 2880 }; dungeon(); assert(has("2 autres buffs : il faut 3 farms avec et 3 sans%."))
    farms[1].buffs[3], farms[2].buffs[2] = nil, nil; dungeon(); assert(has(TITLE) and not has(".*autres? buffs? :.*"), "none waits")
    local tx, ty = C.find(TITLE, 1, MurgoldWindow); C.move(tx, ty); assert(T.tooltip():find("^Le jeu cache tes buffs en combat")); C.move(1, 1)
    -- A consumable with a short buff: its own name, picture and tooltip, and what "with" means
    do
        local kept, list = farms, {}
        for i = 1, 6 do list[i] = ran(i < 4 and 2880 or 3120, {}, { items = { { link = T.link(250941, "Potion de frénésie", "1eff00"), vendor = 1 } }, used = i < 4 and { 60, 1 } or {} }) end
        farms = list; dungeon(); assert(has(TITLE) and has("Potion de frénésie") and has("48 min avec %(3%) · 52 min sans %(3%)")); color("4 min plus rapide", "up"); assert(pictured(350941))
        local line; C.each(function(w) if w.show and w.link and tostring(w.link):find("item:250941") and C.box(w)[4] == 37 then line = w end end, MurgoldWindow)
        assert(hover(line):find("^%[Potion de frénésie%] | Avec : utilisé au moins une fois, même juste avant le farm%.\nOr par heure avec : "), hover(line)); farms = kept; dungeon()
    end
    -- More than 5: those with the least difference wait behind "Show more", the order stays
    do
        local kept, list = farms, {}
        for i = 1, 9 do list[i] = ran(i < 4 and 2880 or i < 7 and 3000 or 3120, i < 4 and { 1, 2 } or i < 7 and { 5, 6, 7 } or { 3, 4 }) end
        farms = list; dungeon(); same(ids(), "1 2 5 3 4"); assert(has("En voir 2 de plus") and not has("En voir moins")); local short = y(ns.L("Best finds here"))
        C.press("En voir 2 de plus"); same(ids(), "1 2 5 6 7 3 4"); assert(has("En voir moins") and not has("En voir 2 de plus")); same(short - y(ns.L("Best finds here")), -76); C.wait(1)
        ns.State.set("page", "all"); dungeon(); same(ids(), "1 2 5 6 7 3 4", "it stays open"); C.wait(1)
        -- A farm slides under the mouse: the second click of a double click opens nothing
        local function line(high) local at; C.each(function(w) if w.show and w.click and C.box(w)[3] == ns.Blocks.WIDTH and C.box(w)[4] == high then at = at or w end end, MurgoldWindow); return at end
        C.press("En voir moins"); same(ids(), "1 2 5 3 4"); C.press("En voir 2 de plus"); same(ids(), "1 2 5 3 4", "a double click does not open it again"); line(18).click(); line(22).click(); same(ns.State.page, "places", "a double click"); C.wait(1); line(18).click(); same(ns.State.page, "all", "a click")
        dungeon(); line(22).click(); same(ns.State.page, "mobs", "a click on who gave the gold")
        ns.State.whole = "elsewhere"; dungeon(); same(ids(), "1 2 5 3 4", "open for one dungeon only"); ns.State.whole = nil
        for i = 4, 6 do list[i].buffs = { list[i].buffs[1] } end; dungeon(); same(ids(), "1 2 5 3 4"); assert(not has("En voir .*"), "5 need no button")
        -- 3 min slower waits before 8 min slower and 12 min faster
        list = {}; for i = 1, 9 do list[i] = ran(i < 4 and 2400 or i < 7 and 3000 or 3200, i < 4 and { 1, 2, 5 } or i < 7 and { 6 } or { 3, 4 }) end
        farms = list; dungeon(); same(ids(), "1 2 5 3 4"); C.wait(1); C.press("En voir 1 de plus"); same(ids(), "1 2 5 6 3 4"); assert(has("3 min plus lent")); C.wait(1); ns.State.whole = nil; farms = kept; dungeon()
    end
    -- A spell that the game does not know, a call that fails, a tooltip that fails: the page is whole
    unknown[1] = true; dungeon(); assert(has("Sort #1") and has("Aura 2") and pictured(134400) and has(ns.L("Best finds here"))); unknown[1] = nil
    broken = true; dungeon(); assert(has("Sort #1") and has("Sort #2") and has(ns.L("Best finds here"))); broken = false; dungeon()
    local link = GameTooltip.SetHyperlink; GameTooltip.SetHyperlink = function() error("no spell") end
    assert(hover(areas()[1]):find("^Or par heure avec : ")); GameTooltip.SetHyperlink = link
    -- The setting, from its card: the section goes, and comes back
    ns.State.set("page", "opts"); ns.State.set("optTab", "farms"); T.pressCard("Noter mes buffs et consommables pendant un farm"); dungeon(); assert(not has(TITLE) and ids() == "" and has(ns.L("Best finds here")))
    MurgoldDB.noBuffs = nil; dungeon(); assert(has(TITLE))
    -- Nothing to compare: no section
    runs({ farms[1], farms[2], farms[4] }); ns.State.set("place", ns.Run.spot(farms[1])); ns.Window.draw(); assert(not has(TITLE) and ids() == "" and not has("Durée habituelle"))
    same(#C.reported, 0, tostring(C.reported[1]))
end
print("ok")

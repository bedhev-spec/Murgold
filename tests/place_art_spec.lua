-- The picture of the place behind the top of the card, and the amounts that stay over it. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, farm = T.C, T.same, T.has, T.at, T.farm
MurgoldDB = nil; T.load(true); C.wait(5); T.ns().open()
local ns = T.ns()
local State = ns.State
MurgoldDB.npc = { [1] = "Troll" }
local FROM = { { npc = 1, looted = 5 } }
local function made(id, place, kind, more)
    local run = farm(id, place, kind, 100 - id, 3600, { ev = { 60, 1, 0, 1000 * id }, from = FROM, items = {}, boss = {} })
    for key, value in pairs(more or {}) do run[key] = value end
    return run
end
local monastery, unknown = made(1, "Monastère", "dungeon", { instance = 189 }), made(2, "Alcaz", "dungeon", { instance = 2994 })
local wide, bare = made(3, "Tanaris", "world", { zones = { [1449] = 50, [1446] = 300, [5] = 20 } }), made(4, "Ailleurs", "world", { zones = { [5] = 300 } })
MurgoldDB.runs = { monastery, unknown, wide, bare }; ns.Run.changed(monastery)

-- What is drawn there: the pieces that fade, and the flat ground
local plot = ns.Skin.color.plot
local function seen()
    local art, ground, mask = {}, nil, nil
    C.each(function(w)
        if w.kind == "Texture" and w.layer == "BACKGROUND" and C.box(w)[1] > C.box(MurgoldWindow)[1] + 600 then
            if w.mask then art[#art + 1], mask = w, w.mask elseif w.color and w.color[1] == plot[1] and w.color[2] == plot[2] and w.sub == 4 then ground = w end
        end
    end, MurgoldWindow)
    return art, ground, mask
end
local function open(run, tab) State.farm(run); C.press(tab or "Résumé") end

-- A dungeon: its picture, over the ground of the card, from the title to below the amounts
open(monastery); local art, ground, mask = seen(); same(#art, 1); same(art[1].file, "Interface\\LFGFrame\\UI-LFG-BACKGROUND-ScarletMonastery"); same(ground, nil)
same(mask.file, "Interface\\AddOns\\Murgold\\Media\\Fade"); local box, fade = C.box(art[1]), C.box(mask)
local function under(text, index) local b = C.box(select(3, C.find(text, index))); return b[2] + b[4] end
assert(fade[2] + fade[4] > under("par heure") and fade[2] + fade[4] < at("Or au cours du farm")[2], "ends between the amounts and the page"); assert(box[1] <= fade[1] and box[1] + box[3] >= fade[1] + fade[3] and box[2] <= fade[2] and box[2] + box[4] >= fade[2] + fade[4], "fills all that the fade shows"); same(fade[3], 418)
-- A line across where the picture ends, with room at both sides: the notes below it are no part of the amounts. None over the loot, nor in a frame
local function ruled(above, below, count)
    local low, top, lines = under(above), at(below)[2], {}
    local bands = {} -- the lines of the band of a title are no part of the amounts
    C.each(function(w) if w.kind == "Texture" and w.h == 24 and w.w == ns.Blocks.WIDTH and w:IsVisible() then bands[#bands + 1] = C.box(w) end end, MurgoldWindow)
    local function edge(b) for _, band in ipairs(bands) do if b[2] >= band[2] - .5 and b[2] <= band[2] + 23.5 then return true end end end
    C.each(function(w) if w.kind == "Texture" and w.layer ~= "BACKGROUND" and w.h == 1 and w.w == ns.Blocks.WIDTH and w:IsVisible() then local b = C.box(w); if b[2] >= low and b[2] <= top and not edge(b) then lines[#lines + 1] = b end end end, MurgoldWindow)
    same(#lines, count or 1, below); if lines[1] then local _, _, m = seen(); assert(lines[1][2] - low >= 2 and top - lines[1][2] >= 5, below); assert(math.abs(C.box(m)[2] + C.box(m)[4] - lines[1][2]) <= 1, "the picture ends there") end
end
ruled("par heure", "Or au cours du farm"); State.set("place", ns.Run.spot(monastery)); ruled("via vendeur", "%d farms? : trop peu.*"); open(unknown); ruled("par heure", "Or au cours du farm", 0); open(monastery)
-- The other tab: the same picture in the same place, only shorter
C.press("Butin"); art, ground, mask = seen(); same(#art, 1); same(ground, nil); for i = 1, 4 do same(C.box(art[1])[i], box[i]) end; assert(C.box(mask)[4] < fade[4] and C.box(mask)[2] + C.box(mask)[4] <= at("Qui a rapporté")[2])

-- Every line there can be under the amounts: the fade still ends inside the picture
local before = made(0, "Monastère", "dungeon", { instance = 189 }); MurgoldDB.runs = { before, monastery, unknown, wide, bare }
monastery.items, monastery.repair = { { link = T.link(1, "Dent"), vendor = 5 }, { link = T.link(2, "Robe"), vendor = 5, ah = 9, atVendor = true } }, 40; monastery.ev = { 60, 1, 0, 1000, 70, 1, 1, 1, 80, 1, 2, 1 }; ns.Run.changed(monastery); open(monastery); assert(has("1 objet sans prix HV, au prix vendeur") and has("1 objet au prix vendeur, à ta demande") and has("Réparations") and has("/ h la dernière fois"))
local function tall(run) -- the picture goes down to the line, whatever is above it, and is the same on the other tab
    open(run); ruled("Niveau 40", "Or au cours du farm"); local art, _, mask = seen(); local left, right, low = math.huge, 0, 0; for _, one in ipairs(art) do local b = C.box(one); left, right, low = math.min(left, b[1]), math.max(right, b[1] + b[3]), math.max(low, b[2] + b[4]) end
    local m, first = C.box(mask), C.box(art[1]); assert(m[2] + m[4] - C.box(MurgoldWindow)[2] > 290, "lower than the plain picture"); assert(left <= m[1] and right >= m[1] + m[3] and low >= m[2] + m[4] - .01, "it fills all that the fade shows"); C.press("Butin"); for i = 1, 4 do assert(math.abs(C.box(seen()[1])[i] - first[i]) < .01, "the same on the other tab") end; assert(not has("Réparations"))
end
monastery.level = 40; tall(monastery); wide.level, wide.repair, wide.items, wide.ev = 40, 40, monastery.items, monastery.ev; ns.Run.changed(wide); local older = made(0, "Tanaris", "world", { zones = wide.zones }); table.insert(MurgoldDB.runs, 1, older); ns.Run.changed(older); open(wide); assert(has("/ h la dernière fois")); tall(wide); table.remove(MurgoldDB.runs, 1); ns.Run.changed(older); wide.level, wide.repair, wide.items, wide.ev, monastery.level = nil, 0, {}, { 60, 1, 0, 3000 }, nil; ns.Run.changed(wide) MurgoldDB.runs = { monastery, unknown, wide, bare }; monastery.items, monastery.repair, monastery.ev = {}, 0, { 60, 1, 0, 1000 }; ns.Run.changed(monastery)

-- A dungeon without a picture, or an old farm that does not know which one: a flat ground behind the amounts, nothing over the loot
for _, instance in ipairs({ 2994, false }) do
    unknown.instance = instance or nil; open(unknown); art, ground = seen(); same(#art, 0); local flat = C.box(ground); assert(flat[2] <= at("Or estimé avec HV")[2] and flat[2] + flat[4] >= under("par heure") and flat[2] + flat[4] < at("Or au cours du farm")[2]); C.press("Butin"); art, ground = seen(); same(#art, 0); same(ground, nil)
end

-- That ground is a frame, as wide as the lines and the tabs: the amounts inside, room around them, the page below it. On a picture the amounts start at the edge
local function framed(first, below, second, index)
    local _, ground = seen(); local f, one = C.box(ground), at(first, index); local rims = {}
    C.each(function(w) if w.kind == "Texture" and w.layer == "BACKGROUND" and w.sub == 5 and w.color and w:IsVisible() then rims[#rims + 1] = C.box(w) end end, MurgoldWindow)
    same(#rims, 4); for _, r in ipairs(rims) do assert(r[1] >= f[1] and r[2] >= f[2] and r[1] + r[3] <= f[1] + f[3] and r[2] + r[4] <= f[2] + f[4] and (r[3] == 1 and r[4] == f[4] or r[4] == 1 and r[3] == f[3])) end
    same(f[3], ns.Blocks.WIDTH); same(one[1] - f[1], 10); assert(one[2] - f[2] >= 6 and at(below)[2] - f[2] - f[4] >= 5, below); if second then same(at(second)[1], f[1] + 10 + ns.Blocks.COLUMN) end
    return f
end
open(unknown); local f = framed("Or estimé avec HV", "Or au cours du farm", "Or via vendeur"); same(f[1], C.box(select(3, C.find("Résumé")).parent)[1], "from the edge of the tabs"); open(monastery); same(at("Or estimé avec HV")[1], f[1])

-- The open world: the map of the zone that lasted longest, wider than the card. Drawn once, also when the page is drawn again
local each, drawn = ns.MapArt.each, {}; ns.MapArt.each = function(map, ...) drawn[#drawn + 1] = map; return each(map, ...) end
open(wide); art, ground, mask = seen(); same(#art, 12); same(ground, nil); same(table.concat(drawn, " "), "1446"); ns.Window.draw(); ns.Window.draw(); same(#drawn, 1); same(art[1].file, 144601)
local left, right, low = math.huge, 0, 0; for _, tile in ipairs(art) do local b = C.box(tile); left, right, low = math.min(left, b[1]), math.max(right, b[1] + b[3]), math.max(low, b[2] + b[4]); assert(tile.sub >= 4 and tile.tint[1] < 1) end; fade = C.box(mask); assert(left <= fade[1] and right >= fade[1] + fade[3] and low >= fade[2] + fade[4])
wide.zones = { [1449] = 300, [1446] = 300 }; ns.Window.draw(); same(#drawn, 1, "of two that lasted as long, always the same one")
-- A zone without a picture; a farm just begun
open(bare); art, ground = seen(); same(#art, 0); assert(ground); bare.zones = {}; ns.Window.draw(); art, ground = seen(); same(#art, 0); assert(ground)
-- An error of the game there: told once, the page is whole
C.expects = true; C.reported[1] = nil; ns.MapArt.each = function() error("no map") end; open(monastery); bare.zones = { [1449] = 9 }; open(bare); ns.Window.draw(); ns.Window.draw(); same(#C.reported, 1); C.reported[1] = nil; assert(has("Or estimé avec HV") and has("Tes farms ici")); art, ground = seen(); assert(ground); ns.MapArt.each = each; C.expects = nil
-- After an error, or when the client has the picture later: asked for again at the next drawing
for _, fails in ipairs({ true, false }) do
    ns.State.set("run", monastery); C.expects = fails or nil; ns.MapArt.each = function() if fails then error("once") end end; open(wide); art, ground = seen(); same(#art, 0); assert(ground); ns.MapArt.each = each; C.expects = nil; C.reported[1] = nil
    ns.Window.draw(); art, ground = seen(); same(#art, 12); same(ground, nil)
end
-- The same for the picture at the top of the result and of the questions. Once it is there, it is not asked for again
do
    local paint, frame, canvas, strip, asked, how = ns.MapArt.paint, nil, nil, nil, nil, nil
    ns.MapArt.paint = function(...) asked = asked + 1; if how == "error" then error("once") end if how then return nil end return paint(...) end
    local function pieces() canvas:draw(function(c) strip(c, 0, 0, wide) end); local n = 0; C.each(function(w) if w.kind == "Texture" then n = n + 1 end end, frame); return n end
    for _, fails in ipairs({ "error", "nothing" }) do
        frame = CreateFrame("Frame", nil, UIParent); frame:SetSize(300, 50); frame:SetPoint("CENTER")
        canvas, strip, asked, how, C.expects = ns.Canvas.new(frame), ns.PlaceArt.strip(300, 50), 0, fails, fails == "error" or nil
        same(pieces(), 0, fails); same(pieces(), 0, fails); same(asked, 2, fails); how, C.expects = nil, nil; C.reported = {}
        assert(pieces() > 1, fails); pieces(); same(asked, 3, fails); frame:Hide()
    end
    ns.MapArt.paint = paint
end

-- An enemy: where it gave most. A dungeon: its own. A session: the flat ground
State.set("page", "mobs"); State.set("mob", 1); same(ns.Enemies.get(1).places[1][3], bare); monastery.ev[4] = 99999; ns.Run.changed(monastery); ns.Window.draw(); art = seen(); same(#art, 1); assert(art[1].file:find("ScarletMonastery"))
State.set("page", "places"); State.set("place", ns.Run.spot(unknown)); art, ground = seen(); same(#art, 0); assert(ground); State.set("place", ns.Run.spot(monastery)); art = seen(); same(#art, 1)
same(at("Depuis le .*")[1], at("HV par farm", 2)[1], "over the second amount"); State.set("place", ns.Run.spot(unknown)); framed("HV par heure", "Derniers farms", nil, 2); same(at("Depuis le .*")[1], at("HV par farm", 2)[1], "also in a frame"); State.set("page", "mobs"); local all = MurgoldDB.runs; MurgoldDB.runs = { monastery }; ns.Run.changed(monastery); ns.Window.draw(); same(at("Monastère", 2)[1], at("Or via vendeur")[1], "the only place of an enemy"); MurgoldDB.runs = all; ns.Run.changed(monastery)
C.press("Sessions"); art, ground = seen(); same(#art, 0); assert(ground); T.another(); C.press("Toutes ses sessions"); art, ground = seen(); same(#art, 0); assert(ground); framed("Résultat", "1 session .*", nil, 2)

-- The amounts do not scroll with the page, and what explains them still answers
for index = 1, 8 do monastery.boss[index] = { t = index * 60, id = index, name = "Chef " .. index } end; monastery.seconds = 100; ns.Run.changed(monastery); open(monastery)
local view; C.each(function(w) if w.kind == "ScrollFrame" and w:IsVisible() and C.box(w)[1] > C.box(MurgoldWindow)[1] + 600 then view = w end end, MurgoldWindow)
local amounts, title = at("Or estimé avec HV")[2], at("Or au cours du farm")[2]; C.wheel(view, -1); assert(view.offset > 0); same(at("Or estimé avec HV")[2], amounts); assert(at("Or au cours du farm")[2] < title); assert(C.box(view)[2] >= under("par heure"))
C.move(C.find("par heure")); assert(T.tooltip():find("5 minutes"), T.tooltip())
-- In Forever it ends with the ribbon, before the edge of the card
MurgoldDB.theme = "forever"; UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse = {}, {}, {}, {}, nil, nil; T.load(true); ns = T.ns(); State = ns.State; plot = ns.Skin.color.plot; ns.open("all"); open(MurgoldDB.runs[1]); same(C.box(select(3, seen()))[3], 407)

-- One size and place in each theme: for short and tall amounts, on every tab and page, a dungeon and a map. Only the fade follows the amounts
local heavy = { level = 40, deaths = 2, repair = 40, buffs = { { id = 1, t = 3600 } }, used = { 1, 1 }, items = { { link = T.link(1, "Dent"), vendor = 5 }, { link = T.link(2, "Robe"), vendor = 5, ah = 9, atVendor = true } }, ev = { 60, 1, 0, 1000, 70, 1, 1, 1, 80, 1, 2, 1 } }
local function load_(theme, high)
    MurgoldDB.theme = theme; UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, MurgoldWindow = {}, {}, {}, {}, nil, nil, nil; T.load(true); ns = T.ns(); State = ns.State; plot = ns.Skin.color.plot
    if high then ns.Skin.art.page.picture[4] = high end
    ns.open("all")
end
local function placed()
    local art, _, mask = seen(); local x, y, right, low = math.huge, math.huge, -math.huge, -math.huge
    for _, one in ipairs(art) do local b = C.box(one); x, y, right, low = math.min(x, b[1]), math.min(y, b[2]), math.max(right, b[1] + b[3]), math.max(low, b[2] + b[4]) end
    local m = C.box(mask); return ("%.1f %.1f %.1f %.1f"):format(x, y, right - x, low - y), m, low, art[1]
end
for theme, high in pairs({ modern = 338, forever = 308 }) do
    for _, one in ipairs({ { "dungeon", "Monastère", { instance = 189 } }, { "world", "Tanaris", { zones = { [1446] = 300 } } } }) do
        local kind, name, where = unpack(one)
        local short, long = made(1, name, kind, where), made(2, name, kind, where); for k, v in pairs(heavy) do long[k] = v end
        MurgoldDB.runs = { short, long }; load_(theme)
        local size, fades = nil, {}
        local function same_(why)
            local got, fade, low, first = placed(); size = size or got; same(got, size, theme .. " " .. kind .. " " .. why)
            assert(fade[2] + fade[4] <= low + .01, why .. ": the picture covers the fade"); fades[why] = fade[4]
            if kind == "dungeon" then local b = C.box(first); same(b[3], 2 * high); same(b[4], high) end
        end
        open(short); same_("short"); open(long); assert(has("Niveau 40 · 2 morts") and has("Buffs") and has("Conso%.") and has("Réparations")); same_("tall"); C.press("Butin"); same_("loot"); C.press("Désenchantement"); same_("compare")
        if kind == "dungeon" then State.set("page", "places"); State.set("place", ns.Run.spot(short)); same_("its page") else State.set("page", "world"); same_("the list of the open world") end; State.set("page", "mobs"); State.set("mob", 1); same_("enemy")
        assert(fades.tall > fades.short and fades.loot < fades.short, "the fade follows the amounts")
        -- The tallest amounts are covered to the line under them
        open(long, "Résumé"); ruled("Conso%.", "Or au cours du farm")
        -- Amounts taller than the picture: it keeps its size, and the fade ends with it
        load_(theme, 120); open(short); local got, fade, low = placed(); open(long); local after, tall_ = placed(); same(after, got, "no other size"); assert(math.abs(tall_[4] - 120) < .01 and math.abs(fade[4] - 120) < .01, "ends with the picture")
    end
end

print("ok")

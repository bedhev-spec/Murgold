-- The first page of a farm: its amounts, its story or its best finds, and the other farms of the same place.
local T = dofile("tests/window_support.lua")
local C, same, has, at, farm, link = T.C, T.same, T.has, T.at, T.farm, T.link
MurgoldDB = nil; T.load(true); C.wait(5); T.ns().open()
local ns = T.ns()
MurgoldDB.npc = { [1] = "Troll", [2] = "Ogre", [3] = "Chef", [4] = "Rival" }
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local TROLL, OGRE, CHEST, CHIEF, RIVAL = 1, 2, 3, 4, 5
local FROM = { { npc = 1, looted = 9 }, { npc = 2, looted = 9 }, { kind = "gather" }, { npc = 3, looted = 1 }, { npc = 4, looted = 1 } }
-- Items 1 to 4 give 100, 50, 10 and 1 copper each
local ITEMS = {}; for index, copper in ipairs({ 100, 50, 10, 1 }) do ITEMS[index] = { link = link(20 + index, "Objet " .. index), vendor = copper, unsellable = true } end
local function made(ev, boss, more)
    local run = farm(1, "Uldaman", "dungeon", 9, 3600, { ev = ev, boss = boss, from = FROM, items = ITEMS })
    for key, value in pairs(more or {}) do run[key] = value end
    return run
end
local CHIEFS = { { t = 500, id = 1, name = "Chef" }, { t = 900, id = 2, name = "Rival" } }

-- The story, in order of time: the bosses, then the finds. from: who gave it
local function told(run, most)
    local rows, rest = ns.Finds.story(run, most or 9)
    local out = {}
    for index, one in ipairs(rows) do out[index] = one.t .. " " .. (one.boss and "*" .. one.boss.name or one.item.link:match("Objet %d") .. "x" .. one.count .. (one.from.npc or one.from.kind)) .. " " .. one.ah end
    return table.concat(out, ", ") .. " + " .. rest
end
same(told(made({ 10, TROLL, 1, 1, 510, CHIEF, 2, 1, 700, OGRE, 2, 1, 710, CHEST, 3, 1 }, CHIEFS)), "10 Objet 1x11 100, 500 *Chef 50, 700 Objet 2x12 50, 710 Objet 3x1gather 10, 900 *Rival 0 + 0")
-- The same item again within 30 seconds is one find, counted from the last start; later it is another one, and the best of them is told
same(told(made({ 10, TROLL, 2, 1, 40, OGRE, 2, 1, 41, OGRE, 2, 1 }, {})), "10 Objet 2x21 100 + 50"); same(told(made({ 10, TROLL, 2, 1, 41, OGRE, 2, 2, 90, TROLL, 1, 1 }, {})), "41 Objet 2x22 100, 90 Objet 1x11 100 + 50")
-- Coin, what only came out of a container and small things are not told: they are in the rest. More than 2 % is told
same(told(made({ 10, TROLL, 0, 400, 20, TROLL, 1, 1, 30, TROLL, 1, -1 }, {})), " + 400"); same(told(made({ 10, TROLL, 0, 490, 20, TROLL, 3, 1 }, {})), " + 500"); same(told(made({ 10, TROLL, 0, 489, 20, TROLL, 3, 1 }, {})), "20 Objet 3x11 10 + 489")
-- No more finds than asked, but every boss
same(told(made({ 10, TROLL, 3, 1, 20, TROLL, 2, 1, 510, CHIEF, 3, 1 }, CHIEFS), 1), "20 Objet 2x11 50, 500 *Chef 10, 900 *Rival 0 + 10")
-- What a boss left is told with him only. His kind looted before the kill is a find
same(told(made({ 510, CHIEF, 1, 1, 520, CHIEF, 2, 1 }, CHIEFS)), "500 *Chef 150, 900 *Rival 0 + 0"); same(told(made({ 10, CHIEF, 1, 1, 510, CHIEF, 2, 1 }, CHIEFS)), "10 Objet 1x13 100, 500 *Chef 50, 900 *Rival 0 + 0")

local function open(run)
    MurgoldDB.runs = { run }; ns.Run.changed(run); ns.State.farm(run); C.press("Résumé")
    return run
end
local function rows(pattern) local n = 0; for _, text in ipairs(C.texts(MurgoldWindow)) do if C.plain(text):find(pattern) then n = n + 1 end end return n end

-- On the page: a line for each, the rest on the last one, and they add up to the farm
local function beside(text) local _, y = C.find("Boss et meilleurs objets"); for index = 1, 9 do local _, other = C.find(text, index); if other and math.abs(other - y) < 1 then return true end end end -- at the right of the title
open(made({ 60, TROLL, 1, 2, 70, TROLL, 0, 30, 510, CHIEF, 2, 1, 511, CHIEF, 3, 1, 512, CHIEF, 4, 1, 905, RIVAL, 0, 25 }, CHIEFS))
assert(beside("HV ou vendeur") and has("Seul l'objet le plus cher est nommé%. Tout est dans Butin%.") and not has("Meilleures trouvailles")); assert(at("Troll")[2] < at("Chef")[2] and at("Chef")[2] < at("Rival")[2] and at("Rival")[2] < at("Pièces et petits objets")[2])
same(at("Pièces et petits objets")[1], at("1 min")[1], "under the times"); assert(select(3, C.find("Pièces et petits objets")).file:find("SemiBold"))
assert(has("1 min") and has("8 min") and has("15 min")); assert(C.line("Objet 1 × 2") and C.line("Objet 2 et 2 autres") and has("Seulement des pièces"), table.concat(C.texts(MurgoldWindow), "\n")); assert(has(money(200)) and has(money(61)) and has(money(25)) and has(money(30)))
C.move(C.find("Objet 2")); same(T.tooltip(), "[Objet 2]"); C.press("Chef"); same(ns.State.mob, 3); same(ns.State.page, "mobs")
-- Without auction prices only the vendor is named
open(made({ 510, CHIEF, 2, 1 }, CHIEFS, { noAH = true })); assert(beside("Vendeur") and not has("HV ou vendeur"))
-- One more thing: the word is alone. A boss nobody opened. Gathered, fished and unknown
open(made({ 60, CHEST, 1, 1, 510, CHIEF, 2, 1, 511, CHIEF, 3, 1 }, CHIEFS)); assert(C.line("Objet 2 et 1 autre") and has("Pas ouvert, ou rien dessus") and has("Récolte ou coffre") and not has("Pièces et petits objets"))
for kind, word in pairs({ fish = "Pêche", other = "Autre" }) do open(made({ 60, 1, 1, 1 }, CHIEFS, { from = { { kind = kind } } })); assert(has(word), word) end

-- Any other farm: its best finds, the best first, as many as there is room for, and at least three
local many = {}; for index = 1, 12 do many[index] = { link = link(40 + index, "Trouvaille " .. index .. "."), vendor = 100 - index, unsellable = true } end
local ev = { 5, TROLL, 0, 7 }; for index = 1, 12 do for _, v in ipairs({ 10 * index, TROLL, index, 1 }) do ev[#ev + 1] = v end end
open(farm(1, "Tanaris", "world", 9, 3600, { ev = ev, from = FROM, items = many })); assert(has("Meilleures trouvailles") and not has(".* et meilleurs objets") and not has("Seul .*")); local shown = rows("^Trouvaille"); assert(shown >= 3 and shown <= 6, shown); assert(at("Trouvaille 1%.")[2] < at("Trouvaille 2%.")[2]); assert(not has("Pièces"), "a coin is not a find")
C.move(C.find("Trouvaille 1%.")); same(T.tooltip(), "[Trouvaille 1.]")
open(farm(1, "Tanaris", "world", 9, 3600, { ev = { 5, TROLL, 0, 7 }, from = FROM })); assert(has("Rien trouvé"))
-- With a rare it is told in order, and still shows three finds. With a boss there is room for one
local two = { 6, OGRE, 0, 1, 7, CHIEF, 0, 1 }; for _, v in ipairs(ev) do two[#two + 1] = v end
local function finds(boss, ...) for _, npc in ipairs({ ... }) do MurgoldDB.rare[npc] = true end; open(farm(1, "Tanaris", "world", 9, 3600, { ev = two, from = FROM, items = many, boss = boss })); assert(has((#boss > 0 and "Boss" or "Rares") .. " et meilleurs objets") and not has("Meilleures trouvailles")); MurgoldDB.rare = {}; return rows("^Trouvaille") end
same(finds({}, 2), 3); same(finds({}, 2, 3), 3); same(finds({ CHIEFS[1] }, 2), 1)

-- A chest that was opened is not in the loot: no word about its price either
do
    local dent, chest = { link = link(51, "Dent."), vendor = 5 }, { link = link(52, "Coffre."), vendor = 0 }
    open(farm(1, "Tanaris", "world", 9, 3600, { ev = { 60, TROLL, 1, 1, 70, TROLL, 2, 1, 80, TROLL, 2, -1 }, from = FROM, items = { dent, chest } })); assert(has("1 objet sans prix HV, au prix vendeur"))
    dent.atVendor, chest.atVendor = true, true; ns.Run.changed(MurgoldDB.runs[1]); ns.Window.draw(); assert(has("1 objet au prix vendeur, à ta demande"))
end

-- Without another farm in this place: what comes next. Not after a farm too short
local function place(id, ago, copper) return farm(id, "Durotar", "world", ago, 3600, { ev = { 60, 1, 0, copper }, from = FROM }) end
local first = open(place(1, 50, 1000)); assert(has("Premier farm ici") and has("Le prochain sera comparé à celui%-ci%.") and not has(".*la dernière fois")); first.seconds = 299; ns.Run.changed(first); ns.Window.draw(); assert(has("Trop court pour comparer : il faut 5 minutes%.")); first.seconds, first.noAH = 3600, true; ns.Run.changed(first); ns.Window.draw(); assert(has("Sans prix HV, il ne sera pas comparé%.") and not has("Le prochain sera.*")); first.noAH = nil
-- The others, the newest first, this one among them. A click opens one. Alone and in a group are kept apart, and another place
local second, third, group, other = place(2, 40, 2000), place(3, 30, 4000), place(4, 20, 9000), farm(5, "Tanaris", "world", 10, 3600); group.party = { 0, 3600 }
MurgoldDB.runs = { first, second, third, group, other }; ns.Run.changed(first); ns.State.farm(second); assert(has("Tes farms ici · 3") and has("HV par heure") and not has("Premier farm ici")); local when = function(run) return C.plain(ns.Text.when(run.start)) end
assert(has(when(third) .. " · 1 h 00") and has(when(second) .. " · ce farm") and has(when(first) .. " · 1 h 00") and not has(when(group) .. " · 1 h 00"), table.concat(C.texts(MurgoldWindow), "\n"))
local function height(run) return at(when(run) .. " · " .. (run == second and "ce farm" or "1 h 00"))[2] end; assert(height(third) < height(second) and height(second) < height(first), "the newest first")
-- The last farm before this one, while there is no usual gold yet; not one after it, nor one too short or without prices
assert(C.line(money(1000) .. " / h la dernière fois")); first.seconds = 299; ns.Run.changed(first); ns.Window.draw(); assert(not has(".*la dernière fois")); first.seconds, first.noAH = 3600, true; ns.Run.changed(first); ns.Window.draw(); assert(not has(".*la dernière fois")); first.noAH = nil; ns.Run.changed(first)
C.press(when(third) .. " · 1 h 00"); same(ns.State.run, third); assert(C.line(money(2000) .. " / h la dernière fois"))
-- A farm on another page of the list: the list goes there
for id = 6, 14 do MurgoldDB.runs[id] = farm(id, "Ailleurs", "world", 35, 60) end; ns.Run.changed(third); ns.State.farm(third); same(ns.State.at, 1); C.each(function(w) if w.kind == "ScrollFrame" and w.w == ns.Blocks.WIDTH then C.wheel(w, -1); C.wheel(w, -1) end end, MurgoldWindow); C.press(when(first) .. " · 1 h 00"); same(ns.State.run, first); same(ns.State.at, 3); assert(has("3 sur 3")); do local shown = 0; C.each(function(w) if w.cells and w.on and w:IsVisible() then shown = shown + 1 end end); same(shown, 1, "the page that has it") end
for id = 6, 14 do MurgoldDB.runs[id] = nil end; ns.Run.changed(first)
-- Before the last boss of the Monastery, in progress: its wing is not known, so nothing to compare
do local kept, wing = MurgoldDB.runs, farm(1, "Monastère écarlate", "dungeon", 1, 600, { instance = 189, boss = {} }); wing.stop = nil; open(wing); assert(has("Aile encore inconnue") and has("Son dernier boss dira laquelle%.") and not has("Premier farm ici")); MurgoldDB.runs = kept; ns.Run.changed(wing) end
local fourth = place(6, 5, 100); MurgoldDB.runs[6] = fourth; ns.State.farm(fourth); assert(C.line(money(2000) .. " habituel ici") and not has(".*la dernière fois"))
-- Another character is named. Three farms here: a page without scrolling has no room for the fourth
MurgoldDB.runs[6] = nil; first.guid, first.who = "Player-2", "Jaina"; ns.Window.draw(); ns.State.farm(second); assert(C.find(when(first) .. " · Jaina"), table.concat(C.texts(MurgoldWindow), "\n"))

-- What they leave is under 1g with copper: the gold and the repairs show theirs too
open(made({ 60, TROLL, 0, 12050 }, {}, { repair = 3080 })); assert(has("1g 20s 50c") and has("30s 80c") and C.line(", il reste 89s 70c")); open(made({ 60, TROLL, 0, 32050 }, {}, { repair = 30000 })); assert(has("3g 20s 50c") and has("3g 00s 00c") and C.line(", il reste 20s 50c"))
open(made({ 60, TROLL, 0, 32050 }, {}, { repair = 3080 })); assert(has("3g 20s") and not has("3g 20s 50c"), "enough is left"); open(made({ 60, TROLL, 0, 12050 }, {})); assert(has("1g 20s") and not has("1g 20s 50c"), "no repairs")
-- Only the gold that the repairs are taken from: at the auction house here, and at the vendor when that is chosen
do
    local dear = { { link = link(30, "Perle"), vendor = 12050, ah = 500000 } }; local one = made({ 60, TROLL, 1, 1 }, {}, { repair = 3080, items = dear })
    open(one); assert(has("1g 20s") and not has("1g 20s 50c") and C.line(", il reste 47g 19s"), table.concat(C.texts(), " | ")); MurgoldDB.prices = "tsm"; C.wait(1); open(one); assert(has("1g 20s 50c") and C.line(", il reste 89s 70c"), table.concat(C.texts(), " | ")); MurgoldDB.prices = nil; C.wait(1)
end
-- The repairs are taken off, below nothing too; the coin is said only when there is some
open(made({ 60, TROLL, 1, 1 }, {}, { repair = 40 })); assert(C.line(", il reste " .. money(60)) and not has("en pièces")); open(made({ 60, TROLL, 0, 100 }, {}, { repair = 140 })); assert(C.line(", il reste " .. C.plain(ns.Prices.signed(-40))) and has("en pièces"))

-- A farm in progress in a wing nobody knows yet is not compared
local wing = farm(1, "Monastère écarlate", "dungeon", 9, 3600, { instance = 189 }); MurgoldDB.runs = { wing }; local now = farm(2, "Monastère écarlate", "dungeon", 1, 600, { instance = 189 }); now.stop = nil
same(#ns.Farms.others(now), 0); now.stop = 1; same(#ns.Farms.others(now), 1)

-- Under the band of the story the first moment has the room of the other lists, and "59 min" does not reach its picture
C.letters = dofile("tests/letters.lua")
for _, theme in ipairs({ "modern", "forever" }) do
    MurgoldDB.theme = theme; UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, MurgoldWindow = {}, {}, {}, {}, nil, nil, nil; T.load(true); ns = T.ns(); ns.open("all")
    MurgoldDB.runs = { made({ 3540, CHIEF, 1, 1 }, { { t = 3540, id = 1, name = "Chef" } }) }; ns.State.farm(MurgoldDB.runs[1]); C.press("Résumé")
    local title = select(3, C.find("Boss et meilleurs objets")); local under, when = C.box(title), C.box(select(3, C.find("59 min"))); local low, picture, top = 0, math.huge, math.huge
    for _, w in ipairs(title.parent.kids) do local b = w.kind == "Texture" and w.shown and C.box(w); if b and w.h == 24 and b[2] <= under[2] and b[2] + 24 >= under[2] + under[4] then low = b[2] + 24 end end
    for _, w in ipairs(title.parent.kids) do
        local b = w.kind == "Texture" and w.shown and C.box(w)
        if b and b[2] >= low and b[2] < low + 30 then top = math.min(top, b[2]); if b[1] > when[1] then picture = math.min(picture, b[1]) end end
    end
    local note = C.box(select(3, C.find("Seul .*"))); assert(note[2] - low >= 2 and top - note[2] - note[4] >= 4, theme .. " around the gray line")
    assert(low > 0 and top - low >= 6, theme .. " under the band: " .. top - low); assert(picture - when[1] - when[3] >= 5, theme .. " before the picture: " .. picture - when[1] - when[3])
end
C.letters = nil

print("ok")

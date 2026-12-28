-- The loot page of a farm: the picture of each item, the colour of its quality, where it sells best.
local T = dofile("tests/window_support.lua")
local C, same, has, link = T.C, T.same, T.has, T.link
MurgoldDB = nil; T.load(true); C.wait(5); T.ns().open()

-- One farm with one item found count times
local function saved(item, count, more)
    item.link = item.link or link(10, "Objet")
    local run = T.farm(1, "Tanaris", "world", 5, 3600, { from = { { npc = 1, looted = 1 } }, items = { item }, ev = { 60, 1, 1, count or 1 } })
    for key, value in pairs(more or {}) do run[key] = value end
    MurgoldDB.runs = { run }; T.ns().Run.changed(run); T.ns().State.farm(run); T.ns().State.set("tab", "loot")
    return run
end
local function price(expected, item, count, more) saved(item, count, more); assert(has(expected), table.concat(C.texts(MurgoldWindow), "\n")) end

-- Where to sell, for one piece; the unit is said when there are several
price("HV 9g 50s · vendeur 10s", { vendor = 1000, ah = 100000 }); price("HV 9g 50s l'unité · vendeur 10s", { vendor = 1000, ah = 100000 }, 2); price("HV 9g 50s", { ah = 100000 })
price("vendeur 1s 50c l'unité, mieux qu'à l'HV %(18c%)", { vendor = 150, ah = 19 }, 59); price("vendeur 95c, mieux qu'à l'HV %(95c%)", { vendor = 95, ah = 100 })
price("vendeur 7s, pas de prix HV", { vendor = 700 }); price("vendeur 50c", { vendor = 50, unsellable = true }); price("vendeur 10s, HV ignoré", { vendor = 1000, ah = 100000, atVendor = true })
price("HV 9g 50s, prix de 8 j · vendeur 10s", { vendor = 1000, ah = 100000, age = 8 }); price("HV 9g 50s · vendeur 10s", { vendor = 1000, ah = 100000, age = 7 })
-- Far above the usual price: more than one and a half times, seen on three days, and worth a word
local function usual(ah, middle, days, more) local item = { vendor = 100, ah = ah, usual = middle, days = days }; for key, value in pairs(more or {}) do item[key] = value end; return item end
price("HV 1g 90s, d'habitude 95s", usual(20000, 10000, 3)); price("HV 1g 42s · vendeur 1s", usual(15000, 10000, 3)); price("HV 1g 90s · vendeur 1s", usual(20000, 10000, 2)); price("HV 1g 90s · vendeur 1s", usual(20000, 10000)); price("HV 9s 50c · vendeur 1s", usual(1000, 200, 9))
price("HV 1g 90s, prix de 20 j · vendeur 1s", usual(20000, 10000, 9, { age = 20 })); price("HV 1g 90s l'unité, prix de 20 j · vendeur 1s", usual(20000, 10000, 9, { age = 20 }), 5); price("HV 1g 90s l'unité, d'habitude 95s", usual(20000, 10000, 3), 5)
-- What the player sold it at lately, after the cut, in place of the vendor price and of the warnings: green from the estimate on, a warning under nine tenths of it
local function sales(...) for _, one in ipairs(MurgoldDB.sales) do one.time = 0 end; for _, one in ipairs({ ... }) do MurgoldDB.sales[#MurgoldDB.sales + 1] = { item = one[4] or "Objet", count = one[1], price = one[2], cut = 0, time = time() - (one[3] or 0) * 86400 } end; T.ns().Run.changed(MurgoldDB.runs[1]) end
local function tone(text) local at, hex; C.each(function(w) if w.kind == "FontString" and w:IsVisible() and C.plain(w.text):find(text) then at = w.text end end, MurgoldWindow); hex = at:match("· |cff(%x%x%x%x%x%x)"); for _, name in ipairs({ "up", "old", "muted" }) do if T.ns().Skin.paint("", name):find(hex, 1, true) then return name end end end
local function mine(copper, words, name) sales({ 10, copper }); price("HV 95s · 10 vendus à " .. words, { vendor = 1000, ah = 10000 }); same(tone("10 vendus"), name) end
mine(95000, "95s", "up"); mine(94990, "94s 99c", "muted"); mine(85500, "85s 50c", "muted"); mine(85490, "85s 49c", "old"); mine(200000, "2g 00s", "up")
sales({ 1, 9000 }, { 20, 180000, 3 }, { 5, 5, 0, "Autre" }); price("HV 95s l'unité · 21 vendus à 90s", { vendor = 1000, ah = 10000 }, 3)
sales({ 1, 9000 }); price("HV 1g 90s · 1 vendu à 90s", usual(20000, 10000, 9, { age = 20 })); price("HV 1g 90s · 1 vendu à 90s", usual(20000, 10000, 9))
-- No word about it where the vendor pays more or no price is known; nor of a sale of 31 days ago, or of another item
price("vendeur 95c, mieux qu'à l'HV %(95c%)", { vendor = 95, ah = 100 }); price("vendeur 7s, pas de prix HV", { vendor = 700 }); price("vendeur 10s, HV ignoré", { vendor = 1000, ah = 100000, atVendor = true })
sales({ 1, 9000, 31 }); price("HV 95s · vendeur 10s", { vendor = 1000, ah = 10000 }); sales({ 1, 9000, 0, "Autre" }); price("HV 95s · vendeur 10s", { vendor = 1000, ah = 10000 })
-- The amounts of the farm stay on the estimate
sales({ 1, 1 }); price("HV 95s · 1 vendu à 1c", { vendor = 1000, ah = 10000 }); same(select(3, T.ns().Farms.numbers(MurgoldDB.runs[1])), 9500)
-- 300 items and thousands of sales: read once, not at each draw
local many, ev = {}, {}
for i = 1, 300 do many[i] = { link = link(1000 + i, "Objet " .. i), vendor = 5, ah = 1000 }; for _, value in ipairs({ 60, 1, i, 1 }) do ev[#ev + 1] = value end end
saved(nil or { vendor = 1 }, 1, { items = many, ev = ev }); local list, read = {}, 0; for i = 1, 3000 do list[i] = { item = "Objet " .. i % 300 + 1, count = 1, price = 950, cut = 0, time = time() } end
MurgoldDB.sales = setmetatable({}, { __index = function(_, i) read = read + 1; return list[i] end, __len = function() return #list end })
T.ns().Window.draw(); assert(has("HV 9s 50c · 10 vendus à 9s 50c")); assert(read >= 3000 and read < 3010, read); for _ = 1, 5 do T.ns().Run.changed(MurgoldDB.runs[1]); T.ns().Window.draw() end; assert(read < 3010, read); MurgoldDB.sales = {}; same(#C.reported, 0)

-- The picture of the item in a line of the colour of its quality: the link names the quality, older ones have the colour. Its blue is lighter than the one of the game
local function drawn()
    local file, edge
    C.each(function(w) if w.kind == "Texture" and w.sub == 7 and w.coord and w.file and C.box(w)[3] == 29 then file = w.file elseif w.kind == "Texture" and w.color and C.box(w)[3] == 31 and C.box(w)[4] == 31 then edge = w.color end end, MurgoldWindow)
    return file, edge and ("%02x%02x%02x"):format(math.floor(edge[1] * 255 + .5), math.floor(edge[2] * 255 + .5), math.floor(edge[3] * 255 + .5))
end
local function look(text, file, edge) saved({ link = text, vendor = 1 }); local a, b = drawn(); same(a, file, text); same(b, edge, text) end
local function named(quality) return "|cnIQ" .. quality .. ":|Hitem:10::::::::::::|h[Objet]|h|r" end
look(link(10, "Objet", "1eff00"), 100010, "1eff00"); look(named(2), 100010, "1eff00"); look(link(10, "Objet", "0070dd"), 100010, "4aa0ff"); look(named(3), 100010, "4aa0ff"); look(named(9), 100010, "ffffff")
do local _, _, label = C.find("Objet", 1, MurgoldWindow); assert(label.text:find("^|cffffffff"), label.text) end
-- No picture: the question mark of the game. Never an error
local icon = C_Item.GetItemIconByID
for _, answer in ipairs({ function() end, function() error("client") end }) do C_Item.GetItemIconByID = answer; look(named(1), 134400, "ffffff") end
C_Item.GetItemIconByID = icon
-- Coin has its own, and no second line
saved({ vendor = 1 }, 1, { ev = { 60, 1, 0, 500 } }); local file, edge = drawn(); assert(tostring(file):find("Coin")); same(edge, "ffd100"); assert(has("Pièces") and not has("vendeur.*"))

-- A bar behind each item, for its part of the best one
saved({ vendor = 1000 }, 1, { ev = { 60, 1, 0, 4000, 60, 1, 1, 1 } }); local bars = {}; C.each(function(w) if w.kind == "Texture" and w.color and w.color[4] == .2 and C.box(w)[4] == 37 then bars[#bars + 1] = C.box(w)[3] end end, MurgoldWindow); same(#bars, 2); same(bars[1], 385); same(bars[2], 96.25)
-- Two items without a click change places under the mouse: the tooltip is the one of the item that is there now
local run = saved({ link = link(10, "Premier"), vendor = 1000 }); run.items[2] = { link = link(11, "Second"), vendor = 900 }; T.ns().Run.add(run, 61, 1, 2, 1); T.ns().Window.draw()
C.move(C.find("Premier")); same(T.tooltip(), "[Premier]"); T.ns().Run.add(run, 62, 1, 2, 1); T.ns().Window.draw(); same(T.tooltip(), "[Second]")

-- A long name is cut, its number is not and stays before the gold
for _, one in ipairs({ { ("Long "):rep(20), true }, { "Court", false } }) do
    saved({ link = link(10, one[1]), vendor = 1000 }, 12); local _, _, name = C.find(one[1]:sub(1, -2) .. ".", 1, MurgoldWindow); local count, own = T.at("× 12"), C.box(name)
    local gold; C.each(function(w) if w.number and C.plain(w.text) == "1g 20s" and math.abs(C.box(w)[2] - own[2]) < 5 then gold = C.box(w) end end, MurgoldWindow)
    same((name.w or 0) > 0, one[2], "cut"); assert(math.abs(own[1] + own[3] + 4 - count[1]) < .01 and count[1] + count[3] <= gold[1] - 8, one[1])
end
-- A double click on an item changes one item, though the list is sorted again under the mouse; a click later, or another one on the same item, counts
do
    local run = saved({ vendor = 1 }, 1, { items = { { link = link(1, "Perle"), vendor = 1, ah = 90000 }, { link = link(2, "Rubis"), vendor = 1, ah = 80000 } }, ev = { 60, 1, 1, 1, 60, 1, 2, 1 } })
    C.wait(1); local x, y = C.find("Perle"); C.click(x, y); assert(run.items[1].atVendor); C.click(x, y); same(run.items[2].atVendor, nil, "the one that came under the mouse")
    C.wait(1); C.click(x, y); same(run.items[2].atVendor, true, "a second later"); C.press("Rubis"); same(run.items[2].atVendor, nil, "back at once")
end

print("ok")

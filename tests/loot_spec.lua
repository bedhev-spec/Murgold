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
price("HV 1g 90s, d'habitude 95s · vendeur 1s", usual(20000, 10000, 3)); price("HV 1g 42s · vendeur 1s", usual(15000, 10000, 3)); price("HV 1g 90s · vendeur 1s", usual(20000, 10000, 2)); price("HV 1g 90s · vendeur 1s", usual(20000, 10000)); price("HV 9s 50c · vendeur 1s", usual(1000, 200, 9))
price("HV 1g 90s, prix de 20 j · vendeur 1s", usual(20000, 10000, 9, { age = 20 })); price("HV 1g 90s l'unité, prix de 20 j · vendeur 1s", usual(20000, 10000, 9, { age = 20 }), 5); price("HV 1g 90s l'unité, d'habitude 95s · vendeur 1s", usual(20000, 10000, 3), 5)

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
saved({ vendor = 1000 }, 1, { ev = { 60, 1, 0, 4000, 60, 1, 1, 1 } }); local bars = {}; C.each(function(w) if w.kind == "Texture" and w.color and w.color[4] == .2 and C.box(w)[4] == 37 then bars[#bars + 1] = C.box(w)[3] end end, MurgoldWindow); same(#bars, 2); same(bars[1], 329); same(bars[2], 82.25)
-- Two items without a click change places under the mouse: the tooltip is the one of the item that is there now
local run = saved({ link = link(10, "Premier"), vendor = 1000 }); run.items[2] = { link = link(11, "Second"), vendor = 900 }; T.ns().Run.add(run, 61, 1, 2, 1); T.ns().Window.draw()
C.move(C.find("Premier")); same(T.tooltip(), "[Premier]"); T.ns().Run.add(run, 62, 1, 2, 1); T.ns().Window.draw(); same(T.tooltip(), "[Second]")

-- A long name is cut, its number is not and stays before the gold
for _, one in ipairs({ { ("Long "):rep(20), true }, { "Court", false } }) do
    saved({ link = link(10, one[1]), vendor = 1000 }, 12); local _, _, name = C.find(one[1]:sub(1, -2) .. ".", 1, MurgoldWindow); local count, own = T.at("× 12"), C.box(name)
    local gold; C.each(function(w) if w.number and C.plain(w.text) == "1g 20s" and math.abs(C.box(w)[2] - own[2]) < 5 then gold = C.box(w) end end, MurgoldWindow)
    same((name.w or 0) > 0, one[2], "cut"); assert(math.abs(own[1] + own[3] + 4 - count[1]) < .01 and count[1] + count[3] <= gold[1] - 8, one[1])
end
print("ok")

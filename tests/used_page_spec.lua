-- The consumables of a farm on its page, under the buffs, in both looks. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm = T.C, T.same, T.has, T.farm
C_Spell = { GetSpellInfo = function(id) return { name = "Aura " .. id, iconID = 135000 + id } end }

local ns
-- The pictures of a row, from left to right: what the mouse finds there. The loot of the page is further down.
local function areas(what)
    local list, row = {}, select(3, C.find(what == "spell" and "Buffs" or "Conso%.", 1, MurgoldWindow))
    local y = row and C.box(row)[2] or -99
    C.each(function(w) if w.show and w.link and tostring(w.link):find(what) and math.abs(C.box(w)[2] - y) < 15 then list[#list + 1] = w end end, MurgoldWindow)
    table.sort(list, function(a, b) return C.box(a)[1] < C.box(b)[1] end)
    return list
end
local function ids() local list = {}; for i, w in ipairs(areas("item")) do list[i] = w.link:match("item:(%d+)") end return table.concat(list, " ") end
local function counts() local list = {}; C.each(function(w) if w.outlined then list[#list + 1] = w end end, MurgoldWindow); table.sort(list, function(a, b) return C.box(a)[1] < C.box(b)[1] end); for i, w in ipairs(list) do list[i] = w.text end return table.concat(list, " ") end
local function hover(x, y) C.move(x, y); local text = T.tooltip(); C.move(1, 1); return text end
local function over(area) local box = C.box(area); return hover(box[1] + 5, box[2] + 5) end
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local NOTE = "\nD'après le dernier scan de l'HV.\n" .. "Jamais compté dans l'or de ce farm."

for _, theme in ipairs({ "modern", "forever" }) do
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, nil, nil, {}, nil
    MurgoldDB = { v = 1, theme = theme == "forever" and theme or nil }
    T.load(true); ns = T.ns(); ns.open()
    local function item(id, ah) return { link = T.link(id, "Objet " .. id), vendor = 9, ah = ah } end
    local items = { item(1), item(2, 500), item(3, 100), item(4) }
    -- Item 4 three times, 3 twice, 2 once; 1 is loot
    local run = farm(1, "ZF", "dungeon", 5, 3600, { items = items, ev = { 60, 1, 0, 10000, 70, 1, 1, 1 }, used = { 5, 4, 6, 3, 7, 4, 8, 2, 9, 3, 10, 4 }, buffs = { { id = 1, t = 3600 }, { id = 2, t = 3600 } } })
    local function show(more) for key, value in pairs(more or {}) do run[key] = value end; MurgoldDB.runs = { run }; ns.Run.changed(run); ns.State.farm(run); ns.State.set("tab", "sum") end
    show()

    -- The most valuable first, what has no price last. A number from two on. Under the buffs, the pictures under theirs
    same(ids(), "2 3 4"); same(counts(), "2 3"); same(#areas("spell"), 2)
    local first, buff = C.box(areas("item")[1]), C.box(areas("spell")[1]); same(first[1], buff[1], "in one column"); same(first[2], buff[2] + 28); same(first[3], 22); same(C.box(areas("item")[2])[1], first[1] + 26)
    same(over(areas("item")[1]), "[Objet 2] | Utilisé 1 fois\nvaleur " .. money(500)); same(over(areas("item")[2]), "[Objet 3] | Utilisé 2 fois\nvaleur " .. money(200)); same(over(areas("item")[3]), "[Objet 4] | Utilisé 3 fois")
    -- The full price, only told: 500 + 2 x 100, and the gold of the farm is what its loot makes
    local x, y, label = C.find("valeur", 1, MurgoldWindow); assert(has((money(700):gsub("%p", "%%%0"))), theme); same(hover(x, y), "6 consommables utilisés\n1 objet sans prix HV" .. NOTE)
    same(ns.Run.totals(run).vendor, 10009); assert(has(money(10009))); same(label.tint[1], ns.Skin.color.muted[1])
    local _, _, name = C.find("Conso%.", 1, MurgoldWindow); same(over(name), "Consommables")

    -- A short buff: for how long, in seconds or minutes. The name of the row above says what it cannot show
    show({ items = { { link = T.link(2459, "Objet 2459"), vendor = 9, ah = 100 }, { link = T.link(13457, "Objet 13457"), vendor = 9 } }, used = { 5, 1, 100, 1, 200, 1, 300, 2, 900, 2 } })
    same(over(areas("item")[1]), "[Objet 2459] | Utilisé 3 fois\nSon buff : 45 s au plus\nvaleur " .. money(300)); same(over(areas("item")[2]), "[Objet 13457] | Utilisé 2 fois\nSon buff : 4 min au plus")
    same(over(select(3, C.find("Buffs", 1, MurgoldWindow))), "Le jeu cache tes buffs en combat : un buff qui\ncommence et finit dans le même combat n'apparaît pas.\nUn buff de moins d'une minute non plus.")
    -- "At most" is never less than it was: 75 s, then 270 s
    show({ used = { 5, 1, 100, 1, 200, 1, 300, 1, 400, 1 } }); same(over(areas("item")[1]):match("Son buff[^\n]+"), "Son buff : 2 min au plus"); local often = {}; for i = 1, 18 do often[i * 2 - 1], often[i * 2] = i * 60, 1 end
    show({ used = often }); same(over(areas("item")[1]):match("Son buff[^\n]+"), "Son buff : 5 min au plus"); show({ items = items })

    -- No price at all: a dash. One use
    show({ used = { 5, 4 } }); x, y = C.find("valeur", 1, MurgoldWindow); same(hover(x, y), "1 consommable utilisé\n1 objet sans prix HV" .. NOTE); same(counts(), ""); local dash
    C.each(function(w) if w.kind == "FontString" and w.text == "—" and math.abs(C.box(w)[2] + C.box(w)[4] / 2 - y) < 3 then dash = true end end, MurgoldWindow); assert(dash, "a dash")
    -- Counted at the vendor: the auction price all the same
    show({ used = { 5, 2 } }); C.addons.Auctionator = nil; C.wait(1); ns.Window.draw(); assert(has(money(500)), "at vendor prices"); x, y = C.find("valeur", 1, MurgoldWindow); same(hover(x, y), "1 consommable utilisé" .. NOTE); C.addons.Auctionator = true; C.wait(1)

    -- More than there is room for: the rest behind a number, with its names
    local many, uses = { item(1) }, {}
    for i = 1, 20 do many[i + 1] = item(100 + i, 1000 - i); uses[#uses + 1], uses[#uses + 2] = i, i + 1 end
    show({ items = many, used = uses }); local seen = areas("item"); assert(#seen >= 5 and #seen < 20, #seen); same(seen[1].link, many[2].link)
    local px, py, plus = C.find("%+" .. 20 - #seen, 1, MurgoldWindow); assert(plus, "the rest"); local rest = hover(px, py)
    same(select(2, rest:gsub("Objet", "")), 20 - #seen); assert(rest:find("Objet 120 × 1")); local last, text = C.box(seen[#seen]), C.box(plus); assert(last[1] + last[3] < text[1] and text[1] + text[3] + 8 <= C.box(select(3, C.find("valeur", 1, MurgoldWindow)))[1])
    -- As many as fit: no number behind them
    local fit = #seen; while #uses > 2 * fit do uses[#uses] = nil end; show({ used = uses }); same(#areas("item"), fit); assert(not has("%+%d+"))

    -- Behind a picture of the place the amount ends where the page ends; in a frame, without one, as far from its edge as the names
    for _, instance in ipairs({ 209, 2994 }) do
        show({ items = items, used = { 5, 2 }, instance = instance }); local x, y = C.find("valeur", 1, MurgoldWindow); local rims, edge = {}, 0
        C.each(function(w) if w.kind == "Texture" and w.layer == "BACKGROUND" and w.sub == 5 and w.color and w:IsVisible() then rims[#rims + 1] = C.box(w) end end, MurgoldWindow)
        C.each(function(w) if w.kind == "FontString" and w.text ~= "" and math.abs(C.box(w)[2] + C.box(w)[4] / 2 - y) < 3 then edge = math.max(edge, C.box(w)[1] + C.box(w)[3]) end end, select(3, C.find("Conso%.", 1, MurgoldWindow)).parent)
        local name = C.box(select(3, C.find("Conso%.", 1, MurgoldWindow)))
        if instance == 209 then same(#rims, 0); same(edge - name[1], ns.Blocks.WIDTH) else same(#rims, 4); same(name[1] - rims[1][1], 10); same(rims[1][1] + rims[1][3] - edge, 10) end
    end
    run.instance = nil
    -- During the farm too, when the buffs do not show yet, nor for how long one was there: its seconds are up to 3 s late
    C.wait(5); SlashCmdList.MURGOLD("rec"); local live = ns.Recorder.current(); live.items, live.used, live.buffs = { item(2459, 500) }, { 0, 1 }, { { id = 1, t = 1 } }; ns.Run.changed(live); ns.State.farm(live); ns.State.set("tab", "sum")
    same(ids(), "2459", "in progress"); assert(not has("Buffs")); same(over(areas("item")[1]), "[Objet 2459] | Utilisé 1 fois\nvaleur " .. money(500)); C.wait(5); SlashCmdList.MURGOLD("rec")

    -- No row: nobody looked, nothing used, a damaged list, the setting off. Without buffs it stays, in the same column
    show({ items = items }); for why, used in pairs({ ["nobody looked"] = false, ["nothing used"] = {}, ["damaged"] = "x", ["no such item"] = { 1, 99 } }) do show({ used = used or "none" }); if not used then run.used = nil; ns.Window.draw() end; assert(not has("Conso%.") and not has("valeur") and has("Buffs"), why) end
    show({ used = { 5, 2 } }); MurgoldDB.noBuffs = true; ns.Window.draw(); assert(not has("Conso%.") and not has("Buffs"), "the setting off"); MurgoldDB.noBuffs = nil
    run.buffs = nil; show(); same(ids(), "2"); same(C.box(areas("item")[1])[1], first[1]); same(C.box(areas("item")[1])[2], buff[2])
    same(#C.reported, 0, tostring(C.reported[1]))
end
print("ok")

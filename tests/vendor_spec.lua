-- Without a price addon: farms are compared at vendor prices, never at both in one list. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm, shop = T.C, T.same, T.has, T.farm, T.shop
local ns, State, Farms
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local function begin(theme) MurgoldDB = nil; T.load(true); MurgoldDB.theme = theme; T.load(false); ns = T.ns(); State, Farms = ns.State, ns.Farms; C.wait(5) end
-- An addon that comes or goes: seen from the next frame on.
local function addon(on) Auctionator = on and shop or nil; C.wait(1); ns.Window.draw() end
-- Coins and a staff that is worth a hundred times more at the auction house. unpriced: recorded without a price addon.
local function gave(id, place, kind, ago, coins, staffs, unpriced, more)
    local run = farm(id, place, kind, ago, 3600, { noAH = unpriced or nil, from = { { npc = 8127, looted = 20 } }, items = { { link = T.link(10, "Bâton", "1eff00"), vendor = 1000, ah = not unpriced and 100000 or nil } }, ev = { 60, 1, 0, coins } })
    for i = 1, staffs do for _, value in ipairs({ 60 + i, 1, 1, 1 }) do run.ev[#run.ev + 1] = value end end
    for key, value in pairs(more or {}) do run[key] = value end
    return run
end
local function set(runs) MurgoldDB.runs = runs; ns.Run.changed({}) end
-- The rows of the list, each with its amounts from left to right.
local function rows()
    local list = {}
    C.each(function(w)
        if not (w.kind == "Button" and w.cells) then return end
        local line = { C.plain(w.name.text) }
        for _, cell in ipairs(w.cells) do if cell.shown then line[#line + 1] = C.plain(cell.text) end end
        list[#list + 1] = table.concat(line, " ")
    end, MurgoldWindow)
    return table.concat(list, ", ")
end
local function row(name, ...) local list = { name }; for _, copper in ipairs({ ... }) do list[#list + 1] = copper == "—" and copper or money(copper) end return table.concat(list, " ") end

for _, theme in ipairs({ "modern", "forever" }) do
    -- "Rich" is the best at the auction house, "Coins" at the vendor
    begin(theme); set({ gave(1, "Rich", "world", 6, 1000, 5), gave(2, "Coins", "world", 5, 9000, 0), gave(3, "Bare", "world", 4, 4000, 1, true) })
    addon(true); ns.open("all"); same(rows(), row("Bare", "—", 5000, "—") .. ", " .. row("Coins", 9000, 9000, 9000) .. ", " .. row("Rich", 476000, 6000, 476000), theme)
    C.press("Or %(HV%)"); same(rows():match("^%a+"), "Rich"); assert(has("HV par heure") and not has("Vendeur par heure"))
    -- It goes: the same list, in the same order of the same column, at vendor prices. The farm without auction prices counts too
    addon(false); same(rows(), row("Coins", 9000, 9000) .. ", " .. row("Rich", 6000, 6000) .. ", " .. row("Bare", 5000, 5000)); assert(has("Or vendeur") and has("Vendeur par heure") and not has("Or %(HV%)") and not has("HV par heure"))
    C.press("Vendeur par heure"); same(State.sort, "rate"); C.wait(1); C.press("Vendeur par heure"); same(rows():match("^%a+"), "Bare", "back to front")
    C.press("Par date"); C.wait(1); same(State.sort, "date"); assert(has("3 farms") and has(money(20000)), "the band adds up all three")
    addon(true); same(rows(), row("Bare", "—", 5000, "—") .. ", " .. row("Coins", 9000, 9000, 9000) .. ", " .. row("Rich", 476000, 6000, 476000), "back"); same(C.reported[1], nil)
end

-- One farm: compared at vendor prices, with its own auction prices when it has them
begin(); set({ gave(1, "Ici", "world", 50, 2000, 9), gave(2, "Ici", "world", 40, 4000, 0, true), gave(3, "Ici", "world", 30, 6000, 0), gave(4, "Ici", "world", 20, 7000, 1), gave(5, "Ici", "world", 10, 3000, 2, true) })
local runs = MurgoldDB.runs
ns.open("all"); addon(false); State.farm(runs[4])
assert(has("Or via vendeur") and has(money(8000)) and has("Or estimé avec HV") and has(money(102000)) and has("Vendeur par heure", MurgoldWindow)); same(ns.Run.usual(runs, runs[4], "vendor"), 6000); same(ns.Run.usual(runs, runs[4], "ah"), nil, "two farms with auction prices")
assert(C.line(money(8000) .. " par heure") and C.line(money(6000) .. " habituel ici"), C.texts and table.concat(C.texts(), "\n")); assert(has("Prix HV du .*"), "of its own amount")
do local n, b = 0, T.at("Verts et mieux × 1"); C.each(function(w) if w.kind == "FontString" and C.plain(w.text or "") == money(1000) and math.abs(C.box(w)[2] + C.box(w)[4] / 2 - b[2] - b[4] / 2) < 1 then n = n + 1 end end); same(n, 2, "the parts of the first amount, and per hour") end
State.farm(runs[5]); assert(not has("Or estimé avec HV") and C.line(money(5000) .. " par heure") and C.line("dont " .. money(3000) .. " en pièces") and has("L'addon de prix n'est pas chargé : farms comparés aux prix vendeur%."))
C.press("Butin"); assert(has("Total au vendeur")); State.farm(runs[4]); C.press("Butin"); assert(has("Total, taxe HV de 5 %% déduite") and has(money(102000))); C.press("Résumé")
State.farm(runs[1]); assert(has("Vendeur par heure")); set({ gave(1, "Seul", "world", 9, 500, 0, true) }); State.farm(MurgoldDB.runs[1]); assert(has("Le prochain sera comparé à celui%-ci%.") and not has("Sans prix HV.*")); addon(true); assert(has("Sans prix HV, il ne sera pas comparé%."))
-- Two farms only: the one before, at vendor prices too
set({ gave(1, "Deux", "world", 9, 2000, 9), gave(2, "Deux", "world", 5, 4000, 0) }); addon(false); State.farm(MurgoldDB.runs[2]); assert(C.line(money(11000) .. " / h la dernière fois")); addon(true); assert(C.line(money(857000) .. " / h la dernière fois"))
-- What is kept is worked out again
do local calls, f = 0, nil; f = Farms.kept(function() calls = calls + 1; return ns.Sources.kind() end, true); addon(false); same(f(), "vendor"); f(); same(calls, 1); addon(true); same(f(), "ah"); f(); same(calls, 2) end
-- The same page with the addon: as always
set(runs); State.farm(runs[4]); assert(C.line(money(102000) .. " par heure") and not has(".*habituel ici") and has(money(8000)))

-- The farms of a session, and the kind of price asked once in a frame, not once for each farm
begin(); local mine = ns.Purse.current(); set({ gave(1, "Session", "world", 0, 3000, 1, true, { start = mine.start, stop = mine.start + 3600, clock = { 0, mine.start } }) }); C.wait(3600); ns.open("ses"); addon(true); assert(not has(money(4000))); addon(false); assert(has(money(4000)) and has("Vendeur"))
local many = {}; for i = 1, 200 do many[i] = gave(i, "P" .. i, "world", 300 - i, i * 100, 0, true) end; set(many); State.set("page", "all"); State.order("sort", "gold", false); C.wait(1)
local asked, now = 0, ns.Sources.now; ns.Sources.now = function() asked = asked + 1; return now() end; ns.Run.changed(many[1]); ns.Window.draw(); same(asked <= 1, true, asked); ns.Sources.now = now
-- The choice of the player counts at once, in the same frame
Auctionator = shop; C.wait(1); same(ns.Sources.kind(), "ah"); MurgoldDB.prices = "tsm"; same(ns.Sources.kind(), "vendor"); MurgoldDB.prices = nil; same(ns.Sources.kind(), "ah"); same(C.reported[1], nil)

-- Dungeons: with the addon "Rich" comes first and "Bare" has no amount; without it all have one, at vendor prices, and "Rich" is the last
local function dungeons()
    local list = {}; for i = 1, 3 do list[#list + 1] = gave(i, "Rich", "dungeon", 100 - i, 1000 * i, 1); list[#list + 1] = gave(10 + i, "Coins", "dungeon", 80 - i, 9000, 0); list[#list + 1] = gave(20 + i, "Bare", "dungeon", 60 - i, 4000, 1, true) end; return list
end
local AT, Dungeons = { Rich = 1, Coins = 2, Bare = 3 }, nil
for _, theme in ipairs({ "modern", "forever" }) do
    begin(theme); set(dungeons()); Dungeons = ns.Dungeons; runs = MurgoldDB.runs; addon(true); ns.open("places"); State.placeSort = "rate"; ns.Window.draw()
    same(rows(), table.concat({ "Rich 3 " .. money(97000) .. " " .. money(97000), "Coins 3 " .. money(9000) .. " " .. money(9000), "Bare 3 — —" }, ", "), theme); State.set("place", ns.Run.spot(runs[AT.Bare])); assert(has("Pas encore de graphique pour ce donjon.") and has("Il faut un farm de 5 min ou plus, avec un addon de prix%.") and has("3 farms non comptés%."))
    addon(false); same(rows(), table.concat({ "Coins 3 " .. money(9000) .. " " .. money(9000), "Bare 3 " .. money(5000) .. " " .. money(5000), "Rich 3 " .. money(3000) .. " " .. money(3000) }, ", "))
    assert(has("Vendeur par heure") and has("Vendeur par farm") and not has(".*HV.*", MurgoldWindow), "no word about the auction house"); assert(not has("Pas encore de graphique.*") and not has(".*non comptés?%.") and has("D'après tes 20 derniers farms de chaque donjon, aux prix vendeur%.") and C.find("Farm par farm"))
    -- The graphs and the finds of a farm with auction prices: at vendor prices too, and back at auction prices with the addon
    State.set("place", ns.Run.spot(runs[AT.Rich])); local gave_ = Dungeons.gave(State.place); same(gave_.items[1].ah, 6000, "the coins first"); same(gave_.items[2].ah, 3000); same(gave_.sources[1].ah, 9000); same(C.plain(ns.Text.item(gave_.items[2].item)), "Bâton")
    local function hover() local x, y = C.find("Farm par farm", 1, MurgoldWindow); C.move(x + 300, y + 100); return T.tooltip() end
    assert(hover():find("Dernier[^|]* = " .. money(4000) .. " | ") and hover():find("Pire[^|]* = " .. money(2000) .. "$"), hover()); C.press("Farm par farm"); assert(hover():find("Vendeur par heure = ", 1, true) and hover():find("Or vendeur = ", 1, true) and not hover():find("HV", 1, true), hover())
    local function latest() return (table.concat(C.texts(), " / "):match("Derniers farms / (.*) / D'après"):gsub("%d+ sept%., [%d:]+ · 1 h 00 / ", "")) end
    same(latest(), table.concat({ "Vendeur par heure", money(4000), money(3000), money(2000) }, " / "))
    do local x, y = C.find("Farm par farm", 1, MurgoldWindow); C.move(x - 50, y + 100); local tip = T.tooltip(); for _, line in ipairs({ "Vendeur par heure = " .. money(3000), "Pièces, gris et blancs = " .. money(2000) .. " / h", "Verts et mieux = " .. money(1000) .. " / h", "Or vendeur = " .. money(3000), "Bâton " .. money(1000) }) do assert(tip:find(line, 1, true), line .. " in " .. tip) end end
    State.set("place", ns.Run.spot(runs[AT.Bare])); same(latest(), table.concat({ "Vendeur par heure", money(5000), money(5000), money(5000) }, " / "), "without auction prices they count too"); State.set("place", ns.Run.spot(runs[AT.Rich]))
    addon(true); assert(hover():find("HV par heure = ", 1, true) and hover():find("Or (HV) = ", 1, true), hover()); same(Dungeons.gave(State.place).items[1].ah, 285000); same(Dungeons.get(State.place).usual.rate, 97000); same(ns.Run.totals(runs[AT.Rich]).ah, 96000, "the farm itself is as before"); same(C.reported[1], nil)
end
-- Just after an addon comes: all the farms are without auction prices, and no page says that they are too few or not there
begin(); do local list = {}; for i = 1, 4 do list[i] = gave(i, "Avant", "dungeon", 9 - i, 4000, 0, true, { guid = ns.Purse.current().guid }) end; set(list) end
addon(true); ns.open("places"); same(rows(), "Avant 4 — —"); assert(has("Seul") and not has(".*trop peu de farms.*")); ns.open("gold"); assert(has("Aucun farm d'au moins 5 min sur la période%.") and has("Aucun farm d'au moins 15 min sur la période%.") and has("Seuls les farms avec prix HV comptent%.")); addon(false); assert(has("Avant") and has("Aucun farm d'au moins 15 min sur la période%.") and not has("Seuls les farms.*"))
-- One of four has them: too few
MurgoldDB.runs[4].noAH = nil; ns.Run.changed(MurgoldDB.runs[4]); addon(true); ns.open("places"); assert(has("Seul .* trop peu de farms")); MurgoldDB.runs[4].noAH = true; ns.Run.changed(MurgoldDB.runs[4]); addon(false)
-- An addon that is ready late, without a click: the window follows at its next look, not after ten seconds
ns.open("all"); assert(has("Or vendeur")); C.wait(10 - GetTime() % 10 + .5); assert(has("Or vendeur")); Auctionator = shop; C.wait(3); assert(has("Or %(HV%)"))
-- Too short: the reason does not speak of an addon
set({ gave(1, "Court", "dungeon", 5, 100, 0, true, { seconds = 200 }) }); addon(false); State.set("place", ns.Run.spot(MurgoldDB.runs[1])); assert(has("Il faut un farm de 5 min ou plus%.") and has("1 farm non compté%."))

-- My gold: the best dungeon and the best farm of the open world, at the prices of now
begin(); runs = dungeons(); for _, run in ipairs({ gave(40, "Loin", "world", 9, 500, 8), gave(41, "Près", "world", 8, 9500, 0, true) }) do runs[#runs + 1] = run end; for _, run in ipairs(runs) do run.guid = ns.Purse.current().guid end; set(runs)
local function best() local of = ns.Best.of(ns.Purse.current().guid, 0); return ("%s %d, %s %d"):format(of.dungeon.place, of.dungeon.rate, of.world.run.place, of.world.rate) end
addon(true); ns.open("gold"); MurgoldDB.period = "year"; ns.Window.draw(); same(best(), "Rich 97000, Loin 760500"); assert(has("estimé aux prix HV") and has("HV par heure.*") and has("Or réel du personnage.*prix HV.*"))
addon(false); same(best(), "Coins 9000, Près 9500"); assert(has("aux prix vendeur") and has("Vendeur par heure.*") and has(money(9500)) and not has(".*HV.*", MurgoldWindow)); addon(true); same(best(), "Rich 97000, Loin 760500"); same(C.reported[1], nil)

-- Enemies: "A" gave staffs, "B" coins. Without the addon "B" is first, a farm without auction prices counts, and the finds are at vendor prices
local function by(npc, run) run.from[1] = { npc = npc, looted = 20 }; return run end
begin(); MurgoldDB.npc = { [1] = "A", [2] = "B" }; set({ by(1, gave(1, "Ici", "world", 9, 0, 3)), by(2, gave(2, "Ici", "world", 8, 8000, 0)), by(2, gave(3, "Là", "world", 7, 20000, 1, true)) })
addon(true); ns.open("mobs"); same(rows(), "A " .. money(285000) .. " 20 " .. money(14250) .. ", B " .. money(29000) .. " 40 " .. money(725)); State.set("mob", 1); same(ns.Enemies.items(1)[1].ah, 285000)
addon(false); same(rows(), "B " .. money(29000) .. " 40 " .. money(725) .. ", A " .. money(3000) .. " 20 " .. money(150)); same(ns.Enemies.items(1)[1].ah, 3000); assert(C.line(money(150) .. " par cadavre") and has("Or via vendeur") and has("L'addon de prix n'est pas chargé : or aux prix vendeur%.") and not has(".*HV.*", MurgoldWindow), table.concat(C.texts(), " / "))
addon(true); assert(has("Or estimé avec HV") and has(money(285000))); same(C.reported[1], nil)
-- An enemy of two places, and one only in farms without auction prices
MurgoldDB.npc[3] = "C"; set({ by(1, gave(1, "Ici", "world", 9, 0, 3)), by(1, gave(2, "Là", "world", 8, 1000, 1)), by(3, gave(3, "Là", "world", 7, 7000, 0, true)) }); State.set("mob", 1)
same(rows(), "A " .. money(381000) .. " 40 " .. money(9525) .. ", C — 20 —"); assert(has(money(96000)))
addon(false); same(rows(), "C " .. money(7000) .. " 20 " .. money(350) .. ", A " .. money(5000) .. " 40 " .. money(125)); assert(has("Où") and has(money(3000)) and has(money(2000)) and not has(money(96000)), "each place too")

print("ok")

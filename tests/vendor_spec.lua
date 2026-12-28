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
State.farm(runs[5]); assert(not has("Or estimé avec HV") and C.line(money(5000) .. " par heure") and C.line("dont " .. money(3000) .. " en pièces") and has("L'addon de prix n'est pas chargé : farms comparés aux prix vendeur%."))
C.press("Butin"); assert(has("Total au vendeur")); State.farm(runs[4]); C.press("Butin"); assert(has("Total, taxe HV de 5 %% déduite") and has(money(102000))); C.press("Résumé")
State.farm(runs[1]); assert(has("Vendeur par heure")); set({ gave(1, "Seul", "world", 9, 500, 0, true) }); State.farm(MurgoldDB.runs[1]); assert(has("Le prochain sera comparé à celui%-ci%.") and not has("Sans prix HV.*")); addon(true); assert(has("Sans prix HV, il ne sera pas comparé%."))
-- The same page with the addon: as always
set(runs); State.farm(runs[4]); assert(C.line(money(102000) .. " par heure") and not has(".*habituel ici") and has(money(8000)))

-- The farms of a session, and the kind of price asked once in a frame, not once for each farm
begin(); local mine = ns.Purse.current(); set({ gave(1, "Session", "world", 0, 3000, 1, true, { start = mine.start, stop = mine.start + 3600, clock = { 0, mine.start } }) }); C.wait(3600); ns.open("ses"); addon(true); assert(not has(money(4000))); addon(false); assert(has(money(4000)) and has("Vendeur"))
local many = {}; for i = 1, 200 do many[i] = gave(i, "P" .. i, "world", 300 - i, i * 100, 0, true) end; set(many); State.set("page", "all"); State.order("sort", "gold", false); C.wait(1)
local asked, now = 0, ns.Sources.now; ns.Sources.now = function() asked = asked + 1; return now() end; ns.Run.changed(many[1]); ns.Window.draw(); same(asked <= 1, true, asked); ns.Sources.now = now
-- The choice of the player counts at once, in the same frame
Auctionator = shop; C.wait(1); same(ns.Sources.kind(), "ah"); MurgoldDB.prices = "tsm"; same(ns.Sources.kind(), "vendor"); MurgoldDB.prices = nil; same(ns.Sources.kind(), "ah"); same(C.reported[1], nil)

print("ok")

-- The enemies of all farms: sums, averages, order, the detail of one, and what a change in a farm does. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, farm = T.C, T.same, T.has, T.tooltip, T.farm
T.load(true)
local ns = T.ns()
local Enemies = ns.Enemies
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local function listed()
    local names = {}
    C.each(function(w) if w.kind == "Button" and w.cells then names[#names + 1] = w.name.text end end)
    return table.concat(names, " ")
end
local function press(...) for _, one in ipairs({ ... }) do C.press(one) end end

-- No farm yet
ns.open(); press("Ennemis"); assert(has("0 ennemi") and has("Aucun ennemi. Ils viennent des farms que tu notes.") and has("Choisis un ennemi dans la liste.")); C.escape()

MurgoldDB.npc[8127], MurgoldDB.npc[7272] = "Antu'sul", "Troll"
MurgoldDB.runs = { farm(1, "Zul'Farrak", "dungeon", 50, 3600), farm(2, "Tanaris", "world", 40, 3600), farm(3, "Zul'Farrak", "dungeon", 30, 3600, { noAH = true }) }
MurgoldDB.runs[2].items[1].ah = 50000 -- each farm keeps its own prices
ns.Run.changed(MurgoldDB.runs[1]); local one = Enemies.get(8127)
local coin, first, second = 10000, 95000, 47500 -- the staff, less the 5 % of the auction house
same(one.looted, 12); same(one.ah, 3 * coin + first + second + first); same(one.vendor, 3 * 11000); same(one.each, one.ah / 12); same(one.places[1][1], "Zul'Farrak"); same(one.places[1][2], 2 * (coin + first)); same(#one.places, 2)
assert(not Enemies.get("gather")); same(#Enemies.list("ah"), 2, "a chest is no enemy")
-- Under 10 corpses an average says nothing, and goes last
MurgoldDB.runs[2].from[2].looted, MurgoldDB.runs[1].from[2].looted, MurgoldDB.runs[3].from[2].looted = 3, 3, 3; ns.Run.changed(MurgoldDB.runs[1])
same(Enemies.get(7272).each, nil); same(Enemies.list("each")[2].npc, 7272); same(Enemies.list("looted")[1].npc, 8127)
MurgoldDB.runs[2].from[2].looted = 4; ns.Run.changed(MurgoldDB.runs[1]); assert(Enemies.get(7272).each, "10 corpses are enough")
-- Back to front: what has no number stays last
same(Enemies.list("ah", true)[1].npc, Enemies.list("ah")[#Enemies.list("ah")].npc); MurgoldDB.runs[2].from[2].looted = 3; ns.Run.changed(MurgoldDB.runs[1]); same(Enemies.list("each", true)[2].npc, 7272); MurgoldDB.runs[2].from[2].looted = 4; ns.Run.changed(MurgoldDB.runs[1])
-- The same item of several farms is one line
local items = Enemies.items(8127)
same(#items, 2); same(items[1].count, 3); same(items[1].ah, first + second + first); same(items[2].item, nil); same(items[2].ah, 3 * coin)

-- What came out of a container is not listed, and an item keeps one line when its place in the farm differs
MurgoldDB.runs[2].items = { { link = T.link(12, "Heaume"), vendor = 50 }, MurgoldDB.runs[2].items[2], MurgoldDB.runs[2].items[1] }; for i = 3, 16, 4 do if MurgoldDB.runs[2].ev[i] == 1 then MurgoldDB.runs[2].ev[i] = 3 end end
for _, v in ipairs({ 1600, 1, 1, 0 }) do table.insert(MurgoldDB.runs[2].ev, v) end; ns.Run.changed(MurgoldDB.runs[2]); same(#Enemies.items(8127), 2); same(Enemies.items(8127)[1].count, 3)

-- Kept until a farm changes: a new farm, its loot, its end, a deletion
Enemies.get(8127); local totals, reads = ns.Run.totals, 0
ns.Run.totals = function(...) reads = reads + 1; return totals(...) end
Enemies.get(8127); Enemies.list("ah"); same(reads, 0); Enemies.list("each"); same(reads, 0, "another order adds nothing up again")
ns.Farms.delete(MurgoldDB.runs[1]); same(Enemies.get(8127).looted, 8); same(#MurgoldDB.runs, 2); ns.Run.totals = totals
C.wait(5); SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current()
ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); run.from[1].looted = 5; same(Enemies.get(8127).looted, 13, "the farm in progress counts")
table.remove(run.ev); table.remove(run.ev); table.remove(run.ev); table.remove(run.ev); C.wait(5); SlashCmdList.MURGOLD("rec"); same(Enemies.get(8127).looted, 8, "dropped without loot")

-- The page: sorted by gold, the first one open; no tabs, no bin; the foot
for id = 1, 9 do
    local other = farm(10 + id, "Lieu " .. id, "world", 20 - id, 3600, { from = { { npc = 100 + id, looted = 20 } }, ev = { 60, 1, 0, 1000 * id } })
    MurgoldDB.runs[#MurgoldDB.runs + 1], MurgoldDB.npc[100 + id] = other, "Bête" .. id
end
ns.Run.changed(run); ns.open(); press("Ennemis")
same(listed(), "Antu'sul Bête9 Bête8 Bête7 Bête6 Bête5 Bête4 Bête3"); assert(has("11 ennemis") and has("1 sur 2") and has("Chaque farm garde les prix HV de son jour. Taxe de 5 % déduite."))
assert((C.find("Antu'sul", 2)), "the first one is open"); assert(has("8 cadavres fouillés") and not has("Résumé") and not has("Butin"))
C.press("Or %(HV%)"); same(listed(), "Bête1 Bête2 Troll Bête3 Bête4 Bête5 Bête6 Bête7", "back to front"); C.press("Or %(HV%)"); assert((listed():find("^Antu'sul")))
local bins = 0; C.each(function(w) if w.kind == "Button" and C.box(w)[3] == 27 then bins = bins + 1 end end); same(bins, 0, "nothing to delete")
assert(has("Zul'Farrak, Tanaris") or has("Tanaris, Zul'Farrak")); assert(C.line("Bâton × 2") and has("Pièces") and has("Où") and has("Ce qu'il a donné"))
local x, y = C.line("— par cadavre"); C.move(x, y); same(tooltip(), "Moins de 10 cadavres : trop peu pour une moyenne.")
press("Bête9"); assert(has("20 cadavres fouillés") and has(money(9000)) and C.line(money(450) .. " par cadavre"))
-- The detail starts right under the corpses: there are no tabs
local _, corpses = C.find("20 cadavres fouillés"); local _, below = C.find("Or estimé avec HV"); assert(below - corpses < 40)
-- Orders, pages; the chosen one stays
press("Fouillés"); assert(has("20 cadavres fouillés") and has("Bête9")); same(listed():match("^%S+"), "Bête1"); press("›"); same(listed(), "Bête9 Antu'sul Troll"); press("Par cadavre"); same(listed():match("^%S+"), "Bête9"); assert(has("1 sur 2"))
press("Or %(HV%)")
-- From a farm: its enemy, on the page of the list that has it
press("Monde ouvert", "›", "Lieu 1", "Butin", "Bête1"); assert(has("2 sur 2") and not has("1 sur 2") and C.find("Bête1", 2)); same(listed(), "Troll Bête2 Bête1")
-- Another page and back: the same enemy
press("Tous les farms", "›"); press("Zul'Farrak", "Antu'sul"); assert(has("1 sur 2"), "back to the first page"); same(listed():match("^%S+"), "Antu'sul"); press("Tous les farms", "Lieu 9", "Bête9"); assert(has("1 sur 2"), "the first page"); same(listed():match("Bête9"), "Bête9"); press("Monde ouvert", "›", "Lieu 1", "Bête1")
press("Sessions"); assert(not has(".* cadavres fouillés")); press("Ennemis"); assert(has("Bête1") and has("1 sur 2"))
-- Without any auction price: the vendor's, and a dash where a price would be
MurgoldDB.runs = { farm(1, "Tanaris", "world", 4, 3600, { noAH = true, from = { { npc = 8127, looted = 1 }, { npc = 7272, looted = 30 } }, items = { { link = T.link(10, "Bâton"), vendor = 1000 }, { link = T.link(11, "Dent"), vendor = 700 }, { link = T.link(12, "Heaume"), vendor = 50 } } }) }; ns.Run.changed(run); C.wait(10)
press("Tous les farms", "Ennemis"); assert(has("—")); assert(C.find("Antu'sul", 2) or C.find("Troll", 2)); press("Troll"); assert(has("30 cadavres fouillés") and has("Vendeur"))
x, y = C.line("— par cadavre"); C.move(x, y); same(tooltip(), "Auctionator n'était pas chargé : pas de prix HV.")
press("Antu'sul"); assert(has("1 cadavre fouillé")); same(C.find(money(11000), 3), nil, "vendor gold and its place, never as auction gold")
press("Par cadavre"); same(listed(), "Troll Antu'sul")

-- Gold that is only the vendor's is not compared with auction gold: it goes last, and has no average
assert(not has("46c")); MurgoldDB.runs[2] = farm(2, "Durotar", "world", 3, 3600, { from = { { npc = 101, looted = 20 } }, ev = { 60, 1, 0, 40 } }); ns.Run.changed(run)
same(Enemies.list("ah")[1].npc, 101); same(Enemies.list("each")[1].npc, 101); same(Enemies.list("looted")[1].npc, 7272)
-- Items worth the same: the one found most first, then always the same order
MurgoldDB.runs[3] = farm(3, "Durotar", "world", 3, 3600, { from = { { npc = 555, looted = 9 } }, items = { { link = T.link(23, "Une"), vendor = 0 }, { link = T.link(22, "Beaucoup"), vendor = 0 }, { link = T.link(21, "Deux"), vendor = 0 } }, ev = { 1, 1, 1, 1, 2, 1, 2, 7, 3, 1, 3, 1 } }); ns.Run.changed(run)
local even = {}; for _, one in ipairs(ns.Enemies.items(555)) do even[#even + 1] = one.item.link:match("%[(.-)%]") end; same(table.concat(even, " "), "Beaucoup Deux Une"); MurgoldDB.runs[3] = nil; ns.Run.changed(run)

-- A long detail keeps its place when loot comes, and starts at its top for another enemy
for i = 3, 40 do MurgoldDB.runs[i] = farm(i, "Lieu " .. i, "world", i, 3600, { from = { { npc = 101, looted = 20 }, { npc = 102, looted = 1 } }, ev = { 60, 1, 0, 100 * i, 70, 2, 0, 5 } }) end
ns.Run.changed(run); C.wait(10); press("Or %(HV%)", "Bête1"); local bar; C.each(function(w) if w.kind == "Slider" then bar = w end end)
bar:SetValue(100); ns.Run.changed(run); C.wait(10); same(bar:GetValue(), 100); press("Bête2"); same(bar:GetValue(), 0)

-- Out of a dungeon without loot, then loot before the game tells the place: the enemy is where the farm is
do
    local world = T.world
    MurgoldDB.runs = {}; ns.Run.changed(run); world.kind, world.name, world.id = "party", "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); SlashCmdList.MURGOLD("rec"); C.wait(1)
    local now = ns.Recorder.current(); same(now.place, "Uldaman"); world.kind, world.name, world.id = "none", "Kalimdor", 1; C.fire("PLAYER_ENTERING_WORLD", false, false)
    ns.Run.add(now, 1, ns.Run.source(now, 7272), 0, 50); same(Enemies.get(7272).places[1][1], "Uldaman"); C.wait(3); same(now.place, "Tanaris"); same(Enemies.get(7272).places[1][1], "Tanaris")
end

-- The place of an enemy: over the second amount, or more to the left when its name is long; never cut
do
    local short, long = "ZF", "Le cratère d'Un'Goro, bien trop long"
    for _, place in ipairs({ short, long }) do
        MurgoldDB.runs = { T.farm(1, place, "world", 2, 3600) }; ns.Run.changed(MurgoldDB.runs[1]); ns.State.mob = nil; ns.open("mobs"); ns.Window.draw()
        local second, edge, name = T.at("Or via vendeur"), T.at("Ce qu'il a donné")[1], nil; C.each(function(w) if w.kind == "FontString" and w.text == place and w:IsVisible() and C.box(w)[1] > edge then name = w end end, MurgoldWindow); local b = C.box(name)
        local count = T.at("%d+ cadavres? fouillés?"); assert(count[1] + count[3] + 6 <= b[1], "clear of the count"); assert(b[1] + math.min(name.w or 1e9, name:GetStringWidth()) <= edge + ns.Blocks.WIDTH + 1, place); if place == short then assert(math.abs(b[1] - second[1]) < 1, "over the second amount") else assert(b[1] < second[1]) end
    end
end

print("ok")

-- The gold of a farm in two parts: coins with the gray and white items, and what is green or better. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm, link = T.C, T.same, T.has, T.farm, T.link
T.load(true)
local ns = T.ns()
local Farms, Run, Read = ns.Farms, ns.Run, ns.Read

-- Gray or white, in both forms of a link. The colours of the game may be others: the quality in the link counts
local function named(quality) return "|cnIQ" .. quality .. ":|Hitem:10::::::::::::|h[Objet]|h|r" end
for quality, tint in pairs({ [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "0070dd", [4] = "a335ee" }) do
    same(Read.common(named(quality)), quality < 2, "quality " .. quality); same(Read.common(link(10, "Objet", tint)), quality < 2, tint)
end
do local kept = ITEM_QUALITY_COLORS[1]; ITEM_QUALITY_COLORS[1] = { hex = "|cffabcdef" }; same(Read.common(named(1)), true); ITEM_QUALITY_COLORS[1] = kept end
same(Read.common(nil), false, "a damaged save")

-- Every item goes to one of the two parts, so they add up to the auction gold of the farm
local function told(run)
    local base, good, count = Farms.parts(run, "ah")
    same(base + good, Run.totals(run).ah, "the two parts are the farm")
    return base .. " " .. good .. " " .. count
end
local STAFF, TOOTH, RING = { link = link(10, "Bâton", "1eff00"), vendor = 1000, ah = 100000 }, { link = link(11, "Dent"), vendor = 700, ah = 2000 }, { link = named(3), vendor = 50, ah = 20000 }
local function made(ev) return farm(1, "ZF", "dungeon", 9, 3600, { ev = ev, items = { STAFF, TOOTH, RING } }) end
same(told(made({ 60, 1, 0, 10000, 70, 1, 2, 3, 80, 1, 1, 2, 90, 1, 3, 1 })), "15700 209000 3")
same(told(made({ 60, 1, 0, 10000 })), "10000 0 0", "coins only"); same(told(made({ 60, 1, 1, 1 })), "0 95000 1", "one green item only"); same(told(made({})), "0 0 0")
-- An item that the player counts at the vendor price, in each part
local run = made({ 60, 1, 0, 10000, 80, 1, 1, 2 }); Run.swap(run, STAFF); same(told(run), "10000 2000 2"); Run.swap(run, STAFF); same(told(run), "10000 190000 2")
run = made({ 60, 1, 2, 1 }); same(told(run), "1900 0 0"); Run.swap(run, TOOTH); same(told(run), "700 0 0"); Run.swap(run, TOOTH)

-- On the summary: the bar in two colours over the whole width, and a line for each part. The first thing under the amounts, over the graph
local color, WIDTH = ns.Skin.color, ns.Blocks.WIDTH
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local function bar()
    local found, at = {}, nil
    C.each(function(w)
        if w.kind == "Texture" and w.color and w:IsVisible() and w.h == 8 then
            for _, name in ipairs({ "ah", "gain" }) do if w.color[1] == color[name][1] and w.color[2] == color[name][2] then found[name], at = C.box(w), C.box(w)[2] end end
        end
    end, MurgoldWindow)
    assert(not at or at < T.at("Or au cours du farm")[2] and at > T.at("Or via vendeur")[2])
    return found.ah, found.gain
end
local function show(run) MurgoldDB.runs = { run }; Run.changed(run); ns.State.farm(run); C.press("Résumé"); assert(has("Or au cours du farm")); return bar() end
local function line(name, gold, rate) -- on the line of a part: its amounts
    local box, there = T.at(name), {}
    C.each(function(w) if w.kind == "FontString" and w.number and w:IsVisible() and math.abs(C.box(w)[2] - box[2]) < 4 then there[C.plain(w.text)] = C.box(w) end end, MurgoldWindow)
    assert(there[money(gold)], name .. " " .. money(gold)); if rate then assert(there[money(rate)][1] > there[money(gold)][1] + there[money(gold)][3], "the gold, then the gold per hour") end
    return there[money(gold)]
end
ns.open()
run = made({ 60, 1, 0, 10000, 70, 1, 2, 3, 80, 1, 1, 1 }); run.seconds = 1800 -- 1g 57s and 9g 50s in half an hour
local ah, gain = show(run); same(ah[1] + ah[3] + 2, gain[1]); same(gain[1] + gain[3], ah[1] + WIDTH); assert(math.abs(ah[3] / (WIDTH - 2) - 15700 / 110700) < .002)
line("Pièces, gris et blancs", 15700, Run.rate(15700, 1800)); line("Verts et mieux × 1", 95000, 190000)
-- Each line has the square of its colour, and the bar is over both
for name, at in pairs({ ah = T.at("Pièces, gris et blancs"), gain = T.at("Verts et mieux × 1") }) do
    local found; C.each(function(w) if w.kind == "Texture" and w.color and w:IsVisible() and w.w == 9 and w.h == 9 then local b = C.box(w); if b[1] < at[1] and b[1] > at[1] - 20 and b[2] >= at[2] and b[2] + 9 <= at[2] + at[4] then found = w.color end end end, MurgoldWindow)
    assert(found and found[1] == color[name][1] and found[2] == color[name][2], name); assert(ah[2] + 8 <= at[2])
end
-- One part only: one colour, and the other line says 0
ah, gain = show(made({ 60, 1, 0, 10000 })); same(ah[3], WIDTH); same(gain, nil); line("Verts et mieux", 0); ah, gain = show(made({ 60, 1, 1, 1 })); same(ah, nil); same(gain[3], WIDTH); line("Pièces, gris et blancs", 0)
-- A very small part is still seen
for _, ev in ipairs({ { 60, 1, 0, 1, 70, 1, 1, 9 }, { 60, 1, 0, 90000000, 70, 1, 1, 1 } }) do ah, gain = show(made(ev)); assert(ah[3] >= 1 and gain[3] >= 1); same(gain[1] + gain[3], ah[1] + WIDTH) end
-- Under 5 minutes: the gold at the right, without the gold per hour
run = made({ 60, 1, 0, 10000, 80, 1, 1, 1 }); run.seconds = 299; show(run); assert(not has("/ h")); local own = line("Pièces, gris et blancs", 10000); assert(math.abs(own[1] + own[3] - bar()[1] - WIDTH) < .01)
-- Without auction prices, or without gold: nothing
run = made({ 60, 1, 0, 10000 }); run.noAH = true; same(show(run), nil); assert(not has("Verts et mieux.*")); same(show(made({})), nil); assert(not has("Verts et mieux.*"))
-- In progress it follows each loot
C.wait(5); SlashCmdList.MURGOLD("rec"); run = ns.Recorder.current(); C.wait(400); Run.add(run, 1, Run.source(run, 8127), 0, 5000); ns.State.farm(run); ns.Window.draw(); line("Pièces, gris et blancs", 5000)
run.items[1] = STAFF; Run.add(run, 2, 1, 1, 1); ns.Window.draw(); line("Pièces, gris et blancs", 5000); line("Verts et mieux × 1", 95000); same(#C.reported, 0)

print("ok")

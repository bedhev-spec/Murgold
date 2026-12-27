-- The gold of a farm in two parts: coins with the gray and white items, and what is green or better. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, farm, link = T.C, T.same, T.farm, T.link
T.load(true)
local ns = T.ns()
local Farms, Run, Read = ns.Farms, ns.Run, ns.Read

-- Gray or white, in both forms of a link. The colours of the game may be others: the quality in the link counts
local function named(quality) return "|cnIQ" .. quality .. ":|Hitem:10::::::::::::|h[Objet]|h|r" end
for quality, tint in pairs({ [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "0070dd", [4] = "a335ee" }) do
    same(Read.common(named(quality)), quality < 2, "quality " .. quality); same(Read.common(link(10, "Objet", tint)), quality < 2, tint)
end
do local kept = ITEM_QUALITY_COLORS[1]; ITEM_QUALITY_COLORS[1] = { hex = "|cffabcdef" }; same(Read.common(named(1)), true); ITEM_QUALITY_COLORS[1] = kept end

-- Every item goes to one of the two parts, so they add up to the auction gold of the farm
local function told(run)
    local base, good, count = Farms.parts(run)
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

print("ok")

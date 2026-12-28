-- A save of an earlier version still loads, shows its gold and is not changed. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has = T.C, T.same, T.has

-- NEVER edit this save to make a check pass: it stands for the farms the player already has. When the addon saves something new, it must read this one all the same.
-- Written out on purpose, without the helpers of the other specs: those change with the addon, and the player's old farms do not.
local function old()
    return {
        v = 1,
        npc = { [7272] = "Zombie de Zul'Farrak", [8127] = "Antu'sul", [5677] = "Limon" },
        last = "Player-1",
        runs = {
            -- Open world, alone: coin, an item with an auction price, one without, a chest. Its route is packed.
            {
                rules = 1, id = 1, who = "Rexxar Mok'Nathal", guid = "Player-1", kind = "world", place = "Tanaris",
                start = 1789900000, stop = 1789903600, seconds = 3600, repair = 1200,
                clock = { 0, 1789900000 }, party = { 3600 }, zones = { [1446] = 3600 },
                path = { { map = 1446, points = "0,5000,5000,60,5200,5100,120,5400,5300" } },
                boss = {},
                items = {
                    { link = "|cff1eff00|Hitem:10::::::::::::|h[Bâton]|h|r", vendor = 1000, ah = 100000, age = 1 },
                    { link = "|cffffffff|Hitem:11::::::::::::|h[Dent]|h|r", vendor = 700 },
                    { link = "|cffffffff|Hitem:12::::::::::::|h[Heaume]|h|r", vendor = 50, unsellable = true },
                },
                from = { { npc = 7272, looted = 9 }, { kind = "gather" } },
                ev = { 60, 1, 0, 10000, 600, 1, 1, 1, 1200, 1, 2, 2, 1500, 2, 3, 1 },
            },
            -- Dungeon with a wing, in a group, with bosses, what Auctionator remembered of a price and an item counted at the vendor price. No route.
            {
                rules = 1, id = 2, who = "Rexxar Mok'Nathal", guid = "Player-1", kind = "dungeon", place = "Monastère écarlate", instance = 189,
                start = 1789910000, stop = 1789911800, seconds = 1800, repair = 0,
                clock = { 0, 1789910000, 900, 1789910900 }, party = { 60, [5] = 1740 }, zones = {},
                boss = { { t = 900, id = 446, name = "Loksey" }, { t = 1700, id = 447, name = "Doan" } },
                items = {
                    { link = "|cff0070dd|Hitem:13::::::::::::|h[Robe]|h|r", vendor = 2000, ah = 40000, age = 0, usual = 35000, days = 6, listed = 3, base = true },
                    { link = "|cff1eff00|Hitem:14::::::::::::|h[Anneau]|h|r", vendor = 500, ah = 90000, age = 2, atVendor = true },
                },
                from = { { npc = 5677, looted = 2 }, { kind = "other" } },
                ev = { 100, 1, 0, 3000, 1700, 1, 1, 1, 1750, 2, 2, 1 },
            },
            -- Without Auctionator, of another character whose name and creature the game had hidden.
            {
                rules = 1, id = 3, kind = "world", place = "Durotar", guid = "Player-2", noAH = true,
                start = 1789920000, stop = 1789920600, seconds = 600.734, repair = 0,
                clock = { 0, 1789920000 }, party = { 600.734 }, zones = {}, path = {},
                boss = {}, items = {}, from = { { npc = 99999, looted = 1 }, { kind = "fish" } },
                ev = { 10, 1, 0, 250, 20, 2, 0, 50 },
            },
        },
        -- In progress when the game was left: its route is not packed yet, and an offer to stop was not answered.
        active = {
            ["Player-1"] = {
                rules = 1, who = "Rexxar Mok'Nathal", guid = "Player-1", kind = "world", place = "Tanaris",
                start = 1789990000, seconds = 300.25, repair = 0, offer = "Boss final mort. Arrêter ?",
                clock = { 0, 1789990000 }, party = { 300.25 }, zones = { [1446] = 300.25 },
                path = { { map = 1446, 0, 5000, 5000, 30, 5200, 5100 } },
                boss = {}, items = {}, from = { { npc = 7272, looted = 1 } }, ev = { 5, 1, 0, 777 },
            },
        },
        sessions = {
            -- Every reason, on both sides, and past midnight.
            {
                rules = 1, guid = "Player-1", who = "Rexxar Mok'Nathal", start = 1789899000, stop = 1789912000, from = 1000000, to = 1055000,
                gold = { 60, 10000, 900, 55000 },
                days = {
                    [20260920] = {
                        earned = { quest = 5000, loot = 13000, merchant = 7000, auction = 40000, mail = 1000, trade = 2000, other = 3000 },
                        spent = { repair = 1200, trainer = 5000, flight = 800 },
                    },
                    [20260921] = {
                        earned = { loot = 500 },
                        spent = { quest = 100, loot = 100, merchant = 5000, auction = 2000, mail = 300, trade = 1000, other = 1000 },
                    },
                },
            },
            -- One whose gold and character were never known.
            { rules = 1, start = 1789919000, stop = 1789921000, gold = {}, days = {} },
        },
        open = {
            -- The last one of the character that comes back: closed at its login.
            ["Player-1"] = {
                rules = 1, guid = "Player-1", who = "Rexxar Mok'Nathal", start = 1789970000, stop = 1789971000, from = 1055000, to = 1056000,
                gold = { 30, 1000 }, days = { [20260921] = { earned = { loot = 1000 }, spent = {} } },
            },
            ["Player-2"] = {
                rules = 1, guid = "Player-2", who = "Jaina Portvaillant", start = 1789930000, stop = 1789931000, from = 20000, to = 19000,
                gold = { 30, -1000 }, days = { [20260921] = { earned = {}, spent = { flight = 1000 } } },
            },
        },
        sales = {
            { time = 1789900500, got = 40000, item = "Bâton", price = 42105, deposit = 0, cut = 2105, count = 1 },
            { time = 1789900600, got = 62 },
        },
        bar = { "TOP", "TOP", 10, -20 }, ask = { "TOP", "TOP", 1, 2 }, window = { "CENTER", "CENTER", 5, 5 }, minimap = 180, theme = "modern", graph = true, quiet = true,
    }
end

-- The first difference between two values, or nil.
local function differs(a, b, path)
    if type(a) ~= "table" or type(b) ~= "table" then return a ~= b and path .. ": " .. tostring(a) .. " instead of " .. tostring(b) or nil end
    for key in pairs(a) do
        local found = differs(a[key], b[key], path .. "." .. tostring(key))
        if found then return found end
    end
    for key in pairs(b) do if a[key] == nil then return path .. "." .. tostring(key) .. " is gone" end end
end

MurgoldDB = old()
T.load(true)
local ns = T.ns()
C.wait(5)

-- The farm in progress goes on by itself, with its gold.
local active = ns.Recorder.current()
assert(active, "the farm in progress is found again")
same(ns.Run.totals(active).coin, 777)
assert(has("Stop farm") and has("7s 77c"), "on the bar")

-- Saved before it could be hidden: the minimap button is there, where it was.
assert(MurgoldMinimapButton:IsVisible())
same(math.floor(MurgoldMinimapButton.points.CENTER.x + .5), -100)

-- The gold of each farm, with auction and vendor prices.
local function sums(index)
    local all = ns.Run.totals(MurgoldDB.runs[index])
    return all.ah, all.vendor
end
local ah, vendor = sums(1)
same(ah, 10000 + 95000 + 1400 + 50)
same(vendor, 10000 + 1000 + 1400 + 50)
ah, vendor = sums(2)
same(ah, 3000 + 38000 + 500, "the ring stays at the vendor price")
same(vendor, 3000 + 2000 + 500)
same(sums(3), 300)
for index, want in ipairs({ true, true, false }) do same(ns.Run.counts(MurgoldDB.runs[index], "ah"), want, "without auction prices it is compared with nothing at auction prices"); same(ns.Run.counts(MurgoldDB.runs[index], "vendor"), true) end

-- Every page and tab opens, with what the save holds.
local function page(name, ...)
    C.press(name)
    for _, text in ipairs({ ... }) do assert(has(text), name .. ": " .. text) end
end
SlashCmdList.MURGOLD("")
page("Tous les farms", "Tanaris", "Monastère écarlate", "Durotar", "10g 64s", "4g 15s")
ns.State.farm(MurgoldDB.runs[1])
page("Résumé", "1g 24s", "Meilleures trouvailles")
page("Butin", "Bâton", "Dent", "Heaume"); assert(C.line("Dent × 2"))
ns.State.farm(MurgoldDB.runs[2])
page("Butin", "Robe", "Anneau", "vendeur 5s, HV ignoré", "Loksey", "Doan")
ns.State.farm(MurgoldDB.runs[3])
page("Butin", "3s")
page("Donjons", "Monastère écarlate, Doan", "8g 30s")
page("Monde ouvert", "Tanaris", "Durotar")
page("Ennemis", "Zombie de Zul'Farrak", "Limon", "Créature #99999")
page("Sessions", "Ce personnage")
page("Autres personnages", "Jaina Portvaillant")
for _, session in ipairs({ MurgoldDB.sessions[1], MurgoldDB.sessions[2], MurgoldDB.open["Player-2"] }) do
    ns.State.set("ses", session)
    T.another(); page("Toutes ses sessions")
    page("Cette session")
end
ns.State.set("ses", MurgoldDB.sessions[1])
assert(has("%+5g 50s") and has("Ventes HV") and has("Frais et achats HV") and has("Réparations"), "gold by reason")
local earned, spent = ns.Purse.totals(MurgoldDB.sessions[1])
same(ns.Purse.sum(earned) - ns.Purse.sum(spent), 71500 - 16500)
page("Tous les personnages", "Par personnage", "Jaina Portvaillant")
page("Réglages", "Forever")
same(ns.Skin.art, ns.Modern, "the choices of the player are kept"); same(MurgoldDB.theme, nil, "under its name of now")

-- A save from before the rares: none is known.
assert(next(MurgoldDB.rare) == nil)

-- Looking changes nothing. Only the line of a finished session is saved in another form: the same numbers in one text.
local first = old()
same(MurgoldDB.sessions[1].line, "60,10000,900,55000"); same(#MurgoldDB.sessions[1].gold, 0)
for _, one in ipairs(MurgoldDB.sessions) do one.gold, one.line = ns.Purse.line(one), nil end
first.sessions[3] = first.open["Player-1"]
same(MurgoldDB.open["Player-1"], ns.Purse.current(), "a new session took its place")
MurgoldDB.open["Player-1"], first.open["Player-1"] = nil, nil
for _, part in ipairs({ "v", "runs", "sessions", "open", "sales", "npc", "bar", "ask", "window", "minimap", "graph", "quiet" }) do
    local found = differs(MurgoldDB[part], first[part], part)
    assert(not found, found)
end

-- The farm in progress is stopped and kept after the old ones, and the next one starts.
MurgoldWindow:Hide()
C.press("Stop farm")
same(ns.Recorder.current(), nil)
same(#MurgoldDB.runs, 4)
same(MurgoldDB.runs[4].id, 4)
same(MurgoldDB.runs[4].path[1].points:match("^0,5000,5000,30,5200,5100"), "0,5000,5000,30,5200,5100", "its route is packed")
C.wait(5)
SlashCmdList.MURGOLD("rec")
assert(ns.Recorder.current(), "the next farm")
C.wait(5)
SlashCmdList.MURGOLD("rec")
same(ns.Recorder.current(), nil)

-- The very first version saved these four parts only.
MurgoldDB = { v = 1, npc = {}, active = {}, runs = { old().runs[1] } }
MurgoldDB.runs[1].path = { { map = 1446, 0, 5000, 5000, 60, 5200, 5100, 120, 5400, 5300 } } -- a route was not packed then
T.load(true)
ns = T.ns()
C.wait(5)
for _, part in ipairs({ "npc", "active", "runs", "open", "sessions", "sales", "links" }) do same(type(MurgoldDB[part]), "table", part) end
ns.open("all")
page("Tous les farms", "10g 64s")
ns.State.farm(MurgoldDB.runs[1])
page("Butin", "Tanaris")
for _, name in ipairs({ "Donjons", "Monde ouvert", "Ennemis", "Sessions", "Réglages" }) do page(name) end
assert(MurgoldDB.open["Player-1"], "its gold is followed from now on")

print("ok")

-- A save written by 1.0 still loads with the same amounts, a second login changes nothing it should not, and recording goes on.
-- NEVER edit save10.lua to make a check pass: it stands for what players of 1.0 have. Run from the repository root: python tests/run_tests.py
-- With a field name as argument, that field is renamed in the save first: the spec must then fail.
local T = dofile("tests/window_support.lua")
local C, same, has, world = T.C, T.same, T.has, T.world
function InCombatLockdown() return false end
function IsFishingLoot() return false end
function GetUnitName() return world.who end

local SAVE = "tests/save10.lua"
local function saved() local env = {}; assert(loadfile(SAVE, "t", env))(); return env.MurgoldDB end
local function copy(v) if type(v) ~= "table" then return v end local out = {}; for k, x in pairs(v) do out[k] = copy(x) end return out end
local function differs(a, b, path)
    if type(a) ~= "table" or type(b) ~= "table" then return a ~= b and path .. ": " .. tostring(a) .. " instead of " .. tostring(b) or nil end
    for k in pairs(a) do local found = differs(a[k], b[k], path .. "." .. tostring(k)); if found then return found end end
    for k in pairs(b) do if a[k] == nil then return path .. "." .. tostring(k) .. " is gone" end end
end
local function unchanged(a, b, what) local found = differs(a, b, what); assert(not found, found) end
local function rename(v, name)
    if type(v) ~= "table" then return end
    for _, x in pairs(v) do rename(x, name) end
    if v[name] ~= nil then v[name .. "_"], v[name] = v[name], nil end
end

local ns
local function login(who, me, money)
    world.who, world.me = who, me
    C.clock = C.clock + 86400
    T.gold(money - GetMoney())
    T.load(true); ns = T.ns(); C.wait(5)
end

MurgoldDB = saved()
if arg and arg[1] then rename(MurgoldDB, arg[1]) end
C.clock = C.clock + 20 * 86400
login("Jaina Portvaillant", "Player-2", 1637018)
same(#C.reported, 0, tostring(C.reported[1]))

-- Every farm: AH, vendor, coin, repairs.
local FARMS = {
    { 132351, 20430, 580, 400 }, { 66430, 20970, 2030, 450 }, { 42792, 5300, 1600, 0 }, { 7292, 5300, 1600, 0 },
    { 1224230, 145250, 250, 0 }, { 1252730, 145250, 250, 0 }, { 1281230, 145250, 250, 0 }, { 145250, 145250, 250, 0 }, { 582, 132, 72, 0 },
}
same(#MurgoldDB.runs, #FARMS)
local function amounts()
    for i, want in ipairs(FARMS) do
        local run = MurgoldDB.runs[i]
        local sum = ns.Run.totals(run)
        same(sum.ah, want[1], "AH of farm " .. i); same(sum.vendor, want[2], "vendor of farm " .. i)
        same(sum.coin, want[3], "coin of farm " .. i); same(run.repair, want[4], "repairs of farm " .. i)
    end
end
amounts()
local active = assert(ns.Recorder.current(), "the farm in progress")
same(ns.Run.totals(active).ah, 1728); same(ns.Run.totals(active).coin, 132)

-- The gold of all sessions, by reason.
local function gold()
    local all = {}
    for _, of in ipairs(ns.Sessions.list()) do
        local earned, spent = ns.Purse.totals(of)
        for side, list in pairs({ ["+"] = earned, ["-"] = spent }) do
            for why, copper in pairs(list) do all[side .. why] = (all[side .. why] or 0) + copper end
        end
    end
    return all
end
unchanged(gold(), { ["+loot"] = 7014, ["+merchant"] = 1234, ["+quest"] = 2500, ["+trade"] = 3000, ["+auction"] = 126730, ["+other"] = 700,
    ["-flight"] = 450, ["-repair"] = 360, ["-trainer"] = 1800, ["-other"] = 50 }, "gold by reason")
same(#MurgoldDB.sales, 2); same(MurgoldDB.discount["Player-1"], .9); same(MurgoldDB.rare[8201], true); same(next(MurgoldDB.links), nil, "new after 1.0")

-- The pages.
local function shows(what, ...) C.wait(1); for _, text in ipairs({ ... }) do assert(has(text, MurgoldWindow), what .. ": " .. text) end end
local function farm(i, ...) ns.State.farm(MurgoldDB.runs[i]); ns.State.set("tab", "sum"); shows("farm " .. i, ...) end
ns.open("all"); shows("all farms", "10 farms")
farm(1, "13g 23s", "2g 04s", "Réparations", "rare", "Monde ouvert · 14 min · Rexxar Mok'Nathal")
farm(2, "6g 64s", "2g 09s", "Niveau 42 · 2 morts")
local _, first, last = ns.Path.lines(MurgoldDB.runs[1], 1446)
same(table.concat({ first[1], first[2], last[1], last[2] }, " "), "3200 4300 5800 4600", "the route of farm 1")
same(table.concat(ns.Purse.line(MurgoldDB.sessions[1]), ","), "46,31,88,63,130,96,172,130,214,165,256,201,298,238,340,276,382,315,424,355,466,396,508,438,550,481,592,580,839,830,874,4704", "the graph of session 1")
farm(3, "4g 27s", "53s")
farm(4, "72s 92c", "53s", "1 objet au prix vendeur, à ta demande")
farm(5, "122g 42s", "14g 52s", "Prix HV du .* %(TSM%).*")
farm(6, "125g 27s", "14g 52s", "Prix HV du .* %(Auctioneer%).*")
farm(7, "128g 12s", "14g 52s", "Prix HV du .* %(Profiteer%).*")
farm(8, "14g 52s", "L'addon de prix n'était pas chargé : or via vendeur seulement.")
farm(9, "5s 82c", "1s 32c")
ns.State.set("page", "places"); shows("dungeons", "Les Mortemines", "Monastère écarlate, Arcaniste Doan", "6g 64s", "2g 50s")
ns.State.set("page", "mobs"); shows("enemies", "Edwin VanCleef", "51g 80s")
ns.State.set("page", "gold"); shows("my gold")
ns.State.set("page", "ses"); ns.State.set("ses", MurgoldDB.sessions[1]); shows("first session", "%+47s 4c", "13g 23s")
ns.State.set("page", "opts"); shows("settings")
MurgoldWindow:Hide()
same(ns.Skin.theme, "forever")
same(#C.reported, 0, tostring(C.reported[1]))

-- Looking and loading changed nothing but what a login does: the session left open is closed, a farm in progress gets a line in its clock.
local file = saved()
for _, part in ipairs({ "v", "runs", "sales", "npc", "rare", "discount", "bar", "window", "ask", "minimap", "graph", "quiet", "noMinimap", "theme", "period", "prices", "noCompare", "noGraph", "byFarm", "group" }) do
    unchanged(MurgoldDB[part], file[part], part)
end
for i, was in ipairs(file.sessions) do
    local now = MurgoldDB.sessions[i]
    unchanged(now.days, was.days, "days of session " .. i)
    unchanged(ns.Purse.line(now), ns.Purse.line(was), "line of session " .. i)
    for _, key in ipairs({ "guid", "who", "start", "stop", "from", "to" }) do same(now[key], was[key], "session " .. i .. " " .. key) end
end
same(#MurgoldDB.sessions, #file.sessions + 1)

-- A second login.
C.fire("PLAYER_LOGOUT")
local before = copy(MurgoldDB)
login("Jaina Portvaillant", "Player-2", 1637018)
for key in pairs(before) do
    if key ~= "sessions" and key ~= "open" and key ~= "active" and key ~= "last" then unchanged(MurgoldDB[key], before[key], key) end
end
for i, was in ipairs(before.sessions) do
    unchanged(ns.Purse.line(MurgoldDB.sessions[i]), ns.Purse.line(was), "line of session " .. i)
    unchanged(MurgoldDB.sessions[i].days, was.days, "days of session " .. i)
end
amounts()
local run = assert(ns.Recorder.current(), "the farm in progress, again")
unchanged(run.ev, before.active["Player-2"].ev, "its events")
unchanged(run.items, before.active["Player-2"].items, "its items")
same(#run.clock, #before.active["Player-2"].clock); same(run.paused, true, "it waits for the player")
SlashCmdList.MURGOLD("pause"); same(run.paused, nil); same(#run.clock, #before.active["Player-2"].clock + 2)

-- Recording goes on: the farm in progress, then a new one.
C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or"); C.wait(5)
SlashCmdList.MURGOLD("rec"); C.wait(5)
same(#MurgoldDB.runs, 10); same(MurgoldDB.runs[10].id, 10); same(ns.Run.totals(MurgoldDB.runs[10]).ah, 11728)
SlashCmdList.MURGOLD("rec"); C.wait(5); C.fire("CHAT_MSG_MONEY", "Vous ramassez 2 Or"); C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(5)
same(#MurgoldDB.runs, 11); same(MurgoldDB.runs[11].id, 11); same(ns.Run.totals(MurgoldDB.runs[11]).vendor, 20000)
amounts()
same(#C.reported, 0, tostring(C.reported[1]))
print("ok")

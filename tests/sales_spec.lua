-- What was sold at the auction house, by item: whose, when, and what a page shows of it. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm, link, HOUR = T.C, T.same, T.has, T.farm, T.link, T.HOUR
T.load(true)
local ns = T.ns()
local Sales, DAY = ns.Sales, 24 * HOUR
local function sale(item, count, price, at, more)
    local one = { item = item, count = count, price = price, cut = price and price / 20, deposit = 100, got = (price or 0) * .95 + 100, time = at }
    for key, value in pairs(more or {}) do one[key] = value end
    return one
end
local function session(guid, start, stop) return { rules = 1, guid = guid, who = guid == "Player-1" and "Rexxar" or "Jaina", start = start, stop = stop, from = 0, to = 0, gold = {}, days = {} } end
local function told(list) local out = {}; for i, one in ipairs(list) do out[i] = ("%s %d %d"):format(one.name, one.count, one.gold) end return table.concat(out, ", ") end
local NOW = time()

-- By item, the most gold first, then by name; the cut is taken off, the deposit is no price
local first, other, second = session("Player-1", NOW - 50 * HOUR, NOW - 48 * HOUR), session("Player-2", NOW - 40 * HOUR, NOW - 39 * HOUR), session("Player-1", NOW - 30 * HOUR, NOW - 29 * HOUR)
local ALL, MINE = { second, other, first }, { second, first }
MurgoldDB.sales = {
    sale("Lin", 20, 2000, first.start), sale("Soie", 5, 1000, first.stop), sale("Lin", 10, 4000, second.start + 9), sale("Robe de la chouette", 1, 1000, second.start + 10), sale("Lin", 1, 90000, other.start + 5),
    sale(nil, 5, 7000, first.start + 1), sale("Cuir", nil, 7000, first.start + 1), sale("Cuir", 5, nil, first.start + 1), sale("Cuir", 0, 5, first.start + 1), -- without a name, a count or a price
    sale("Perle", 1, 5000, first.stop + 1), sale("Perle", 1, 5000, first.start - 1), -- in no session, as after a delete
}
same(told(Sales.list(MINE, first.start)), "Lin 30 5700, Robe de la chouette 1 950, Soie 5 950"); same(told(Sales.list(ALL, first.start)), "Lin 31 91200, Robe de la chouette 1 950, Soie 5 950"); same(told(Sales.list({ other }, other.start)), "Lin 1 85500"); same(told(Sales.list({ first }, first.start)), "Lin 20 1900, Soie 5 950")
same(told(Sales.list({ other }, 0)), "Lin 1 85500"); same(told(Sales.list({ first }, 0)), "Lin 20 1900, Soie 5 950", "another session")
-- From a time on, inside a session too
same(told(Sales.list(MINE, second.start + 9)), "Lin 10 3800, Robe de la chouette 1 950"); same(told(Sales.list(MINE, second.start + 10)), "Robe de la chouette 1 950"); same(told(Sales.list(MINE, NOW)), "")
-- The session in progress has no end yet
local live = ns.Purse.current(); C.wait(100); MurgoldDB.sales[#MurgoldDB.sales + 1] = sale("Soie", 1, 100, time()); same(told(Sales.list({ live, second }, live.start)), "Soie 1 95")
-- The right session among many, whatever their number
for count = 1, 9 do
    local many, sales = {}, {}
    for i = 1, count do many[count + 1 - i] = session("Player-1", 1000 * i, 1000 * i + 500); for _, at in ipairs({ -1, 0, 500, 501 }) do sales[#sales + 1] = sale("O" .. i, 1, 100, 1000 * i + at) end end
    MurgoldDB.sales = sales; many[1].stop = many[1].stop + count -- another list
    local list = Sales.list(many, 0); same(#list, count, count); for _, one in ipairs(list) do same(one.count, one.name == "O" .. count and 3 or 2, count .. ", " .. one.name) end
end

-- The item of a sale: by its name with the suffix, from the latest finished farm that gave it. None: no item
local owl, new = link(10, "Robe de la chouette", "1eff00"), link(10, "Robe de la chouette", "0070dd")
MurgoldDB.runs = { farm(1, "Tanaris", "world", 9, 3600, { items = { { link = owl }, { link = link(11, "Robe") } } }), farm(2, "Tanaris", "world", 5, 3600, { items = { { link = new } } }) }; ns.Run.changed(MurgoldDB.runs[1])
MurgoldDB.sales = { sale("Robe de la chouette", 1, 1000, NOW), sale("Runes", 1, 900, NOW) }; local list = Sales.list({ live }, 0); same(list[1].item.link, new); same(list[2].name, "Runes"); same(list[2].item, nil)
MurgoldDB.runs[2].items = 7; ns.Run.changed(MurgoldDB.runs[2]); same(Sales.list({ live }, 0)[1].item.link, owl, "a damaged farm gives none")

-- For the loot: 30 days, of all characters, in a session or not. An older one says nothing
MurgoldDB.sales = { sale("Lin", 9, 90000, NOW - 31 * DAY), sale("Lin", 2, 200, NOW - 30 * DAY), sale("Lin", 1, 100, NOW) }; local recent = Sales.recent(); same(recent.Lin.count, 3); same(recent.Lin.gold, 285); same(recent.Soie, nil)
-- The day after, without a new sale
C.wait(DAY); same(Sales.recent().Lin.count, 1)

-- In a damaged save
MurgoldDB.sales = { sale("Lin", "x", 5, NOW), sale("Lin", 1, 5, NOW, { price = "x" }), sale(7, 1, 5, NOW), sale("Lin", 1, 5, "x"), sale("Lin", 1, 5), sale("Lin", 1, 100, NOW, { cut = {} }) }
same(Sales.recent().Lin.gold, 100); same(told(Sales.list({ live }, 0)), "Lin 1 100")

-- Thousands of sales are added up once, not at each drawing: again after a new sale, for other sessions, or when a farm may bring a link
do
    local read, sales = 0, {}; for i = 1, 3000 do sales[i] = sale("Objet " .. i % 200, 1, 100, NOW) end
    MurgoldDB.sales = setmetatable({}, { __index = function(_, i) read = read + 1; return sales[i] end, __len = function() return #sales end })
    local real = ipairs; ipairs = function(of) if of ~= MurgoldDB.sales then return real(of) end; return function(_, i) if sales[i + 1] then return i + 1, of[i + 1] end end, of, 0 end
    local function cost(fn) read = 0; fn(); return read end
    local function draw() Sales.list({ live, second }, 0); Sales.recent() end
    same(cost(draw), 6000); same(cost(draw), 0, "the same again"); C.wait(9); same(cost(draw), 0, "later")
    sales[3001] = sale("Lin", 1, 100, NOW); same(cost(draw), 6002, "a new sale"); same(cost(function() Sales.list({ live }, 0) end), 3001, "other sessions"); same(cost(function() Sales.list({ live }, NOW) end), 3001, "another time")
    ns.Run.changed(MurgoldDB.runs[1]); same(cost(function() Sales.list({ live }, NOW) end), 3001, "a finished farm"); same(cost(Sales.recent), 0); ipairs = real
end

print("ok")

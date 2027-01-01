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
-- As many sessions with the same newest one, but others: one was deleted, then those of all characters are read
do
    local old, gone = session("Player-1", NOW - 9 * HOUR, NOW - 8 * HOUR), session("Player-1", NOW - 7 * HOUR, NOW - 6 * HOUR); local other = session("Player-2", NOW - 5 * HOUR, NOW - 4 * HOUR)
    MurgoldDB.sessions, MurgoldDB.sales = { old, gone, other }, { sale("Lin", 1, 1000, NOW - 9 * HOUR + 60), sale("Perle", 1, 2000, NOW - 5 * HOUR + 60) }
    same(told(Sales.list({ live, gone, old }, 0)), "Lin 1 950"); table.remove(MurgoldDB.sessions, 2); same(told(Sales.list({ live, other, old }, 0)), "Perle 1 1900, Lin 1 950")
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

-- What no farm gave is learned from the bags, when the auction house opens and only then
do
    local function auction(kind) C.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", kind or Enum.PlayerInteractionType.Auctioneer) end
    local cloth, newer, herb = link(14047, "Étoffe runique"), link(14048, "Étoffe runique"), link(8838, "Soleillette")
    local bags, hidden = {}, {}
    local function slot(of, bound) return { hyperlink = of, isBound = bound or false } end
    C_Container = { GetContainerNumSlots = function(bag) if bag == 3 then error("no") end return bags[bag] and #bags[bag] or 0 end,
        GetContainerItemInfo = function(bag, i) local one = bags[bag][i]; if one == "fails" then error("no") end return one or nil end }
    issecretvalue = function(value) return hidden[value] or false end
    NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
    MurgoldDB.sales, MurgoldDB.links = { sale("Étoffe runique", 24, 100, NOW) }, {}
    ns.Run.changed(MurgoldDB.runs[1])
    local function item() return Sales.list({ live }, 0)[1].item end
    same(item(), nil, "not seen yet")
    local secret, veiled = link(2, "Caché"), slot(link(3, "Voilé"), "?")
    hidden[secret], hidden["?"] = true, true
    bags[0] = { "fails", false, slot(link(1, "Lié"), true), slot(secret), veiled, { isBound = false }, slot(7), slot("du texte"), { hyperlink = link(4, "Sans savoir") } }
    bags[5] = { slot(cloth) } -- the reagent bag
    bags[6] = { slot(herb) } -- the bank
    auction(Enum.PlayerInteractionType.MailInfo); auction(Enum.PlayerInteractionType.Merchant); same(next(MurgoldDB.links), nil, "the auction house alone")
    auction()
    same(MurgoldDB.links["Étoffe runique"], ns.Read.link(cloth), "with its accent, and the reagent bag")
    local count = 0; for _ in pairs(MurgoldDB.links) do count = count + 1 end; same(count, 1, "nothing bound, hidden, failing or without a link")
    same(item().link, ns.Read.link(cloth), "an old sale has its item, without a new sale or farm")
    local changes = ns.Links.changes; auction(); same(ns.Links.changes, changes, "the same again: nothing")
    bags[5] = { slot(newer) }; auction(); same(item().link, ns.Read.link(newer), "the newest")
    -- The link of a farm comes first
    bags[5] = { slot(link(999, "Robe de la chouette")) }; auction(); MurgoldDB.sales = { sale("Robe de la chouette", 1, 100, NOW) }; same(item().link, owl)
    -- Damaged: no text, or no item link
    for _, bad in ipairs({ 7, {}, true, "Runes", "|Hspell:1|h[Runes]|h" }) do
        MurgoldDB.sales, MurgoldDB.links = { sale("Runes", 1, 100, NOW) }, { Runes = bad }; ns.Run.changed(MurgoldDB.runs[1]); same(item(), nil)
    end
    -- Nothing to read the bags with
    C_Container = nil; auction(); same(#C.reported, 0); issecretvalue, NUM_TOTAL_EQUIPPED_BAG_SLOTS = nil, nil
    MurgoldDB.links = {}
end

-- On the pages of the sessions: a list under the reasons. Its lines and the last one add up to "Ventes HV"
local State = ns.State
local function money(copper) return C.plain(ns.Prices.money(copper)) end
local function key(at) return tonumber(date("%Y%m%d", at)) end
-- A saved session whose auction gold is the one of its sales
local function made(guid, start, sales)
    local of, got = session(guid, start, start + HOUR), 0
    for _, one in ipairs(sales) do one.time, got, MurgoldDB.sales[#MurgoldDB.sales + 1] = start + 60, got + one.got, one end
    of.days[key(start + 60)] = { earned = { auction = got, loot = 5 }, spent = {} }
    return of, got
end
-- What the list shows: { name = { gold, its line below, the width of its bar } }, the names in order, the gold of the title, the last line { words, gold }
local green = ns.Skin.color.gain
local function read()
    if not has("Vendu à l'HV") then return end
    local top, texts, out, rows, last, total = C.box(select(3, C.find("Vendu à l'HV"))), {}, {}, {}, nil, nil
    C.each(function(w) if w.kind == "FontString" and w:IsVisible() and w.text ~= "" then local b = C.box(w); if b[1] >= top[1] - 7 and b[2] > top[2] - 4 then texts[#texts + 1] = { b[1], b[2] + b[4] / 2, C.plain(w.text), b[3] } end end end, select(3, C.find("Vendu à l'HV")).parent)
    local function amount(y) for _, one in ipairs(texts) do if one[1] > top[1] + 200 and math.abs(one[2] - y) < 3 then return one[3] end end end
    total = amount(top[2] + top[4] / 2)
    table.sort(texts, function(a, b) return a[2] < b[2] end)
    for i, one in ipairs(texts) do
        if math.abs(one[1] - top[1] + 7 - 39) < .1 then
            if one[3]:find("^Cautions") or one[3]:find("cautions") then last = { one[3], amount(one[2]) } break end
            if amount(one[2]) then rows[#rows + 1] = one[3]; out[one[3]] = { amount(one[2]) }; for _, low in ipairs(texts) do if low[1] == one[1] and math.abs(low[2] - one[2] - 15) < .1 then out[one[3]][2] = low[3] end end end
        end
    end
    local bars = {}; C.each(function(w) if w.kind == "Texture" and w.color and w.h == 33 and w.color[1] == green[1] and w:IsVisible() then bars[#bars + 1] = C.box(w) end end, MurgoldWindow)
    table.sort(bars, function(a, b) return a[2] < b[2] end); for i, name in ipairs(rows) do out[name][3] = bars[i][3] end; same(#bars, #rows); if bars[1] then assert(math.abs(bars[1][2] - (top[2] + top[4] / 2) - 19) < .01, "30 from the top of the band to the content") end
    return out, table.concat(rows, ", "), total, last
end
local function look(of) State.set("ses", of); return read() end
MurgoldDB.runs = { farm(1, "Tanaris", "world", 9, 3600, { ev = { 60, 1, 0, 5 }, items = { { link = link(11, "Lin") }, { link = owl } } }) }; ns.Run.changed(MurgoldDB.runs[1])
MurgoldDB.sales, MurgoldDB.sessions = {}, {}; NOW = time(); live.start = NOW - 60
local quiet = made("Player-1", NOW - 9 * HOUR, {}); quiet.days[key(NOW - 9 * HOUR + 60)].earned.auction = nil
local two = made("Player-1", NOW - 7 * HOUR, { sale("Lin", 10, 4000), sale("Runes", 1, 2000) })
local five, FIVE = made("Player-1", NOW - 5 * HOUR, { sale("Lin", 10, 4000), sale("Runes", 1, 3000), sale("Robe de la chouette", 1, 2000), sale("Perle", 2, 1000), sale("Soie", 1, 500), sale("Lin", 10, 4000) })
local ten, TEN = made("Player-2", NOW - 60 * DAY, { sale("A", 1, 1000), sale("B", 1, 900), sale("C", 1, 800), sale("D", 1, 700), sale("E", 1, 600), sale("F", 1, 500), sale("G", 1, 400), sale("H", 1, 300), sale("I", 1, 200), sale("J", 1, 100) })
local bare = made("Player-1", NOW - 3 * HOUR, { sale(nil, 1, 1000) }); MurgoldDB.sessions = { ten, quiet, two, five, bare }
C.fire("PLAYER_MONEY"); ns.open("ses")
same(look(quiet), nil, "nothing sold"); same(look(bare), nil, "a sale without a name is in the total of the page alone")
local rows, order, total, last = look(two); same(order, "Lin, Runes"); same(rows.Lin[1], money(3800)); same(rows.Lin[2], money(380) .. " l'unité"); same(rows.Runes[2], "vendu une fois"); same(total, money(5900)); same(last[1], "Cautions et autres ventes"); same(last[2], money(200))
same(rows.Lin[3], ns.Blocks.WIDTH); assert(math.abs(rows.Runes[3] / rows.Lin[3] - .5) < .01, "the bar is its part of the best one")
-- A sale whose mail had no invoice has no price: it is in the last line, which does not call it a deposit alone
MurgoldDB.sales[#MurgoldDB.sales + 1] = { item = "Robe de la chouette", time = two.start + 60, got = 20000, guid = "Player-1" }; two.days[key(two.start + 60)].earned.auction = 25900; C.fire("PLAYER_MONEY"); rows, order, total, last = look(two); same(order, "Lin, Runes"); same(total, money(25900)); same(last[1], "Cautions et autres ventes"); same(last[2], money(20200)); table.remove(MurgoldDB.sales); two.days[key(two.start + 60)].earned.auction = 5900
-- A damaged save without the gold of its sales: no last line, no error
two.days[key(two.start + 60)].earned.auction = nil; rows, order, total, last = look(two); same(order, "Lin, Runes"); same(last, nil); same(#C.reported, 0); two.days[key(two.start + 60)].earned.auction = 5900
-- Nothing left after the items: no last line. The previous sessions keep their place under the list
two.days[key(two.start + 60)].earned.auction = 5700; rows, order, total, last = look(two); same(total, money(5700)); same(last, nil); two.days[key(two.start + 60)].earned.auction = 5900
look(five); assert(T.at("Sessions précédentes")[2] > T.at("Vendu à l'HV")[2])
-- Four lines in one session, eight over all of them; then how many more
rows, order, total, last = look(five); same(order, "Lin, Runes, Robe de la chouette, Perle"); same(rows.Lin[1], money(7600)); assert(has("× 20")); same(total, money(FIVE)); same(last[1], "1 autre objet, cautions et autres ventes"); same(last[2], money(FIVE - (4000 * 2 + 3000 + 2000 + 1000) * .95))
T.another(); C.press("Toutes ses sessions"); T.period("1 an"); rows, order, total, last = read(); same(order, "Lin, Runes, Robe de la chouette, Perle, Soie"); same(rows.Lin[1], money(3800 * 3)); same(last[1], "Cautions et autres ventes"); same(total, money(ns.Purse.sum(State.history.earned) - State.history.earned.gap - 15)); assert(not has("A"), "of another character")
-- All characters, then a period: the older sales go with their gold
C.press("Tous les personnages"); rows, order, total, last = read(); same(#State.history.sessions, 6); same(order, "Lin, Runes, Robe de la chouette, A, Perle, B, C, D"); same(last[1], "7 autres objets, cautions et autres ventes"); local shown = 0; for _, copper in ipairs({ 12000, 5000, 2000, 1000, 1000, 900, 800, 700 }) do shown = shown + copper * .95 end; same(last[2], money(State.history.earned.auction - shown)); same(total, money(State.history.earned.auction))
two.guid = nil; ns.Run.changed({}); C.wait(61); ns.Window.draw(); same(#State.history.sessions, 5, "a session without a character is not in the total"); same(read().Lin[1], money(3800 * 2)); two.guid = "Player-1"; C.wait(61); ns.Window.draw()
T.period("30 jours"); rows, order = read(); same(order, "Lin, Runes, Robe de la chouette, Perle, Soie"); T.period("1 an"); C.wait(1); C.press("Revenir à la session")
-- The picture and the tooltip of an item that a farm gave; the question mark of the game for another one, without a tooltip
look(two); local files = {}; C.each(function(w) if w.kind == "Texture" and w.sub == 7 and w.file and w.w == 25 and w:IsVisible() then files[#files + 1] = w.file end end, MurgoldWindow); table.sort(files); same(table.concat(files, " "), "100011 134400")
local view; C.each(function(w) if w.kind == "ScrollFrame" and w:IsVisible() then view = w end end); for _ = 1, 30 do C.wheel(view, -1) end
local function over(name) local b = C.box(select(3, C.find(name, 1, view.child))); C.move(b[1] + 2, b[2] + 4); return T.tooltip() end; same(over("Lin"), "[Lin]"); same(over("Runes"), nil); C.move(1, 1)
-- One that only the bags gave: its picture and its tooltip
MurgoldDB.links.Runes = link(77, "Runes"); ns.Links.changes = ns.Links.changes + 1; look(two)
files = {}; C.each(function(w) if w.kind == "Texture" and w.sub == 7 and w.file and w.w == 25 and w:IsVisible() then files[#files + 1] = w.file end end, MurgoldWindow); table.sort(files); same(table.concat(files, " "), "100011 100077")
for _ = 1, 30 do C.wheel(view, -1) end; same(over("Runes"), "[Runes]"); C.move(1, 1); MurgoldDB.links = {}
-- A sale that comes from the mailbox while the page is open
C.wait(1); ns.State.set("ses", live); same(read(), nil); ns.Reasons.book("auction", 1050, time(), sale("Lin", 2, 1000)); ns.Window.draw(); rows, order, total, last = read(); same(order, "Lin"); same(rows.Lin[1], money(950)); same(total, money(1050)); same(last[2], money(100)); same(#C.reported, 0)
-- A deleted session takes its sales with it
State.set("ses", two); State.delete(); C.press("Toutes ses sessions"); rows = read(); same(rows.Lin[1], money(7600 + 950)); same(#C.reported, 0)

print("ok")

-- The page of all characters: who, from what, and a click on one of them. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, HOUR = T.C, T.same, T.has, T.HOUR
local DAY, ME = 24 * HOUR, "Player-1"
local ns, State, color, now

local function key(at) return tonumber(date("%Y%m%d", at)) end
local function session(guid, who, ago, from, up, down)
    local start = now - ago * DAY
    return { rules = 1, guid = guid, who = who, start = start, stop = start + HOUR, from = from, to = from and from + ns.Purse.sum(up) - ns.Purse.sum(down), gold = {}, days = { [key(start)] = { earned = up, spent = down } } }
end
local function open(theme, make)
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, nil, nil, {}, nil; GameTooltip:Hide()
    C.clock = time({ year = 2026, month = 12, day = 26, hour = 12 }) - C.now
    MurgoldDB = { v = 1, theme = theme }; T.load(true); ns = T.ns(); State, color, now = ns.State, ns.Skin.color, time()
    MurgoldDB.sessions = make(); local me = ns.Purse.current(); me.from, me.to = 900000, 900000
    SlashCmdList.MURGOLD(""); C.press("Sessions"); C.press("Tous les personnages"); T.period("1 an"); C.wait(1); assert(State.all)
end
-- The body of the page: what scrolls
local function body() local found; C.each(function(w) if w.kind == "ScrollFrame" and w:IsVisible() then found = w.child end end); return found end
local function box(text, index) return C.box(select(3, C.find(text, index, body()))) end
local function line(name) -- the texts at the height of a name, from left to right
    local at, list = box(name), {}
    C.each(function(w) if w.kind == "FontString" and w.text ~= "" then local b = C.box(w); if math.abs(b[2] + b[4] / 2 - at[2] - at[4] / 2) < 2 then list[#list + 1] = { b[1], C.plain(w.text) } end end end, body())
    table.sort(list, function(a, b) return a[1] < b[1] end); for i, one in ipairs(list) do list[i] = one[2] end; return table.concat(list, " | ")
end
local function painted(name, height) local list, want = {}, color[name]; C.each(function(w) if w.kind == "Texture" and w.color and w.color[1] == want[1] and w.color[2] == want[2] and w.color[3] == want[3] and w.h == height and w.sub == 1 then list[#list + 1] = C.box(w) end end, body()); return list end
local function click(name) local b = box(name); C.click(b[1] + 2, b[2] + b[4] / 2) end
local function names() local list = {}; for _, one in ipairs(C.texts(body())) do if #one == 3 and one:find("^%u%l%l$") then list[#list + 1] = one end end; return table.concat(list, " ") end

local function three() return {
    session(ME, "Rexxar Mok'Nathal", 5, 0, { loot = 300000, quest = 600000 }, {}), session("Player-2", "Jaina", 3, 500000, { auction = 200000, loot = 100000 }, { repair = 150000 }), session("Player-3", "Thrall", 2, 80000, {}, { trainer = 30000 }), session("Player-2", "Jaina", 40, 500000, {}, {}) } end
for _, theme in ipairs({ "forever", "modern" }) do
    open(theme, three)
    local function ground(text) for _, w in ipairs(select(3, C.find(text)).parent.kids) do if w.kind == "Texture" and w.layer == "BACKGROUND" then return w.atlas or table.concat(w.tint, " ") end end end
    same(ground("Revenir à la session"), theme == "forever" and "common-button-tertiary-normal" or ground("Démarrer"), "the colour of our main button")
    -- In this order: the characters, the sources, the bars, the gold
    local last = 0; for _, title in ipairs({ "Par personnage", "D'où vient l'or", "Par semaine", "Or de tes personnages" }) do local y = box(title)[2]; assert(y > last, title); last = y end
    -- The most gold first, what each one made in this time, and what it has now
    same(line("Rexxar Mok'Nathal"), "Rexxar Mok'Nathal | +90g 00s | 90g 00s | ›"); same(line("Jaina"), "Jaina | +15g 00s | 65g 00s | ›"); same(line("Thrall"), "Thrall | -3g 00s | 5g 00s | ›"); assert(box("Rexxar Mok'Nathal")[2] < box("Jaina")[2] and box("Jaina")[2] < box("Thrall")[2])
    for text, name in pairs({ ["%+90g 00s"] = "up", ["%-3g 00s"] = "down" }) do local tint = select(3, C.find(text, 1, body())).tint; for i = 1, 3 do same(tint[i], color[name][i], text) end end
    -- Each with its colour, that of its parts below: Jaina has the oldest session
    local squares = { painted("who1", 9)[1], painted("who2", 9)[1], painted("who3", 9)[1] }; assert(squares[2][2] < squares[1][2] and squares[1][2] < squares[3][2], "Jaina is the first colour, Rexxar the second")
    same(line("Pièces ramassées"), "Pièces ramassées | 40g 00s"); same(line("Gagné"), "Gagné | 120g 00s"); same(line("Dépensé"), "Dépensé | 18g 00s"); same(line("Entraîneur"), "Entraîneur | 3g 00s")
    local mine, hers = painted("who2", 9), painted("who1", 9); same(#mine, 3, "the list, quests, coin"); same(#hers, 4, "the list, AH, coin, repairs")
    local coin = box("Pièces ramassées"); local function at(list) for _, b in ipairs(list) do if math.abs(b[2] + 4.5 - coin[2] - coin[4] / 2) < 2 then return b end end end
    local a, b = at(hers), at(mine); assert(math.abs(a[1] + a[3] + 1 - b[1]) < .01, "one beside the other"); assert(math.abs((b[3] + 1) / (a[3] + 1) - 3) < .01, "30g is three times 10g")
    local quests = box("Quêtes"); coin = quests; local long = at(mine); coin = box("Pièces ramassées"); assert(math.abs((long[3] + 1) / (b[3] + 1) - 2) < .01, "60g is twice 30g, on one scale")
    coin = box("Réparations"); local fixed = at(painted("who1", 9)); coin = box("Pièces ramassées"); assert(math.abs((fixed[3] + 1) / (a[3] + 1) - 1.5) < .01, "spent on the same scale")
    C.move(coin[1] + 5, coin[2] + 5); same(T.tooltip(), "Pièces ramassées\nJaina  10g 00s\nRexxar Mok'Nathal  30g 00s"); C.move(5, 5)
    -- The one being played has "My gold", another one its own page over the same time; the second click of a double click opens no graph there
    T.period("30 jours"); C.wait(1); same(line("Jaina"), "Jaina | +15g 00s | 65g 00s | ›"); local b_ = box("Jaina"); C.click(b_[1] + 2, b_[2] + 5); same(State.all, false); same(State.sesTab, "days"); same(State.ses.who, "Jaina"); same(State.ses, MurgoldDB.sessions[2], "its newest session"); same(State.span, "month"); assert(has("Or du personnage"))
    for down = 0, 300, 10 do C.click(b_[1] + 60, b_[2] + down); same(State.big, false, "a graph opened " .. down .. " below") end; same(State.sesTab, "days");
    C.wait(1); local _, low = C.find("Or du personnage"); C.click(b_[1] + 60, low + 70); same(State.big, true, "a new click opens it"); State.grow(); C.wait(1); C.wait(1); C.press("Tous les personnages"); C.wait(1); T.period("1 an"); C.wait(1)
    click("Rexxar Mok'Nathal"); same(State.page, "gold"); assert(has("Où il va")); C.wait(1); C.press("Sessions"); assert(State.all, "the way back"); assert(has("Par personnage"))
    -- Large: who has which colour is told there
    State.grow("bars"); assert(has("Réduire")); local wide = 0; for _, name in ipairs({ "Jaina", "Rexxar Mok'Nathal", "Thrall", "Résultat" }) do local found; C.each(function(w) if w.text == name and w.font == 12 and C.box(w)[1] > wide then found = C.box(w)[1] end end); assert(found, name); wide = found end
    C.wait(1); C.press("Réduire"); C.wait(1); State.grow("gold"); assert(has("Total") and has("160g 00s")); C.wait(1); C.press("Réduire")
end

-- No gold and nothing earned or spent: no line, but its name under the mouse, and no name in the large graph. In a time when it played it is there, in the same colour.
for _, theme in ipairs({ "forever", "modern" }) do
    open(theme, function() return { session("Player-2", "Jaina", 60, 0, { loot = 50000 }, { repair = 50000 }), session("Player-3", "Thrall", 50, 20000, {}, {}), session("Player-4", "Baine", 40, 0, {}, {}) } end)
    same(line("Jaina"), "Jaina | 0c | 0c | ›", "it played"); same(line("1 sans or"), "1 sans or | Résultat | Or maintenant"); local first = painted("who1", 9)[1]; assert(math.abs(first[2] + 4 - box("Jaina")[2] - box("Jaina")[4] / 2) < 1.1, "the first colour")
    T.period("30 jours"); assert(not C.find("Jaina", 1, body()) and has("Thrall")); same(line("2 sans or"), "2 sans or | Résultat | Or maintenant"); same(#painted("who1", 9), 0); same(#painted("who2", 9), 1, "Thrall keeps the second colour")
    local b = box("2 sans or"); C.move(b[1] + 3, b[2] + 5); same(T.tooltip(), "Pas d'or, et rien gagné\nni dépensé sur cette période :\nBaine\nJaina"); C.move(5, 5)
    State.grow("bars"); local named = 0; C.each(function(w) if w.kind == "FontString" and w.font == 12 and (w.text == "Jaina" or w.text == "Baine") then named = named + 1 end end); same(named, 0, "in the key"); State.grow(); C.wait(1)
end
open(nil, function() local list = {}; for i = 1, 14 do list[i] = session("Player-1" .. i, "Nom" .. i, 20 - i, 0, {}, {}) end; return list end)
do local b = box("14 sans or"); C.move(b[1] + 3, b[2] + 5); local tip = T.tooltip(); assert(tip:find("Nom3\net 2 autres$"), tip); C.move(5, 5) end
-- Damaged data, as only a save changed by hand has. A name that is no text: the page is whole, with the words for a character without a name
open(nil, function() return { session("Player-2", "Jaina", 3, 10000, { loot = 5000 }, {}), session("Player-3", "Thrall", 2, 20000, { loot = 7000 }, {}) } end)
for _, name in ipairs({ true, 5, {} }) do C.reported = {}; MurgoldDB.sessions[1].who = name; ns.Run.changed({}); ns.Purse.booked = ns.Purse.booked + 1; ns.Window.draw(); same(#C.reported, 0, tostring(name)); assert(has("Thrall") and has("Par personnage") and has("D'où vient l'or") and has("Or de tes personnages")) end
-- A session that cannot be read: the side is empty, and does not keep the amounts of the page before under another title. It comes back with the session.
open(nil, function() return { session("Player-2", "Jaina", 3, 10000, { loot = 5000 }, {}), session("Player-3", "Thrall", 2, 20000, { loot = 7000 }, {}) } end)
C.press("Revenir à la session"); State.set("ses", MurgoldDB.sessions[2]); C.press("Toutes ses sessions"); assert(has("2g 70s")); C.wait(1)
do
    C.expects = true; local days = MurgoldDB.sessions[1].days; MurgoldDB.sessions[1].days = nil; C.reported = {}; C.press("Tous les personnages"); same(State.all, true); assert(#C.reported > 0, "the game is told"); C.expects = nil
    assert(not has("Par personnage") and not has("Période") and not C.find("2g 70s")); C.wait(1); C.press("Thrall"); same(State.all, false); assert(has("Cette session"), "the way out"); C.wait(1)
    MurgoldDB.sessions[1].days = days; ns.Window.draw(); C.press("Tous les personnages"); C.reported = {}; ns.Window.draw(); assert(has("Par personnage") and has("Jaina")); same(#C.reported, 0)
end
-- Nothing earned, nothing spent
open(nil, function() return { session("Player-2", "Jaina", 3, 10000, {}, {}) } end); same(line("Jaina"), "Jaina | 0c | 1g 00s | ›"); assert(not has("%d+ sans or")); same(select(2, table.concat(C.texts(body()), "|"):gsub("Rien", "")), 2); assert(has("Pas d'or gagné ni dépensé."))
-- Gold that the game never told: a dash, and it is last
open(nil, function() return { session("Player-2", "Jaina", 3, nil, { loot = 70000 }, {}) } end); same(line("Jaina"), "Jaina | +7g 00s | — | ›"); assert(box("Jaina")[2] > box("Rexxar Mok'Nathal")[2])

-- Ten characters: four and the others. A click shows who they are, another one hides them; each one opens its page.
local WHO = { "Ann", "Ben", "Cid", "Dan", "Eve", "Fay", "Gus", "Hal", "Ida" }
local function ten() local list = {}; for i, who in ipairs(WHO) do list[i] = session("Player-" .. who, who, 20 - i, i * 100000, { loot = i * 10000 }, { repair = 5000 }) end; return list end
open(nil, ten)
same(names(), "Ida Hal Gus", "with the one being played: four"); same(line("6 autres"), "6 autres | +18g 00s | 228g 00s"); same(#painted("others", 9), 3, "the list, coin, repairs")
local top = box("D'où vient l'or")[2]; click("6 autres"); same(names(), "Ida Hal Gus Fay Eve Dan Cid Ben Ann"); same(box("D'où vient l'or")[2] - top, 6 * 22); same(line("Ann"), "Ann | +50s | 10g 50s | ›")
click("6 autres"); same(names(), "Ida Hal Gus Fay Eve Dan Cid Ben Ann", "the second click of a double click"); C.wait(1); click("6 autres"); same(names(), "Ida Hal Gus"); C.wait(1); click("6 autres"); C.wait(1)
T.period("30 jours"); assert(names():find("Ann"), "still open over another time"); T.period("1 an"); C.wait(1); click("Ann"); same(State.ses.who, "Ann"); same(State.sesTab, "days"); assert(has("Or du personnage"))
-- A dungeon opens its own list with the same word: the characters are closed then, no more
C.wait(1); C.press("Tous les personnages"); C.wait(1); assert(names():find("Ann")); State.whole = "dungeon|alone|X"; ns.Window.draw(); same(names(), "Ida Hal Gus")
-- The mouse button goes down on a character whose last session is deleted meanwhile: no error
State.unfold(nil); C.wait(1); local b = box("Hal"); local held = C.move(b[1] + 2, b[2] + 5); held.scripts.OnMouseDown(held); for i = #MurgoldDB.sessions, 1, -1 do if MurgoldDB.sessions[i].who == "Hal" then ns.Sessions.delete(MurgoldDB.sessions[i]) end end; ns.Window.draw(); held.scripts.OnClick(held); assert(MurgoldWindow:IsShown() and #C.reported == 0, tostring(C.reported[1]))

-- A long name gives way to its amounts, and nothing touches
C.move(5, 5); open(nil, function() return { session("Player-2", ("Wilhelmina "):rep(4) .. "Featherstonehaugh", 3, 1000000000, { loot = 999999999 }, {}) } end)
local name = box("Wilhelmina.*"); local list = {}; C.each(function(w) if w.kind == "FontString" and w.text ~= "" and not w.text:find("Wilh") then local o = C.box(w); if math.abs(o[2] + o[4] / 2 - name[2] - name[4] / 2) < 2 then list[#list + 1] = o end end end, body())
same(#list, 3); for _, o in ipairs(list) do assert(name[1] + name[3] <= o[1], "over the amount") end
State.grow("bars"); local key_; C.each(function(w) if w.kind == "FontString" and w.font == 12 and w.text:find("Wilh") and C.box(w)[1] > 300 then key_ = key_ and C.box(key_)[2] < C.box(w)[2] and key_ or w end end, MurgoldWindow); same(key_.w, 130, "cut beside the others")

print("ok")

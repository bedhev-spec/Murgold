-- Every text has room, in a language and a look: none cut, none over another, none out of its button. Run by the specs room_*.
-- The letters are as wide as in the fonts. A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, world, farm, HOUR = T.C, T.world, T.farm, T.HOUR
C.letters = dofile("tests/letters.lua")
local ns, L
local ME = "Jaina Elm" -- names are short here: a long one is cut, on purpose
C_Spell = { GetSpellInfo = function(id) return { name = "Élixir de la mangouste", iconID = 135000 + id } end }
function GetUnitName() return ME end

-- French as it was before the other languages: a little cut in Forever with some amounts, and it does not change.
local FRENCH = { ["En moyenne %d%d%dg .*"] = true, ["En groupe · %d h %d+ d'habitude · trop peu de farms"] = true, ["vendeur .* l'unité, mieux qu'à l'HV %(.*%)"] = true }
local function old(language, text) if language == "frFR" then for one in pairs(FRENCH) do if text:find("^" .. one .. "$") then return true end end end end
local LONG = "Monastère écarlate, Grand Inquisiteur Blanche-Crinière" -- cut on purpose, so that its totals have their room
local POTION = "Potion d'explosion de sorts supérieure" -- the longest consumable: cut beside the answer on a dungeon, its tooltip has the whole name
local wrong, known = {}, {}
local function told(where, why, by, text)
    text = text:gsub("\n", " / ")
    local key = where:match("^%S+ %S+") .. why .. text:gsub("%d+", "0") -- once for each text, whatever its amount
    if not (why == "cut" and (text == LONG or text == POTION and where:find("dungeon, buffs", 1, true))) and not known[key] and not old(where:match("^%S+"), text) and not text:find(", Tanaris, ") then -- a list of places ends where the room does
        known[key] = true
        wrong[#wrong + 1] = ("%s: %s, %.1f: %s"):format(where, why, by, text)
    end
end
-- "1:00 Std." and "21. Dez." end with a dot: the text around them has none after it.
local function dots(where, text) if text:find("..", 1, true) then error(where .. ": two dots: " .. text, 0) end end
-- The game does not wrap a tooltip: no line of one is longer than this, in characters.
local MOST, reading = 60, "?"
local function short(text)
    for line in C.plain(text):gmatch("[^\n]+") do
        local long = select(2, line:gsub("[^\128-\191]", ""))
        if long > MOST then told(reading, "a long tooltip line", long, line) end
    end
end
for _, name in ipairs({ "SetText", "AddLine", "AddDoubleLine" }) do
    local write = GameTooltip[name]
    GameTooltip[name] = function(self, text, more, ...)
        short(name == "AddDoubleLine" and text .. " = " .. more or text)
        return write(self, text, more, ...)
    end
end
-- The mouse over every part that is shown, and along each graph.
local function hover(where, frame)
    reading = where
    C.each(function(w)
        local enter = w.scripts and w.scripts.OnEnter
        if not enter then return end
        enter(w)
        if w.info then
            local b = C.box(w)
            for i = 0, 100 do
                C.mouse = { b[1] + b[3] * i / 100, b[2] + b[4] / 2 }
                w.scripts.OnUpdate(w)
            end
        end
        if w.scripts.OnLeave then w.scripts.OnLeave(w) end
        GameTooltip:Hide()
    end, frame)
    C.mouse = nil
end
-- On the right panel each title is in a band: the title 7 from its left, what is at the right, if anything, 5 from its right.
local banded = {} -- the titles that were seen
local PARTS = { "Where the gold comes from", "Sold at the auction house", "Farms of this session", "Your latest farms", "Previous sessions", "Per character",
    "Since login", "Gold of your characters", "Character's gold", "Per day", "Per week", "Gold during the farm", "Bosses and best items", "Rares and best items", "Best finds", "Your farms here", "Where the gold came from", "Gathering and chests", "Enemies and others",
    "Best finds here", "Best gold sources here", "Latest farms", "Did a buff make you faster?", "Where", "What it dropped" }
local function bands(where)
    if ns.State.big or not MurgoldWindow then return end
    local titles = {} -- one walk for all of them
    C.each(function(one) local text = one.kind == "FontString" and C.plain(one.text); if text and not titles[text] then titles[text] = one; titles[#titles + 1] = text end end, MurgoldWindow)
    local function find(name)
        if titles[name] then return titles[name] end
        if name == L("Your farms here") then for _, text in ipairs(titles) do if text:sub(1, #name) == name then return titles[text] end end end
    end
    for _, english in ipairs(PARTS) do
        local title = find(L(english))
        if title then
            local text, band = C.box(title), nil
            for _, w in ipairs(title.parent.kids) do
                local b = w.kind == "Texture" and w.shown and w.h == 24 and C.box(w)
                if b and b[2] <= text[2] and b[2] + b[4] >= text[2] + text[4] then band = b end
            end
            assert(band, where .. ": no band behind " .. english)
            assert(math.abs(text[1] - band[1] - 7) < .01 and band[3] == ns.Blocks.WIDTH, where .. ": " .. english .. " out of its band")
            local last
            for _, w in ipairs(title.parent.kids) do
                local b = w ~= title and w.kind == "FontString" and w.shown and w.text ~= "" and C.box(w)
                if b and math.abs(b[2] + b[4] / 2 - band[2] - 12) < .01 then last = math.max(last or 0, b[1] + b[3]) end
            end
            assert(not last or math.abs(last - band[1] - band[3] + 5) < .01, where .. ": " .. english .. ": the right of its band")
            banded[english] = true
        end
    end
end
-- Checks what is on the screen, or in one frame.
local function look(where, frame)
    local groups, order, areas, counts = {}, {}, {}, {}
    C.boxes = {} -- nothing moves while it looks
    local function add(w, b, text)
        local list = groups[w.parent]
        if not list then list = {}; groups[w.parent] = list; order[#order + 1] = list end
        list[#list + 1] = { b = b, text = text, button = w.kind == "Button" }
    end
    C.each(function(w)
        if w.kind == "Texture" and w.layer == "ARTWORK" and w.sub == 6 then return add(w, C.box(w), "an icon") end -- of an item, by its edge
        if w.kind == "Texture" and w.coord and w.coord[3] == .5 and tostring(w.file):find("Glyphs") then return add(w, C.box(w), "a warning") end
        if w.kind == "Frame" and w.w == 18 and w.h == 18 and w.parent.kind == "Button" then return add(w, C.box(w), "a checkbox") end
        if w.kind == "Button" and w.show then areas[#areas + 1] = w end -- of a canvas
        if w.kind ~= "FontString" or w.text == "" or w.parent.alpha == .01 then return end
        local text, b, up = C.plain(w.text), C.box(w), w.parent
        if w.outlined then counts[#counts + 1] = { b = b, parent = up, text = text } return end -- on a picture, on purpose
        dots(where, text)
        local wide = C.wide(w)
        if w.w and w.w > 0 and wide > w.w + .5 then told(where, "cut", wide - w.w, text) end
        local p = C.box(up)
        local texts = 0; for _, kid in ipairs(up.kids) do if kid.kind == "FontString" then texts = texts + 1 end end
        local alone = up.kind == "Button" and texts == 1
        local edge = alone and 3 or -.5
        if b[1] < p[1] + edge or b[1] + b[3] > p[1] + p[3] - edge then told(where, "out of its frame", math.max(p[1] - b[1], b[1] + b[3] - p[1] - p[3]), text) end
        add(w, b, text)
        -- A button with one text, as a whole, against the texts and buttons beside it
        if alone then add(up, p, text) end
    end, frame)
    for _, one in ipairs(counts) do -- whole on its own picture
        local inside = 0
        for _, icon in ipairs(groups[one.parent] or {}) do
            local a, b = icon.b, one.b
            if icon.text == "an icon" and b[1] >= a[1] and b[1] + b[3] <= a[1] + a[3] + 1 and b[2] >= a[2] - 1 and b[2] + b[4] <= a[2] + a[4] + 1 then inside = inside + 1 end
        end
        if inside ~= 1 then told(where, "a count off its picture", inside, one.text) end
    end
    for _, list in ipairs(order) do
        table.sort(list, function(x, y) return x.b[1] < y.b[1] end)
        for i, one in ipairs(list) do
            for j = i + 1, #list do
                local two = list[j]; local a, b = one.b, two.b
                local gap = b[1] - a[1] - a[3]
                local icons = (one.text == "an icon" and 1 or 0) + (two.text == "an icon" and 1 or 0)
                local least = two.text == "a checkbox" and 8 or (one.button or two.button or two.text:find("^,")) and 0 or 3 - icons
                local down = math.min(a[2] + a[4], b[2] + b[4]) - math.max(a[2], b[2])
                if icons == 2 and gap < -1.01 and down > 1.01 then told(where, "two pictures over each other", gap, one.text) end -- side by side they may share an edge
                if icons < 2 and gap < least - .01 and down > math.min(a[4], b[4]) * .4 then told(where, "over", gap, one.text .. " | " .. two.text) end
            end
        end
    end
    -- What lights under the mouse holds a text whole or not at all
    for _, area in ipairs(areas) do
        local a = C.box(area)
        for _, one in ipairs(groups[area.parent] or {}) do
            local b = one.b
            local down, cut = math.min(a[2] + a[4], b[2] + b[4]) - math.max(a[2], b[2]), math.min(math.min(a[1] + a[3], b[1] + b[3]) - math.max(a[1], b[1]), math.max(a[1] - b[1], b[1] + b[3] - a[1] - a[3]))
            if down > b[4] * .4 and cut > .5 then told(where, "lit in part", cut, one.text) end
        end
    end
    C.boxes = nil
end

-- The small bar with the most it can show beside this gold: never wider than the bar of a farm.
local function small(where, copper)
    local mine = ns.Purse.current()
    mine.days, mine.start = { [20260101] = { earned = { loot = copper }, spent = {} } }, mine.start - HOUR
    MurgoldDB.miniArmor, MurgoldDB.miniBags = true, true
    ns.Purse.booked, world.free, world.gear = ns.Purse.booked + 1, 112, { [5] = { "|cffffffff|Hitem:21::::::::::::|h[Plate]|h|r", 100, 100 } }
    C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(10)
    local bar; for _, w in ipairs(UIParent.kids) do if w.free and w.bag and w:IsShown() then bar = w end end
    assert(bar and bar.rate:IsShown() and bar.armor:IsShown(), where)
    if bar.w > ns.Prompt.WIDTH then told(where, "a wide bar", bar.w - ns.Prompt.WIDTH, bar.gold.text) end
    look(where); hover(where)
    -- What it tells under the mouse, also below the narrowest bar
    for _, off in ipairs({ false, true }) do
        MurgoldDB.miniArmor, MurgoldDB.miniBags = not off or nil, not off or nil; ns.MiniBar.refresh()
        assert(bar.armor:IsShown() ~= off)
        for _, count in ipairs({ 0, 1, 5, -1, -5 }) do -- the dungeons left this hour; below 0: as a guess
            T.entered(math.abs(count), 60, count < 0 or nil); bar.scripts.OnEnter(bar); assert(bar.tip:IsShown() and (C.find(math.abs(count) == 5 and L("in ~%1 min", 60) or L(count < 0 and "Dungeons left" or "Dungeons left this hour"), 1, bar.tip) ~= nil) == (count ~= 0)); look(where .. " told " .. count .. (off and ", narrow" or "")); bar.scripts.OnLeave(bar)
        end
        T.entered(0)
    end
    world.gear, world.free = nil, nil
end

-- The dungeons left this hour, beside the title of their page: free of the search field.
local function limits(where)
    for _, count in ipairs({ 1, 4, 5, -1, -4, -5 }) do -- below 0: as a guess
        T.entered(math.abs(count), 60, count < 0 or nil); ns.Window.draw(); look(where .. ", entered " .. count); hover(where, MurgoldWindow); count = math.abs(count)
        local words = select(3, C.find(count == 5 and L("next in ~%1 min", 60) or L(count == 4 and "1 left this hour" or "%1 left this hour", 5 - count), 1, MurgoldWindow)); assert(words, where)
        local field; C.each(function(w) if w.kind == "EditBox" then field = w end end, MurgoldWindow)
        local over = C.box(words)[1] + C.box(words)[3] + 8 - C.box(field)[1]; if over > 0 then told(where, "under the search", over, words.text) end
    end
    T.entered(0); ns.Window.draw()
end

local function boss(t, id, name) return { t = t, id = id, name = name } end
local function session(id, guid, who, ago, up, down)
    local at = time() - ago * HOUR
    return { rules = 1, id = id, guid = guid, who = who, start = at, stop = at + 5400, from = 9876543, to = 9876543 + up - down, gold = {}, days = { [tonumber(date("%Y%m%d", at))] = {
        earned = { quest = up / 2, loot = up / 4, merchant = up / 8, auction = up / 8, mail = 990099, trade = 990099, other = 990099 }, spent = { merchant = down / 4, auction = down / 4, repair = down / 4, mail = 990099, trainer = down / 4, flight = 990099, trade = 990099, other = 990099 } } } }
end

-- The addon after a login, in one language and one look, with an empty save.
local function begin(language, theme)
    C.locale = language; C.now = 1000; UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow, MurgoldResult = {}, {}, {}, {}, nil, nil, {}, nil, nil
    GameTooltip:Hide(); world.kind, world.name, world.id, world.level = "none", "Kalimdor", 1, 60
    MurgoldDB = { v = 1, theme = theme }
    T.load(true); ns = T.ns(); L = ns.L
    ns.State.span = "year" -- the longest one: it has every session
end
-- Every page and small panel, in one language and one look.
local function tour(language, theme)
    local tag = language .. " " .. (theme or "modern") .. " "
    local function see(where, frame) look(tag .. where, frame); bands(tag .. where); hover(tag .. where, frame) end
    local said = #T.chat
    begin(language, theme)
    local function press(text, index) C.press(L(text), index) end
    local function open(run, page) run.who = ME; MurgoldDB.runs[#MurgoldDB.runs + 1] = run; ns.State.farm(run); ns.State.set("tab", page or "sum") end
    MurgoldDB.npc, MurgoldDB.rare = { [8127] = "Antu'sul", [7272] = "Zombie", [5677] = "Limon" }, { [5677] = true }
    local two = { 1800, [5] = 1800 }
    local big = { { link = T.link(10, "Bâton", "1eff00"), vendor = 123456, ah = 2345678, age = 1 }, { link = T.link(11, "Dent"), vendor = 12345 }, { link = T.link(12, "Heaume"), vendor = 1234, unsellable = true },
        { link = T.link(13, "Robe"), vendor = 1000, ah = 100000, age = 12 }, { link = T.link(14, "Anneau"), vendor = 9999, ah = 5000, age = 1 }, { link = T.link(15, "Sceau"), vendor = 1000, ah = 90000, age = 1, usual = 10000, days = 6 }, { link = T.link(16, "Orbe"), vendor = 1000, ah = 90000, atVendor = true } }
    local ev = { 60, 1, 0, 1234567, 600, 1, 1, 1, 700, 1, 2, 12, 800, 2, 3, 1, 900, 2, 4, 2, 1000, 3, 5, 3, 1100, 3, 6, 2, 1200, 2, 7, 2, 3700, 1, 1, 2 }
    local function keep(id, ago, more) more.items, more.ev, more.repair, more.level = more.items or big, more.ev or ev, more.repair or 1234, 58; more.who = ME; return farm(id, "Zul'Farrak", "dungeon", ago, 3600 + id * 60, more) end
    MurgoldDB.runs = { farm(1, "Tanaris", "world", 200, 3800, { ev = ev, items = big, level = 60, zones = { [1446] = 3000, [1449] = 600 }, path = { { map = 1446, 0, 5000, 5000, 60, 5300, 5000, 120, 5300, 5400 }, { map = 1449, 180, 5000, 5000, 240, 5300, 5000 } } }),
        farm(2, "Donjon", "dungeon", 190, 3600), farm(3, "Monde ouvert", "world", 180, 200, { noAH = true }) }
    for i = 4, 12 do MurgoldDB.runs[i] = keep(i, 150 - i * 5, { boss = { boss(300, 595, "Theka"), boss(3000, 600, "Ukorz"), boss(3840, 601, "Sezz") }, party = i > 9 and two or nil, deaths = 2 }) end
    for _, run in ipairs(MurgoldDB.runs) do run.who = ME end
    MurgoldDB.sessions = {}
    for i = 1, 12 do MurgoldDB.sessions[i] = session(i, i % 3 == 0 and "Player-2" or "Player-1", i % 3 == 0 and "Thrall" or ME, 1300 - i * 100, 2345678, 2123344) end
    -- What was sold: more items than a page shows, each many times or once; two that no farm gave
    MurgoldDB.sales = {}
    for _, of in ipairs(MurgoldDB.sessions) do for i, name in ipairs({ "Bâton", "Robe", "Sceau", "Dent", "Heaume", "Anneau", "Orbe", "Runes", "Perle" }) do MurgoldDB.sales[#MurgoldDB.sales + 1] = { item = name, count = i == 2 and 1 or 123, price = 28888 - i, cut = 1444, deposit = 100, got = 27544 - i, time = of.start + 60 } end end
    SlashCmdList.MURGOLD(""); see("session without gold"); assert(C.find(L("Your latest farms"))); SlashCmdList.MURGOLD("")
    T.gold(123456789 - GetMoney()); C.fire("PLAYER_MONEY"); C.wait(3)

    hover(tag .. "minimap", Minimap)
    C.wait(1); MurgoldDB.miniSeen = nil; for _, off in ipairs({ false, true }) do -- the first look at the widget, without the minimap button too
        MurgoldDB.noMinimap = off or nil; C.wait(1); assert(C.find(L("The Murgold widget"))); see("widget, first time" .. (off and ", no minimap" or ""))
    end
    MurgoldDB.miniSeen, MurgoldDB.noMinimap = true, nil; C.wait(1); assert(not C.find(L("The Murgold widget")))
    MurgoldWindow:Hide()
    for _, known in ipairs({ true, false }) do -- with "OK", then with "Next"
        MurgoldDB.pauseSeen, MurgoldDB.miniSeen = nil, known or nil; if not known then assert(loadfile("Murgold/PauseDemo.lua"))("Murgold", ns); C.frames[#C.frames].scripts.OnEvent(nil, "PLAYER_ENTERING_WORLD") end -- the first one is over for good
        for _ = 1, 8 do C.wait(1) end; assert(C.find(L("Example farm"))); see("pause, first time"); C.wait(2.4); assert(C.find(L("Paused"))); see("pause, first time, paused")
        C.press(known and "OK" or L("Next")); assert(not C.find(L("Example farm")))
    end
    MurgoldDB.miniSeen = true; C.wait(1); MurgoldWindow:Show()
    ns.open(); for _, one in ipairs({ "none", "Auctionator", "TSM", "Auctioneer", "Profiteer" }) do -- the welcome: nobody, each addon missing, and the longest name
        local all = C.addons; C.addons = one == "Auctionator" and all or {}; MurgoldDB.prices = nil; for _, of in ipairs(ns.Sources.list) do if of.name == one and one ~= "Auctionator" then MurgoldDB.prices = of.key end end
        ns.State.set("hello", true); assert(C.find(L("Thanks for using Murgold"))); see("welcome, " .. one); C.addons = all
    end
    MurgoldDB.prices = nil; C.wait(1); C.press("OK"); C.escape()
    SlashCmdList.MURGOLD(""); see("session"); press("Other characters"); see("other characters")
    ns.State.set("ses", MurgoldDB.sessions[11]); assert(C.find(L("Sold at the auction house")) and C.find(L("sold once")) and C.find(ns.P(5, "%1 more item, deposits and other sales", "%1 more items, deposits and other sales"))); see("old session"); ns.State.set("ask", true); see("delete a session", MurgoldWindow); press("Cancel")
    see("no tabs"); T.another(); press("All sessions"); for _, span in ipairs(ns.History.PERIODS) do T.period(span[2]); see("days " .. span[1]) end; ns.State.drop(true); see("days, periods"); ns.State.drop(false); C.wait(1)
    press("My gold"); for _, span in ipairs(ns.History.PERIODS) do T.period(span[2]); see("gold " .. span[1]) end; ns.State.drop(true); see("gold, periods"); ns.State.drop(false); C.wait(1)
    press("Earned and spent"); see("gold, bars"); press("Gold over time")
    do -- a best dungeon with too few farms, alone and in a group
        local runs = MurgoldDB.runs
        for _, party in ipairs({ { 3600 }, { 1800, [5] = 1800 } }) do MurgoldDB.runs = { keep(30, 5, { party = party }), keep(31, 9, { party = party }) }; ns.Run.changed({}); ns.Window.draw(); assert(C.find(".*" .. L("too few farms"))); see("gold, few farms") end
        for _, name in ipairs({ "Profondeurs de Brassenoire", "Die Höhlen des Wehklagens", "Der Tempel von Atal'Hakkar" }) do -- the longest names, beside more gold than most have
            MurgoldDB.runs = {}; for i = 1, 3 do MurgoldDB.runs[i] = farm(31 + i, name, "dungeon", i * 24, 3600, { who = ME, items = {}, ev = { 60, 1, 0, 994400 } }) end
            ns.Run.changed({}); ns.Window.draw(); assert(C.find(name) and C.find("99g 44s")); see("gold, long name")
        end
        MurgoldDB.runs = runs; ns.Run.changed({}); ns.Window.draw()
    end
    do local all, runs, me = MurgoldDB.sessions, MurgoldDB.runs, ns.Purse.current(); local guid = me.guid; me.guid = nil; ns.Window.draw(); see("gold, hidden"); me.guid = guid; MurgoldDB.sessions, MurgoldDB.runs = {}, {}; ns.Run.changed({}); ns.Window.draw(); see("gold, nothing yet"); MurgoldDB.sessions, MurgoldDB.runs = all, runs; ns.Run.changed({}) end
    press("Sessions"); ns.State.set("sesTab", "days"); ns.State.grow("bars"); see("large days"); ns.State.grow(); C.wait(1); press("All characters"); see("all characters")
    do -- ten of them: the list closed and open, and both graphs with all the names
        local all, names = MurgoldDB.sessions, { "Thrall Elm", "Varian Wrynn", "Rexxar Mok", "Anduin Oak", "Tyrande Elm", "Baine Hoof", "Cairne Hoof", "Velen Oak", "Magni Stone" }
        MurgoldDB.sessions = {}; for i, name in ipairs(names) do MurgoldDB.sessions[i] = session(i, "Player-1" .. i, name, 900 - i * 90, 234567 * i, 212334 * (i % 3)) end
        ns.Window.draw(); assert(C.find(L("%1 others", 6))); see("ten characters"); ns.State.unfold("people"); assert(C.find("Thrall Elm")); see("ten characters, open")
        C.wait(1); for _, graph in ipairs({ "bars", "gold" }) do ns.State.grow(graph); see("large " .. graph .. ", ten characters"); ns.State.grow(); C.wait(1) end
        ns.State.unfold(nil); MurgoldDB.sessions = all; ns.Window.draw(); C.wait(1)
    end
    press("Back to the session")
    C.press("Sessions");
    press("All farms"); see("all farms");
    do -- a wing with the longest name, over two pages: its band has its totals too
        local runs, long, L_ = MurgoldDB.runs, {}, L; for i = 1, 12 do long[i] = keep(60 + i, 20 + i, { instance = 189, boss = { boss(300, 450, "Grand Inquisiteur Blanche-Crinière") }, party = two }); long[i].place = "Monastère écarlate" end
        MurgoldDB.runs = long; ns.Run.changed({}); press("By place"); assert(C.find("Monastère écarlate, Grand Inquisiteur Blanche%-Crinière")); see("a long place"); ns.State.set("at", 2); assert(C.find("12.*" .. L_("continued"))); see("a long place, continued"); press("By date"); MurgoldDB.runs = runs; ns.Run.changed({}); ns.Window.draw()
    end
    press("By place"); see("all farms, by place"); for i = 2, 3 do ns.State.set("at", i); see("all farms, by place " .. i) end; ns.State.search("all", "zzz"); see("no farm found"); ns.State.search("all", ""); press("By date")
    for i = 1, 12 do ns.State.farm(MurgoldDB.runs[i]); see("farm " .. i); ns.State.set("tab", "loot"); see("loot " .. i) end
    assert(C.find(ns.L("you sold %1 at %2", "%d%d%d", ".*"):gsub("^", ".* ")))
    ns.State.farm(MurgoldDB.runs[8]); ns.State.grow(); see("large farm"); C.wait(1); ns.State.grow(); C.wait(1); ns.State.set("ask", true); see("delete a farm"); press("Cancel")
    open(keep(13, 5, { items = {}, ev = { 1, 1, 0, 500 }, party = { [5] = 3600 } })); see("first in a group"); open(farm(14, "Uldaman", "dungeon", 4, 3600)); see("first here"); open(farm(15, "Uldaman", "dungeon", 3, 100, { ev = {} })); see("short")
    open(farm(16, "Scholomance", "dungeon", 2, 3600, { instance = 189, boss = {} })); see("wing"); MurgoldDB.rare[8127] = true; ns.Window.draw(); see("a rare, no boss"); MurgoldDB.rare[8127] = nil; ns.Window.draw()
    -- The gear: each best one, each reason, and amounts as wide as they get
    local de, gear, taken = { 40, 1, 901, 12345, 35, 2, 901, 12345, 20, 1, 902, 234567, 5, 1, 903, 987654 }, {}, {}
    for i, one in ipairs({ { ah = 2345678, vendor = 123456, de = de }, { vendor = 222222, de = de }, { vendor = 88888, unsellable = true, de = de }, { vendor = 100000, de = de }, { vendor = 12345, ah = 54321, de = { 100, 1, 20725, 987654 } }, { vendor = 12345, ah = 54321, de = {} }, { vendor = 12345, ah = 54321, de = { 100, 1, 901, 0 } }, { vendor = 11111, ah = 9999, de = de },
        { vendor = 23456, ah = 34567, de = de }, { vendor = 1234, ah = 54321, de = { 100, 1, 903, 987654 } }, { vendor = 12, ah = 99, de = { 50, 1, 901, 9, 50, 1, 902, 8888 } } }) do
        one.link = T.link(30 + i, "Heaume", "0070dd"); gear[i] = one; for _, v in ipairs({ 60 * i, 1, i, i }) do taken[#taken + 1] = v end
    end
    open(keep(17, 1.5, { items = gear, ev = taken, enchanter = false }), "compare"); see("compare"); press("See the chances"); see("chances"); press("Back"); C.wait(1)
    for _, one in ipairs(gear) do one.de = {} end; MurgoldDB.runs[#MurgoldDB.runs].source = "auctioneer"; C.addons.Auctionator = nil; ns.Window.draw(); see("compare, no chances"); press("See the chances"); see("chances, none"); C.addons.Auctionator = true; press("Back"); C.wait(1)
    for i, one in ipairs({ { enchanter = false }, { enchanter = false, noAH = true }, {} }) do ns.State.set("tab", "sum"); open(farm(17 + i, "Uldaman", "dungeon", 1, 3600, one), "compare"); see("compare, empty " .. i) end; for _ = 1, 4 do table.remove(MurgoldDB.runs) end; ns.State.farm(MurgoldDB.runs[1])
    press("Dungeons"); see("dungeons"); press("Farm by farm"); see("farm by farm"); for _, one in ipairs(ns.State.places()) do ns.State.set("place", one.key); see("dungeon " .. one.key) end
    MurgoldDB.noGraph = true; for _, one in ipairs(ns.State.places()) do ns.State.set("place", one.key); see("no graph " .. one.key) end; MurgoldDB.noGraph = nil; ns.State.changed()
    local x, y = C.find(L("Dungeon, date, character")); C.click(x, y); C.type("zzz"); see("no dungeon found"); C.key("Escape"); ns.State.find = {}; limits(tag .. "dungeons, by place"); press("By date"); see("dungeons, by date"); limits(tag .. "dungeons, by date"); press("By place"); press("Open world"); see("open world"); press("Enemies"); see("enemies"); ns.State.set("mob", 7272); see("enemy"); ns.State.set("mob", 5677); see("enemy, few")
    do -- the same pages without a price addon: at vendor prices
        C.addons.Auctionator = nil; C.wait(1); press("All farms"); press("By date"); see("vendor, all farms"); press("Vendor per hour"); see("vendor, sorted"); press("Vendor gold"); see("vendor, by gold"); press("By place"); see("vendor, by place"); press("By date")
        for _, i in ipairs({ 1, 3, 12 }) do ns.State.farm(MurgoldDB.runs[i]); see("vendor, farm " .. i); ns.State.set("tab", "loot"); see("vendor, loot " .. i) end
        press("Dungeons"); see("vendor, dungeons"); for _, one in ipairs(ns.State.places()) do ns.State.set("place", one.key); see("vendor, dungeon " .. one.key) end; press("Farm by farm"); see("vendor, farm by farm"); press("Enemies"); see("vendor, enemies"); ns.State.set("mob", 5677); see("vendor, enemy, few"); ns.State.set("mob", 8127); see("vendor, enemy"); press("My gold"); see("vendor, gold"); press("Sessions"); see("vendor, sessions")
        C.addons.Auctionator = true; C.wait(1)
    end
    do -- the buffs: 12 on a farm, and a dungeon with each answer, hours and 20 farms
        local runs, list, twelve = MurgoldDB.runs, {}, {}
        for i = 1, 12 do twelve[i] = { id = i, t = 7000 } end
        for i = 1, 20 do
            local slow, buffs = i > 10, {}
            buffs[1] = { id = slow and 2 or 1, t = 7500 }
            if i % 10 < 5 then buffs[2] = { id = 3, t = 7500 } end
            if i < 3 then buffs[#buffs + 1] = { id = 3 + i, t = 7500 } end
            list[i] = keep(80 + i, 60 - i, { buffs = buffs, boss = {} })
            list[i].seconds = slow and 7800 or 7200
            -- and three consumables with a short buff, one with the longest name
            list[i].items = { unpack(big) }; for n, item in ipairs({ 250935, 2459, 13457 }) do list[i].items[7 + n] = { link = T.link(item, POTION, "1eff00"), vendor = 10, ah = 234567 } end
            list[i].used = slow and {} or { 60, 8, 120, 8, 500, 9, 600, 10 }
        end
        MurgoldDB.runs = list; ns.Run.changed({}); press("Dungeons"); ns.State.set("place", ns.Run.spot(list[1]))
        assert(C.find((L("Did a buff make you faster?"):gsub("%p", "%%%0"))) and not C.find(L("no difference")) and C.find((L("%1 min faster", 10):gsub("%.", "%%."))) and C.find((L("%1 min slower", 10):gsub("%.", "%%."))), tag .. "the buffs of the dungeon"); see("dungeon, buffs, short"); C.press(L("Show %1 more", 1)); assert(C.find(POTION, 3) and C.find(L("no difference")), tag .. "three consumables, and the least"); see("dungeon, buffs"); C.wait(1); press("Show less"); C.wait(1)
        ns.State.farm(list[1]); ns.State.set("tab", "sum"); see("farm, short buffs")
        list[1].buffs = twelve; ns.Run.changed({}); ns.State.farm(list[1]); ns.State.set("tab", "sum"); see("farm, 12 buffs")
        local pictures, words = {}, select(3, C.find(L("Buffs")))
        C.each(function(w) if w.show and tostring(w.link):find("^spell:") then pictures[#pictures + 1] = C.box(w) end end, MurgoldWindow)
        local frame = C.box(words.parent)
        assert(#pictures == 12, tag .. "12 pictures"); for _, b in ipairs(pictures) do assert(b[1] + b[3] <= frame[1] + frame[3], tag .. "the pictures of the buffs are wider than the card") end
        -- With consumables under them: more than fit, three digits on each, the widest amounts; one alone; and nothing at the auction house
        local items = { unpack(big) }; list[1].items = items
        local function uses(kinds, times, ah)
            local all = {}
            for i = 1, kinds do
                items[7 + i] = { link = T.link(50 + i, "Potion de soins supérieure", "1eff00"), vendor = 10, ah = ah and ah + i }
                for _ = 1, times do all[#all + 1], all[#all + 2] = 60, 7 + i end
            end
            list[1].used = all; ns.Run.changed(list[1]); ns.Window.draw()
        end
        for _, case in ipairs({ { 14, 123, 234567 }, { 9, 12, 1234 }, { 1, 1, 5 }, { 14, 2 }, { 3, 2 } }) do
            uses(unpack(case)); see("farm, " .. case[1] .. " consumables")
            local label, amount, edge = select(3, C.find((L("Consu."):gsub("%.", "%%.")))), select(3, C.find(L("worth"))), 0
            C.each(function(w) if w.show and w.link and tostring(w.link):find("|h%[Potion") and C.box(w)[2] < C.box(label)[2] + 20 then local b = C.box(w); edge = math.max(edge, b[1] + b[3]); assert(b[1] >= C.box(label)[1] + C.box(label)[3] + 3, tag .. "a picture over its name") end end, MurgoldWindow)
            assert(edge > 0 and edge + 8 <= C.box(amount)[1], tag .. "the consumables reach their amount")
        end
        MurgoldDB.runs = runs; ns.Run.changed({}); ns.State.farm(runs[1])
    end
    press("Settings"); see("settings"); press("Theme"); C.press(theme and "Murgold" or "Forever"); see("settings, other theme"); C.press(theme and "Forever" or "Murgold"); press("Change log"); see("change log"); press("General")
    local function last_(name) local low = select(3, C.find(L(name))).parent; local body = C.box(low.parent); low = C.box(low); assert(low[2] + low[4] + 12 <= body[2] + body[4], tag .. "the settings go under the bottom line") end
    last_("Show the free bag slots on it"); ns.State.set("optTab", "farms"); see("settings, farms"); last_("Note my buffs and consumables during a farm")
    -- The addon of the prices: each one missing, then the longest line, and its name under a farm
    for _, one in ipairs(ns.Sources.list) do MurgoldDB.prices = one.key; local all = C.addons; C.addons = {}; ns.Window.draw(); see("settings, no " .. one.name); C.addons = all end
    local last = select(3, C.find("Profiteer", 1, MurgoldWindow)).parent; local card, button = C.box(last.parent), C.box(last); assert(button[1] + button[3] + 14 <= card[1] + card[3], tag .. "the choices of the prices are wider than their card")
    do local view = C.box(select(3, C.find(L("Note my buffs and consumables during a farm"))).parent.parent.parent.parent); local whole = C.box(MurgoldWindow); assert(view[2] + view[4] <= whole[2] + whole[4] - 36, tag .. "the cards that scroll go under the bottom line") end
    AucAdvanced, C.addons["Auc-Advanced"] = { GetModule = function() return { GetPrice = function() return nil, nil, nil, nil, 5000 end } end }, true; C.press("Auctioneer"); see("settings, Auctioneer"); MurgoldDB.runs[8].source = "auctioneer"; ns.State.farm(MurgoldDB.runs[8]); see("farm, Auctioneer")
    C.wait(5); SlashCmdList.MURGOLD("rec"); local own = ns.Recorder.current(); own.source = "auctioneer"; ns.State.farm(own); see("farm in progress, Auctioneer"); C.wait(5); SlashCmdList.MURGOLD("rec"); AucAdvanced, C.addons["Auc-Advanced"], MurgoldDB.prices, MurgoldDB.runs[8].source = nil, nil, nil, nil

    -- In progress: the bar, each offer, the graph
    press("All farms"); C.wait(5); SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); C.wait(3600); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 1234567); MurgoldDB.graph = true; C.wait(1); C.wait(1); see("farm in progress"); press("Disenchanting"); see("compare, in progress"); press("Summary"); C.escape()
    for i, offer in ipairs({ "Ton farm est toujours en cours.\nLe continuer ou l'arrêter ?", "Tu es sorti du donjon.\nArrêter le farm ?", "Ce farm est celui d'un autre endroit.\nL'arrêter, ou le garder en pause ?", "Un farm est en pause.\nL'arrêter et enregistrer ce donjon ?", "Un farm est en cours.\nL'arrêter et enregistrer ce donjon ?", "|cffffd100Ukorz|r, le boss final, est mort.\nRamasse ton butin. Plus rien à tuer ? Clique Stop farm.", "|cffffd100Le boss|r est mort.\nSi c'était le dernier boss, ramasse ton butin, puis clique Stop farm." }) do
        run.offer = offer; C.wait(1); see("offer " .. i)
    end
    C.wait(1); SlashCmdList.MURGOLD("pause"); C.wait(1); assert(C.find(L("Paused"))); see("bar, paused"); ns.open("all"); ns.State.farm(run); see("farm paused"); C.escape(); C.wait(1); SlashCmdList.MURGOLD("pause"); C.wait(1); assert(not run.paused)
    run.offer, run.repair = nil, 123456; C.wait(1); MurgoldDB.graph = nil; C.wait(1); see("bar"); MurgoldDB.barSession = true; C.wait(1); assert(C.find("Session")); see("bar, session"); MurgoldDB.graph = true; C.wait(1); assert(C.find(L("Gold per hour of each farm"))); see("graph, session"); MurgoldDB.graph, MurgoldDB.barSession = nil, nil; C.press("Stop"); C.wait(1); see("result"); MurgoldResult:Hide(); small(tag .. "small bar", 9999999)
    for i = 21, 23 do MurgoldDB.runs[#MurgoldDB.runs + 1] = farm(i, "Tanaris", "world", 20 - i, 3600, { items = {}, ev = { 1, 1, 0, 60000 } }) end
    for _, copper in ipairs({ 50000, 60000, 70000 }) do C.wait(5); SlashCmdList.MURGOLD("rec"); run = ns.Recorder.current(); C.wait(3600); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, copper); C.wait(1); C.press("Stop"); C.wait(1); see("result " .. copper); MurgoldResult:Hide() end
    C.wait(5); SlashCmdList.MURGOLD("rec"); run = ns.Recorder.current(); C.wait(60); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); C.press("Stop"); C.wait(1); see("short result"); MurgoldResult:Hide()
    for _, count in ipairs({ 3, 5, -3, -5 }) do -- a farm in a dungeon, with few or none left this hour; below 0: as a guess
        C.wait(5); SlashCmdList.MURGOLD("rec"); run = ns.Recorder.current(); run.kind = "dungeon"; C.wait(60); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); T.entered(math.abs(count), 60, count < 0 or nil); C.press("Stop"); C.wait(1)
        assert(C.find(math.abs(count) == 5 and L("Next dungeon in ~%1 min", 60) or L("Dungeons left this hour"), 1, MurgoldResult)); see("result, entered " .. count); MurgoldResult:Hide()
    end
    T.entered(0)
    world.kind, world.name, world.id = "party", "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(2); assert(C.find(L("No thanks"))); see("entry"); C.wait(1); press("No thanks"); world.kind = "none"
    -- In the chat: a farm that goes on after a login, the session, and the end of the farm
    C.wait(5); SlashCmdList.MURGOLD("rec"); run = ns.Recorder.current(); C.wait(60); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 500); T.load(true); ns = T.ns(); C.wait(5); SlashCmdList.MURGOLD("gold"); C.wait(5); SlashCmdList.MURGOLD("rec")
    for i = said + 1, #T.chat do dots(tag .. "chat", T.chat[i]) end
    -- Nothing yet
    MurgoldDB.runs, MurgoldDB.sessions, MurgoldDB.npc = {}, {}, {}; T.load(true); ns = T.ns(); SlashCmdList.MURGOLD("")
    for _, page in ipairs({ "ses", "all", "places", "world", "mobs" }) do ns.State.set("page", page); see("empty " .. page) end
    assert(not C.reported[1], C.reported[1])
end
-- The most gold that a character can own, in all that shows an amount: the own gold, each reason, farms, sales and items.
-- The game counts in doubles. Here a whole number wraps at 2^31 copper, 214748g: the large ones stay fractions.
local function doubles()
    for _, name in ipairs({ "floor", "ceil" }) do
        local whole = math[name]
        math[name] = function(n) n = whole(n); return math.abs(n) > 2 ^ 24 and n + 0.0 or n end
    end
end
local function rich(language, theme)
    local MOST = 9999999999 -- 999999g 99s 99c
    local tag = language .. " " .. (theme or "modern") .. " "
    local function see(where, frame)
        assert(C.find(".*999999g 99s.*"), tag .. where .. ": without the amount")
        look(tag .. where, frame); hover(tag .. where, frame)
    end
    begin(language, theme)
    local function press(text) C.press(L(text)) end
    local plot, new, steps = nil, ns.Plot.new, ns.Plot.steps -- plot: the last one
    function ns.Plot.new(...) plot = new(...); return plot end
    function ns.Plot.steps(p, points, ...) -- no line leaves its graph, and the amounts of the axis leave it most of the room
        assert(p.right - p.left > p.size.width * .75, tag .. "a graph without room")
        for i = 2, #points, 2 do local y = p.y(points[i]); assert(y > p.top - 1 and y < p.bottom + 1, tag .. "a line out of its graph") end
        return steps(p, points, ...)
    end
    local function all(...) local list = {}; for _, reason in ipairs({ ... }) do list[reason] = MOST end return list end
    local came, went = all("quest", "loot", "merchant", "auction", "mail", "trade", "other"), all("merchant", "auction", "repair", "mail", "trainer", "flight", "trade", "other")
    MurgoldDB.npc = { [8127] = "Antu'sul", [7272] = "Zombie" }
    local items = { { link = T.link(10, "Bâton", "1eff00"), vendor = MOST, ah = MOST, age = 1 }, { link = T.link(11, "Dent"), vendor = 12345, ah = MOST, age = 1 } }
    for i = 1, 6 do
        MurgoldDB.runs[i] = farm(i, i < 4 and "Zul'Farrak" or "Tanaris", i < 4 and "dungeon" or "world", 90 - i * 9, 3600, { who = ME, level = 58, repair = MOST, items = items,
            boss = i < 4 and { boss(300, 595, "Theka"), boss(3400, 600, "Chief Ukorz Sandscalp") } or {}, ev = i % 3 == 0 and { 60, 1, 0, MOST } or i % 3 == 1 and { 60, 1, 1, 1 } or { 60, 1, 0, MOST / 2, 90, 1, 2, 1 } })
    end
    local function set(of, one)
        of.from, of.to, of.gold, of.days = one[1], one[2], { 60, one[2] - one[1] }, { [tonumber(date("%Y%m%d", of.start))] = { earned = one[3], spent = one[4] } }
        return of
    end
    SlashCmdList.MURGOLD("")
    -- All of it gained, all of it lost, and each reason at the most
    for i, one in ipairs({ { 0, MOST, { auction = MOST }, {} }, { MOST, 0, {}, { auction = MOST } }, { MOST, MOST, came, went }, { MOST - 9999, MOST, { auction = MOST }, { auction = MOST - 9999 } } }) do -- last: a result of +99s 99c, so the copper of the amounts shows
        local me, old = ns.Purse.current(), {}
        for n = 1, 4 do old[n] = set(session(n, n == 3 and "Player-2" or "Player-1", n == 3 and "Thrall" or ME, 100 - n * 20, 0, 0), one) end
        old[4].days, old[4].to = {}, old[4].from -- without gold: its page has the sessions before it
        MurgoldDB.sessions, MurgoldDB.sales = old, {}
        for n, name in ipairs({ "Bâton", "Runes" }) do MurgoldDB.sales[n] = { item = name, count = n * n, price = MOST, cut = 0, deposit = 0, got = MOST, time = old[2].start + 60 } end
        set(me, one); ns.Purse.booked = ns.Purse.booked + 1; ns.Run.changed({})
        press("My gold"); for _, index in ipairs({ 1, 4 }) do local span = ns.History.PERIODS[index]; T.period(span[2]); see("gold " .. i .. " " .. span[1]) end
        press("Earned and spent"); see("bars " .. i); press("Gold over time")
        press("Sessions"); see("sessions " .. i); for n, of in ipairs({ me, old[1], old[2], old[4] }) do ns.State.set("ses", of); see("session " .. i .. "." .. n); assert(i < 4 or n > 1 or C.find(".*999999g 99s 99" .. L("c") .. ".*"), tag .. "no copper") end
        -- These pages add the sessions up: one of them has it all
        set(me, { one[2], one[2], {}, {} }); for _, n in ipairs({ 1, 3, 4 }) do set(old[n], { n == 1 and one[1] or one[2], n == 1 and one[1] or one[2], {}, {} }) end; ns.Purse.booked = ns.Purse.booked + 1; ns.Run.changed({})
        T.another(); ns.State.set("ses", old[2]); ns.State.set("sesTab", "days"); see("days " .. i)
        for _, graph in ipairs({ "gold", "bars" }) do ns.State.grow(graph); see("large " .. graph .. " " .. i); ns.State.grow(); C.wait(1) end
        ns.State.set("sesTab", "one"); MurgoldDB.open["Player-8"] = nil; old[5] = set(session(5, "Player-8", "Baine", 90, 0, 0), { 0, 0, {}, {} }); press("All characters"); assert((C.find(L("%1 without gold", "%d+")))); see("all characters " .. i); old[5] = nil; C.wait(1)
        for _, graph in ipairs({ "gold", "bars" }) do ns.State.grow(graph); see("large " .. graph .. ", all characters " .. i); ns.State.grow(); C.wait(1) end
        press("Back to the session"); C.wait(1); assert(not ns.State.all)
    end
    press("All farms"); see("farms"); press("By place"); see("farms, by place"); press("By date")
    for i, run in ipairs(MurgoldDB.runs) do ns.State.farm(run); for _, tab in ipairs({ "sum", "loot" }) do ns.State.set("tab", tab); see(tab .. " " .. i) end end
    for _, i in ipairs({ 2, 3, 6 }) do ns.State.farm(MurgoldDB.runs[i]); ns.State.grow(); see("large farm " .. i) -- 3: coin only, so both lines end together under the name of the last boss
        for _, one in ipairs(MurgoldDB.runs[i].boss) do
            local there; C.each(function(w) if w.kind == "Texture" and w.w == 1 and (w.h or 0) > 300 and math.abs(C.box(w)[1] - C.box(w.parent)[1] - plot.x(one.t)) < .01 then there = true end end)
            assert(there, tag .. "the mark of a boss is not at its time")
        end
        ns.State.grow(); C.wait(1)
    end
    for _, copper in ipairs({ 1234567, 9999999, 99999999, 999999999, 8888888888, MOST }) do -- the gear: each kind the best one, and ranges on both sides
        copper = copper + 0.0
        local function part(n) return math.floor(copper * n / 10) end
        for _, de in ipairs({ { 30, 1, 901, copper, 30, 1, 902, part(9), 20, 1, 903, part(5), 20, 1, 904, part(3) }, {} }) do -- {}: nobody knows its chances
            local gear, taken = {}, {}
            for i, one in ipairs({ { vendor = copper, ah = copper }, { vendor = copper }, { vendor = 12345, ah = part(5) }, { vendor = part(4), ah = part(5) }, { vendor = 12, ah = 99 } }) do
                one.link, one.de, gear[i] = T.link(30 + i, i < 3 and LONG or "Schulterstücke des Abtrünnigen", "0070dd"), de, one
                for _, v in ipairs({ 60 * i, 1, i, 1 }) do taken[#taken + 1] = v end
            end
            MurgoldDB.runs[7] = farm(7, "Uldaman", "dungeon", 1, 3600, { who = ME, items = gear, ev = taken, enchanter = true }); ns.Run.changed({}); ns.State.farm(MurgoldDB.runs[7]); ns.State.set("tab", "compare")
            local gold = ("%d"):format(math.floor(copper * .95 / 10000))
            assert(C.find(gold .. "g.*", 1, MurgoldWindow), gold); look(tag .. "compare " .. copper); press("See the chances"); assert(C.find(gold .. "g %d%ds", 1, MurgoldWindow), gold); look(tag .. "chances " .. copper); press("Back"); C.wait(1); ns.State.set("tab", "sum")
        end
    end
    -- Some hundred gold: the cells give way before the silver goes, or two sales would look the same
    MurgoldDB.runs[7] = farm(7, "Uldaman", "dungeon", 1, 3600, { who = ME, enchanter = true, ev = { 60, 1, 1, 1 }, items = { { link = T.link(31, "Heaume", "0070dd"), vendor = 3001000, ah = 3167000, de = { 50, 1, 901, 2105300, 50, 1, 902, 4505300 } } } })
    ns.Run.changed({}); ns.State.farm(MurgoldDB.runs[7]); ns.State.set("tab", "compare"); assert(C.find("~200g %d%ds .*g %d%ds", 1, MurgoldWindow), tag .. "no silver"); look(tag .. "compare, silver"); ns.State.set("tab", "sum")
    -- Without the name of a boss over them, the last amounts of the large graph are at the end of their lines
    MurgoldDB.runs[7] = farm(7, "Tanaris", "world", 1, 3600, { who = ME, ev = { 60, 1, 0, 12000 } }); ns.Run.changed({}); ns.State.farm(MurgoldDB.runs[7]); ns.State.grow()
    for i, name in ipairs({ "AH", "Vendor" }) do
        local there; C.each(function(w) if w.kind == "FontString" and w.text == L(name) then local b, f = C.box(w), C.box(w.parent); there = there or math.abs(b[2] + b[4] / 2 - f[2] - plot.y(12000) + 9 + (2 - i) * 34) < .01 end end)
        assert(there, tag .. name .. " is not at the end of its line")
    end
    ns.State.grow(); C.wait(1)
    MurgoldDB.runs[7] = nil; ns.Run.changed({}); ns.State.farm(MurgoldDB.runs[1])
    press("Dungeons"); see("dungeons"); press("Farm by farm"); see("farm by farm"); press("Enemies"); see("enemies"); C.escape()
    SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); C.wait(3600); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, MOST); MurgoldDB.graph = true; C.wait(1); see("bar"); MurgoldDB.barSession = true; C.wait(1); assert(C.find("Session")); see("bar, session"); MurgoldDB.barSession = nil
    run.repair = MOST; C.press("Stop"); C.wait(1); see("result"); MurgoldResult:Hide(); small(tag .. "small bar", MOST); assert(not C.reported[1], C.reported[1])
    for used in pairs(C.fonts) do -- a size that was not drawn at login may stay blank in the client
        local file, size = used:match("^(.*) (%d+)$"); local known = not ns.Skin.art.fonts[file]
        for _, one in ipairs(ns.Skin.art.fonts[file] or {}) do known = known or one == tonumber(size) end
        assert(known, tag .. used .. " is not drawn at login")
    end
end
-- One spec for each language and look: they are the slowest, so they run side by side.
-- most: only the largest amounts.
return function(language, theme, most)
    if most then doubles(); rich(language, theme)
    else
        tour(language, theme)
        for _, english in ipairs(PARTS) do assert(banded[english], "never seen: " .. english) end
    end
    table.sort(wrong); if wrong[1] then error(#wrong .. " texts without room\n" .. table.concat(wrong, "\n"), 0) end
end

-- A farm can always be stopped, and the next one started: whatever the game hides or refuses, at any moment. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world = T.C, T.same, T.has, T.world
local ns
local SECRET = {}
C.hidden[SECRET] = true

local function fresh() world.kind, world.zone, world.name, world.id, world.dead, world.group, world.me, MurgoldDB = "none", "Tanaris", "Kalimdor", 1, nil, nil, "Player-1", nil; T.load(true); ns = T.ns(); C.wait(5) end
local function loot() local run = ns.Recorder.current(); run.items[1] = { link = T.link(10, "Bâton"), vendor = 1000, ah = 5000 }; ns.Run.add(run, 1, ns.Run.source(run, 8127), 1, 1) end
local WAYS = {
    macro = function() SlashCmdList.MURGOLD("rec") end,
    bar = function() C.press("Stop") end,
    window = function() ns.open(); C.click(C.find("Stop farm", 1, MurgoldWindow)) end, -- over the question of the bar
    minimap = function() C.shift = true; MurgoldMinimapButton.scripts.OnClick(); C.shift = nil end,
}
-- Stops in this way while the client is as set up; an error may be reported, but the farm must be over, and kept.
local function stops(why, way, setup, undo)
    fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(5)
    setup()
    pcall(C.wait, 3)
    pcall(WAYS[way])
    undo()
    same(ns.Recorder.current(), nil, why .. ", " .. way); same(next(MurgoldDB.active), nil, why); same(#MurgoldDB.runs, 1, why .. ": kept")
    local events = #MurgoldDB.runs[1].ev; C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); same(#MurgoldDB.runs[1].ev, events, why .. ": it receives nothing more")
    C.wait(5); assert(not has("Stop.*"), why .. ": the bar is gone"); if MurgoldWindow then MurgoldWindow:Hide() end
    SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current(), why .. ": the next one starts"); C.wait(5); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil)
end

-- Every moment: a loading screen, a fight, a group that starts, a ghost, another map
local moments = {
    ["loading screen"] = function() world.kind, world.name, world.id = "party", "Zul'Farrak", 209; C.fire("PLAYER_ENTERING_WORLD", false, false) end,
    ["group starts"] = function() world.group = 5; C.fire("GROUP_ROSTER_UPDATE") end,
    ["raid, dead"] = function() world.group, world.dead, world.kind = 20, true, "raid"; C.fire("GROUP_ROSTER_UPDATE"); C.fire("PLAYER_ENTERING_WORLD", false, false) end,
    ["boss dies"] = function() world.kind, world.id = "party", 209; C.fire("ENCOUNTER_END", 600, "Ukorz", 1, 5, 1); C.fire("BOSS_KILL", 600, "Ukorz") end,
    ["everything about the boss is hidden"] = function() C.fire("ENCOUNTER_END", SECRET, SECRET, SECRET, SECRET, SECRET); C.fire("BOSS_KILL", SECRET, SECRET) end,
    ["Auctionator turned off"] = function() Auctionator = nil end,
}
for why, setup in pairs(moments) do for way in pairs(WAYS) do stops(why, way, setup, function() Auctionator = T.shop end) end end

-- Every call to the game that hides its answer, or fails
local CALLS = { "GetMoney", "IsInGroup", "UnitGUID", "GetUnitName", "UnitIsDeadOrGhost", "UnitOnTaxi", "GetNumGroupMembers", "IsInInstance", "GetInstanceInfo", "GetRealZoneText", "GetInventoryItemLink", "GetInventoryItemDurability", "GetRepairAllCost", "InRepairMode" }
local INSIDE = { { C_Map, "GetBestMapForUnit" }, { C_Map, "GetPlayerMapPosition" }, { C_Item, "GetItemInfo" }, { C_Item, "RequestLoadItemDataByID" }, { C_TooltipInfo, "GetHyperlink" }, { C_SpellBook, "IsSpellKnown" } }
for _, name in ipairs(CALLS) do INSIDE[#INSIDE + 1] = { _G, name } end
for _, call in ipairs(INSIDE) do
    local home, name = call[1], call[2]
    local real = home[name]
    local function undo() home[name] = real end
    stops(name .. " hidden", "macro", function() home[name] = function() return SECRET, SECRET, SECRET, SECRET, SECRET, SECRET, SECRET, SECRET end end, undo)
    C.expects = true; stops(name .. " fails", "bar", function() home[name] = function() error("refused by the game") end end, undo); C.expects = nil
end
local api = { API = { v1 = { GetAuctionPriceByItemLink = function() error("broken") end, GetAuctionAgeByItemLink = function() error("broken") end } } }
stops("Auctionator broken", "bar", function() Auctionator = api end, function() Auctionator = T.shop end)

-- The character is hidden after a login in a dungeon: its farm comes back by itself, and can be stopped
fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(5); C.fire("PLAYER_LOGOUT"); world.me = SECRET
T.load(true); ns = T.ns(); C.wait(3); assert(not ns.Recorder.current() and not has("Stop.*"))
world.me = "Player-1"; C.wait(3); assert(ns.Recorder.current() and has("Stop"), "without another loading screen"); assert(has("Ton farm est toujours en cours.\nLe continuer ou l'arrêter %?"))
C.wait(1); C.press("Continuer"); C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); assert(not has("Ton farm est.*"), "asked once")
C.wait(5); C.press("Stop"); same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, 1); local events = #MurgoldDB.runs[1].ev; C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); same(#MurgoldDB.runs[1].ev, events, "a farm that is over receives nothing"); C.wait(6); same(ns.Recorder.current(), nil)

-- The character is hidden after a /reload: it is still the same one, so its farm goes on at once and can be stopped
fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(5); C.fire("PLAYER_LOGOUT"); same(MurgoldDB.last, "Player-1"); world.me = SECRET
T.load(false); ns = T.ns(); C.wait(1); assert(ns.Recorder.current() and has("Stop"), "/reload"); C.wait(1); C.press("Stop"); same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, 1); same(next(MurgoldDB.active), nil)
-- A login may be another character: not its farm
world.me = "Player-1"; fresh(); SlashCmdList.MURGOLD("rec"); C.wait(5); C.fire("PLAYER_LOGOUT"); world.me = SECRET; T.load(true); ns = T.ns(); C.wait(3); same(ns.Recorder.current(), nil); world.me = "Player-1"

-- A page that fails to make its lines: the window opened again during a farm still shows Stop farm, and it stops
for _, one in ipairs({ { "places", "Dungeons", "get" }, { "mobs", "Enemies", "list" } }) do
    fresh(); ns.open(one[1]); C.escape(); SlashCmdList.MURGOLD("rec"); C.wait(3); ns.State.page, ns.State.mob = one[1], nil
    local home, was = ns[one[2]], ns[one[2]][one[3]]; home[one[3]] = function() error("broken") end
    C.expects = true; pcall(SlashCmdList.MURGOLD, ""); assert(has("Stop farm", MurgoldWindow), one[1]); pcall(C.press, "Stop farm"); same(ns.Recorder.current(), nil, one[1]); home[one[3]] = was; C.expects = nil
end

-- The look of the bar fails, or a text of it: Stop farm is there, for this farm and for the next one
-- late: it fails only when it paints, after it was made
local function broken() error("broken") end
local function text(words) local at; C.each(function(w) if w.kind == "FontString" and w.text == words then at = at or w end end); return at end
for _, one in ipairs({ { "art", "panel" }, { "art", "mark" }, { "art", "main" }, { "art", "main", "late" }, { "art", "second" }, { "art", "square" }, { "art", "square", "late" }, { "Text", "clock" } }) do for _, theme in ipairs({ "forever", "modern" }) do
    fresh(); MurgoldDB.theme, MurgoldDB.graph = theme, true; ns.Skin.use(theme); local reported = #C.reported; local home = one[2] == "mark" and ns.Skin or one[1] == "art" and ns.Skin.art or ns[one[1]]; local was = home[one[2]]; home[one[2]] = one[3] and function() return broken end or broken
    for farm = 1, 2 do
        C.expects = true; SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current()); pcall(C.wait, 1); pcall(C.wait, 2); local why = table.concat(one, " ") .. ", " .. theme .. ", farm " .. farm; C.expects = nil
        assert(has("Stop"), why); loot()
        if one[1] == "art" then -- nothing else goes either: the graph, the offer, the gold per hour, and no new frame at each look
            C.wait(3); assert(has("Or au cours du farm") and has("Farm %d+") and has(".* / h"), why); ns.Recorder.current().offer = "Arrêter ?"; C.wait(1); assert(has("Arrêter ?") and has("Continuer"), why)
            assert(#C.reported > reported, why .. ": the game is told")
            if one[2] == "main" then same(table.concat(text("Stop").tint, " ", 1, 3), table.concat(ns.Skin.color.text, " ", 1, 3), why .. ": the caption can be read on the bar") end
            C.expects = true; local made = C.made; C.wait(3); same(C.made, made, why); ns.open(); C.press("Continuer"); assert(has("Stop farm", MurgoldWindow), why .. ", window"); MurgoldWindow:Hide(); C.expects = nil
        end
        C.expects = true; pcall(C.press, "Stop"); same(ns.Recorder.current(), nil, why); pcall(C.wait, 3); assert(not has("Stop.*"), why .. ": gone"); C.expects = nil
    end
    same(#MurgoldDB.runs, 2); home[one[2]] = was
end end

-- A part of the look of the window fails while it is made: opened again it has its place, its Stop farm, and Escape closes it
for _, theme in ipairs({ "forever", "modern" }) do for _, name in ipairs({ "plate", "entry", "divider", "window", "close", "card", "tab" }) do
    fresh(); MurgoldDB.theme = theme; ns.Skin.use(theme); SlashCmdList.MURGOLD("rec"); C.wait(3); local was = ns.Skin.art[name]; ns.Skin.art[name] = broken
    C.expects = true; pcall(ns.open); pcall(ns.open); ns.Skin.art[name] = was; local why = name .. ", " .. theme; C.expects = nil
    assert(has("Stop farm", MurgoldWindow), why); local box = C.box(MurgoldWindow); assert(box[1] > 0 and box[2] > 0, why .. ": in the middle of the screen"); assert(C.escape() and not MurgoldWindow:IsShown(), why .. ": Escape")
    C.expects = true; C.wait(1); pcall(ns.open); local _, _, words = C.find("Stop farm", 1, MurgoldWindow); pcall(words.parent.scripts.OnClick, words.parent); same(ns.Recorder.current(), nil, why); MurgoldWindow:Hide(); C.expects = nil
end end

-- An entry of the menu fails only when it is painted, or its text: Stop farm is there all the same
for _, theme in ipairs({ "forever", "modern" }) do for _, part in ipairs({ "paint", "text" }) do
    fresh(); MurgoldDB.theme = theme; ns.Skin.use(theme); local entry, dress, bad = ns.Skin.art.entry, ns.Skin.dress, false; local why = part .. ", " .. theme
    ns.Skin.art.entry = function(...) local paint = entry(...); return function(...) if bad and part == "paint" then broken() end if paint then paint(...) end end end
    ns.Skin.dress = function(text, size, name) if bad and part == "text" and name:find("^nav") then broken() end return dress(text, size, name) end
    C.expects = true; ns.open(); assert(has("Start farm", MurgoldWindow)); bad = true; SlashCmdList.MURGOLD("rec"); local fine = pcall(ns.open); assert(has("Stop farm", MurgoldWindow) and not has("Start farm", MurgoldWindow), why); assert(fine or part == "text", why .. ": the pages are drawn too"); C.expects = nil
    C.expects = true; pcall(C.wait, 1); pcall(C.press, "Stop farm"); same(ns.Recorder.current(), nil, why); ns.Skin.art.entry, ns.Skin.dress = entry, dress; MurgoldWindow:Hide(); C.expects = nil
end end

-- A saved place that the game refuses: the bar and the window come at their first place, and it is forgotten
for _, bad in ipairs({ { "NOWHERE", "TOP", 0, 0 }, {}, 7 }) do
    fresh(); MurgoldDB.bar, MurgoldDB.window = bad, bad; local make = CreateFrame
    CreateFrame = function(...)
        local w = make(...); local put = w.SetPoint
        w.SetPoint = function(self, point, ...) if point == "NOWHERE" or point == nil then error("refused by the game") end return put(self, point, ...) end
        return w
    end
    T.load(true); ns = T.ns(); SlashCmdList.MURGOLD("rec"); C.wait(3); assert(has("Stop")); same(MurgoldDB.bar, nil); local at = text("Stop").parent.parent.points.TOPLEFT.rel.points.TOP; same(at.x .. " " .. at.y, "0 -14", "its first place"); ns.open(); assert(MurgoldWindow:IsShown()); same(MurgoldDB.window, nil); MurgoldWindow:Hide(); C.press("Stop"); same(ns.Recorder.current(), nil); CreateFrame = make
end

-- The delete question goes away even when the list fails behind it: Stop farm is free again
do
    fresh(); MurgoldDB.runs = { T.farm(1, "Tanaris", "world", 9, 3600) }; SlashCmdList.MURGOLD("rec"); C.wait(3); ns.open("all"); ns.State.set("run", MurgoldDB.runs[1]); ns.State.set("ask", true); assert(has("Annuler"))
    C.expects = true; local home = ns.List.draw; ns.List.draw = function() error("broken") end; pcall(C.press, "Annuler"); assert(not has("Annuler")); pcall(C.press, "Stop"); same(ns.Recorder.current(), nil); ns.List.draw = home; C.expects = nil
end

-- Hidden at a login without a farm: the one started later is new, so no loading screen asks about it
fresh(); C.fire("PLAYER_LOGOUT"); world.me = SECRET; T.load(true); ns = T.ns(); C.wait(3); world.me = "Player-1"; SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current())
C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); assert(not has("Ton farm est.*"), "a new farm"); C.press("Stop"); same(ns.Recorder.current(), nil)

-- Started while the zone has no name, and no event when it has one
fresh(); world.zone = ""; SlashCmdList.MURGOLD("rec"); C.wait(3); same(ns.Recorder.current().place, ""); world.zone = "Durotar"; C.wait(3); same(ns.Recorder.current().place, "Durotar"); assert(has("Durotar")); world.zone = "Tanaris"; C.wait(3); same(ns.Recorder.current().place, "Durotar", "then only an event moves it"); C.press("Stop")
-- Its first loot came before the name: the farm takes the name all the same, and keeps it. The time stays on the last known map meanwhile
fresh(); world.zone = ""; SlashCmdList.MURGOLD("rec"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); local map = C_Map.GetBestMapForUnit; C_Map.GetBestMapForUnit = function() end; for _ = 1, 10 do C.wait(3) end; same(next(ns.Recorder.current().zones), 1446); assert(ns.Recorder.current().zones[1446] >= 27, "hidden map"); C_Map.GetBestMapForUnit = map
ns.open("all"); local version = ns.Run.version; world.zone = "Durotar"; C.wait(3); same(ns.Recorder.current().place, "Durotar"); assert(ns.Run.version > version, "the lists are told"); assert(has("Durotar", MurgoldWindow)); world.zone = "Tanaris"; C.fire("ZONE_CHANGED_NEW_AREA"); C.wait(3); same(ns.Recorder.current().place, "Durotar"); C.press("Stop"); same(MurgoldDB.runs[1].place, "Durotar"); MurgoldWindow:Hide()
-- Loot in a dungeon that never told its name: the zone outside is not its place
fresh(); world.kind, world.name = "party", ""; SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current().place, ""); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); world.kind, world.name = "none", "Kalimdor"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(6); same(ns.Recorder.current().kind, "dungeon"); same(ns.Recorder.current().place, ""); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil)
-- The new name shows in an open window at its next look
fresh(); world.zone = "Durotar"; SlashCmdList.MURGOLD("rec"); C.wait(9); ns.open("all"); while GetTime() % 10 < 2 or GetTime() % 10 > 3 do C.wait(.5) end; assert(has("Durotar", MurgoldWindow)); world.zone = "Tanaris"; C.fire("ZONE_CHANGED_NEW_AREA"); local late = 0; while not has("Tanaris", MurgoldWindow) and late < 20 do C.wait(.5); late = late + .5 end; assert(late <= 4, late); SlashCmdList.MURGOLD("rec"); MurgoldWindow:Hide()
-- Nor is another dungeon
fresh(); world.kind, world.name, world.id = "party", "", 36; SlashCmdList.MURGOLD("rec"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); world.name, world.id = "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(6); assert(ns.Recorder.current().place == "" and ns.Recorder.current().instance == 36); SlashCmdList.MURGOLD("rec"); world.kind, world.name, world.id = "none", "Kalimdor", 1
-- The client loads two items after Stop, and the first one raises an error: the second gets its price all the same
do
    fresh(); SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); run.items = { { link = T.link(1, "Dent") }, { link = T.link(2, "Robe") } }; ns.Run.add(run, 1, ns.Run.source(run, 8127), 1, 1); ns.Run.add(run, 1, ns.Run.source(run, 8127), 2, 1)
    local read, late = ns.Prices.read, nil; ns.Prices.read = function(item) if late == false then return false end; if item == run.items[1] then error("no tooltip") end; item.vendor = 7; return true end
    C.expects = true; late = false; C.wait(2); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil); late = true; C.wait(6); ns.Prices.read = read; same(run.items[2].vendor, 7); same(ns.Run.totals(run).vendor, 7); C.reported = {}; C.expects = nil
end
-- A dungeon whose name and number the game had hidden at Start keeps its name after the first loot: the next dungeon may be another one
for _, name in ipairs({ "", SECRET }) do
    fresh(); world.kind, world.name, world.id = "party", name, SECRET; SlashCmdList.MURGOLD("rec"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); local run = ns.Recorder.current(); local place = run.place
    world.kind, world.name, world.id = "none", "Kalimdor", 1; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(6); world.kind, world.name, world.id = "party", "Uldaman", 70; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(6)
    assert(ns.Recorder.current() == run and run.place ~= "Uldaman" and run.instance == nil, run.place); C.wait(2); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil); world.kind, world.name, world.id = "none", "Kalimdor", 1
end
-- The gold cannot be read at Stop: it goes to its end all the same
do
    C.expects = true; fresh(); SlashCmdList.MURGOLD("rec"); C.wait(1); loot(); C.wait(3); local read = GetMoney; GetMoney = function() error("no gold") end; T.chat[#T.chat + 1] = "before"; SlashCmdList.MURGOLD("rec"); GetMoney = read; C.expects = nil
    same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, 1); assert(ns.Recorder.done == MurgoldDB.runs[1], "the result shows"); C.reported = {}
end
-- A farm that was hidden at login and that Start farm finds: said once, not asked at a later loading screen
fresh(); SlashCmdList.MURGOLD("rec"); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.wait(2); C.fire("PLAYER_LOGOUT"); world.me = SECRET; T.load(true); ns = T.ns(); C.wait(3); world.me = "Player-1"; SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current())
C.wait(9); C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(3); assert(not has("Ton farm est.*"), "asked late"); C.press("Stop")

print("ok")

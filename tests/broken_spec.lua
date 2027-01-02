-- What another addon, or one broken part of the window, may do to the rest. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has = T.C, T.same, T.has
local ns
local function fresh() MurgoldDB = nil; T.load(true); ns = T.ns(); C.wait(5) end

-- The chat raises an error: each session is still kept once, and a farm starts and stops
fresh(); T.change(1000); C.wait(100); C.fire("PLAYER_LOGOUT"); C.wait(3600)
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function() error("chat") end; C.reported = {}
C.expects = true; T.load(true); ns = T.ns(); C.wait(5); assert(#C.reported > 0, "the game is told"); C.expects = nil
for _ = 1, 3 do C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(5) end
T.change(500); SlashCmdList.MURGOLD("rec"); C.wait(2); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.wait(2); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil); same(#MurgoldDB.runs, 1); C.fire("PLAYER_LOGOUT")
DEFAULT_CHAT_FRAME.AddMessage = add; C.reported = {}
same(#MurgoldDB.sessions, 1, "yesterday, once"); local today = ns.Purse.totals(MurgoldDB.open["Player-1"]); same(ns.Purse.sum(today), 500, "today")

-- An unknown reason in the save has a name
same(ns.Purse.rows({ later = 5 }, 1)[1].name, "Autre")

-- The gold of the character cannot be read at login: asked again, without waiting for a change
MurgoldDB = nil; local read = GetMoney; GetMoney = function() end; T.load(true); ns = T.ns(); GetMoney = read; C.wait(6); same(ns.Purse.current().from, GetMoney())

-- A /reload without Auctionator: the farm in progress has no price of before, as at Stop
fresh(); SlashCmdList.MURGOLD("rec"); C.wait(2); local run = ns.Recorder.current(); run.items[1] = { link = T.link(10, "Dague"), vendor = 1000, ah = 100000 }; ns.Run.add(run, 1, ns.Run.source(run, 7272), 1, 1); C.wait(2); assert(has("9g 50s"), "with it")
C.fire("PLAYER_LOGOUT"); T.load(false); ns = T.ns(); C.wait(3); same(ns.Run.totals(ns.Recorder.current()).ah, 95000, "with Auctionator it stays")
C.fire("PLAYER_LOGOUT"); local kept = Auctionator; Auctionator = nil; T.load(false); ns = T.ns(); C.wait(3); assert(not has("9g 50s") and has("10s"), "the bar"); same(ns.Run.totals(ns.Recorder.current()).ah, 1000); Auctionator = kept
C.fire("PLAYER_LOGOUT"); local api = Auctionator.API; Auctionator.API = { v1 = { GetAuctionPriceByItemLink = function() return 80000 end, GetAuctionAgeByItemLink = function() return 1 end } }; local info, item = C_Item.GetItemInfo, nil; C_Item.GetItemInfo = function() if item then return "Dague", "", 2, 1, 1, "", "", 1, "", 1, 1000, 2, 0, 0 end end
C.expects = true; T.load(false); ns = T.ns(); C.wait(3); assert(ns.Recorder.current()); item = true; C.wait(5); same(ns.Run.totals(ns.Recorder.current()).ah, 76000, "with Auctionator again its prices are back"); C.fire("PLAYER_LOGOUT"); Auctionator.API.v1.GetAuctionPriceByItemLink = function() return 10 end; T.load(false); ns = T.ns(); C.wait(3); same(ns.Run.totals(ns.Recorder.current()).ah, 76000, "a price it has stays until Stop"); C.fire("PLAYER_LOGOUT"); ns.Recorder.current().items[1].ah = nil; C_Item.GetItemInfo = function() error("client") end; C.reported = {}; T.load(false); ns = T.ns(); C.wait(3); assert(#C.reported > 0 and has("Tanaris"), "an error there: the farm goes on"); C_Item.GetItemInfo, Auctionator.API = info, api; C.press("Stop"); same(ns.Recorder.current(), nil); C.reported = {}; C.expects = nil

-- Damaged saves in the window. A question that cannot be written is not asked: the words of another farm would stay in it
fresh(); MurgoldDB.runs = { T.farm(1, "Durotar", "world", 9, 3600), T.farm(2, "Tanaris", "world", 5, 3600) }; ns.State.farm(MurgoldDB.runs[2]); ns.open("all")
local function asked() return has("Cette action.*", MurgoldWindow) and select(3, C.find("Cette action.*", 1, MurgoldWindow)):IsVisible() end
ns.State.set("ask", true); assert(asked() and has("Supprimer le farm « Tanaris ».*")); ns.State.set("ask", false); assert(not asked()); C.reported = {}
C.expects = true; MurgoldDB.runs[1].place = nil; ns.State.run = MurgoldDB.runs[1]; ns.State.set("ask", true); assert(not asked(), "no question about the wrong farm"); assert(#C.reported > 0); same(ns.State.ask, false, "nor later, about another one"); MurgoldWindow:Hide(); C.expects = nil
-- The farm to show after one without loot cannot be found: the button is right all the same
C.expects = true; fresh(); SlashCmdList.MURGOLD("rec"); C.wait(2); ns.open("all"); assert(has("Stop farm", MurgoldWindow)); local newest = ns.Farms.newest; ns.Farms.newest = function() error("no start") end; SlashCmdList.MURGOLD("rec"); C.wait(3); assert(has("Démarrer", MurgoldWindow) and not has("Stop farm", MurgoldWindow)); ns.Farms.newest = newest; MurgoldWindow:Hide(); C.expects = nil
-- The angle of the minimap button is no number
MurgoldDB = nil; MurgoldDB = { minimap = {} }; C.reported = {}; T.load(true); ns = T.ns(); C.wait(5); same(#C.reported, 0, "the minimap button")

-- The first opening of the window after a login, before any click, has no error
fresh(); ns.State.page, C.reported = "gold", {}; SlashCmdList.MURGOLD(""); assert(MurgoldWindow:IsShown() and has("Meilleurs farms", MurgoldWindow)); same(table.concat(C.reported, " "), ""); MurgoldWindow:Hide()

-- One part of the window fails when it is drawn or built: only that part is missing, and the farm can be stopped
for _, part in ipairs({ { "Menu", "draw" }, { "Menu", "build" }, { "Question", "build" }, { "Question", "draw" }, { "Search", "draw" }, { "State", "settle" }, { "List", "draw" }, { "Detail", "draw" }, { "Large", "draw" }, { "SettingsPage", "draw" }, { "GoldPage", "draw" }, { "GoldPage", "build" }, { "List", "build" }, { "Detail", "build" }, { "Large", "build" }, { "SettingsPage", "build" } }) do
    fresh(); MurgoldDB.runs = { T.farm(1, "Durotar", "world", 9, 3600) }; SlashCmdList.MURGOLD("rec"); C.wait(1); C.fire("CHAT_MSG_MONEY", "Vous ramassez 5 Or"); C.wait(1)
    local home, why = ns[part[1]], table.concat(part, "."); home[part[2]] = function() error("broken") end; C.reported = {}
    C.expects = true; ns.open("all"); assert(#C.reported > 0, why .. ": the game is told"); C.expects = nil
    if part[1] ~= "List" then assert(has("Durotar", MurgoldWindow), why .. ": the list") end
    if part[1] ~= "Detail" then assert(has("Or au cours du farm", MurgoldWindow), why .. ": the detail") end
    assert(has("D'après.*", MurgoldWindow) or has("Prix HV.*", MurgoldWindow), why .. ": the bottom line")
    if part[1] ~= "SettingsPage" then ns.State.set("page", "opts"); assert(has("Apparence", MurgoldWindow), why .. ": the settings") end
    if why == "Menu.build" then C.press("Stop") else local x, y = C.find("Stop farm", 1, MurgoldWindow); C.click(x, y) end -- the bar has one too
    same(ns.Recorder.current(), nil, why); same(#MurgoldDB.runs, 2, why); MurgoldWindow:Hide()
end
C.reported = {}

-- The lists: when a farm starts, one error and not one for each click. Every page still opens, and all is well again without a /reload
fresh(); ns.open("all"); do
    C.expects = true; local of = ns.Sections.of; ns.Sections.of = function() error("broken") end; SlashCmdList.MURGOLD("rec"); C.wait(3); assert(#C.reported > 0); C.expects = nil
    for _, page in ipairs({ { "Réglages", "opts" }, { "Mon or", "gold" }, { "Ennemis", "mobs" } }) do C.press(page[1]); same(ns.State.page, page[2]) end
    ns.Sections.of = of; C.press("Tous les farms"); C.wait(11); C.reported = {}; C.wait(11); same(#C.reported, 0); same(ns.State.run, ns.Recorder.current()); SlashCmdList.MURGOLD("rec")
end

-- One single error in the graph of a dungeon: the next drawing makes it whole
do
    fresh(); MurgoldDB.runs = {}; for i = 1, 8 do local of = i % 2 == 0 and { "Uldaman", 70 } or { "Gnomeregan", 90 }; MurgoldDB.runs[i] = T.farm(i, of[1], "dungeon", 5 + i, 1800, { instance = of[2] }); ns.Run.changed(MurgoldDB.runs[i]) end
    ns.open("places"); C.wait(1); local now = ns.State.place; C.press(now:find("Uldaman") and "Gnomeregan" or "Uldaman"); C.wait(1); assert(has("Les autres", MurgoldWindow)); assert(ns.State.place ~= now)
    C.expects = true; local key = ns.Blocks.key; ns.Blocks.key = function() error("broken") end; ns.State.set("place", now); C.wait(1); same(#C.reported, 1); assert(not has("Les autres", MurgoldWindow)); ns.Blocks.key = key; C.expects = nil
    ns.Window.draw(); assert(has("Les autres", MurgoldWindow), "drawn again"); MurgoldWindow:Hide()
end
C.reported = {}

-- The art of the frame: the window opens the first time, with its title and the question before a delete
for _, theme in ipairs({ "modern", "forever" }) do for _, name in ipairs({ "divider", "window", "close" }) do
    MurgoldDB = nil; UIParent.kids, MurgoldWindow = {}, nil; MurgoldDB = { v = 1, theme = theme }; T.load(true); ns = T.ns(); local why = theme .. " " .. name; assert(ns.Skin.art[name], why); ns.Skin.art[name] = function() error("broken") end; C.wait(5)
    C.expects = true; MurgoldDB.runs = { T.farm(1, "Durotar", "world", 1, 600) }; C.reported = {}; ns.open("all"); assert(#C.reported > 0, why); assert(MurgoldWindow:IsShown() and has("Murgold", MurgoldWindow), why); C.reported = {}; C.wait(30); same(#C.reported, 0, why); C.expects = nil
    ns.State.farm(MurgoldDB.runs[1]); ns.State.set("ask", true); C.press("Supprimer"); same(#MurgoldDB.runs, 0, why); C.escape(); assert(not MurgoldWindow:IsShown(), why)
end end
C.reported = {}

print("ok")

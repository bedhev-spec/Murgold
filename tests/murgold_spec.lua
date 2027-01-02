-- Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local now, clock, chat, frames = 1000, 1790000000, {}, {}
local world, slots, hidden, gold, grouped, fishing, loaded = {}, {}, {}, 500000, false, false, true

function issecretvalue(v) return hidden[v] == true end
-- A frame, texture or text: keeps what the tests look at. The other methods Murgold uses do nothing; an unknown name is an error.
local quiet = {}
for name in ("SetSize SetFrameStrata SetAllPoints SetTexture ClearAllPoints SetTextColor SetOwner AddLine Show SetAlpha"):gmatch("%a+") do quiet[name] = function() end end
local function widget(name)
    local w = { events = {}, scripts = {}, name = name, shown = true }
    function w:RegisterEvent(event) self.events[event] = true end
    function w:RegisterUnitEvent(event, unit) assert(unit == "player"); self.events[event] = true end
    function w:SetScript(kind, fn) self.scripts[kind] = fn end
    w.HookScript = w.SetScript
    function w:SetText(text) self.text = text end
    function w:SetPoint(...) self.point = { ... } end
    function w:SetShown(on) assert(type(on) == "boolean"); self.shown = on end
    function w:Hide() self.shown = false end
    function w:IsShown() return self.shown end
    function w:CreateTexture() self.icon = widget(); return self.icon end
    function w:CreateFontString() local text = widget(); frames[#frames + 1] = text; return text end
    function w:RegisterForDrag(button) self.drag = button end
    function w:GetStringWidth() return 200 end
    function w:SetVertexColor(tint) self.tint = tint end
    return setmetatable(w, { __index = quiet })
end
function CreateFrame(_, name, _, template) local w = widget(name); w.template = template; frames[#frames + 1] = w; return w end
Minimap, GameTooltip, UIParent = widget(), widget(), widget()
function Minimap:GetWidth() return 200 end
function Minimap:GetHeight() return 200 end
function Minimap:GetCenter() return 500, 400 end
function Minimap:GetEffectiveScale() return 2 end
math.atan2 = math.atan2 or math.atan
C_AddOns = { GetAddOnMetadata = function(_, field) return field == "Version" and "0.2.0" end, IsAddOnLoaded = function(folder) return folder == "Auctionator" end }
local later
local pages, combat, unapplied, style = {}, false, false, 0
Settings = { RegisterCanvasLayoutCategory = function(page, name) return { page = page, name = name }, "layout" end,
    RegisterAddOnCategory = function(category, more) assert(more == nil); pages[#pages + 1] = category end }
SettingsPanel = widget()
function SettingsPanel:Close(quiet) assert(quiet == true); self.shown = false end
function SettingsPanel:HasUnappliedSettings() return unapplied end
function InCombatLockdown() return combat end
C_InputInterfaceStyle = { GetCurrentStyle = function() return style end }
function CallErrorHandler(why) print(debug.traceback("not expected: " .. tostring(why), 2)); os.exit(1) end -- a guard would hide it from the spec
function geterrorhandler() return CallErrorHandler end; function GetCallstackHeight() return 1 end; function SetErrorCallstackHeight() end
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) chat[#chat + 1] = (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end }
SlashCmdList, UNKNOWNOBJECT = {}, "Inconnu"
ITEM_QUALITY_COLORS = { [0] = { hex = "|cff9d9d9d" }, { hex = "|cffffffff" }, { hex = "|cff1eff00" }, { hex = "|cff0070dd" } }
function strtrim(text) return text:match("^%s*(.-)%s*$") end
function GetTime() return now end
local shift = false
function IsShiftKeyDown() return shift end
function time() return clock + math.floor(now) end
function GetMoney() return gold end
function IsInGroup() return grouped end
function IsFishingLoot() return fishing end
function UnitGUID(unit) if unit == "player" then return world.me elseif unit == "mouseover" then return world.mouse end; assert(unit == "target"); return world.target end
function UnitClassification(unit) assert(UnitGUID(unit), unit); return world.class end
function GetUnitName() return "Rexxar Mok'Nathal" end -- both name parts; UnitName may give the first only
function UnitLevel() return 42 end
function UnitIsDeadOrGhost() return false end
function UnitName(unit) return unit == "player" and "Rexxar" or world.targetName end
function IsInInstance() return world.kind ~= "none" end
function GetInstanceInfo() return world.name, world.kind, 1, "", 5, 0, false, world.id end
function GetRealZoneText() return world.zone end
local members, spot, taxi, tick, gear, names, creatures = 0, nil, false, nil, {}, 0, {}
C_Map = { GetBestMapForUnit = function() return world.map end,
    GetPlayerMapPosition = function(map) assert(map == world.map); return spot and { GetXY = function() return spot[1], spot[2] end } end }
C_Timer = { NewTicker = function(seconds, fn) assert(seconds == 1 or seconds == 3); if seconds == 3 then tick = fn end end, After = function(_, fn) later = fn end }
function GetNumGroupMembers() return members end
function UnitOnTaxi() return taxi end
function GetInventoryItemLink(_, slot) return gear[slot] and gear[slot].link end
function GetInventoryItemDurability(slot) if gear[slot] then return gear[slot].now, gear[slot].max end end
Enum = { InputDeviceInterfaceType = { Gamepad = 2 }, LootSlotType = { None = 0, Item = 1, Money = 2, Currency = 3 }, TooltipDataLineType = { SellPrice = 11 } }
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "Vous recevez le butin : %s.", "Vous recevez le butin : %sx%d."
YOU_LOOT_MONEY, LOOT_MONEY_SPLIT = "Vous ramassez %s", "Votre part du butin est de %s."
GOLD_AMOUNT, SILVER_AMOUNT, COPPER_AMOUNT = "%d Or", "%d Argent", "%d Cuivre"

-- name, quality, sell, class, bind, auction, tooltip price when it differs
local goods = {
    [4306] = { "Etoffe de soie", 1, 150, 7, 0, 420 }, [100] = { "Dent", 0, 640, 15, 0, 9999 },
    [200] = { "Heaume", 3, 9800, 4, 1, 50000 }, [300] = { "Bâton", 2, 14200, 2, 2, 12500 },
    [11288] = { "Baguette", 2, 1535, 2, 2, nil, 1 }, [400] = { "Coffret", 1, 25, 15, 0 },
    [500] = { "Tête", 1, 10, 12, 0, 7777 }, [600] = { "Sceau", 1, 10, 15, 4, 7777 },
}
local level = "" -- of the player, in every link of the client; Murgold drops it
local function link(id) return ITEM_QUALITY_COLORS[goods[id][2]].hex .. "|Hitem:" .. id .. "::::::::" .. level .. ":::::|h[" .. goods[id][1] .. "]|h|r" end
local function good(text) return goods[tonumber(text:match("item:(%d+)"))] end
C_Item = {
    GetItemInfo = function(text)
        local g = good(text)
        if not loaded then return end
        return g[1], text, g[2], 1, 1, "", "", 20, "", 1, g[3], g[4], 0, g[5]
    end,
    RequestLoadItemDataByID = function() end,
}
C_TooltipInfo = { GetInventoryItem = function(_, slot) return { lines = {}, repairCost = gear[slot].cost } end, GetHyperlink = function(text)
    if text:find("^unit:") then names = names + 1 end
    if text:find("^unit:") then -- a corpse of a dungeon is hidden; a made-up creature is not
        local id = tonumber(text:match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-0000000000$")); local name = id and creatures[id]
        return name and { lines = { { leftText = name } } } or nil
    end
    local g = good(text)
    return { lines = { { type = 0 }, { type = 11, price = g[7] or g[3] } } }
end }
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemLink = function(who, text) assert(who == "Murgold"); return good(text)[6] end,
    GetAuctionAgeByItemLink = function() return 2 end,
} } }
-- Item 300 is known by its version ("of the Bear"), 4306 has no version price, only the plain item's
local past = { ["300"] = { 12500, 11000, 90000, 12000 }, ["4306"] = { 420, 380, 400 }, ["100"] = { 9999 } }
Auctionator.Utilities = { DBKeyFromLink = function(text, callback)
    local id = text:match("item:(%d+)"); callback(id == "4306" and { "gr:4306:1", id } or { id })
end }
Auctionator.Database = {
    GetPrice = function(_, key) return past[key] and past[key][1] end,
    GetPriceHistory = function(_, key) local days = {}; for i, low in ipairs(past[key]) do days[i] = { minSeen = low, maxSeen = low + 5, available = 10 * i } end; return days end,
}

function GetNumLootItems() return #slots end
function GetLootSlotType(i) return slots[i].coin and 2 or 1 end
function GetLootSlotInfo(i) return 1, slots[i].coin or "x", slots[i].count or 0 end
function GetLootSlotLink(i) return slots[i].id and link(slots[i].id) end
function GetLootSourceInfo(i) return (table.unpack or unpack)(slots[i].from or {}) end

local function corpse(id, n) return "Creature-0-4621-209-76516-" .. id .. "-0000" .. n end
local function fire(name, ...) for _, f in ipairs(frames) do if f.events[name] then f.scripts.OnEvent(f, name, ...) end end end
local function open(list) slots = list; fire("LOOT_READY", true); fire("LOOT_OPENED", true, false) end
local function close() slots = {}; fire("LOOT_CLOSED") end
local function got(id, n)
    fire("CHAT_MSG_LOOT", n and n > 1 and LOOT_ITEM_SELF_MULTIPLE:gsub("%%s", (link(id):gsub("%%", "%%%%"))):gsub("%%d", n) or (LOOT_ITEM_SELF:gsub("%%s", link(id))))
end
local function coin(text) fire("CHAT_MSG_MONEY", (text)) end
local function said(text) for _, line in ipairs(chat) do if line:find(text, 1, true) then return true end end end
local function same(a, b, why) if a ~= b then error((why or "") .. ": " .. tostring(a) .. " instead of " .. tostring(b), 2) end end

local ns
function GetLocale() return "frFR" end
local function load_(login)
    ns, frames = {}, {}
    if MurgoldDB then MurgoldDB.last = not hidden[world.me] and world.me or nil end -- what Purse writes at each logout
    for _, name in ipairs({ "LocaleFr", "LocaleDe", "Locale", "Guard", "Save", "Read", "Text", "Sources", "Chances", "Boosts", "Prices", "Offers", "Run", "Path", "Wear", "Buffs", "Loot", "Ending", "Used", "Report", "Recorder", "Forever", "Modern", "Skin", "Controls", "Commands", "Launcher" }) do assert(loadfile("Murgold/" .. name .. ".lua"))("Murgold", ns) end
    fire("ADDON_LOADED", "Autre"); fire("ADDON_LOADED", "Murgold"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD", login, not login)
end
local function rec() now = now + 5; SlashCmdList.MURGOLD(" rec ") end
local function active() return MurgoldDB.active[world.me] end
local function total() return ns.Run.totals(active()) end
local function last() return MurgoldDB.runs[#MurgoldDB.runs] end
local function source(run, key) for i, from in ipairs(run.from) do if from.npc == key or from.kind == key then return i, from end end end
local function goldOf(key) local run = active(); local i = source(run, key); local part = i and ns.Run.totals(run).from[i]; return part and part.vendor or 0 end

world = { me = "Player-1", kind = "none", name = "Kalimdor", id = 1, zone = "Tanaris", map = 1446 }
load_(true)
assert(MurgoldDB.v == 1 and #MurgoldDB.runs == 0)

-- Nothing is recorded without Record; an empty run is not kept
open({ { coin = "1 Or", from = { corpse(10, 1), 1 } } }); close(); assert(not active())
rec(); assert(active(), "started"); rec()
assert(not active() and #MurgoldDB.runs == 0 and said("non gardé"), "empty run")

-- Double click
rec(); SlashCmdList.MURGOLD("rec"); assert(active(), "the second press of a double click does nothing")

-- Record outside, then walk in: the run takes the dungeon, until the first loot
same(active().place, "Tanaris"); same(active().kind, "world")
world.kind, world.name, world.id, world.map = "party", "Zul'Farrak", 209, 219
now = now + 60; fire("PLAYER_ENTERING_WORLD", false, false)
same(active().place, "Zul'Farrak"); same(active().kind, "dungeon"); same(active().instance, 209)
same(active().zones[1446], 60, "time before the door")

-- Alone: coin once, though READY and OPENED both read, and though the money line comes too
local a = corpse(8127, 1)
open({ { coin = "1 Argent\n20 Cuivre", from = { a, 120 } }, { id = 4306, count = 3, from = { a, 3 } } })
coin("Vous ramassez 1 Argent, 20 Cuivre"); got(4306, 3); close()
same(total().coin, 120, "coin once"); same(total().vendor, 120 + 450, "loot")
same(total().ah, 120 + 399 * 3, "auction after the cut"); same(goldOf(8127), 570, "all from the corpse")
-- Opened again: no coin twice, still one corpse
open({ { coin = "1 Argent\n20 Cuivre", from = { a, 120 } } }); close()
same(total().coin, 120); local _, from = source(active(), 8127); same(from.looted, 1, "one corpse")

-- A level-up between two of the same item
local rows = #active().items
level = "41"; open({ { id = 4306, count = 1, from = { corpse(9, 1), 1 } } }); got(4306); close()
level = "42"; open({ { id = 4306, count = 1, from = { corpse(9, 2), 1 } } }); got(4306); close(); level = ""
same(goldOf(9), 300); same(#active().items, rows, "still one item")

-- A respawn with the GUID of a corpse from half an hour ago
local twin = corpse(7, 1)
for _ = 1, 2 do open({ { coin = "5 Cuivre", from = { twin, 5 } } }); close(); now = now + 1800 end
same(goldOf(7), 10); _, from = source(active(), 7); same(from.looted, 2, "two creatures")

-- Pick Pocket, then the corpse of the same creature
local thief = corpse(8, 1)
do local was = total().coin; open({ { coin = "10 Cuivre", from = { corpse(71, 1), 1, corpse(71, 2), 1, corpse(71, 3), 1 } } }); close(); same(total().coin, was + 10, "no copper is lost between three corpses")
    grouped = true; coin("Votre part du butin est de 7 Cuivre."); same(total().coin, was + 17, "the window was before the group"); grouped = false end
open({ { coin = "7 Cuivre", from = { thief, 7 } } }); close(); open({ { coin = "9 Cuivre", from = { thief, 9 } } }); close()
same(goldOf(8), 16, "pocket and corpse"); _, from = source(active(), 8); same(from.looted, 1)

-- Area loot: three corpses in one slot
local b, c, d = corpse(20, 1), corpse(20, 2), corpse(30, 1)
open({ { coin = "60 Cuivre", from = { b, 10, c, 20, d, 30 } }, { id = 4306, count = 6, from = { b, 1, c, 2, d, 3 } } })
got(4306, 6); close()
same(goldOf(20), 30 + 450, "two corpses of one kind"); same(goldOf(30), 30 + 450, "the third")
_, from = source(active(), 20); same(from.looted, 2)

-- Bags full: only what was received counts; the rest later
local e = corpse(40, 1)
open({ { id = 300, count = 1, from = { e, 1 } } }); close(); same(goldOf(40), 0, "seen, not received")
now = now + 200; open({ { id = 300, count = 1, from = { e, 1 } } }); got(300); close()
same(goldOf(40), 14200, "received later, once"); same(select(2, ns.Run.value(active(), ns.Run.item(active(), link(300)), 1)), 14200, "vendor pays more than the auction house")

-- A roll won four minutes later goes to its corpse; six minutes later it does not
local f = corpse(50, 1)
open({ { id = 200, count = 1, from = { f, 1 } } }); close(); now = now + 240; got(200); same(goldOf(50), 9800, "roll")
local g = corpse(60, 1)
open({ { id = 200, count = 1, from = { g, 1 } } }); close(); now = now + 360;
got(200); same(goldOf(60), 0, "too late"); same(goldOf("other"), 9800)

-- The line before its window
now = now + 10; got(100); same(goldOf("other"), 9800 + 640)
open({ { id = 100, count = 1, from = { corpse(70, 1), 1 } } }); close()
same(goldOf(70), 640, "moved to its corpse"); same(goldOf("other"), 9800); _, from = source(active(), 70); same(from.looted, 1)

-- Lines that are not loot, and other players' loot
local before = total().vendor
fire("CHAT_MSG_LOOT", "Vous recevez l'objet : " .. link(300) .. "."); fire("CHAT_MSG_LOOT", "Jaina reçoit le butin : " .. link(300) .. ".")
coin("Jaina ramasse 5 Or"); gold = gold + 7000; fire("PLAYER_MONEY"); same(total().vendor, before, "quest, trade, sale")

-- A container and a disenchant from the bags
open({ { coin = "3 Or", from = { "Item-1-2-3", 1 } }, { id = 4306, count = 2, from = { "Item-1-2-3", 2 } } }); got(4306, 2); close()
slots = { { id = 4306, count = 1, from = {} } }; fire("LOOT_READY"); fire("LOOT_OPENED", true, true); got(4306); close()
same(total().vendor, before, "from the bags")

-- Chest, fishing
open({ { id = 4306, count = 1, from = { "GameObject-0-1-2-3-4-5", 1 } } }); got(4306); close(); same(goldOf("gather"), 150)
fishing = true; open({ { id = 4306, count = 1, from = { "GameObject-0-1-2-3-9-5", 1 } } }); got(4306); close(); fishing = false; same(goldOf("fish"), 150)

-- In a group: the share of the line, not the coin of the window
grouped = true; now = now + 100
local h = corpse(80, 1)
open({ { coin = "5 Argent", from = { h, 500 } } }); coin("Votre part du butin est de 1 Argent, 5 Cuivre."); close(); same(goldOf(80), 105, "share")
now = now + 60; coin("Votre part du butin est de 2 Argent."); same(goldOf("other"), 9800 + 200, "a groupmate's corpse")
-- The line hidden by the client: the change of gold, before or after it
local secret = "Votre part du butin est de 9 Or."; hidden[secret] = true
open({ { coin = "5 Argent", from = { corpse(81, 1), 500 } } }); coin(secret); gold = gold + 111; fire("PLAYER_MONEY"); close(); same(goldOf(81), 111, "line, then gold")
open({ { coin = "5 Argent", from = { corpse(82, 1), 500 } } }); gold = gold + 222; fire("PLAYER_MONEY"); coin(secret); close(); same(goldOf(82), 222, "gold, then line")
now = now + 30; gold = gold + 5000; fire("PLAYER_MONEY"); same(goldOf("other"), 10000, "a sale alone never counts")
grouped = false

-- What was received is not expected again, whether the window is read twice or the corpse opened again
now = now + 400
slots = { { id = 4306, count = 1, from = { corpse(83, 1), 1 } } }; fire("LOOT_READY"); got(4306); fire("LOOT_OPENED", true, false); close()
now = now + 10; got(4306); same(goldOf(83), 150, "read twice"); same(goldOf("other"), 10150)
open({ { id = 11288, count = 1, from = { corpse(84, 1), 1 } } }); close(); open({ { id = 11288, count = 1, from = { corpse(84, 1), 1 } } }); got(11288); close()
now = now + 10; got(11288); same(goldOf(84), 1, "opened again"); same(goldOf("other"), 10151)
-- Coin from a container, in a group, when the client names no source
grouped, before = true, total().vendor
slots = { { coin = "5 Argent", from = {} } }; fire("LOOT_READY"); fire("LOOT_OPENED", true, true); coin("Vous ramassez 5 Argent"); same(total().vendor, before)
coin("Votre part du butin est de 3 Cuivre."); close(); same(total().vendor, before + 3, "a share while a container is open")
grouped = false

-- Hidden sources and hidden lines do no harm
local mask = corpse(90, 1); hidden[mask] = true
open({ { id = 4306, count = 1, from = { mask, 1 } } }); got(4306); close(); same(goldOf("other"), 10304, "hidden corpse")
local line = LOOT_ITEM_SELF:gsub("%%s", link(300)); hidden[line] = true; fire("CHAT_MSG_LOOT", line); same(goldOf("other"), 10304); hidden[line] = nil

-- A window that never said it closed does not block the next corpse, nor a link that came late
local kept = total().vendor
slots = { { coin = "10 Cuivre", from = { corpse(91, 1), 10 } } }; fire("LOOT_READY"); slots = { { coin = "20 Cuivre", from = { corpse(92, 1), 20 } }, { id = 11288, count = 1, from = { corpse(92, 1), 1 } } }; fire("LOOT_READY"); fire("LOOT_OPENED", true, false); coin("Vous ramassez 20 Cuivre"); got(11288); close()
same(goldOf(91), 10); same(goldOf(92), 21, "the second corpse"); same(total().vendor, kept + 31)
slots = { { count = 1, from = { corpse(93, 1), 1 } } }; fire("LOOT_READY"); slots[1].id = 11288; fire("LOOT_OPENED", true, false); got(11288); close(); same(goldOf(93), 1, "link missing at first")
-- A container that is empty or has no source leaves the rolls of a corpse alone
for n, from in ipairs({ { corpse(94, 1), 1 }, {} }) do
    now = now + 400; kept = total().vendor; open({ { id = 11288, count = 1, from = from } }); close()
    slots = n == 1 and {} or { { id = 4306, count = 1, from = {} } }; fire("LOOT_READY"); fire("LOOT_OPENED", true, true); close(); got(11288); same(total().vendor, kept + 1, "the roll")
end
-- Area loot asks the name of a kind of creature once
now, names = now + 400, 0; local many = {}; for n = 1, 9 do many[#many + 1], many[#many + 2] = corpse(95, n), 1 end
open({ { id = 4306, count = 9, from = many }, { id = 100, count = 9, from = many } }); close(); same(names, 1)

-- Bosses: both events for one kill, a wipe, and the same boss again later
fire("ENCOUNTER_END", 594, "Antu'sul", 1, 5, 1); fire("BOSS_KILL", 594, "Antu'sul"); fire("ENCOUNTER_END", 600, "Ukorz", 1, 5, 0); same(#active().boss, 1)
now = now + 900; fire("BOSS_KILL", 594, "Antu'sul"); same(#active().boss, 2)

-- After the first loot the place stays
world.kind, world.name, world.id, world.map, world.zone = "none", "Kalimdor", 1, 1446, "Tanaris"
fire("PLAYER_ENTERING_WORLD", false, false); same(active().place, "Zul'Farrak")

-- /reload, then a real login after a night: offline time does not count
local seconds, vendor = active().seconds + 10, total().vendor; now = now + 10; fire("PLAYER_LOGOUT"); same(active().seconds, seconds, "time kept at logout")
load_(false); same(active().seconds, seconds); same(total().vendor, vendor); same(active().paused, nil, "a /reload goes on")
fire("PLAYER_LOGOUT"); now = now + 30000; chat = {}; load_(true); assert(said("farm en pause : Zul'Farrak")); same(active().seconds, seconds, "night"); same(active().paused, true); now = now + 60; fire("PLAYER_LOGOUT"); same(active().seconds, seconds, "nobody said that it goes on")
-- It goes on with a click, in its dungeon
local function resume() assert(active().paused); local kind, name, id = world.kind, world.name, world.id; world.kind, world.name, world.id = "party", "Zul'Farrak", 209; now = now + 1; SlashCmdList.MURGOLD("pause"); same(active().paused, nil); world.kind, world.name, world.id = kind, name, id end
-- The character hidden at login: no error, nothing recorded to nobody, and the run comes back at the next loading screen
local me = world.me; hidden[me] = true; fire("PLAYER_LOGOUT"); now = now + 500; chat = {}; load_(true); rec(); assert(said("cache encore ton personnage"))
hidden[me] = nil; now = now + 40; fire("PLAYER_ENTERING_WORLD", false, false); same(active().seconds, seconds, "hidden time does not count"); same(total().vendor, vendor); resume()
now = now + 7; fire("PLAYER_LOGOUT"); seconds = seconds + 7; same(active().seconds, seconds, "recording again")
-- Readable again with no loading screen: Record finds the farm, says so, and the time goes to its zone and group size
hidden[me] = true; load_(true); hidden[me] = nil; now = now + 500; members = 3; chat = {}; rec()
assert(said("farm en pause : Zul'Farrak"), "Record tells the farm it found"); assert(active(), "and does not stop it"); resume()
local tanaris = active().zones[1446]; now = now + 20; fire("PLAYER_LOGOUT"); members = 0
same(active().zones[1446], tanaris + 20, "zone"); same(active().party[3], 20, "group size"); same(active().seconds, seconds + 20)
-- Gold still 0 at the login: the first real amount is not a gain
hidden[secret], grouped = true, true; fire("PLAYER_LOGOUT"); local rich = gold; gold = 0; load_(true); resume(); coin(secret); gold = rich; fire("PLAYER_MONEY"); same(total().vendor, vendor, "all the gold of the character"); grouped = false
-- The map comes after the event of the zone
world.map = 77; now = now + 10; local before77 = active().zones[1446]; tick(); same(active().zones[1446], before77 + 10); now = now + 4; tick(); fire("PLAYER_LOGOUT"); same(active().zones[77], 4); world.map = 1446; load_(false); seconds = active().seconds
-- Another character has its own run
world.me = "Player-2"; load_(true); assert(not active()); rec(); assert(active().ev and #active().ev == 0); world.me = "Player-1"; load_(true); same(total().vendor, vendor); resume()
MurgoldDB.active["Player-2"] = nil

-- Names: the game, then the other addons, then the number
same(ns.Read.npcName(8127), "Créature #8127")
BlackthornesFarmer = { FOREVER_NPC_NAMES = { [203139] = "New" }, NPC_NAMES = { [8127] = "Antu'sul EN" } }; same(ns.Read.npcName(203139), "New"); same(ns.Read.npcName(8127), "Antu'sul EN")
ForeverDungeonJournalDB = { runLogNames = { [8127] = "Antu'sul" } }; same(ns.Read.npcName(8127), "Antu'sul")
creatures[555] = "Bandit"; same(ns.Read.npcName(555, corpse(555, 1)), "Bandit"); same(MurgoldDB.npc[555], "Bandit", "learned")
-- In a dungeon too, and long after the farm. The first answer may be empty or hidden: asked again after 5 seconds, not at each drawing
names = 0; for _ = 1, 9 do same(ns.Read.npcName(556), "Créature #556") end; same(names, 1); creatures[556] = "secret"; hidden["secret"] = true; now = now + 5; same(ns.Read.npcName(556), "Créature #556")
RETRIEVING_DATA = "Récupération des données"; for _, empty in ipairs({ RETRIEVING_DATA, UNKNOWNOBJECT, "" }) do creatures[556] = empty; now = now + 5; same(ns.Read.npcName(556), "Créature #556", empty) end
creatures[556] = "Trogg"; now = now + 4; same(ns.Read.npcName(556), "Créature #556"); now = now + 1; local learned = ns.Read.learned; same(ns.Read.npcName(556), "Trogg"); same(names, 6); same(ns.Read.learned, learned + 1, "what is kept of finished farms is worked out again")
same(ns.Read.npcName(556), "Trogg"); same(names, 6); same(ns.Read.learned, learned + 1)

-- Prices: gray and bound items never use the auction house; the tooltip wins; no Auctionator price
local run = active()
for id, ah in pairs({ [100] = 640, [200] = 9800, [11288] = 1, [4306] = 399, [500] = 10, [600] = 10 }) do
    local i = ns.Run.item(run, link(id)); assert(ns.Prices.read(run.items[i])); same(select(2, ns.Run.value(run, i, 1)), ah, goods[id][1])
end

-- What Auctionator will forget
local function price(id) local item = run.items[ns.Run.item(run, link(id))]; assert(ns.Prices.read(item)); return item end
local p = price(300); same(p.usual, 12250, "middle of four days, not the absurd one"); same(p.days, 4); same(p.listed, 10); same(p.base, nil); same(p.age, 2)
p = price(4306); same(p.usual, 400); same(p.base, true, "price of the plain item"); same(p.ah, 420)
p = price(200); same(p.usual, nil, "bound"); local utilities = Auctionator.Utilities; Auctionator.Utilities = nil
p = price(300); same(p.ah, 12500, "Auctionator changed inside: the price stays"); same(p.usual, nil); Auctionator.Utilities = utilities

-- Stop: enemies add up to the total, the run is kept with its prices, one line in chat
local begun, cheap = active().start, total().ah; goods[4306][6] = 820
chat = {}; rec(); assert(not active()); same(#MurgoldDB.runs, 1); same(last().stop, time()); same(last().start, begun); same(last().guid, "Player-1"); same(last().rules, 1); same(last().path, nil, "no route in a dungeon"); same(last().id, 1); same(last().who, "Rexxar Mok'Nathal")
local sum, vendors, ahs = ns.Run.totals(last()), 0, 0
for _, part in pairs(sum.from) do vendors, ahs = vendors + part.vendor, ahs + part.ah end
same(vendors, sum.vendor); same(ahs, sum.ah); assert(sum.ah > sum.vendor); assert(sum.ah > cheap, "the prices of the moment of Stop")
same(#chat, 1); assert(said("farm terminé, Zul'Farrak, 2 h 01."), chat[1]); same(ns.Recorder.done, last(), "for the panel")
goods[4306][6] = 999999; same(ns.Run.totals(last()).ah, sum.ah, "old runs keep their prices")

-- Route in the open world, time at each group size, times of day, and repairs
world.kind, world.zone, world.map, spot = "none", "Tanaris", 1446, { 0.5, 0.25 }
gear = { [1] = { link = "helm", now = 40, max = 50, cost = 30 }, [2] = { link = "neck" }, [16] = { link = "axe", now = 50, max = 50, cost = 0 } }
rec(); local farm = active(); same(farm.kind, "world"); local t0 = now
local function step(x, y) now = now + 3; spot = x and { x, y }; tick() end
step(0.511, 0.25); step(0.52, 0.25); step(nil); taxi = true; step(0.9, 0.9); taxi = false; world.map = 1449; step(0.1, 0.1)
same(#farm.path, 2, "one part for each map"); same(farm.path[1].map, 1446); same(table.concat(farm.path[1], " "), "0 5000 2500 6 5200 2500"); same(table.concat(farm.path[2], " "), "15 1000 1000")
local masked = 0.777; hidden[masked] = true; step(masked, 0.5); same(#farm.path[2], 3, "hidden position")
world.kind = "party"; step(0.3, 0.3); world.kind = "none"; same(#farm.path[2], 3, "inside a dungeon")
now = t0 + 60; members = 3; fire("GROUP_ROSTER_UPDATE"); now = now + 30; members = 0; fire("GROUP_ROSTER_UPDATE"); now = now + 10; fire("PLAYER_LOGOUT")
same(farm.party[1], 70, "alone"); same(farm.party[3], 30, "three")
now = now + 5000; load_(true); farm = active(); same(#farm.clock, 2, "paused"); now = now + 7; SlashCmdList.MURGOLD("pause"); same(farm.paused, nil); same(farm.clock[1], 0); same(farm.clock[2], farm.start); same(farm.clock[3], 100); same(farm.clock[4], time())
local function wear(slot, durability, cost, name) gear[slot] = { link = name or gear[slot].link, now = durability, max = 50, cost = cost }; fire(name and "PLAYER_EQUIPMENT_CHANGED" or "UPDATE_INVENTORY_DURABILITY") end
same(farm.repair, 0, "worn before the run"); wear(1, 38, 36); same(farm.repair, 6); wear(16, 45, 100); same(farm.repair, 106)
wear(1, 38, 32); wear(1, 37, 39); same(farm.repair, 109, "a merchant's discount is not wear")
wear(1, 50, 0); same(farm.repair, 109, "repaired"); wear(1, 20, 500, "old helm"); same(farm.repair, 109, "other item"); wear(1, 19, nil); same(farm.repair, 109, "cost not known yet"); wear(1, 18, 540); same(farm.repair, 149, "counted later")
wear(1, 17, 500); same(farm.repair, 149, "more wear, read at a discount: never less")
level = "41"; wear(5, 50, 0, link(200)); level = "42"; gear[5].link = link(200); level = ""; wear(5, 45, 80); same(farm.repair, 229, "level-up, then a death")
open({ { id = 4306, count = 1, from = { corpse(2, 1), 1 } } }); got(4306); close(); chat = {}; rec(); same(#last().path, 4, "two maps, the dungeon, and the map where it goes on after the login"); same(last().path[3].map, 0); same(last().path[4].map, last().path[2].map); same(last().repair, 229)
now = now + 60; tick(); wear(16, 40, 200); wear(1, 10, nil); fire("GROUP_ROSTER_UPDATE") -- nothing to record in
rec(); farm = active(); wear(16, 39, 210); wear(1, 10, 900); same(farm.repair, 10, "worn between two runs, cost known or not"); wear(1, 9, nil); gear[1].cost = 940; rec(); same(farm.repair, 50, "cost readable only at Stop")

-- Two of the same dagger change hands: the older damage of one is not wear, what comes after is
do
    local function dagger(now_, cost) return { link = link(200), now = now_, max = 50, cost = cost } end
    now = now + 5; gear[16], gear[17] = dagger(50, 0), dagger(20, 45); rec(); local farm = active()
    for _ = 1, 3 do gear[16], gear[17] = gear[17], gear[16]; fire("PLAYER_EQUIPMENT_CHANGED", 16, false); fire("PLAYER_EQUIPMENT_CHANGED", 17, false); same(farm.repair, 0, "changed hands") end
    gear[17].now, gear[17].cost = gear[17].now - 1, gear[17].cost + 3; fire("UPDATE_INVENTORY_DURABILITY"); same(farm.repair, 3)
    -- Damage of one piece, its cost not known yet or its own event still to come, then another piece changes: it counts
    gear[17].now, gear[17].cost = gear[17].now - 1, nil; fire("UPDATE_INVENTORY_DURABILITY"); gear[5] = { link = link(4306), now = 50, max = 50, cost = 0 }; fire("PLAYER_EQUIPMENT_CHANGED", 5, false); gear[17].cost = 13; fire("UPDATE_INVENTORY_DURABILITY"); same(farm.repair, 13, "cost known later")
    gear[17].now, gear[17].cost = gear[17].now - 1, 15; gear[5] = nil; fire("PLAYER_EQUIPMENT_CHANGED", 5, true); same(farm.repair, 15, "before its own event"); rec(); gear[16], gear[17] = nil, nil
end

-- Stop while a roll is open: the item still goes to that farm, to its corpse, also when the next farm has started. Not what is common, not after five minutes, not twice
do
    local function goldOf_(run, key) local i = source(run, key); return i and (ns.Run.totals(run).from[i] or { vendor = 0 }).vendor or 0 end
    local function ended(n, ...) rec(); open({ { coin = "5 Cuivre", from = { corpse(80, n), 5 } }, ... }); close(); now = now + 60; rec(); return last() end
    local function roll(id, n) return { id = id, count = 1, from = { corpse(80, n), 1 } } end
    local farm = ended(1, roll(200, 1), roll(4306, 1), roll(100, 1)); local seconds, version = farm.seconds, ns.Run.version; same(goldOf_(farm, 80), 5)
    now = now + 40; got(4306); got(100); same(#farm.ev, 4, "white and gray"); got(200); same(goldOf_(farm, 80), 5 + 9800); same(farm.ev[5], math.floor(seconds), "at the end of the farm"); assert(ns.Run.version > version)
    local _, from = source(farm, 80); same(from.looted, 1, "one corpse"); got(200); same(#farm.ev, 8, "once"); same(active(), nil); same(farm.seconds, seconds)
    farm = ended(2, roll(200, 2)); now = now + 241; got(200); same(#farm.ev, 4, "too late")
    -- The next farm has its own items first
    farm = ended(3, roll(200, 3)); rec(); open({ { id = 200, count = 1, from = { corpse(81, 1), 1 } } }); close(); got(200); same(goldOf(81), 9800); same(#farm.ev, 4)
    got(200); same(goldOf(81), 9800); same(goldOf("other"), 0); same(goldOf_(farm, 80), 5 + 9800, "the roll of the farm before"); same(farm.ev[5], math.floor(farm.seconds), "at its end, not at the time of the new farm"); got(200); same(goldOf("other"), 9800, "from nowhere"); rec()
    -- An item that is only on the corpse of the roll counts that corpse; a container of the farm still counts nothing
    rec(); coin("Vous ramassez 5 Cuivre"); open({ roll(300, 4) }); close(); slots = { { id = 200, count = 1, from = {} } }; fire("LOOT_READY"); fire("LOOT_OPENED", true, true); close(); rec(); farm = last()
    got(200); same(#farm.ev, 4, "a container"); got(300); _, from = source(farm, 80); same(from.looted, 1); same(goldOf_(farm, 80), 14200)
    -- A farm started by mistake and stopped without loot does not take its place. Nor does one whose only item is still under a roll: it is not kept, so the next farm gets the item
    farm = ended(6, roll(200, 6)); rec(); rec(); got(200); same(goldOf_(farm, 80), 5 + 9800, "after an empty farm")
    rec(); open({ roll(200, 7) }); close(); rec(); same(last(), farm, "not kept"); rec(); got(200); same(goldOf("other"), 9800, "not lost"); rec()
    -- Nor does a kept farm that left something on a corpse. Two farms that wait for the same item: the latest first
    farm = ended(8, roll(200, 8)); local after = ended(9, roll(100, 9)); got(200); same(goldOf_(farm, 80), 5 + 9800, "after a farm with leftovers"); same(#after.ev, 4)
    farm = ended(10, roll(200, 10)); after = ended(11, roll(200, 11)); got(200); same(#farm.ev, 4); same(goldOf_(after, 80), 5 + 9800); got(200); same(goldOf_(farm, 80), 5 + 9800)
    farm = ended(12, roll(200, 12)); now = now + 301; got(200); same(#farm.ev, 4, "five minutes later")
    -- A corpse that a groupmate opened: a roll without a window here. Once, in the farm that saw the roll start, and not when this player has the window too
    local rolled = {}; function GetLootRollItemLink(n) return rolled[n] and link(rolled[n]) end; function GetLootRollItemInfo() return 1, "x", 1 end
    local function start(n, id) rolled[n] = id; fire("START_LOOT_ROLL", n, 60000) end
    rec(); coin("Vous ramassez 5 Cuivre"); start(1, 200); start(2, 300); got(300); rec(); farm = last(); same(#farm.ev, 8); got(300); same(#farm.ev, 8, "received before the end"); got(200); same(#farm.ev, 12); same(goldOf_(farm, "other"), 5 + 14200 + 9800); got(200); same(#farm.ev, 12, "once")
    rec(); coin("Vous ramassez 5 Cuivre"); start(3, 200); start(4, nil); rec(); farm = last(); now = now + 301; got(200); same(#farm.ev, 4, "too late"); start(5, 200); got(200); same(#farm.ev, 4, "no farm")
    rec(); open({ roll(200, 13) }); start(6, 200); coin("Vous ramassez 5 Cuivre"); close(); rec(); farm = last(); got(200); same(goldOf_(farm, 80), 5 + 9800, "its corpse"); same(#farm.ev, 8); got(200); same(#farm.ev, 8, "one item")
    -- The farm in progress saw a roll for the item: it is its own, though an older one never got the same item
    local function goes(n, ...) rec(); coin("Vous ramassez 5 Cuivre"); for i, id in ipairs({ ... }) do start(n * 10 + i, id) end end
    goes(1, 200); rec(); local older = last(); goes(2, 200); got(200); same(#older.ev, 4, "the older farm"); same(goldOf("other"), 5 + 9800, "the one in progress"); got(200); same(#older.ev, 8, "the next one is for the older farm"); rec()
    -- Two rolls for one item, both won after the end; one of them on a corpse that this player opened; and beside an old corpse where it was left
    goes(3, 200, 200); rec(); farm = last(); got(200); got(200); same(#farm.ev, 12, "two rolls"); got(200); same(#farm.ev, 12)
    rec(); open({ roll(200, 14) }); start(41, 200); close(); coin("Vous ramassez 5 Cuivre"); start(42, 200); rec(); farm = last(); got(200); got(200); same(#farm.ev, 12, "a window and a roll"); same(goldOf_(farm, 80) + goldOf_(farm, "other"), 5 + 2 * 9800); got(200); same(#farm.ev, 12)
    rec(); open({ roll(200, 15) }); close(); coin("Vous ramassez 5 Cuivre"); now = now + 301; start(51, 200); rec(); farm = last(); got(200); same(#farm.ev, 8, "beside an old corpse")
    -- A roll that was lost long ago is not the new one; an item left in a container is not the one a groupmate's corpse rolls for
    rec(); coin("Vous ramassez 5 Cuivre"); start(61, 200); now = now + 301; open({ roll(200, 16) }); start(62, 200); close(); rec(); farm = last(); got(200); got(200); same(#farm.ev, 8, "one item, the old roll was lost")
    rec(); coin("Vous ramassez 5 Cuivre"); open({ { id = 200, count = 1, from = { "Item-0-1", 1 } } }); close(); start(71, 200); rec(); farm = last(); now = now + 10; got(200); same(#farm.ev, 8, "beside a container")
    for _ = 1, 22 do table.remove(MurgoldDB.runs) end
end

-- An item nobody has listed is told; a gray or bound one is not. Gold per hour waits for five minutes
rec(); open({ { id = 400, count = 1, from = { corpse(3, 1), 1 } }, { id = 100, count = 1, from = { corpse(3, 1), 1 } }, { id = 200, count = 1, from = { corpse(3, 1), 1 } } })
got(400); got(100); got(200); close(); now = now + 280; chat = {}; rec()
same(last().items[2].unsellable, true)
rec(); open({ { id = 4306, count = 1, from = { corpse(3, 2), 1 } } }); got(4306); close(); now = now + 300; chat = {}; rec(); assert(ns.Run.rate(1, last().seconds), "five minutes are enough")

-- Another zone before the first loot; what a stopped farm still expected is not for the next one
rec(); world.zone, world.map = "Féralas", 1444; fire("ZONE_CHANGED_NEW_AREA"); same(active().place, "Féralas"); world.zone, world.map = "Tanaris", 1449
open({ { id = 400, count = 1, from = { corpse(4, 1), 1 } } }); close(); rec(); rec(); got(400); same(goldOf(4), 0); same(goldOf("other"), 25, "new farm")
-- A line moved to its corpse once, not to the next one; an old line stays; a line whose window is a container is taken back
now = now + 10; got(100); for n = 1, 2 do open({ { id = 100, count = 1, from = { corpse(4 + n, 1), 1 } } }); close() end
same(goldOf(5), 640, "moved once"); same(goldOf(6), 0)
now = now + 400; got(200); now = now + 4; open({ { id = 200, count = 1, from = { corpse(6, 2), 1 } } }); close(); same(goldOf(6), 0, "too old to move")
now = now + 10; before = total().vendor; got(4306, 2); open({ { id = 4306, count = 2, from = { "Item-1-2-3", 2 } } }); close(); same(total().vendor, before, "line, then container")
-- What stays in a container is not what a roll gives later, but its line may come just after the window
now = now + 10; open({ { id = 4306, count = 1, from = { "Item-1-2-3", 1 } } }); close(); now = now + 1; got(4306); same(total().vendor, before, "just after")
open({ { id = 4306, count = 1, from = { "Item-1-2-3", 1 } } }); close(); now = now + 60; got(4306); assert(total().vendor > before, "won by a roll"); before = total().vendor
-- Alone, coin with no readable source: only the money line counts it, and a container's never does
local veiled = corpse(7, 7); hidden[veiled] = true
for _ = 1, 2 do open({ { coin = "5 Argent", from = { veiled, 500 } } }); close() end
same(total().vendor, before, "seen twice, not taken"); open({ { coin = "5 Argent", from = { veiled, 500 } } }); coin("Vous ramassez 5 Argent"); close(); same(total().vendor, before + 500, "taken")
slots = { { coin = "5 Argent", from = {} } }; fire("LOOT_READY"); fire("LOOT_OPENED", true, true); coin("Vous ramassez 5 Argent"); close(); same(total().vendor, before + 500, "container")
-- One change of gold for one hidden line, whichever comes first, and never a later one
grouped = true; now = now + 10; before = total().vendor
local function rise(copper) gold = gold + copper; fire("PLAYER_MONEY") end
rise(222); coin(secret); coin(secret); same(total().vendor, before + 222, "gold, then two lines"); now = now + 3; rise(50); same(total().vendor, before + 222, "too late")
now = now + 10; coin(secret); rise(111); rise(70); same(total().vendor, before + 333, "line, then two changes"); grouped = false
-- An error while the prices are read at Stop is told, and does not lose the farm nor the end of Stop
local info, kept = C_Item.GetItemInfo, #MurgoldDB.runs
local handler, told = CallErrorHandler, 0; CallErrorHandler = function() told = told + 1 end; chat = {}; C_Item.GetItemInfo = function() error("client") end; rec(); C_Item.GetItemInfo, CallErrorHandler = info, handler; assert(told > 0 and chat[#chat]:find("farm terminé"))
same(#MurgoldDB.runs, kept + 1, "kept"); assert(not active()); table.remove(MurgoldDB.runs)

-- An item that the client has not loaded when it is looted has its price a moment later, in the same farm; an error of the client loses no item
do
    rec(); loaded = false; open({ { id = 4306, count = 1, from = { corpse(1, 21), 1 } } }); got(4306); close(); same(active().items[1].vendor, nil); loaded = true; later(); same(active().items[1].vendor, 150, "during the farm")
    local whole, told, tell = C_Item.GetItemInfo, 0, CallErrorHandler; CallErrorHandler = function() told = told + 1 end; C_Item.GetItemInfo = function() error("client") end; now = now + 5; local at = #active().ev; open({ { id = 400, count = 2, from = { corpse(1, 22), 2 } } }); got(400, 2); close(); C_Item.GetItemInfo, CallErrorHandler = whole, tell
    same(told, 1); same(#active().ev, at + 4, "the item is there without its price"); now = now + 5; rec(); assert(last().items[2].vendor, "and has it at Stop"); table.remove(MurgoldDB.runs)
end

-- A name learned from a corpse shows also in the finished farms; one that is known changes nothing there
do
    rec(); local learned = ns.Read.learned; MurgoldDB.npc[7011] = nil; creatures[7011] = "Ogre"; world.target = corpse(7011, 1); open({ { id = 4306, count = 1, from = { world.target, 1 } } }); got(4306); close(); assert(MurgoldDB.npc[7011]); same(ns.Read.learned, learned + 1)
    now = now + 5; open({ { id = 4306, count = 1, from = { world.target, 1 } } }); got(4306); close(); same(ns.Read.learned, learned + 1); now = now + 5; local class = world.class; world.class = "rare"; open({ { id = 4306, count = 1, from = { world.target, 1 } } }); got(4306); close(); same(ns.Read.learned, learned + 2, "a rare"); world.class, MurgoldDB.rare[7011] = class, nil; world.target = nil; now = now + 5; rec(); table.remove(MurgoldDB.runs)
end
-- Auctionator fails at Stop: the prices known so far stay
local shop = Auctionator.API.v1; local ask_ = shop.GetAuctionPriceByItemLink
rec(); open({ { id = 4306, count = 1, from = { corpse(1, 9), 1 } } }); got(4306); close(); shop.GetAuctionPriceByItemLink = function() error("broken") end; local known = active().items[1].ah; assert(known); rec(); same(last().items[1].ah, known); same(last().noAH, nil);
shop.GetAuctionPriceByItemLink = ask_; table.remove(MurgoldDB.runs); rec(); open({ { id = 4306, count = 1, from = { corpse(1, 9), 1 } } }); got(4306); close(); assert(active().items[1].ah); shop.GetAuctionPriceByItemLink = function() end; rec(); same(last().items[1].ah, nil, "no longer listed"); same(last().items[1].usual, nil);
shop.GetAuctionPriceByItemLink = ask_; table.remove(MurgoldDB.runs); rec(); open({ { id = 4306, count = 1, from = { corpse(1, 9), 1 } } }); got(4306); close(); assert(active().items[1].ah); local whole = Auctionator; Auctionator = nil; rec(); same(last().noAH, true); same(last().items[1].ah, nil, "turned off before Stop"); same(ns.Run.totals(last()).ah, 150); Auctionator = whole;
table.remove(MurgoldDB.runs); rec(); open({ { id = 4306, count = 1, from = { corpse(1, 9), 1 } } }); got(4306); close(); assert(active().items[1].ah); loaded = false; Auctionator = nil; rec(); same(last().items[1].ah, nil, "turned off, and the item not loaded"); Auctionator, loaded = whole, true; shop.GetAuctionPriceByItemLink = ask_; table.remove(MurgoldDB.runs)

-- An item the client has not loaded yet at Stop is told, and nothing breaks; no Auctionator either
loaded = false; Auctionator = nil; rec(); open({ { id = 4306, count = 1, from = { corpse(1, 9), 1 } } }); got(4306); close(); chat = {}; rec()
same(last().noAH, true); same(last().id, 5)
loaded = true; same(last().items[1].vendor, nil); later(); same(last().items[1].vendor, 150, "loaded after Stop"); same(ns.Run.totals(last()).vendor, 150)

same(ns.Prices.money(0):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), "0c")
same((ns.Prices.money(5863.19):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), "58s 63c")
same((ns.Prices.money(184005):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), "18g 40s")
-- An amount per hour may be less than a copper: it has no sign
for copper, text in pairs({ [0] = "0c", [.9] = "0c", [-.1] = "0c", [-.9] = "0c", [1.5] = "+1c", [-1.5] = "-1c", [-100.7] = "-1s" }) do same((ns.Prices.signed(copper):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), text, copper) end
-- Beside a result under 1g that has copper, the amounts it comes from show their copper too
do
    local function plain(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    for _, one in ipairs({ { -56, " 24c" }, { 56, " 24c" }, { 9999, " 24c" }, { 10056, "" }, { 0, "" }, { 100, "" }, { -100, "" }, { 10000, "" } }) do
        same(plain(ns.Prices.money(2221924, one[1])), "222g 19s" .. one[2], "beside " .. one[1])
    end
    same(plain(ns.Prices.money(2221924)), "222g 19s", "beside nothing")
    same(plain(ns.Prices.money(2221904, -56)), "222g 19s 04c"); same(plain(ns.Prices.money(9999990000, -56)), "999999g 00s 00c")
    same(plain(ns.Prices.money(1924, -56)), "19s 24c"); same(plain(ns.Prices.money(1900, -56)), "19s", "below 1g as before")
    same(plain(ns.Prices.signed(-2221924, -56)), "-222g 19s 24c"); same(plain(ns.Prices.signed(-2221924)), "-222g 19s")
end
-- Minimap button: opens, follows the mouse only while dragged, keeps its place
local function find(key, value) for _, f in ipairs(frames) do if f[key] == value then return f end end end
load_(false)
local mini, opened = find("name", "MurgoldMinimapButton"), 0; function GetCursorPosition() return 0, 0 end
ns.open = function() opened = opened + 1 end
mini.scripts.OnClick(); same(opened, 1); SlashCmdList.MURGOLD(""); same(opened, 2, "/murgold and the button open the same thing")
-- Shift+click starts a farm and stops it, as the macro does, and opens nothing; a plain click only opens
local function click(held) shift = held; mini.scripts.OnClick(); shift = false end
now = now + 5; click(true); assert(active(), "starts"); click(true); assert(active(), "a double click"); now = now + 5; click(false); assert(active(), "a plain click stops nothing"); same(opened, 3)
click(true); assert(not active(), "stops"); same(opened, 3); rec(); click(true); assert(active(), "the macro, then the button at once: one press"); rec(); assert(not active())
function GetCursorPosition() return 1200, 1000 end -- up and to the right of the center, at scale 2
same(mini.drag, "LeftButton"); mini.scripts.OnDragStart(); mini.scripts.OnUpdate(); mini.scripts.OnDragStop(); same(mini.scripts.OnUpdate, nil)
mini.scripts.OnDragStart(); mini.scripts.OnHide(); same(mini.scripts.OnUpdate, nil, "the interface was hidden during the drag")
same(math.floor(MurgoldDB.minimap + 0.5), 45); same(math.floor(mini.point[5] + 0.5), 71); same(math.floor(mini.point[4] + 0.5), 71)
load_(false); same(math.floor(find("name", "MurgoldMinimapButton").point[5] + 0.5), 71, "same place after /reload")
mini.scripts.OnEnter(); mini.scripts.OnMouseDown(); assert(mini.icon.tint < 0.9); mini.scripts.OnMouseUp(); same(mini.icon.tint, 1)
mini.scripts.OnEnter(); assert(mini.icon.tint < 1); mini.scripts.OnLeave(); same(mini.icon.tint, 1)
function Minimap:GetHeight() return 400 end
Minimap.scripts.OnSizeChanged(); same(math.floor(find("name", "MurgoldMinimapButton").point[5] + 0.5), 141, "follows the minimap's size")

-- Page in the game's options: opens Murgold on its settings, then closes the options when that is safe
local page, go = pages[#pages], find("text", "Ouvrir les réglages"); page.page.scripts.OnShow(); local note = find("text", "Ouvre Murgold avec son bouton sur la minicarte.")
same(page.name, "Murgold"); assert(find("text", "Version 0.2.0"))
ns.open = function(page_) opened = opened + 1; same(page_, "opts") end
local function press(why, closed) opened, SettingsPanel.shown = 0, true; go.scripts.OnClick(); same(opened, 1, why); same(SettingsPanel.shown, not closed, why) end
press("closes", true); local under, hit = CreateFrame("Button"), 0; ns.Controls.click(under, function() hit = hit + 1 end); under.scripts.OnClick(); same(hit, 0, "the second click, on the window that came over it"); now = now + 1; under.scripts.OnClick(); same(hit, 1); now = now + 1
    combat = true; press("combat", false); combat = false; unapplied = true; press("unapplied settings", false); unapplied = false
page.page.scripts.OnShow(); assert(go.shown and not note.shown); style = 2; page.page.scripts.OnShow(); assert(note.shown and not go.shown, "gamepad: nothing to click")
MurgoldDB.noMinimap = true; page.page.scripts.OnShow(); same(note.text, "Ouvre Murgold avec /murgold.", "no button to name"); MurgoldDB.noMinimap = nil; style = 0
local count = #pages; Settings = nil; load_(false); same(#pages, count); assert(find("name", "MurgoldMinimapButton"), "no Settings API, no error")

-- A rare: learned when its corpse is opened, if it is the target or under the mouse. Not from another creature, nor from an answer the game hides
if not active() then rec() end; local many = 0
local function opened(class, target, mouse)
    many = many + 1; local guid = corpse(777, many); MurgoldDB.rare[777], world.class = nil, class; world.target, world.mouse = target and (target == true and guid or target), mouse and guid
    open({ { id = 100, count = 1, from = { guid, 1 } } }); close(); world.target, world.mouse = nil, nil; return MurgoldDB.rare[777]
end
same(opened("rare", true), true); same(opened("rareelite", nil, true), true); same(opened("elite", true, true), nil); same(opened("rare"), nil); same(opened("rare", corpse(778, 1)), nil, "the target is another creature"); hidden.rare = true; same(opened("rare", true), nil, "hidden"); hidden.rare = nil
MurgoldDB.rare[777] = true; load_(false); same(MurgoldDB.rare[777], true, "kept")

-- A pause: loot of another corpse does not count, one of the farm that is still rolled for does. A window opened meanwhile counts when it is still open after it, or opened again
if active() then rec() end; world.kind, world.name, world.id, world.zone, world.map = "party", "Zul'Farrak", 209, "Tanaris", 219; rec(); local farmed = active(); now = now + 60
local function pause() now = now + 5; SlashCmdList.MURGOLD("pause") end
local e, f = corpse(901, 1), corpse(902, 1)
open({ { coin = "5 Cuivre", from = { e, 5 } }, { id = 300, count = 1, from = { e, 1 } }, { id = 4306, count = 2, from = { e, 2 } } }); close(); same(goldOf(901), 5); pause(); assert(farmed.paused)
got(4306, 2); same(goldOf(901), 5, "cloth is not rolled for, as after Stop"); got(300); same(goldOf(901), 5 + 14200, "a roll that was open"); got(100); coin("Vous ramassez 1 Or"); same(goldOf("other"), 0, "another corpse")
local before = #farmed.ev; assert(before > 0)
slots = { { coin = "7 Cuivre", from = { f, 7 } }, { id = 4306, count = 1, from = { f, 1 } } }; local shown = slots; open(shown); got(100); close(); assert(farmed.paused, "a loot window"); same(#farmed.ev, before); pause(); same(farmed.paused, nil); open(shown); got(4306); close(); same(goldOf(902), 7 + 150, "opened again after the pause")
pause(); local g = corpse(903, 1); open({ { id = 300, count = 1, from = { g, 1 } } }); pause(); same(farmed.paused, nil); got(300); close(); same(goldOf(903), 14200, "still open after the pause"); same(select(2, source(farmed, 903)).looted, 1); same(goldOf("other"), 0)
open({ { coin = "5 Cuivre", from = { e, 5 } } }); close(); same(goldOf(901), 5 + 14200, "its coin was taken before the pause"); same(select(2, source(farmed, 901)).looted, 1, "one corpse"); rec(); same(last(), farmed)
rec(); open({ { coin = "5 Cuivre", from = { e, 5 } } }); close(); same(goldOf(901), 5, "the next farm begins at zero"); rec()
rec(); open({ { id = 300, count = 1, from = { f, 1 } } }); close(); pause(); got(300); same(goldOf(902), 14200, "a roll before any other loot"); rec()
rec(); farmed = active(); same(farmed.instance, 209); pause(); world.name, world.id = "Uldaman", 70; open({ { coin = "5 Cuivre", from = { corpse(904, 1), 5 } } }); pause(); same(farmed.paused, nil); same(farmed.place, "Uldaman", "first its place, then the open window"); same(farmed.instance, 70); same(goldOf(904), 5); close(); rec(); world.name, world.id = "Zul'Farrak", 209
-- Seen before the pause and taken after it: nobody waits for it any more, in the next pause or after Stop
rec(); farmed = active(); local h = corpse(905, 1); open({ { id = 300, count = 1, from = { h, 1 } } }); close(); pause(); pause(); open({ { id = 300, count = 1, from = { h, 1 } } }); got(300); close(); same(goldOf(905), 14200)
pause(); got(300); same(goldOf(905), 14200, "another one, in the next pause"); rec(); got(300); same(last(), farmed); same(ns.Run.totals(farmed).vendor, 14200, "another one, after Stop")
rec(); farmed = active(); h = corpse(906, 1); open({ { id = 300, count = 1, from = { h, 1 } } }); close(); pause(); pause(); got(300); same(goldOf(906), 14200, "a roll won after the pause"); rec()
-- The same for a window without a source, open all the time
rec(); farmed = active(); open({ { id = 300, count = 1, from = {} } }); pause(); pause(); got(300); close(); same(goldOf("other"), 14200); pause(); got(300); same(goldOf("other"), 14200, "another one, no source"); rec()
-- Stop with a corpse open: what the ended farm saw stays its own, not of the next one
rec(); farmed = active(); h = corpse(908, 1); open({ { coin = "5 Cuivre", from = { h, 5 } }, { id = 300, count = 1, from = { h, 1 } } }); rec(); same(last(), farmed); rec(); got(300); close(); same(#active().ev, 0); same(ns.Run.totals(farmed).vendor, 5 + 14200); rec()
-- The same for its coin, when the line comes after the next farm began: with the window open, and closed a moment ago. Much later it is other coin
for _, shut in ipairs({ false, true }) do
    rec(); farmed = active(); h = corpse(913, 1); open({ { coin = "5 Cuivre", from = { h, 5 } } }); rec(); same(last(), farmed); same(ns.Run.totals(farmed).vendor, 5); if shut then close() end; now = now + 1; SlashCmdList.MURGOLD("rec"); now = now + 1; coin("Vous ramassez 5 Cuivre"); if not shut then close() end; same(#active().ev, 0, "counted in the farm before")
    rec()
end
rec(); open({ { coin = "5 Cuivre", from = { corpse(915, 1), 5 } } }); close(); rec(); now = now + 10; rec(); coin("Vous ramassez 5 Cuivre"); same(goldOf("other"), 5, "the window was closed long before"); rec()
-- A farm that is paused in the save comes back with a corpse open: it stays as it was
do
    rec(); coin("Vous ramassez 1 Cuivre"); pause(); farmed = active(); assert(farmed.paused); local was = #farmed.ev; fire("PLAYER_LOGOUT"); local me = world.me; hidden[me] = true; load_(true); open({ { coin = "5 Cuivre", from = { corpse(916, 1), 5 } } }); hidden[me] = nil; now = now + 5; tick(); farmed = active(); assert(farmed.paused); same(#farmed.ev, was, "paused"); close(); rec()
end
-- An error of the game while the open window is read: the farm starts all the same
do
    local info = GetLootSlotInfo; local seen = geterrorhandler; function geterrorhandler() return function() end end
    open({ { coin = "5 Cuivre", from = { corpse(917, 1), 5 } } }); GetLootSlotInfo = function() error("broken") end; chat = {}; rec(); GetLootSlotInfo, geterrorhandler = info, seen; assert(active() and said("farm commencé"), table.concat(chat, "|")); close(); rec()
end
-- Nor what comes out of a container that is open while one farm ends and the next begins
rec(); slots = { { id = 4306, count = 2, from = {} } }; fire("LOOT_READY", true); fire("LOOT_OPENED", true, true); rec(); now = now + 1; SlashCmdList.MURGOLD("rec"); got(4306, 2); close(); now = now + 10; same(ns.Run.totals(active()).vendor, 0, "a container between two farms"); rec()
-- A container that was open at Start is no loot of the farm, whatever comes out of it. A corpse that nobody counted yet is
slots = { { coin = "5 Cuivre", from = {} }, { id = 4306, count = 2, from = {} } }; fire("LOOT_READY", true); fire("LOOT_OPENED", true, true); rec(); coin("Vous ramassez 5 Cuivre"); got(4306, 2); close(); same(ns.Run.totals(active()).vendor, 0, "a container"); rec()
h = corpse(914, 1); open({ { coin = "5 Cuivre", from = { h, 5 } } }); rec(); same(goldOf(914), 5, "a corpse, open at Start"); coin("Vous ramassez 5 Cuivre"); close(); same(ns.Run.totals(active()).vendor, 5); rec()
-- A pause is no Stop: rolls stay rolls, and a window that closes meanwhile is closed
do
    local link_, info_ = GetLootRollItemLink, GetLootRollItemInfo
    GetLootRollItemLink, GetLootRollItemInfo = function() return link(300) end, function() return 1, "", 1, 2 end
    local function roll() fire("START_LOOT_ROLL", 1, 60000) end
    local function worth(n, why) same(ns.Run.totals(farmed).vendor, 5 + n * 14200, why) end
    for _, last_ in ipairs({ pause, rec }) do
        rec(); farmed = active(); coin("Vous ramassez 5 Cuivre"); roll(); pause(); pause(); roll(); last_(); got(300); got(300); worth(2, "two rolls"); got(300); worth(2, "no third"); if active() then rec() end
        rec(); farmed = active(); open({ { coin = "5 Cuivre", from = { corpse(909, 1), 5 } } }); close(); roll(); pause(); pause(); now = now + 240; roll(); last_(); now = now + 90; got(300); same(ns.Run.totals(farmed).vendor, 5 + 14200, "the first roll was lost"); if active() then rec() end
    end
    GetLootRollItemLink, GetLootRollItemInfo = link_, info_
end
rec(); farmed = active(); slots = { { id = 4306, count = 1, from = {} } }; fire("LOOT_READY"); fire("LOOT_OPENED", true, true); pause(); close(); pause(); now = now + 5; got(4306); same(goldOf("other"), 150, "not of the container, that is closed"); rec()
-- A window open all the time was read already: what came for it is not awaited again
grouped = true; rec(); farmed = active(); open({ { id = 300, count = 1, from = { corpse(911, 1), 1 } } }); close(); open({ { id = 300, count = 1, from = { corpse(912, 1), 1 } } }); got(300); pause(); pause(); close(); rec(); now = now + 5; got(300); got(300); same(ns.Run.totals(farmed).vendor, 2 * 14200); grouped = false
-- A roll that opens in a pause is not of the farm
do
    local link_, info_ = GetLootRollItemLink, GetLootRollItemInfo
    GetLootRollItemLink, GetLootRollItemInfo = function() return link(300) end, function() return 1, "", 1, 1 end
    rec(); farmed = active(); coin("Vous ramassez 5 Cuivre"); pause(); fire("START_LOOT_ROLL", 1, 60000); got(300); same(ns.Run.totals(farmed).vendor, 5, "a roll of the pause"); rec()
    GetLootRollItemLink, GetLootRollItemInfo = link_, info_
end
-- Paused in the save is paused for the loot, whatever fails at the login
rec(); farmed = active(); coin("Vous ramassez 5 Cuivre"); pause(); before = GetMoney; fire("PLAYER_LOGOUT"); GetMoney = function() if debug.traceback():find("follow") then error("refused") end return before() end; local strict, seen = CallErrorHandler, nil; CallErrorHandler = function(why) seen = why end; load_(false); CallErrorHandler = strict; assert(seen:find("refused")); GetMoney = before; now = now + 5; farmed = active(); assert(farmed.paused); coin("Vous ramassez 5 Cuivre"); same(ns.Run.totals(farmed).vendor, 5, "after an error at the login"); rec()
-- A line before its window, and a pause between them
rec(); farmed = active(); got(300); now = now + .5; SlashCmdList.MURGOLD("pause"); open({ { id = 300, count = 1, from = { corpse(913, 1), 1 } } }); now = now + 1; SlashCmdList.MURGOLD("pause"); same(farmed.paused, nil); close(); same(goldOf(913), 14200); rec(); now = now + 5; got(300); same(ns.Run.totals(farmed).vendor, 14200)
-- Cloth taken in the pause is not awaited after it
rec(); farmed = active(); h = corpse(910, 1); open({ { id = 4306, count = 1, from = { h, 1 } } }); close(); pause(); got(4306); same(#farmed.ev, 0); pause(); got(4306); same(goldOf(910), 0); same(goldOf("other"), 150); rec()
-- A container without a source, open when the farm goes on, or opened in the pause: as without a pause it does not count
rec(); farmed = active(); before = #farmed.ev; slots = { { id = 300, count = 1, from = {} } }; fire("LOOT_READY"); fire("LOOT_OPENED", true, true); pause(); pause(); got(300); close(); same(goldOf("other"), 0, "open all the time")
pause(); slots = { { id = 300, count = 1, from = {} } }; fire("LOOT_READY"); fire("LOOT_OPENED", true, true); pause(); got(300); close(); same(goldOf("other"), 0, "opened in the pause")
pause(); slots = { { id = 300, count = 1, from = {} } }; fire("LOOT_OPENED", true, true); close(); h = corpse(907, 1); open({ { id = 300, count = 1, from = { h, 1 } } }); pause(); got(300); close(); same(goldOf(907), 14200, "a corpse after a container"); rec()

print("ok")

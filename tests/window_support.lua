-- Shared by the window specs: a fake client, saved farms, and the addon loaded in it.
local C = dofile("tests/client.lua")
local world = { me = "Player-1", kind = "none", name = "Kalimdor", id = 1, zone = "Tanaris" }
local gold, chat = 2498500, {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) chat[#chat + 1] = C.plain(text) end }
SlashCmdList, UNKNOWNOBJECT = {}, "Inconnu"
-- Auctionator is there but its prices fail: the farms of the specs keep their own.
local shop = { API = { v1 = { GetAuctionPriceByItemLink = function() error("no price in the specs") end } } }
Auctionator = shop
function GetMoney() return gold end
function IsInGroup() return false end
function UnitGUID() return world.me end
function GetUnitName() return "Rexxar Mok'Nathal" end
function UnitLevel() return world.level or 42 end
function UnitIsDeadOrGhost() return world.dead or false end
function UnitOnTaxi() return not world.at end
function InCombatLockdown() return false end
function GetNumGroupMembers() return world.group or 0 end
function IsInInstance() return world.kind ~= "none" end
function GetInstanceInfo() return world.name, world.kind, 1, "", 5, 0, false, world.id end
function GetRealZoneText() return world.zone end
function GetInventoryItemLink(_, slot) return world.gear and world.gear[slot] and world.gear[slot][1] end
function GetInventoryItemDurability(slot) if world.gear and world.gear[slot] then return world.gear[slot][2], world.gear[slot][3] end end
function GetRepairAllCost() return 0, false end
function InRepairMode() return false end
function RepairAllItems() end
function TakeInboxMoney() end
function AutoLootMailItem() end
function TakeTaxiNode() end
local maps = { [1446] = "Tanaris", [1449] = "Cratère d'Un'Goro", [1411] = "Durotar" }
local HERE = { ["Un'Goro"] = 1449, Durotar = 1411, Orgrimmar = 1454 } -- each zone has its own map
C_Map = { GetBestMapForUnit = function() return world.map or HERE[world.zone] or 1446 end, GetPlayerMapPosition = function() return world.at and { GetXY = function() return world.at[1], world.at[2] end } end,
    GetMapInfo = function(map) return maps[map] and { name = maps[map] } end,
    GetMapArtLayers = function(map) return maps[map] and { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end,
    GetMapArtLayerTextures = function(map) if maps[map] then local list = {}; for i = 1, 12 do list[i] = map * 100 + i end return list end end }
C_MapExplorationInfo = { GetExploredMapTextures = function(map) return world.explored and world.explored[map] end }
C_Item = { GetItemInfo = function() end, GetItemInfoInstant = function() end, RequestLoadItemDataByID = function() end, GetItemIconByID = function(id) return 100000 + id end }
C_SpellBook = { IsSpellKnown = function(spell) assert(spell == 13262); return world.enchanter or false end }
ITEM_QUALITY_COLORS = { [0] = { hex = "|cff9d9d9d" }, { hex = "|cffffffff" }, { hex = "|cff1eff00" }, { hex = "|cff0070dd" } }
C_Container = { CalculateTotalNumberOfFreeBagSlots = function() return world.free or 31 end, GetContainerItemID = function() end, -- five bags of 16 by default
    GetContainerNumSlots = function(bag) return (world.bags or { [0] = 16, 16, 16, 16, 16 })[bag] or 0 end, GetContainerNumFreeSlots = function(bag) if world.bags and not world.bags[bag] then return 0 end return 0, world.family and world.family[bag] or 0 end } -- no family where there is no bag
C_TooltipInfo = { GetHyperlink = function() end }
Enum = { InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 }, TooltipDataLineType = { SellPrice = 11 }, PlayerInteractionType = { Merchant = 5, TaxiNode = 6, Trainer = 7, TalentMaster = 15, SpecializationMaster = 16, ProfessionRespec = 69, PetUntrainer = 80, MailInfo = 17, Auctioneer = 21 } }
YOU_LOOT_MONEY, LOOT_MONEY_SPLIT, GOLD_AMOUNT, SILVER_AMOUNT, COPPER_AMOUNT = "Vous ramassez %s", "Votre part du butin est de %s.", "%d Or", "%d Argent", "%d Cuivre"

local function same(a, b, why) if a ~= b then error((why or "") .. ": " .. tostring(a) .. " instead of " .. tostring(b), 2) end end
local function has(text, w) return (C.find(text, 1, w)) ~= nil end
local function at(text, index) return C.box(select(3, C.find(text, index))) end
-- The settings: the card with a name, or the button.
local function card(name) return select(3, C.find(name)).parent end
-- Presses a card of the settings, scrolled to first, as the player does.
local function pressCard(name)
    local view = card(name).parent.parent.parent
    for _ = 1, 40 do
        local b, seen = C.box(card(name)), C.box(view)
        if b[2] >= seen[2] and b[2] + b[4] <= seen[2] + seen[4] then return C.press(name) end
        C.wheel(view, -1)
    end
    error("cannot scroll to " .. name, 2)
end
-- Whether the box of a card is checked, in both themes.
local function checked(name)
    local boxes, marks = 0, 0
    C.each(function(w)
        if w.atlas == "checkbox-minimal" or tostring(w.file):find("LedgerFlatEdge") then boxes = boxes + 1 end
        if w.kind == "Line" or tostring(w.atlas):find("^checkmark") then marks = marks + 1 end
    end, card(name))
    same(boxes, 1, name)
    return marks > 0
end
-- The ground of the small graph under a title: x, y, width, height.
local function plot(title)
    local _, y = C.find(title, 1, MurgoldWindow)
    local best
    C.each(function(w)
        local b = w.kind == "Texture" and w.sub == -1 and w.color and C.box(w)
        if b and b[2] > y and b[4] > 80 and (not best or b[2] < best[2]) then best = b end
    end, MurgoldWindow)
    return best
end
local function tooltip() return GameTooltip.shown and C.plain(table.concat(GameTooltip.lines, " | ")) or nil end

-- Saved farms. Item 1 sells at the auction house, 2 has no price, 3 is bound.
local function link(id, name, tint) return "|cff" .. (tint or "ffffff") .. "|Hitem:" .. id .. "::::::::::::|h[" .. name .. "]|h|r" end
local HOUR, start = 3600, C.clock
local function farm(id, place, kind, ago, seconds, more)
    local from = start - ago * HOUR
    local run = { rules = 1, id = id, who = "Rexxar Mok'Nathal", guid = "Player-1", start = from, stop = from + seconds, seconds = seconds, kind = kind, place = place, clock = { 0, from }, party = { seconds }, repair = 0, zones = {}, path = {},
        boss = {}, from = { { npc = 8127, looted = 4 }, { npc = 7272, looted = 9 }, { kind = "gather" } },
        items = { { link = link(10, "Bâton", "1eff00"), vendor = 1000, ah = 100000, age = 1 }, { link = link(11, "Dent"), vendor = 700 }, { link = link(12, "Heaume"), vendor = 50, unsellable = true } },
        -- 60 s: 1g from Antu'sul; a staff at 600 s; two teeth from the troll; a helm from a chest
        ev = { 60, 1, 0, 10000, 600, 1, 1, 1, 1200, 2, 2, 2, 1500, 3, 3, 1 } }
    for key, value in pairs(more or {}) do run[key] = value end
    return run
end
local AH, VENDOR = 10000 + 95000 + 1400 + 50, 10000 + 1000 + 1400 + 50

local ns
local read, files = loadfile, {}
local function loadfile(path) files[path] = files[path] or assert(read(path)); return files[path] end -- each login runs the same files again: compiled once
local function load_(login)
    ns, C.frames, C.tickers, C.timers, UIParent.kids, C.over, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, {}, nil, {}, nil
    GameTooltip.owner, GameTooltip.shown = nil, false
    for _, name in ipairs({ -- by area, as in the TOC
        "LocaleFr", "LocaleDe", "Locale", "Guard", "Save", "Read", "Text", "Sources", "Chances", "Boosts", "Prices",
        "Offers", "Run", "Path",
        "Wear", "Buffs", "Loot", "Ending", "Used", "Reasons", "Purse", "Report", "Recorder", "Links", "Lockout",
        "Sessions", "History", "People", "Farms", "Sales", "Gathered", "Finds", "Compare", "Dungeons", "Best", "Enemies", "Finder", "Sections", "State",
        "Forever", "Modern", "Skin", "Controls", "Canvas",
        "Plot", "Graph", "PeopleGraph", "Blocks", "MapArt", "PlaceArt", "Periods",
        "Prompt", "Slot", "Armor", "SessionTip", "BarGraph", "Bar", "Result", "Entry", "Shine", "Intro", "PauseDemo", "MiniBar", "Nodes",
        "RouteMap", "WayPage", "FarmPage", "ComparePage", "EnemyPage", "DungeonGraph", "DungeonPage", "SessionPage", "Detail",
        "Search", "List", "Menu", "Large", "GoldPage", "Changelog", "SettingsPage", "Question", "Welcome", "Window",
        "Commands", "Launcher",
    }) do
        assert(loadfile("Murgold/" .. name .. ".lua"))("Murgold", ns)
    end
    C.fire("ADDON_LOADED", "Murgold")
    if not world.first and world.me then MurgoldDB.welcomed[world.me] = true end -- the specs begin after the welcome; welcome_spec looks at it
    if not world.presents then MurgoldDB.pauseSeen = true end -- nor the pause; pause_demo_spec looks at that
    if not world.auto then MurgoldDB.noAutoStart = true end -- nor does a farm start by itself; auto_spec looks at that
    if not world.unseen then MurgoldDB.miniSeen = true end -- nor is the widget new to them; intro_spec looks at that
    if not world.new and world.me then MurgoldDB.entered[world.me] = MurgoldDB.entered[world.me] or { since = 0 } end -- nor is the character: what it did in the last hour is known; lockout_spec looks at a new one
    C.fire("PLAYER_LOGIN"); C.fire("PLAYER_ENTERING_WORLD", login, not login)
    for _ = 1, 3 do C.frame() end
    load_page, ns.State.page = ns.State.page, "ses" -- the specs begin on the sessions; gold_page_spec looks at the real first page
end
local function seconds(n) for _ = 1, n do C.wait(1) end end
local function change(copper) gold = gold + copper; C.fire("PLAYER_MONEY"); seconds(3) end

-- Whether this one of a few choices is the chosen one: its colour goes from line to line, and from edge to edge of the frame.
local function picked(label)
    local colors, text, fills, lines = ns.Skin.color, C.box(label), {}, {}
    local function is(w, name) for i = 1, 3 do if math.abs(w.color[i] - colors[name][i]) > .001 then return false end end return true end
    C.each(function(w)
        if w.kind ~= "Texture" or not w.color or not w:IsVisible() then return end
        local b = C.box(w)
        if is(w, "rich") and b[4] > 15 and b[1] <= text[1] and b[1] + b[3] >= text[1] + text[3] and b[2] <= text[2] and b[2] + b[4] >= text[2] + text[4] then fills[#fills + 1] = b end
        if is(w, "frame") and b[3] == 1 then lines[#lines + 1] = b end
    end, label.parent)
    same(#fills == 1, label.tint[1] == colors.picked[1] and label.tint[3] == colors.picked[3], "its colour and the one of its text"); local thick = label.shade == 1 and label.dark and label.dark[1] == colors.picked[1] and label.shadow[1] > 0 and label.shadow[1] < 1 and label.shadow[2] == 0
    same(label.shade == 0 or thick or false, #fills == 1, "no black shadow on it"); if fills[1] then same(thick or false, ns.Skin.theme == "forever", "bold with the font of the game") elseif ns.Skin.theme then local dark, at = label.dark or { 0, 0, 0 }, label.shadow or { 1, -1 }; same(dark[1] + dark[2] + dark[3], 0, "a black shadow again"); same(ns.Skin.theme ~= "forever" or at[1] == 1 and at[2] == -1, true, "and where it was") end
    if not fills[1] then return false end
    local at, left, right = fills[1], false, false
    for _, b in ipairs(lines) do
        if b[2] <= at[2] and b[2] + b[4] >= at[2] + at[4] then left, right = left or math.abs(b[1] + 1 - at[1]) < .01, right or math.abs(b[1] - at[1] - at[3]) < .01 end
    end
    assert(left and right, "a gap beside the chosen one")
    return true
end

-- Chooses a period on "My gold" or on the sessions over time: opens the list by its button, which has the name of the open one, then presses the name in it.
local function period(name)
    local gold = ns.State.page == "gold"
    local frame = select(3, C.find(ns.L(gold and "Best farms" or "Period"))).parent
    if not gold then frame = frame.parent end -- the list covers the whole side
    for _, one in ipairs(ns.History.PERIODS) do
        local x, y = C.find(one[2], 1, frame)
        if x then C.click(x, y) break end
    end
    assert(ns.State.menu, "open")
    C.click(C.find(name, 1, frame)) -- the list comes before the button
    assert(not ns.State.menu, "closed")
end

-- The page of a session as it is for another character than the one being played: with its tabs, so all its sessions can be opened.
local function another() ns.State.own = function() return false end; ns.Window.draw() end

-- This character entered so many dungeons within the hour. The first one is over in this many minutes, each other one ten minutes later. guess: a new character, and nobody saw them.
local function entered(count, minutes, guess)
    local list = { since = guess and time() or 0 }; for i = 1, count do list[i] = { instance = 0, at = time() - HOUR + ((minutes or 12) + 10 * (i - 1)) * 60, over = true, guess = guess } end
    MurgoldDB.entered[world.me] = list
end

return { another = another, entered = entered, period = period, C = C, same = same, has = has, at = at, card = card, pressCard = pressCard, checked = checked, picked = picked, tooltip = tooltip, plot = plot, link = link, farm = farm, HOUR = HOUR, start = start, load = load_, seconds = seconds, change = change,
    AH = AH, VENDOR = VENDOR, shop = shop, ns = function() return ns end, gold = function(copper) gold = gold + copper end, world = world, chat = chat }

-- The farm bar and the offers to stop. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local ns, bar
local now, clock, frames, timers, hidden, tick, walk = 1000, 1790000000, {}, {}, {}, nil, nil -- walk: every three seconds, run by hand
local fades = {} -- what fades out: a whole second is long enough for it
local world, dead, mouse = { me = "Player-1", kind = "none", name = "Kalimdor", id = 1, zone = "Tanaris" }, false, 500

unpack = unpack or table.unpack -- the game has Lua 5.1
C_Texture = { GetAtlasInfo = function() return {} end }
C_AddOns = { IsAddOnLoaded = function() return false end }
C_InputInterfaceStyle, C_MapExplorationInfo = { GetCurrentStyle = function() return 0 end }, { GetExploredMapTextures = function() end }
function issecretvalue(v) return hidden[v] == true end
function CallErrorHandler(why) print(debug.traceback("not expected: " .. tostring(why), 2)); os.exit(1) end -- a guard would hide it from the spec
function geterrorhandler() return CallErrorHandler end; function GetCallstackHeight() return 1 end; function SetErrorCallstackHeight() end
-- A frame, texture or text: keeps what the tests look at. The other methods the bar uses do nothing; an unknown name is an error.
local quiet = {}
for name in ("SetColorTexture SetSpacing SetHeight SetSize SetFrameStrata SetAllPoints SetTexture ClearAllPoints SetTextColor SetOwner AddLine SetBackdrop SetBackdropColor SetBackdropBorderColor SetFont SetClampedToScreen SetMovable EnableMouse SetMouseClickEnabled RegisterForDrag SetVertexColor SetFromAlpha SetToAlpha SetDuration SetLooping SetBlendMode SetTextureSliceMargins SetHorizTile SetVertTile SetTexCoord SetWidth SetJustifyH SetWordWrap StartMoving ClearTextureSlice SetAlpha SetSnapToPixelGrid SetTexelSnappingBias SetClampRectInsets SetGradient"):gmatch("%a+") do quiet[name] = function() end end
local function widget(parent)
    local w = { events = {}, scripts = {}, shown = true, parent = parent, kids = {} }
    if parent then parent.kids[#parent.kids + 1] = w end
    function w:RegisterEvent(event) self.events[event] = true end
    function w:RegisterUnitEvent(event, unit) assert(unit == "player"); self.events[event] = true end
    function w:SetScript(kind, fn) self.scripts[kind] = fn end
    function w:HookScript(kind, fn)
        local before = self.scripts[kind]
        self.scripts[kind] = function(...) if before then before(...) end fn(...) end
    end
    function w:SetText(text) self.text = text end
    function w:SetAtlas(name) self.atlas = name end
    function w:IsEnabled() return true end
    function w:SetPoint(...) self.point = { ... } end
    function w:GetPoint() return self.point[1], self.point[2], self.point[3], self.point[4], self.point[5] end
    function w:GetBottom() return mouse end
    function w:GetStringHeight() return 38 end
    function w:SetDrawLayer() end
    function w:GetStringWidth() return 40 end
    function w:GetWidth() return 47 end
    function w:IsMouseOver() return false end
    function w:GetFont() return "font", 12, "" end
    function w:GetText() return self.text end
    function w:StopMovingOrSizing() if self.moved then self.point, self.moved = self.moved, nil end end
    function w:SetShown(on)
        assert(type(on) == "boolean")
        local was = self.shown
        self.shown = on
        local fn = was ~= on and self.scripts[on and "OnShow" or "OnHide"]
        if fn then fn(self) end
    end
    function w:IsShown() return self.shown end
    function w:Show() self:SetShown(true) end
    function w:Hide() self:SetShown(false) end
    function w:IsOwned(frame) return self.owner == frame end
    function w:CreateTexture() return widget(self) end
    function w:CreateFontString() return widget(self) end
    function w:CreateAnimationGroup() self.blink = widget(); return self.blink end
    function w:CreateAnimation() return widget() end
    function w:Play() self.playing = true; if self.scripts.OnFinished then fades[#fades + 1] = self end end
    function w:Stop() self.playing = false end
    function w:IsPlaying() return self.playing or false end
    function w:IsVisible() return self.shown and (not parent or parent:IsVisible()) end
    return setmetatable(w, { __index = quiet })
end
function CreateColor() return {} end
UIParent = widget()
GameTooltip = widget()
function GameTooltip:SetOwner(frame) self.owner = frame end
function CreateFrame(_, _, parent) local w = widget(parent); frames[#frames + 1] = w; return w end
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
SlashCmdList = {}
C_Timer = { NewTicker = function(seconds, fn) if seconds == .5 then tick = fn elseif seconds == 3 then walk = fn end end, After = function(seconds, fn) timers[#timers + 1] = { at = now + seconds, fn = fn } end }
function strtrim(text) return text:match("^%s*(.-)%s*$") end
function GetTime() return now end
function GetCursorPosition() return 0, 0 end
function time() return clock + math.floor(now) end
function GetMoney() return 5 end
function IsInGroup() return false end
function UnitGUID() return world.me end
function GetUnitName() return "Rexxar Mok'Nathal" end
function UnitLevel() return 42 end
function UnitIsDeadOrGhost() return dead end
function UnitOnTaxi() return true end
function GetNumGroupMembers() return 0 end
function IsInInstance() return world.kind ~= "none" end
function GetInstanceInfo() return world.name, world.kind, 1, "", 5, 0, false, world.id end
function GetRealZoneText() return world.zone end
function GetInventoryItemLink() end
function GetInventoryItemDurability() end
C_Map = { GetBestMapForUnit = function() return 1446 end, GetMapArtLayers = function() end, GetMapArtLayerTextures = function() end }
Enum = { InputDeviceInterfaceType = { Gamepad = 1 }, TooltipDataLineType = { SellPrice = 11 } }
YOU_LOOT_MONEY, LOOT_MONEY_SPLIT, GOLD_AMOUNT, SILVER_AMOUNT, COPPER_AMOUNT = "Vous ramassez %s", "Votre part du butin est de %s.", "%d Or", "%d Argent", "%d Cuivre"

local function fire(name, ...) for _, f in ipairs(frames) do if f.events[name] then f.scripts.OnEvent(f, name, ...) end end end
local function wait(seconds)
    now = now + seconds
    local due = timers
    timers = {}
    for _, timer in ipairs(due) do if timer.at <= now then timer.fn() else timers[#timers + 1] = timer end end
    tick()
    if seconds >= 1 then for _, one in ipairs(fades) do if one.playing then one.playing = false; one.scripts.OnFinished() end end fades = {} end
end
local function there() return ns.Skin.here(bar()) end
local function same(a, b, why) if a ~= b then error((why or "") .. ": " .. tostring(a) .. " instead of " .. tostring(b), 2) end end
local function plainText(text) return text and (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

function GetLocale() return "frFR" end
local function load_(login)
    ns, frames, timers, UIParent.kids = { Purse = { current = function() end } }, {}, {}, {} -- the session is in session_rate_spec
    if MurgoldDB then MurgoldDB.last = "Player-1" end -- what it writes at each logout
    for _, name in ipairs({ "LocaleFr", "LocaleDe", "Locale", "Guard", "Save", "Read", "Text", "Sources", "Chances", "Boosts", "Prices", "Offers", "Run", "Path", "Wear", "Buffs", "Loot", "Ending", "Used", "Report", "Recorder", "Sessions", "Forever", "Modern", "Skin", "Controls", "Canvas", "MapArt", "PlaceArt", "Prompt", "Slot", "Armor", "Bar", "Commands" }) do assert(loadfile("Murgold/" .. name .. ".lua"))("Murgold", ns) end
    fire("ADDON_LOADED", "Murgold"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD", login, not login)
end
local function rec() wait(5); SlashCmdList.MURGOLD("rec"); wait(1) end
local function active() return MurgoldDB.active["Player-1"] end
function bar() return UIParent.kids[1] end
-- Texts and buttons are found by what they say, as the player does.
local function find(frame, caption)
    for _, kid in ipairs(frame.kids) do
        if kid.shown then
            if kid.scripts.OnClick and kid.kids[1].text == caption then return kid end
            local found = find(kid, caption)
            if found then return found end
        end
    end
end
local function offer() for _, kid in ipairs(bar().kids) do if kid.yes then return kid.shown and plainText(kid.text.text) or nil, kid end end end
local function click(caption, frame) now = now + .5; assert(find(frame or bar(), caption), "no button " .. caption).scripts.OnClick() end -- a question counts a click half a second after it came
local function passed() assert(find(bar(), "Pause")); active().offer = nil; tick() end -- out of the dungeon and still recording: an answer given to an older version
local function go(kind, name, id) world.kind, world.name, world.id = kind, name, id; fire("PLAYER_ENTERING_WORLD", false, false); wait(3) end
local function loot() fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or, 2 Argent") end

-- No farm, no bar, and nothing made for it. In Forever: this small client has no fonts to load
MurgoldDB = { v = 1, theme = "forever" }; load_(true); wait(1); same(bar(), nil)

-- The bar shows place, time and gold, and moves on with the farm
rec(); assert(bar().shown); same(bar().place.text, "Tanaris"); same(bar().time.text, "00:01"); same(plainText(bar().gold.text), "0c"); same(offer(), nil)
loot(); wait(125); same(bar().time.text, "02:06"); same(plainText(bar().gold.text), "1g 02s"); wait(3600); same(bar().time.text, "1:02:06")
active().items[1] = { link = "x", vendor = 100, ah = 1000 }; ns.Run.add(active(), 1, 1, 1, 2); tick(); same(plainText(bar().gold.text), "1g 21s", "auction price after the cut"); active().items[1].ah = nil; ns.Run.changed(active()); tick(); same(plainText(bar().gold.text), "1g 04s", "no auction price"); for _ = 1, 4 do table.remove(active().ev) end; active().items = {}; ns.Run.changed(active())
local totals, asked = ns.Run.totals, 0; local value = ns.Run.value; ns.Run.value = function(...) asked = asked + 1; return value(...) end; wait(1); local first = asked; wait(1); wait(1); same(asked, first, "added up again only after a change"); ns.Run.value = value

local function light() for _, kid in ipairs(bar().kids) do for _, one in ipairs(kid.kids) do if one.blink then return one.blink end end end end
assert(light().playing, "the red mark pulses"); light().playing = false

-- Outside a dungeon nothing is offered
fire("BOSS_KILL", 600, "Azuregos"); wait(1); same(offer(), nil)

-- Stop from the bar: the farm is kept and the bar leaves at once
click("Stop"); assert(not there() and bar().shown and bar().departure.playing, "it fades out"); same(#MurgoldDB.runs, 1); same(active(), nil); wait(1); assert(not bar().shown)

-- Record at the door, then a dungeon whose last boss is known
rec(); assert(bar().shown); same(#UIParent.kids, 2, "one bar for all farms, and its place"); assert(light().playing, "again after it was hidden"); go("party", "Zul'Farrak", 209); same(bar().place.text, "Zul'Farrak"); same(offer(), nil); loot()
fire("BOSS_KILL", 595, "Theka"); wait(1); same(offer(), nil, "not the last one")
fire("ENCOUNTER_END", 600, "Ukorz", 1, 5, 0); wait(1); same(offer(), nil, "a wipe")
fire("ENCOUNTER_END", 600, "Ukorz", 1, 5, 1); wait(1); same(offer(), "Ukorz, le boss final, est mort.\nRamasse ton butin. Plus rien à tuer ? Clique sur Stop farm.")
wait(600); assert(offer(), "it never leaves by itself"); local dark = find(bar(), "Continuer"); dark.scripts.OnEnter(); same(dark.kids[2].atlas, "common-button-tertiary-hover"); dark.scripts.OnLeave(); same(dark.kids[2].atlas, "common-button-tertiary-normal")
-- Continue hides it, also when the second event of the same kill comes
click("Continuer"); same(offer(), nil, "at once"); same(active().offer, nil); fire("BOSS_KILL", 600, "Ukorz"); wait(1); assert(offer(), "the same boss, ten minutes later, in a new copy")
click("Continuer"); fire("ENCOUNTER_END", 600, "Ukorz", 1, 5, 1); wait(1); same(offer(), nil, "the other event of the same kill"); assert(active() and bar().shown)

-- A /reload keeps the offer
wait(60); fire("BOSS_KILL", 600, "Ukorz"); fire("PLAYER_LOGOUT"); load_(false); wait(3); assert(offer():find("le boss final", 1, true)); same(bar().place.text, "Zul'Farrak")

-- A corpse run: the ghost is not asked, and the offer of the boss stays
fire("BOSS_KILL", 594, "Gahz'rilla"); wait(1); assert(offer():find("^Ukorz, le boss final"), "a boss killed after the last one"); dead = true; go("none", "Kalimdor", 1); assert(offer():find("Ukorz", 1, true), "a ghost"); dead = false; go("party", "Zul'Farrak", 209); assert(offer():find("Ukorz", 1, true)); click("Continuer")
-- The game says a little late that the player is a ghost
world.kind, world.id = "none", 1; fire("PLAYER_ENTERING_WORLD", false, false); wait(1); same(offer(), nil); dead = true; wait(2); same(offer(), nil, "known after a second")
-- The spirit healer: alive outside
dead = false; fire("PLAYER_UNGHOST"); wait(3); same(offer(), "Tu es sorti du donjon.\nArrêter le farm, ou le mettre en pause ?")
-- Back inside the question goes; outside it comes again, once for each time
dead = true; go("party", "Zul'Farrak", 209); same(offer(), nil, "back as a ghost"); dead = false; go("none", "Kalimdor", 1); assert(offer()); passed(); go("none", "Royaumes de l'est", 0); same(offer(), nil, "asked once")
fire("PLAYER_LOGOUT"); load_(false); wait(3); same(offer(), nil, "also after a /reload"); fire("PLAYER_LOGOUT"); load_(true); wait(3); same(offer(), "Ton farm précédent est toujours en pause.\nLe garder ou l'arrêter ?"); same(active().paused, true); click("Rester en pause"); wait(9); same(offer(), nil); same(active().paused, true); go("party", "Zul'Farrak", 209); SlashCmdList.MURGOLD("pause"); same(active().paused, nil); go("party", "Uldaman", 70); assert(offer(), "another dungeon")
-- A ghost asked before its death keeps the question; an unreadable answer asks nothing
go("party", "Zul'Farrak", 209); hidden[false] = true; go("none", "Kalimdor", 1); same(offer(), nil, "unreadable"); hidden[false] = nil
-- The id of the dungeon is hidden: still inside
go("party", "Zul'Farrak", 209); hidden[209] = true; go("party", "Zul'Farrak", 209); same(offer(), nil, "unreadable id"); hidden[209] = nil

hidden[209] = true; active().instance = nil; go("party", "Zul'Farrak", 209); same(offer(), nil, "id unreadable at the start"); hidden[209] = nil; go("party", "Zul'Farrak", 209); same(offer(), nil); active().instance = 209
-- An offer that waited gives way to the one of a login: the farm is paused
fire("BOSS_KILL", 600, "Ukorz"); fire("PLAYER_LOGOUT"); load_(true); wait(3); same(offer(), "Ton farm précédent est toujours en pause.\nLe garder ou l'arrêter ?"); click("Reprendre"); same(offer(), nil); same(active().paused, nil)

-- Back inside, only the question about leaving goes: not the one of a login, nor a boss that died during the 2 seconds
go("none", "Kalimdor", 1); passed(); fire("PLAYER_LOGOUT"); load_(true); wait(3); assert(offer():find("toujours en pause", 1, true) and find(bar(), "Rester en pause")); go("party", "Zul'Farrak", 209); wait(1); assert(offer():find("toujours en pause", 1, true), "not answered yet"); click("Reprendre"); same(active().paused, nil)
go("none", "Kalimdor", 1); passed(); wait(60); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; fire("PLAYER_ENTERING_WORLD", false, false); fire("BOSS_KILL", 600, "Ukorz"); wait(3); assert(offer():find("^Ukorz"))
go("none", "Kalimdor", 1); same(offer(), "Tu es sorti du donjon.\nArrêter le farm, ou le mettre en pause ?", "out with a boss offer still there"); go("party", "Zul'Farrak", 209); same(offer(), nil)
-- Continue answers what is on the screen, not what came since
wait(60); fire("BOSS_KILL", 600, "Ukorz"); wait(1); local seen = find(bar(), "Continuer"); now = now + .5; active().offer = "Autre question"; seen.scripts.OnClick(); same(offer(), "Autre question"); click("Continuer"); same(offer(), nil)
-- Two loading screens: the timer of the first says nothing, even when the ghost is not known yet
world.kind, world.id = "none", 1; fire("PLAYER_ENTERING_WORLD", false, false); now = now + 1.5; fire("PLAYER_ENTERING_WORLD", false, false); wait(.6); same(offer(), nil, "stale timer"); dead = true; wait(3); same(offer(), nil); dead = false; go("party", "Zul'Farrak", 209)
-- The character hidden at a real login: the question comes when the farm is found; not after a /reload
for _, login in ipairs({ true, false }) do
    fire("PLAYER_LOGOUT"); hidden["Player-1"] = true; load_(login); wait(3); same(bar() ~= nil, not login, "a /reload keeps the character"); hidden["Player-1"] = nil; go("party", "Zul'Farrak", 209)
    same(offer(), login and "Ton farm précédent est toujours en pause.\nLe garder ou l'arrêter ?" or nil); same(active().paused, login or nil); if login then click("Reprendre"); go("party", "Zul'Farrak", 209); same(offer(), nil, "once") end
end

-- Stop from the offer: nothing of the offers is kept in the farm
go("none", "Kalimdor", 1); local _, panel = offer(); click("Stop farm", panel); assert(not there()); local done = MurgoldDB.runs[#MurgoldDB.runs]; same(done.place, "Zul'Farrak"); same(done.offer, nil); same(done.away, nil); wait(1); assert(not bar().shown)

-- A dungeon that is not in the list: after each boss; no name readable
world.kind, world.name, world.id = "party", "Donjon inconnu", 999; rec(); loot(); fire("BOSS_KILL", 378, "Grubbis"); wait(1)
same(offer(), "Grubbis est mort.\nSi c'était le dernier boss, ramasse ton butin, puis clique sur Stop farm."); click("Continuer")
hidden["X"] = true; fire("BOSS_KILL", 379, "X"); wait(1); same(offer():match("^[^\n]+"), "Le boss est mort."); wait(5)
-- Stopped by the macro, then an answer on a panel that is still there: no error, and no question for the next farm
_, panel = offer(); SlashCmdList.MURGOLD("rec"); find(bar(), "Continuer").scripts.OnClick(); assert(not there()); wait(1); assert(not bar().shown); rec(); same(offer(), nil)

-- A death before any loot: the farm keeps its dungeon and its offer. Out alive, it follows the player
SlashCmdList.MURGOLD("rec"); wait(2); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; rec(); fire("BOSS_KILL", 600, "Ukorz"); wait(1); assert(offer():find("^Ukorz"))
dead = true; go("none", "Kalimdor", 1); fire("ZONE_CHANGED_NEW_AREA"); wait(1); assert(offer():find("^Ukorz"), "a ghost"); same(active().place, "Zul'Farrak"); same(active().kind, "dungeon")
go("party", "Zul'Farrak", 209); dead = false; fire("PLAYER_UNGHOST"); wait(3); assert(offer():find("^Ukorz")); same(active().instance, 209)
world.kind, world.name, world.id = "none", "Kalimdor", 1; fire("PLAYER_ENTERING_WORLD", false, false); wait(1); dead = true; wait(3); assert(offer():find("^Ukorz"), "a ghost, known after a second"); same(active().kind, "dungeon")
dead = false; fire("PLAYER_UNGHOST"); wait(3); same(offer(), nil, "alive outside"); same(active().place, "Tanaris"); same(active().kind, "world"); same(active().instance, nil); same(active().away, nil)
go("party", "Zul'Farrak", 209); same(active().place, "Zul'Farrak"); go("party", "Uldaman", 70); same(active().place, "Uldaman"); same(active().instance, 70); same(offer(), nil)
-- Paused by a login without loot it can go on anywhere, and takes the place outside
go("party", "Zul'Farrak", 209); fire("PLAYER_LOGOUT"); world.kind, world.name, world.id = "none", "Kalimdor", 1; load_(true); wait(3); assert(offer():find("toujours en pause", 1, true)); click("Reprendre"); wait(3); same(active().place, "Tanaris"); same(active().paused, nil); same(offer(), nil)

-- Out alive without loot: loot right after the loading screen, or a zone whose name comes late, does not keep the farm in the dungeon
local function out() world.kind, world.name, world.id = "none", "Kalimdor", 1; fire("PLAYER_ENTERING_WORLD", false, false) end
local function again() SlashCmdList.MURGOLD("rec"); wait(2); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; rec(); same(active().kind, "dungeon") end
again(); out(); wait(1); loot(); wait(3); same(active().kind, "world", "loot in the first seconds outside"); same(active().place, "Tanaris")
again(); local zoneName = GetRealZoneText; GetRealZoneText = function() return "" end; out(); wait(3); same(active().kind, "dungeon", "no name yet"); loot(); GetRealZoneText = zoneName; fire("ZONE_CHANGED_NEW_AREA"); wait(3); same(active().kind, "world"); same(active().place, "Tanaris")
again(); loot(); out(); wait(3); same(active().kind, "dungeon", "with loot from inside it stays"); same(active().place, "Zul'Farrak")
again(); out(); wait(1); loot(); go("party", "Zul'Farrak", 209); same(active().kind, "dungeon", "back in before the answer")
-- A roll won as a ghost is from the dungeon, also when the player comes back to life outside
again(); dead = true; out(); wait(3); loot(); wait(9); fire("ZONE_CHANGED_NEW_AREA"); wait(3); dead = false; fire("PLAYER_UNGHOST"); wait(3); same(active().kind, "dungeon", "won as a ghost"); same(active().place, "Zul'Farrak"); assert(offer():find("^Tu es sorti du donjon"))
-- The question waits for the name of the zone, then the farm has moved and there is none
again(); GetRealZoneText = function() return "" end; out(); wait(3); same(offer(), nil, "no name yet"); GetRealZoneText = zoneName; fire("ZONE_CHANGED_NEW_AREA"); wait(3); same(active().place, "Tanaris"); same(offer(), nil)
again(); GetRealZoneText = function() return "" end; out(); wait(3); wait(9); same(active().kind, "dungeon"); GetRealZoneText = zoneName; wait(3); same(active().place, "Tanaris", "without any event"); same(offer(), nil)
-- A farm of the open world takes a name that comes late too, without any event
GetRealZoneText = function() return "" end; fire("PLAYER_ENTERING_WORLD", false, false); world.zone = "Desolace"; GetRealZoneText = zoneName; wait(3); same(active().place, "Desolace"); world.zone = "Tanaris"
-- Back inside at a login that hides the character for a while: the question about leaving goes
again(); loot(); out(); wait(3); assert(offer():find("^Tu es sorti du donjon")); fire("PLAYER_LOGOUT"); hidden["Player-1"] = true; world.kind, world.name, world.id = "party", "Zul'Farrak", 209; load_(true); wait(4); assert(not bar()); hidden["Player-1"] = nil; walk(); wait(1); same(offer(), "Ton farm précédent est toujours en pause.\nLe garder ou l'arrêter ?"); wait(3); same(offer(), "Ton farm précédent est toujours en pause.\nLe garder ou l'arrêter ?", "inside again"); click("Reprendre"); same(active().paused, nil)
-- What the farm before was waiting for is not for the next one
again(); out(); SlashCmdList.MURGOLD("rec"); wait(2); world.kind, world.name, world.id = "party", "Uldaman", 70; rec(); loot(); out(); wait(3); same(active().place, "Uldaman")

-- A farm of the open world that enters a dungeon: the dungeon the player is in decides, not the farm
SlashCmdList.MURGOLD("rec"); wait(2); world.kind, world.name, world.id = "none", "Tanaris", 1; rec(); loot(); go("party", "Zul'Farrak", 209); same(active().kind, "world"); same(offer(), "Ton farm de Tanaris est toujours en cours.\nL'arrêter et enregistrer ce donjon ?"); click("Continuer"); same(active().kind, "world")
fire("BOSS_KILL", 595, "Theka"); wait(1); same(offer(), nil, "not the last one"); fire("BOSS_KILL", 600, "Ukorz"); wait(1); assert(offer():find("^Ukorz, le boss final")); click("Continuer"); go("none", "Tanaris", 1); same(offer(), nil, "a farm in the open world goes on")
-- Out of the dungeon without an answer: the offer goes, a ghost keeps it, and the question of a login stays until a dungeon asks more precisely
go("party", "Zul'Farrak", 209); wait(60); fire("BOSS_KILL", 600, "Ukorz"); wait(1); dead = true; go("none", "Tanaris", 1); assert(offer():find("^Ukorz")); dead = false; go("party", "Zul'Farrak", 209); assert(offer():find("^Ukorz")); go("none", "Tanaris", 1); same(offer(), nil)
fire("PLAYER_LOGOUT"); load_(true); wait(3); go("none", "Kalimdor", 1); same(offer(), "Ton farm précédent est toujours en pause.\nLe garder ou l'arrêter ?"); go("party", "Zul'Farrak", 209); assert(offer():find("^Ton farm de Tanaris est en pause")); go("none", "Tanaris", 1); same(offer(), nil); same(active().paused, true); wait(1); SlashCmdList.MURGOLD("pause"); same(active().paused, nil)
-- Logged out in the dungeon with that offer, back outside: the question of a login takes its place
go("party", "Zul'Farrak", 209); wait(60); fire("BOSS_KILL", 600, "Ukorz"); wait(1); fire("PLAYER_LOGOUT"); world.kind, world.name, world.id = "none", "Tanaris", 1; load_(true); wait(3); assert((offer() or ""):find("toujours en pause", 1, true), "asked"); click("Reprendre"); same(active().paused, nil)
-- A second dungeon in the same farm has its own last boss; Alcaz Prison has two
go("party", "Mortemines", 36); click("Continuer"); fire("BOSS_KILL", 600, "Ukorz"); wait(1); same(offer(), nil, "of another dungeon"); fire("BOSS_KILL", 2747, "VanCleef"); wait(1); assert(offer():find("^VanCleef, le boss final")); click("Continuer")
go("party", "Alcaz", 2994); click("Continuer"); fire("BOSS_KILL", 3415, "Le Questionneur"); wait(1); same(offer(), nil, "he may die before the last one"); fire("BOSS_KILL", 3409, "Zarla"); wait(1); assert(offer():find("^Zarla, le boss final")); click("Continuer")
-- The last boss of each dungeon and of each part of one, and one before it that asks nothing. Two ids of another version of the game are not taken for it
for _, one in ipairs({ { 33, 2755, 2754 }, { 34, 2760, 2759 }, { 36, 2747, 2746 }, { 43, 592, 591 }, { 47, 2778, 2777 }, { 48, 2910, 2767 }, { 70, 554, 553 }, { 90, 2772, 2940 }, { 109, 3584, 3583 }, { 129, 2785, 2784 }, { 189, 450, 449 }, { 209, 600, 599 },
    { 229, 275, 273 }, { 229, 3069, 3068 }, { 230, 2790, 2789 }, { 289, 2801, 2806 }, { 329, 478, 477 }, { 329, 484, 483 }, { 349, 429, 428 }, { 389, 2735, 2734 }, { 429, 346, 345 }, { 429, 361, 349 }, { 429, 368, 367 },
    { 2959, 3303, 3312 }, { 2970, 3479, 3511 }, { 2974, 3334, 3336 }, { 2998, 3482, 3644 }, { 2999, 3354, 3412 }, { 3001, 3502, 3600 }, { 3039, 3451, 3449 }, { 3065, 3496, 3494 } }) do
    local run = {}; ns.Offers.boss(run, one[1], one[3], "X"); same(run.offer, nil, one[1] .. " asks too early"); ns.Offers.boss(run, one[1], one[2], "X"); assert(ns.Offers.final(run.offer) == "X", one[1] .. " does not know its last boss")
end
SlashCmdList.MURGOLD("rec"); wait(2); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; rec(); loot(); go("party", "Ragefeu", 389); fire("BOSS_KILL", 2735, "Bazzalan"); wait(1); assert(offer():find("^Bazzalan, le boss final"), "a dungeon farm in another dungeon")
-- That offer stays through a loading screen in there, and gives way to the one of leaving at the way out; a boss of the open world asks nothing
go("party", "Ragefeu", 389); assert(offer():find("^Bazzalan")); go("none", "Tanaris", 1); same(offer(), "Tu es sorti du donjon.\nArrêter le farm, ou le mettre en pause ?", "of the farm that left its own dungeon"); fire("BOSS_KILL", 1, "Azuregos"); fire("BOSS_KILL", 600, "Ukorz"); wait(1); same(offer(), "Tu es sorti du donjon.\nArrêter le farm, ou le mettre en pause ?", "alive outside")
-- Dead and released when the group kills it: the dungeon of the farm. Its id hidden: also
SlashCmdList.MURGOLD("rec"); wait(2); world.kind, world.name, world.id = "party", "Zul'Farrak", 209; rec(); loot(); dead = true; go("none", "Tanaris", 1); fire("BOSS_KILL", 600, "Ukorz"); wait(1); assert(offer():find("^Ukorz, le boss final")); click("Continuer"); dead = false; go("party", "Zul'Farrak", 209)
go("none", "Tanaris", 1); go("none", "Kalimdor", 1); same(offer(), "Tu es sorti du donjon.\nArrêter le farm, ou le mettre en pause ?", "not answered: it stays through another loading screen"); go("party", "Zul'Farrak", 209)
wait(60); hidden[209] = true; fire("BOSS_KILL", 595, "Theka"); wait(1); same(offer(), nil, "still the list of the farm"); hidden[209] = nil; SlashCmdList.MURGOLD("rec"); wait(2); rec()

-- No loot yet, logged out at the door and back inside: the question comes for the new place
fire("PLAYER_LOGOUT"); world.kind, world.name, world.id = "party", "Uldaman", 70; load_(true); wait(3); assert(offer():find("^Ton farm de Zul'Farrak est en pause"), offer()); click("Rester en pause"); wait(1); SlashCmdList.MURGOLD("pause"); wait(3); same(bar().place.text, "Uldaman"); same(active().paused, nil); go("none", "Kalimdor", 1); same(offer(), nil, "a farm in the open world has no dungeon to leave")

-- Before the first loot the place follows the player, so an offer from the other place goes
world.kind, world.name, world.id = "party", "Donjon inconnu", 999; fire("PLAYER_ENTERING_WORLD", false, false); fire("BOSS_KILL", 378, "Grubbis"); wait(1); assert(offer()); go("none", "Kalimdor", 1); same(offer(), nil); same(active().kind, "world")
click("Stop"); same(active(), nil)

-- Moved, then a /reload: the bar comes back where it was; also when the farm stops in the middle of a drag
local function slot() same(bar().point[1], "TOPLEFT"); same(bar().point[3], "TOPLEFT"); return bar().point[2] end
rec(); same(slot().point[1], "TOP"); bar().scripts.OnDragStart(); slot().moved = { "LEFT", nil, "LEFT", 40, 90 }; bar().scripts.OnDragStop()
fire("PLAYER_LOGOUT"); load_(false); wait(1); same(slot().point[1], "LEFT"); same(slot().point[2], UIParent); same(slot().point[4], 40); same(slot().point[5], 90)
bar().scripts.OnDragStart(); slot().moved = { "RIGHT", nil, "RIGHT", -7, 8 }; click("Stop"); wait(1); same(MurgoldDB.bar[1], "RIGHT"); same(MurgoldDB.bar[4], 8)

-- The offer goes above the bar when there is no room below
world.kind, world.name, world.id = "party", "Donjon inconnu", 999; rec(); fire("BOSS_KILL", 378, "Grubbis"); wait(1); _, panel = offer(); same(panel.point[1], "TOP"); same(panel.text.point[3], -72, "below the name of the place"); same(find(panel, "Stop farm").point[5], 16); mouse = 179; wait(1); same(panel.point[1], "BOTTOM"); same(panel.point[5], 4); mouse = 180; wait(1); same(panel.point[1], "TOP")

-- A tooltip left open by Stop goes with the bar
local stop = find(bar(), "Stop"); stop.scripts.OnEnter(stop); assert(GameTooltip.shown); stop.scripts.OnHide(stop); assert(not GameTooltip.shown)
stop.scripts.OnMouseDown(); same(stop.kids[2].atlas, "128-RedButton-Left-Pressed"); stop.scripts.OnMouseUp(); same(stop.kids[2].atlas, "128-RedButton-Left")

print("ok")

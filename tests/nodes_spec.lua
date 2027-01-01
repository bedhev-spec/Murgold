-- The picture over the plant or the ore that the interact key would pick, and the settings it needs. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has = T.C, T.same, T.has
local ns, combat, asked, leaving = nil, false, 0, false

-- The settings: the player's own values, and the temporary ones over them. Only the temporary ones may be changed.
local NAMES = { "SoftTargetInteract", "SoftTargetInteractRange", "SoftTargetInteractArc", "SoftTargetIconGameObject", "SoftTargetIconInteract" }
local own, temp = {}, {}
local function known(name) assert(own[name], "no setting " .. tostring(name)); assert(not combat or leaving, "a setting changed in combat"); asked = asked + 1 end
C_CVar = { GetCVar = function(name) return temp[name] or own[name] end,
    SetTempCVar = function(name, value) known(name); assert(type(value) == "string"); temp[name] = value end,
    RemoveTempCVar = function(name) known(name); temp[name] = nil end }
local function values() local list = {}; for i, name in ipairs(NAMES) do list[i] = C_CVar.GetCVar(name) end return table.concat(list, " ") end
local function temporary() local n = 0; for _ in pairs(temp) do n = n + 1 end return n end
local DEFAULT, SET = "1 10 0 0 1", "3 15 2 1 1"
function InCombatLockdown() return combat end
local channel; function UnitChannelInfo(unit) assert(unit == "player"); return channel end
local function channels(on) channel = on and "Pêche" or nil; C.fire(on and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_CHANNEL_STOP", "player") end

-- The world: what the interact key would pick, and the nameplates. The secret ones say so.
local object, plates = nil, {}
local SECRET = setmetatable({}, { __tostring = function() return "secret" end })
function issecretvalue(value) return value == SECRET end
function UnitIsUnit(a, b) assert(b == "softinteract"); if object and object.secret then return SECRET end return object ~= nil and object.unit == a end
function UnitIsGameObject(unit) assert(unit == "softinteract"); return object ~= nil and not object.creature end
function SetUnitCursorTexture(texture, unit)
    assert(unit == "softinteract")
    if not (object and object.icon) then return false end
    texture:SetTexture("Cursor Crosshair_" .. object.icon .. "_64")
    return true
end
C_NamePlate = { GetNamePlates = function() local list = {}; for _, plate in pairs(plates) do list[#list + 1] = plate end return list end,
    GetNamePlateForUnit = function(unit) assert(unit ~= "softinteract", "not known to work"); return plates[unit] end }
local missing = {}
local atlas = C_Texture.GetAtlasInfo
C_Texture.GetAtlasInfo = function(name) if missing[name] then return end return name:find("^Crosshair_") and { width = 64, height = 64 } or atlas(name) end

-- A nameplate in the middle of the screen. small: the game's own icon on it; without it, Platynator drew the plate.
local function plate(unit, small)
    local p = CreateFrame("Frame", nil, UIParent); p:SetSize(110, 45); p:SetPoint("CENTER", UIParent, "CENTER", 200, 100)
    p.GetUnit = function() return unit end
    p.UnitFrame = CreateFrame("Frame", nil, p); p.UnitFrame:SetAllPoints(p); p.UnitFrame:SetShown(small == true)
    local icon = CreateFrame("Frame", nil, p.UnitFrame); icon:SetSize(24, 24); icon:SetPoint("BOTTOM", p.UnitFrame, "TOP", 0, -8); p.UnitFrame.SoftTargetFrame = icon
    plates[unit] = p
    return p
end
local function add(unit, small) local p = plate(unit, small); C.fire("NAME_PLATE_UNIT_ADDED", unit); return p end
local function remove(unit) local p = plates[unit]; C.fire("NAME_PLATE_UNIT_REMOVED", unit); plates[unit] = nil; p:Hide() end
local function pick(what) object = what; C.fire("PLAYER_SOFT_INTERACT_CHANGED", SECRET, SECRET) end
-- The medallion the player sees: its frame, its box and the icon in it.
local function medal()
    local disc
    C.each(function(w) if w.kind == "Texture" and tostring(w.file):find("Media\\Medal", 1, true) then assert(not disc, "only one"); disc = w end end)
    if disc then return disc.parent, C.box(disc.parent), disc.parent.icon.atlas or disc.parent.icon.file, disc end
end
local HERB, ORE = { unit = "nameplate1", icon = "UnableGatherHerbs" }, { unit = "nameplate2", icon = "UnableMine" }

-- After a login or a /reload: the temporary values are gone, as the game clears them, and nothing is on the screen.
local function start(saved, login)
    UIParent.kids, C.over, C.mouse, plates, object, temp = {}, nil, nil, {}, nil, {}
    MurgoldDB = saved
    T.load(login ~= false); ns = T.ns()
end
local function reset() own = {}; for i, value in ipairs({ "1", "10", "0", "0", "1" }) do own[NAMES[i]] = value end end
reset()

-- Off for a new player: no setting asked for, no picture
local lockdown = InCombatLockdown; InCombatLockdown = function() error("for nothing") end; start(nil); C.wait(10); InCombatLockdown = lockdown; add("nameplate1"); pick(HERB); channels(true); C.wait(1); local waiting = #C.timers; channels(false); same(#C.timers, waiting, "off: nothing to wait for"); C.wait(5); same(values(), DEFAULT); same(asked, 0); assert(not medal()); C.fire("PLAYER_LOGOUT"); same(asked, 0)

-- Chosen on the page, that says what it changes
local CARD = "Montrer une image sur les plantes et les minerais"
-- The last card of the page: the cards are scrolled to their end first.
local function choose(on) local view = select(3, C.find(CARD)).parent.parent.parent.parent; C.wheel(view, -10); C.press(CARD); same(MurgoldDB.nodes, on or nil) end
ns.open("opts"); local OURS = "À quelques mètres%. Active la touche d'interaction du jeu tant que c'est coché%."; assert(has(OURS))
choose(true); same(values(), SET); same(temporary(), 4, "the one that was already high enough is left alone")
for _, name in ipairs(NAMES) do assert(own[name] == ({ SoftTargetInteract = "1", SoftTargetInteractRange = "10", SoftTargetInteractArc = "0", SoftTargetIconGameObject = "0", SoftTargetIconInteract = "1" })[name], name) end
same(values(), SET); choose(false); same(values(), DEFAULT); same(temporary(), 0)
-- Off, it listens to nothing that comes often, and never takes away a value it did not set
for _, f in ipairs(C.frames) do assert(not f.events.PLAYER_SOFT_INTERACT_CHANGED and not f.events.NAME_PLATE_UNIT_ADDED and not f.events.NAME_PLATE_UNIT_REMOVED) end
local before = asked; ns.Nodes.sync(); same(asked, before); choose(true)

-- Over the plant: in the middle of the game's small icon, which it covers, in the colours of the theme, with the coloured icon
C.escape(); local p = add("nameplate1", true); pick(HERB)
local frame, box, icon, disc = medal(); assert(frame); same(frame.parent, p, "it goes with the nameplate"); same(icon, "Crosshair_GatherHerbs_64"); same(box[3], 46); same(box[4], 46)
local small = C.box(p.UnitFrame.SoftTargetFrame); same(box[1] + 23, small[1] + 12); same(box[2] + 23, small[2] + 12); same(table.concat(disc.tint, " ", 1, 3), table.concat(ns.Skin.color.medal, " ", 1, 3))
assert(not frame.mouse and not frame.clicks and not next(frame.scripts), "a click goes through it"); same(frame.strata, "LOW"); local b, d = C.box(frame.icon), C.box(disc); same(b[1] + b[3] / 2, box[1] + 23); same(b[2] + b[4] / 2, box[2] + 23); same(d[2] + 28, box[2] + 23, "the middle of the disc in its texture")
-- Ore, with Platynator: over the place of its icon
p = add("nameplate2"); pick(ORE); frame, box, icon = medal(); same(frame.parent, p); same(icon, "Crosshair_Mine_64"); same(box[2] + 23, C.box(p)[2] + 45 / 2 - 46); same(box[1] + 23, C.box(p)[1] + 55)
-- One frame and its two textures, whatever is picked
local made = C.made; for _ = 1, 20 do pick(HERB); pick(ORE) end; same(C.made, made); assert(medal())
-- Something else: nothing. Then a plant again
for _, one in ipairs({ { unit = "nameplate2", icon = "Mail" }, { unit = "nameplate2", icon = "Interact" }, { unit = "nameplate2" }, { unit = "nameplate2", icon = "UnableMine", creature = true }, { unit = "nameplate2", icon = "UnableMine", secret = true } }) do pick(ORE); assert(medal()); pick(one); assert(not medal(), one.icon) end
pick(nil); assert(not medal()); pick(HERB); assert(medal())
-- The client without the coloured art: the icon it gave
missing["Crosshair_GatherHerbs_64"] = true; pick(HERB); same(select(3, medal()), "Cursor Crosshair_UnableGatherHerbs_64"); same(table.concat(frame.icon.coord, " "), "0 1 0 1"); missing = {}
-- The nameplate that comes after the event, or goes before it
remove("nameplate1"); assert(not medal()); pick(HERB); assert(not medal(), "no nameplate yet"); add("nameplate3"); assert(not medal(), "another one"); p = add("nameplate1"); same(medal().parent, p)
remove("nameplate3"); assert(medal(), "the one of something else"); remove("nameplate1"); assert(not medal()); p:Show(); assert(not medal(), "the game uses a nameplate again for a creature"); object = { unit = "nameplate1", icon = "Mail" }; add("nameplate1"); assert(not medal())

-- Off: at once, also in combat. The settings wait for the end of the fight
pick(HERB); assert(medal()); ns.open("opts"); combat = true; choose(false); assert(not medal()); same(values(), SET); pick(HERB); assert(not medal()); combat = false; C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); same(values(), DEFAULT)
combat = true; choose(true); same(values(), DEFAULT); choose(false); choose(true); combat = false; C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); same(values(), SET); local count = asked; C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); same(asked, count, "once"); for _, f in ipairs(C.frames) do assert(not f.events.PLAYER_REGEN_ENABLED, "nothing left to wait for") end

-- At logout nothing is left over the player's values, also in combat
combat, leaving = true, true; C.fire("PLAYER_LOGOUT"); same(temporary(), 0); combat, leaving = false, false
-- The next login and a /reload: set again, after the game cleared them. In combat: after it
for _, login in ipairs({ true, false }) do start({ v = 1, nodes = true }, login); same(values(), DEFAULT); C.wait(3); same(values(), SET) end
combat = true; start({ v = 1, nodes = true }); C.wait(3); same(values(), DEFAULT); combat = false; C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); same(values(), SET)
-- The game loads the settings late, and clears them only then
start({ v = 1, nodes = true }); C.wait(3); same(values(), SET); temp = {}; C.fire("VARIABLES_LOADED"); C.wait(3); same(values(), SET); start({ v = 1 }); C.fire("VARIABLES_LOADED"); C.wait(3); same(values(), DEFAULT); local db = MurgoldDB; MurgoldDB = nil; C.fire("VARIABLES_LOADED"); MurgoldDB = db; start({ v = 1, nodes = true }); C.wait(3)
-- A value the player changes during the game stays, through loading screens and fights
own.SoftTargetInteractRange, temp.SoftTargetInteractRange = "5", nil; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(5); C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); same(values(), "3 5 2 1 1"); reset()
-- Values that are high enough already are left alone, and stay when it is turned off
own.SoftTargetInteractRange, own.SoftTargetInteract, own.SoftTargetIconGameObject = "20", "3", "1"; start({ v = 1, nodes = true }); C.wait(3); same(values(), "3 20 2 1 1"); same(temporary(), 1); ns.open("opts"); choose(false); same(values(), "3 20 0 1 1"); reset()
-- A setting this client does not have: the others are set
own.SoftTargetInteractArc = nil; start({ v = 1, nodes = true }); C.wait(3); same(temp.SoftTargetInteractRange, "15"); same(temp.SoftTargetInteractArc, nil); reset()

-- The gamepad: the game sets these itself. Nothing is changed or taken away, and nothing is drawn; back to the mouse, set again
start({ v = 1, nodes = true }); C.wait(3); add("nameplate1"); pick(HERB); assert(medal())
Enum.InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 }; local style = 1; C_InputInterfaceStyle = { GetCurrentStyle = function() return style end }
temp = { SoftTargetInteract = "1", SoftTargetInteractRange = "20", SoftTargetInteractArc = "1", SoftTargetIconGameObject = "1" }; count = asked; C.fire("INPUT_DEVICE_INTERFACE_TRANSITION", 1, 0); pick(HERB); assert(not medal()); C.wait(3); same(values(), "1 20 1 1 1"); MurgoldDB.nodes = nil; ns.Nodes.sync(); same(values(), "1 20 1 1 1"); same(asked, count)
MurgoldDB.nodes, style, temp = true, 0, {}; C.fire("INPUT_DEVICE_INTERFACE_TRANSITION", 0, 1); C.wait(3); same(values(), SET); pick(HERB); assert(medal()); C_InputInterfaceStyle = nil

-- Blackthornes_Farmer shows its own: Murgold keeps out, and says so
local THEIRS = "Blackthornes_Farmer règle déjà la touche d'interaction : Murgold ne montre rien%."
for _, one in ipairs({ { true, {} }, { true, { nodeSparkle = true } }, { true, { nodeSparkle = false, lootBeacon = true } }, { true, { nodeSparkle = false, oneKeyFishing = true } }, { false, { nodeSparkle = false } }, { false, { nodeSparkle = false, lootBeacon = false } }, { false, nil } }) do
    BlackthornesFarmer, BlackthornesFarmerDB = {}, one[2]; start({ v = 1, nodes = true }); C.wait(3); add("nameplate1"); pick(HERB); ns.open("opts")
    same(values(), one[1] and DEFAULT or SET); same(medal() ~= nil, not one[1]); same(has(THEIRS), one[1]); same(has(OURS), not one[1])
end
-- Its card is grey then and takes no click: the choice is kept
do
    local function tint() return table.concat(select(3, C.find(CARD)).tint, " ", 1, 3) end
    local function is(name) same(tint(), table.concat(ns.Skin.color[name], " ", 1, 3)) end
    for _, choice in ipairs({ false, true }) do
        choose(choice); assert(T.checked(CARD) == choice); is("option"); BlackthornesFarmerDB = { nodeSparkle = true }; ns.Window.draw()
        same(T.checked(CARD), choice); is("muted"); assert(has(THEIRS) and not has(OURS)); local grey; C.each(function(w) grey = grey or w.kind == "Line" and math.abs(w.color[1] - 0x88 / 255) < .01 end, T.card(CARD)); same(grey or false, choice, "a grey check"); C.press(CARD); same(MurgoldDB.nodes, choice or nil); same(T.checked(CARD), choice)
        BlackthornesFarmerDB = nil; ns.Window.draw(); same(T.checked(CARD), choice); is("option"); assert(has(OURS) and not has(THEIRS))
    end
    C.wait(3); pick(HERB)
end
-- Told to during the game: the next thing that is picked is theirs, and the settings are given back
assert(medal()); BlackthornesFarmerDB = { nodeSparkle = true }; pick(HERB); assert(not medal()); same(values(), DEFAULT)
-- And no longer: the page that says so also does it
C.escape(); BlackthornesFarmerDB = { nodeSparkle = false }; C.wait(5); same(values(), DEFAULT); ns.open("opts"); assert(has(OURS)); same(values(), SET); pick(HERB); assert(medal()); BlackthornesFarmer, BlackthornesFarmerDB = nil, nil

-- BetterFishing: its own values for the time of a cast, then what it read when it was loaded. What a written value does under a temporary one is not known:
-- it stays below it, or takes its place
local function write(over, list) for i, name in ipairs(NAMES) do if over and temp[name] then temp[name] = list[i] else own[name] = list[i] end end end
local THEIR, BACK = { "3", "60", "2", "1", "1" }, { "1", "10", "0", "0", "1" }
for _, way in ipairs({ { false, false }, { false, true }, { true, false }, { true, true } }) do
    local over, first = way[1], way[2] -- first: it hears of the cast before Murgold
    reset(); start({ v = 1, nodes = true }); C.wait(3); same(values(), SET)
    local function cast() if first then write(over, THEIR) end; channels(true); if not first then write(over, THEIR) end; C.wait(1); same(values(), "3 60 2 1 1", "theirs") end
    cast(); C.wait(10); C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); same(values(), "3 60 2 1 1", "the end of a fight is not the end of the cast")
    -- Cast again at once: still theirs
    channels(false); write(over, BACK); C.wait(1); cast(); C.wait(5); same(values(), "3 60 2 1 1")
    channels(false); write(over, BACK); C.wait(3); same(values(), SET); ns.open("opts"); choose(false); same(values(), DEFAULT); same(temporary(), 0)
end
-- Without it, any channel: the player's values, then the ones of the picture. In a fight nothing is changed. Turned off meanwhile, it can be turned on again
reset(); start({ v = 1, nodes = true }); C.wait(3); channels(true); C.wait(1); same(values(), DEFAULT); channels(false); C.wait(3); same(values(), SET)
combat = true; channels(true); C.wait(1); channels(false); C.wait(3); combat = false; C.fire("PLAYER_REGEN_ENABLED"); C.wait(3); same(values(), SET)
channels(true); C.wait(1); ns.open("opts"); choose(false); choose(true); same(values(), DEFAULT); channels(false); C.wait(3); same(values(), SET)

-- The player changed one of them, then channels and turns it off: none of the others stays
temp.SoftTargetInteract = nil; channels(true); C.wait(1); choose(false); channels(false); C.wait(5); same(values(), DEFAULT); same(temporary(), 0); choose(true)
-- The player raises one of them: it stays, and the others still give way
temp.SoftTargetInteractRange, own.SoftTargetInteractRange = nil, "20"; channels(true); C.wait(1); channels(false); C.wait(3); same(values(), "3 20 2 1 1")
channels(true); C.wait(1); same(values(), "1 20 0 0 1", "gives way again"); channels(false); C.wait(3); same(values(), "3 20 2 1 1")
own.SoftTargetInteractRange = "10"; channels(true); C.wait(1); channels(false); C.wait(3); same(values(), SET)
-- Another channel within the delay: the player's values stay until its end
channels(true); C.wait(1); channels(false); C.wait(1); channels(true); C.wait(5); same(values(), DEFAULT); channels(false); C.wait(3); same(values(), SET)

-- A farm is never touched: it starts and stops while every call of the picture fails
start({ v = 1, nodes = true }); C.wait(3); add("nameplate1"); local cursor = SetUnitCursorTexture; SetUnitCursorTexture = function() error("client") end
C.expects = true; SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current()); pick(HERB); assert(#C.reported > 0 and not medal()); C.wait(5); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil); SetUnitCursorTexture = cursor; C.expects = nil

print("ok")

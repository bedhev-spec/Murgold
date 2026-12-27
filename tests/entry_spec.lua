-- Alone at the entrance of a dungeon: the question, when it comes, when it does not, when it goes. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world = T.C, T.same, T.has, T.world
T.load(true)
local ns
local QUESTION = "Commencer un farm en solo %?"
local function asked() return has(QUESTION) and (has("Zul'Farrak") or has("Uldaman")) end
local function screen(login, reload) C.fire("PLAYER_ENTERING_WORLD", login or false, reload or false) end
local function into(name, id) world.kind, world.name, world.id = "party", name or "Zul'Farrak", id or 209; screen() end
local function outside() world.kind, world.dead = "none", nil; screen(); C.wait(2) end
local function fresh(login) world.kind, world.dead, world.group, MurgoldDB = "none", nil, nil, nil; T.load(login ~= false); ns = T.ns(); C.wait(2) end

-- Comes after the loading screen, not during it
fresh(); into(); C.wait(1); assert(not asked()); C.wait(1); assert(asked()); assert(has("Start farm") and has("Non merci"))
-- Yes: the farm starts, the question goes, the farm bar takes its place
C.press("Start farm"); assert(not asked()); same(ns.Recorder.current().place, "Zul'Farrak"); C.wait(1); assert(has("Stop farm"))
-- No: not again in this visit, but at the next one
fresh(); into(); C.wait(2); C.press("Non merci"); assert(not asked() and not ns.Recorder.current()); screen(); C.wait(2); assert(not asked(), "the next floor"); C.wait(60); assert(not asked())
outside(); into(); C.wait(2); assert(asked(), "next visit")
-- Without an answer: gone at the way out, in a group, or when a farm starts another way
outside(); assert(not asked()); into(); C.wait(2); world.group = 2; C.wait(1); assert(not asked()); world.group = nil; C.wait(1); assert(not asked(), "does not come back")
outside(); into(); C.wait(2); assert(asked()); C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(1); assert(not asked())

-- Not asked: in a group, with a farm in progress, in the open world, in a battleground, when the option is off
fresh(); world.group = 3; into(); C.wait(2); assert(not asked())
fresh(); C.wait(5); SlashCmdList.MURGOLD("rec"); into(); C.wait(2); assert(ns.Recorder.current() and not asked())
fresh(); world.kind, world.name = "pvp", "Goulet"; screen(); C.wait(2); assert(not has(".*" .. QUESTION))
fresh(); MurgoldDB.quiet = true; into(); C.wait(2); assert(not asked()); MurgoldDB.quiet = nil
-- A number the game hides is not "alone"
fresh(); C.hidden[0] = true; world.group = 0; into(); C.wait(2); assert(not asked()); C.hidden[0] = nil
-- Not asked with a gamepad; nor when the game hides if this is a dungeon
Enum.InputDeviceInterfaceType, C_InputInterfaceStyle = { Gamepad = 2 }, { GetCurrentStyle = function() return 2 end }; fresh(); into(); C.wait(2); assert(not asked(), "gamepad"); C_InputInterfaceStyle = nil; screen(); outside(); into(); C.wait(2); assert(asked())
local real, veil = IsInInstance, {}; C.hidden[veil] = true; fresh(); IsInInstance = function() return veil end; into(); C.wait(2); assert(not asked(), "hidden place"); IsInInstance = real

-- Not an entrance: a login or a /reload inside. The next dungeon is.
fresh(); world.kind = "party"; T.load(true); C.wait(2); assert(not asked(), "login"); T.load(false); C.wait(2); assert(not asked(), "/reload")
outside(); into("Uldaman", 70); C.wait(2); assert(asked())
-- A login, then a loading screen before its look: still the login
world.kind, world.name, world.id = "party", "Zul'Farrak", 209; T.load(true); C.wait(1); screen(); C.wait(2); assert(not asked())

-- A death: the ghost runs back in, that is the same visit. A ghost that enters another dungeon is not.
fresh(); into(); C.wait(2); C.press("Non merci"); world.dead = true; world.kind = "none"; screen(); C.wait(2); into(); C.wait(2); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(2); assert(not asked())
-- Alive again outside, at the spirit healer: then it is another visit
world.dead = true; world.kind = "none"; screen(); C.wait(2); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(2); into(); C.wait(2); assert(asked())
-- Out and in again within the wait of a look, as after a reset at the door: another visit
C.press("Non merci"); world.kind = "none"; screen(); C.wait(1); into(); C.wait(2); assert(asked()); C.press("Non merci")
-- A death with two loading screens outside is still the same visit
world.dead = true; world.kind = "none"; screen(); C.wait(1); screen(); C.wait(2); into(); C.wait(2); world.dead = nil; assert(not asked())
-- From one dungeon straight into another
into("Uldaman", 70); C.wait(2); assert(has(QUESTION) and has("Uldaman") and not has("Zul'Farrak"))

-- Two screens in a row: one look, after the last one. Two copies of a name are two dungeons.
fresh(); into(); C.wait(1.5); screen(); C.wait(1); assert(not asked(), "still loading"); C.wait(1); assert(asked())
C.press("Non merci"); into("Zul'Farrak", 210); C.wait(2); assert(asked())

-- A double click on Start farm, with the bar in the same place between the two clicks, stops nothing
fresh(); MurgoldDB.bar = { "BOTTOMRIGHT", "BOTTOMRIGHT", -100, 200 }; into(); C.wait(2); local sx, sy = C.find("Start farm"); sy = sy + 10; C.click(sx, sy); for _, t in ipairs(C.tickers) do t.fn() end
local under = C.box(select(3, C.find("Stop farm")).parent); assert(sx > under[1] and sx < under[1] + under[3] and sy > under[2] and sy < under[2] + under[4], "the second click is on Stop farm"); C.click(sx, sy); assert(ns.Recorder.current(), "still going")
C.wait(1); C.press("Stop farm"); assert(not ns.Recorder.current())

-- Where the farm bar was put
fresh(); MurgoldDB.bar = { "TOPLEFT", "TOPLEFT", 100, -200 }; into(); C.wait(2); local _, _, text = C.find(QUESTION); same(C.box(text.parent)[1], 100); same(C.box(text.parent)[2], 200)
local x, y = C.find("Non merci"); C.move(x, y); assert(T.tooltip():find("Murgold > Réglages.", 1, true))

-- As narrow as its text and its buttons, everything centred; a long name does not make it wider than the farm bar
local function box() return C.box(select(3, C.find(".*" .. QUESTION)).parent) end
local function middle(what, why) local b = C.box(select(3, C.find(what)).parent); return b[1] + b[3] / 2 end
fresh(); into("Uldaman", 70); C.wait(2); local b = box(); same(b[3], 272); local mid = b[1] + b[3] / 2
same(math.floor(mid - middle("Non merci") + .5), 58); same(math.floor(middle("Start farm") - mid + .5), 58)
into("Un donjon au nom vraiment très long, bien plus long que la barre du farm", 71); C.wait(2); same(box()[3], ns.Prompt.WIDTH); same(C.box(select(3, C.find("Un donjon.*")))[3], ns.Prompt.WIDTH - 46, "the name stays inside")
-- The space over the name, under it, over the buttons and under them; also with a name on two lines
local function spaces(name)
    local p, title, text = box(), C.box(select(3, C.find(name))), C.box(select(3, C.find(QUESTION))); local b = C.box(select(3, C.find("Start farm")).parent)
    for i, one in ipairs({ { title[2] - p[2], 24 }, { text[2] - title[2] - title[4], 8 }, { b[2] - text[2] - text[4], 16 }, { p[2] + p[4] - b[2] - b[4], 24 } }) do assert(math.abs(one[1] - one[2]) < .01, i .. ": " .. one[1]) end
    assert(select(3, C.find(name)).font > select(3, C.find(QUESTION)).font, "the name is larger")
    return title[4]
end
local two = spaces("Un donjon.*"); into("Zul'Farrak", 209); C.wait(2); assert(spaces("Zul'Farrak") < two)
into("Uldaman", 70); C.wait(2); same(box()[3], b[3], "narrow again")

-- Moved: it comes back there, at the next visit and after a /reload, and the farm bar keeps its own place
local function panel() return select(3, C.find(".*" .. QUESTION)).parent end
fresh(); MurgoldDB.bar = { "TOPLEFT", "TOPLEFT", 100, -200 }; into(); C.wait(2); panel().scripts.OnDragStart(); panel().moved = { "TOPLEFT", "TOPLEFT", 40, -30 }; panel().scripts.OnDragStop()
C.press("Non merci"); same(MurgoldDB.bar[3], 100); outside(); into(); C.wait(2); same(box()[1], 40); same(box()[2], 30)
outside(); T.load(false); C.wait(2); into(); C.wait(2); same(box()[1], 40); same(box()[2], 30)
-- Never moved: it follows the farm bar, also one moved since the last question
fresh(); into(); C.wait(2); C.press("Non merci"); MurgoldDB.bar = { "TOPLEFT", "TOPLEFT", 300, -400 }; outside(); into(); C.wait(2); same(box()[1], 300); same(box()[2], 400); same(MurgoldDB.ask, nil)
-- Gone in the middle of a drag: the place is kept
panel().scripts.OnDragStart(); panel().moved = { "TOPLEFT", "TOPLEFT", 70, -50 }; world.group = 2; C.wait(1); assert(not has(".*" .. QUESTION)); same(MurgoldDB.ask[3], 70); world.group = nil

print("ok")

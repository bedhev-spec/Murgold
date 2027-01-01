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
local function answer(text) C.wait(1); C.press(text) end -- a question counts a click half a second after it came

-- Comes after the loading screen, not during it
fresh(); into(); C.wait(1); assert(not asked()); C.wait(1); assert(asked()); assert(has("Start farm") and has("Non merci"))
-- Not a click that was for what was there before
C.press("Start farm"); assert(asked() and not ns.Recorder.current(), "at once"); C.wait(.4); C.press("Start farm"); assert(asked() and not ns.Recorder.current(), "after .4")
-- Yes: the farm starts, the question goes, the farm bar takes its place
answer("Start farm"); assert(not asked()); same(ns.Recorder.current().place, "Zul'Farrak"); C.wait(1); assert(has("Stop"))
-- No: not again in this visit, but at the next one
fresh(); into(); C.wait(2); answer("Non merci"); assert(not asked() and not ns.Recorder.current()); screen(); C.wait(2); assert(not asked(), "the next floor"); C.wait(60); assert(not asked())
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
fresh(); into(); C.wait(2); answer("Non merci"); world.dead = true; world.kind = "none"; screen(); C.wait(2); into(); C.wait(2); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(2); assert(not asked())
-- Alive again outside, at the spirit healer: then it is another visit
world.dead = true; world.kind = "none"; screen(); C.wait(2); world.dead = nil; C.fire("PLAYER_UNGHOST"); C.wait(2); into(); C.wait(2); assert(asked())
-- Out and in again within the wait of a look, as after a reset at the door: another visit
answer("Non merci"); world.kind = "none"; screen(); C.wait(1); into(); C.wait(2); assert(asked()); answer("Non merci")
-- A death with two loading screens outside is still the same visit
world.dead = true; world.kind = "none"; screen(); C.wait(1); screen(); C.wait(2); into(); C.wait(2); world.dead = nil; assert(not asked())
-- From one dungeon straight into another
into("Uldaman", 70); C.wait(2); assert(has(QUESTION) and has("Uldaman") and not has("Zul'Farrak"))

-- Two screens in a row: one look, after the last one. Two copies of a name are two dungeons.
fresh(); into(); C.wait(1.5); screen(); C.wait(1); assert(not asked(), "still loading"); C.wait(1); assert(asked())
answer("Non merci"); into("Zul'Farrak", 210); C.wait(2); assert(asked())

-- A double click on Start farm, with the bar in the same place between the two clicks, stops nothing
fresh(); MurgoldDB.bar = { "BOTTOMRIGHT", "BOTTOMRIGHT", -100, 200 }; T.load(true); ns = T.ns(); C.wait(2); into(); C.wait(2); C.wait(1); local sx, sy = C.find("Start farm"); sx, sy = sx + 60, sy + 10; C.click(sx, sy); for _, t in ipairs(C.tickers) do t.fn() end
local under = C.box(select(3, C.find("Stop")).parent); assert(sx > under[1] and sx < under[1] + under[3] and sy > under[2] and sy < under[2] + under[4], "the second click is on Stop"); C.click(sx, sy); assert(ns.Recorder.current(), "still going")
-- Nor opens the graph: its arrow is under the middle of Start farm
local arrow = C.box(select(3, C.find("Stop")).parent.parent.more); sx = sx - 60; assert(sx > arrow[1] and sx < arrow[1] + arrow[3], "on the arrow"); C.click(sx, sy); same(MurgoldDB.graph, nil); C.wait(1); C.click(sx, sy); same(MurgoldDB.graph, true, "a second later it opens")
C.wait(1); C.press("Stop"); assert(not ns.Recorder.current())

-- Where the farm bar was put
local function panel() return select(3, C.find("Start farm")).parent.parent end
local function box() return C.box(panel()) end
fresh(); MurgoldDB.bar = { "TOPLEFT", "TOPLEFT", 100, -200 }; into(); C.wait(2); same(box()[1], 100); same(box()[2], 200)
local x, y = C.find("Non merci"); C.move(x, y); assert(T.tooltip():find("Murgold > Réglages > Farms.", 1, true))

-- As in the approved picture: the name over the dungeon, a line, the question, then both buttons over the whole width
local function picture()
    local list, p = {}, box()
    C.each(function(w) if w.kind == "Texture" and w:IsVisible() and tostring(w.file):find("LFG") then list[#list + 1] = w end end, panel())
    if list[1] then local b = C.box(list[1]); same(("%.0f %.0f %.0f %.0f"):format(b[1] - p[1], b[2] - p[2], b[3], b[4]), "2 2 336 56", "inside the thin line") end
    return #list, list[1] and list[1].file:match("BACKGROUND%-(.*)")
end
local function placed(name)
    local p, out = box(), {}
    for _, what in ipairs({ name, QUESTION }) do local b = C.box(select(3, C.find(what))); same(b[1] - p[1], 18, "left"); assert(b[1] + b[3] <= p[1] + p[3] - 18 + .01, "stays inside"); out[#out + 1] = b[2] + b[4] / 2 - p[2] end
    for _, what in ipairs({ "Non merci", "Start farm" }) do local b = C.box(select(3, C.find(what)).parent); out[#out + 1] = b[1] - p[1]; out[#out + 1] = b[3]; same(p[2] + p[4] - b[2] - b[4], 16); same(b[4], 32) end
    assert(select(3, C.find(name)).font > select(3, C.find(QUESTION)).font, "the name is larger")
    local ground, line; C.each(function(w) if w.kind == "Texture" and w.color and w:IsVisible() then local b = C.box(w); if b[3] == 336 and b[4] == 56 then ground = true elseif b[3] == 336 and b[4] == 1 then line = b[2] - p[2] end end end, panel())
    assert(ground, "a ground, also without a picture"); same(math.floor(line + .5), 58, "the line under it")
    return ("%.0f %.0f | %.0f %.0f | %.0f %.0f | %.0f %.0f"):format(p[3], p[4], unpack(out))
end
local LAYOUT = "340 147 | 30 80 | 18 148 | 174 148"
for _, theme in ipairs({ "murgold", "forever" }) do
    fresh(); MurgoldDB.theme = theme; T.load(true); ns = T.ns(); C.wait(2); into("Uldaman", 70); C.wait(2); same(placed("Uldaman"), LAYOUT, theme); local count, file = picture(); same(count, 1); same(file, "Uldaman")
    -- Another dungeon: its own picture. One without any, and one whose number the game hides: the same panel
    into("Zul'Farrak", 209); C.wait(2); count, file = picture(); same(count, 1); same(file, "ZulFarak")
    into("Un donjon au nom vraiment très long, bien plus long que la barre du farm", 999); C.wait(2); same(picture(), 0); same(placed("Un donjon.*"), LAYOUT, "a long name")
    into("Uldaman", 70); C.wait(2); same(picture(), 1); world.kind, world.name, world.id = "party", "Zul'Farrak", nil; screen(); C.wait(2); same(picture(), 0); same(placed("Zul'Farrak"), LAYOUT)
end
-- An error with the picture is told, and the question is there all the same
C.expects = true; fresh(); ns.PlaceArt.file = function() error("no picture") end; into(); C.wait(2); assert(asked() and has("Non merci")); assert(#C.reported >= 1); for k in pairs(C.reported) do C.reported[k] = nil end; answer("Start farm"); assert(ns.Recorder.current()); C.expects = nil

-- An error in its first drawing: nothing is left half drawn
C.expects = true; fresh(); ns.Text.place = function() error("x") end; into(); pcall(C.wait, 2); assert(not has("Start farm") and not has("Non merci")); C.expects = nil

-- Moved: it comes back there, at the next visit and after a /reload, and the farm bar keeps its own place
fresh(); MurgoldDB.bar = { "TOPLEFT", "TOPLEFT", 100, -200 }; into(); C.wait(2); panel().scripts.OnDragStart(); panel().moved = { "TOPLEFT", "TOPLEFT", 40, -30 }; panel().scripts.OnDragStop()
answer("Non merci"); same(MurgoldDB.bar[3], 100); outside(); into(); C.wait(2); same(box()[1], 40); same(box()[2], 30)
outside(); T.load(false); C.wait(2); into(); C.wait(2); same(box()[1], 40); same(box()[2], 30)
-- Never moved: it follows the farm bar, also one moved since the last question
fresh(); into(); C.wait(2); answer("Non merci"); MurgoldDB.bar = { "TOPLEFT", "TOPLEFT", 300, -400 }; outside(); into(); C.wait(2); same(box()[1], 300); same(box()[2], 400); same(MurgoldDB.ask, nil)
-- Gone in the middle of a drag: the place is kept
panel().scripts.OnDragStart(); panel().moved = { "TOPLEFT", "TOPLEFT", 70, -50 }; world.group = 2; C.wait(1); assert(not has(".*" .. QUESTION)); same(MurgoldDB.ask[3], 70); world.group = nil

print("ok")

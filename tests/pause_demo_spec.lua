-- The presentation of the pause: when it comes, when it goes, and that its bar is only a picture. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world = T.C, T.same, T.has, T.world
world.presents = true
local combat, SECRET = false, {}
C.hidden[SECRET] = true
function InCombatLockdown() return combat end
local ns
local NAME, WORDS = "Farm d'exemple", "Tu peux maintenant mettre un farm en pause avec Murgold%.\n.*monde ouvert%."

local function login(save)
    combat, world.dead, world.kind, world.name, world.id = false, nil, "none", "Kalimdor", 1
    MurgoldDB = save or { v = 1, miniSeen = true, runs = { T.farm(1, "Tanaris", "world", 60, 3600) } }
    T.load(true); ns = T.ns()
end
-- Time as in the game: the timers, then a picture on the screen. Never both bars in one.
local function shown() return has(NAME) end
local function seconds(n) for _ = 1, n do C.wait(1); C.frame(); assert(not (shown() and ns.Recorder.current()), "beside a farm") end end
local function picture() return select(3, C.find(NAME)).parent end
local function text(value) if type(value) ~= "table" then return tostring(value) end local keys, list = {}, {}; for key in pairs(value) do keys[#keys + 1] = key end; table.sort(keys, function(a, b) return tostring(a) < tostring(b) end); for i, key in ipairs(keys) do list[i] = tostring(key) .. "=" .. text(value[key]) end return "{" .. table.concat(list, ",") .. "}" end

for _, theme in ipairs({ "forever", "modern" }) do
    -- It comes after five calm seconds, with its text, and is seen from then on
    login({ v = 1, theme = theme, miniSeen = true, runs = { T.farm(1, "Tanaris", "world", 60, 3600) } }); seconds(4); assert(not shown()); same(MurgoldDB.pauseSeen, nil); seconds(3); assert(shown() and has(WORDS) and has("OK"), theme); same(MurgoldDB.pauseSeen, true)
    same(#C.reported, 0, tostring(C.reported[1]))
    -- The red light, then the pause for one second, and again
    local states = {}
    for _ = 1, 70 do C.wait(.1); C.frame(); local now = has("En pause"); if now ~= (states[#states] or {})[1] then states[#states + 1] = { now, 0 } end; states[#states][2] = states[#states][2] + 1 end
    assert(#states >= 4, "a loop"); for i = 2, #states - 1 do local long = states[i][1] and 10 or 24; assert(math.abs(states[i][2] - long) <= 1, states[i][2]) end

    -- A picture: nothing in it is a button or takes the mouse, and a click anywhere on it changes nothing
    local mock = picture(); local box = C.box(mock); same(box[3], 410); same(box[4], 42)
    local function dead(w) for _, kid in ipairs(w.kids or {}) do if not kid.yes then assert(kid.kind ~= "Button" and not kid.mouse, "takes the mouse"); if kid.scripts then assert(not kid.scripts.OnClick and not kid.scripts.OnMouseDown and not kid.scripts.OnMouseUp and not kid.scripts.OnEnter) end; dead(kid) end end end
    assert(not mock.mouse); dead(mock)
    local before = text(MurgoldDB)
    for x = box[1] + 3, box[1] + box[3] - 3, 9 do for y = box[2] + 4, box[2] + box[4] - 4, 8 do local ok, why = pcall(C.click, x, y); assert(not ok and why:find("nothing to click"), "something takes the mouse") end end
    same(text(MurgoldDB), before, "a click on the picture"); same(ns.Recorder.current(), nil); assert(shown())
    -- OK closes it for good: in this session, after a /reload and after a login
    C.press("OK"); assert(not shown() and not has(WORDS)); seconds(20); assert(not shown())
    for _, again in ipairs({ false, true }) do T.load(again); ns = T.ns(); seconds(20); assert(not shown(), "again") end
end
-- A /reload before the answer: seen
login(); seconds(8); assert(shown()); T.load(false); ns = T.ns(); seconds(20); assert(not shown())

-- What speaks against it. It does not come while this lasts, and goes at once and for good when it begins
local reasons = {
    ["a fight"] = { function() combat = true end, function() combat = false end },
    ["a fight that the game hides"] = { function() combat = SECRET end, function() combat = false end },
    ["dead"] = { function() world.dead = true end, function() world.dead = nil end },
    ["dead or not, hidden"] = { function() world.dead = SECRET end, function() world.dead = nil end },
    ["a farm"] = { function() ns.Recorder.start() end, function() ns.Recorder.stop() end },
    ["a paused farm"] = { function() ns.Recorder.start(); ns.Recorder.pause() end, function() ns.Recorder.stop() end },
    ["the window"] = { function() ns.open("all") end, function() MurgoldWindow:Hide() end },
    ["the result of a farm"] = { function() ns.Result.due = function() return true end end, function() ns.Result.due = function() return false end end },
    ["the question at a dungeon"] = { function() ns.Entry.asking = function() return true end end, function() ns.Entry.asking = function() return false end end },
    ["the presentation of the widget"] = { function() ns.Intro.open = function() return true end end, function() ns.Intro.open = function() return false end end },
    ["an answer that fails"] = { function() ns.Result.due = function() error("broken") end end, function() ns.Result.due = function() return false end end },
    ["no farm yet"] = { function() world.kept, MurgoldDB.runs = MurgoldDB.runs, {} end, function() MurgoldDB.runs = world.kept end },
}
for why, one in pairs(reasons) do
    login(); C.wait(1); pcall(one[1]); for _ = 1, 20 do pcall(C.wait, 1); C.frame(); assert(not shown(), why .. ": it came") end; same(MurgoldDB.pauseSeen, nil, why .. ": not seen yet")
    one[2](); seconds(3); assert(not shown(), why .. ": calm again, not long enough"); seconds(5); assert(shown(), why .. ": then it comes")
    login(); seconds(8); assert(shown(), why); pcall(one[1]); C.frame(); assert(not shown(), why .. ": gone before the next picture"); pcall(one[2]); seconds(20); assert(not shown(), why .. ": gone for good")
end
-- The calm seconds are in a row
login(); for _ = 1, 6 do seconds(3); combat = true; C.wait(1); combat = false end; assert(not shown()); same(MurgoldDB.pauseSeen, nil)
-- The event of a fight and a loading screen end it too
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_LEAVING_WORLD" }) do login(); seconds(8); assert(shown()); C.fire(event); assert(not shown(), event) end
-- The interface hidden, a farm started meanwhile: not there when it comes back
login(); seconds(8); UIParent:Hide(); ns.Recorder.start(); C.wait(5); UIParent:Show(); C.frame(); assert(not shown())
world.unseen = true -- the widget is still to be presented
-- A new player, and one to whom the widget is presented in this session: not now. The next login brings it to who has farms
login({ v = 1 }); seconds(30); assert(not shown()); same(MurgoldDB.pauseSeen, nil)
login({ v = 1, runs = { T.farm(1, "Tanaris", "world", 60, 3600) } }); seconds(10); MurgoldDB.miniSeen = true; seconds(20); assert(not shown(), "one presentation in a session"); world.unseen = nil; T.load(true); ns = T.ns(); seconds(8); assert(shown())

-- An error while it is made: nothing on the screen, and it is not tried again
login(); ns.Skin.halt = function() error("broken") end; for _ = 1, 20 do pcall(C.wait, 1); C.frame(); assert(not shown() and not has(WORDS)) end; same(MurgoldDB.pauseSeen, true); same(#C.reported, 1)
-- The real bar works beside all that
ns.Recorder.start(); C.wait(2); assert(has("Stop farm") and not has(NAME)); C.press("Stop farm"); same(ns.Recorder.current(), nil)

print("ok")

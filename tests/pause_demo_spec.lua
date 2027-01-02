-- The presentation of the pause: when it comes, when it goes, and that its bar is only a picture. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, world = T.C, T.same, T.has, T.world
world.presents = true
local combat, SECRET = false, {}
C.hidden[SECRET] = true
function InCombatLockdown() return combat end
local ns
local NAME, WORDS = "Farm d'exemple", "Tu peux maintenant mettre un farm en pause avec Murgold%. .*"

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

-- A widget that the player knows, in the middle of the screen where it began: it is there before the picture, makes room for it, and comes back after it
do
    local function widget() for _, w in ipairs(UIParent.kids) do if w.free and w.bag then return w:IsShown() and not w.gone end end return false end
    login(); seconds(4); assert(widget() and not shown(), "before"); seconds(3); assert(shown() and not widget(), "one of both"); C.press("OK"); seconds(2); assert(widget() and not shown(), "after")
    login(); seconds(7); assert(shown()); ns.Recorder.start(); seconds(3); ns.Recorder.stop(); seconds(3); assert(widget() and not shown(), "after a farm took its place")
end

-- The picture is the farm bar as it is now, with the same farm: each part of one is on the other, looks the same and is at the same place, a pixel more or less
do
    local function all(of) local out = {}; for i, value in ipairs(type(of) == "table" and of or { tostring(of) }) do out[i] = type(value) == "number" and ("%.2f"):format(value) or tostring(value) end return table.concat(out, " ") end
    local function parts(root)
        local list, box = {}, C.box(root)
        local function walk(w)
            for _, kid in ipairs(w.kids or {}) do
                if kid.shown and not kid.yes and kid.layer ~= "HIGHLIGHT" and not (kid.file and kid.file:find("Spark")) then -- without the words below, the light of the mouse and the stars
                    local b, text = C.box(kid), kid.kind == "FontString"
                    if text and kid.text ~= "" or kid.kind == "Texture" then
                        local right = b[1] + b[3] / 2 > box[1] + box[3] / 2 + 1 -- not what is in the middle
                        list[#list + 1] = { text and kid.text or kid.atlas or kid.file or all(kid.color), all(kid.tint), text and kid.font .. (kid.number and " number" or "") or all(kid.coord) .. all({ b[3], b[4] }),
                            right and "right" or "left", at = right and box[1] + box[3] - b[1] - b[3] or b[1] - box[1], y = b[2] - box[2] }
                    end
                    walk(kid)
                end
            end
        end
        walk(root)
        return list
    end
    local function alike(real, mock, why)
        for _, one in ipairs(real) do
            local found; for i, other in ipairs(mock) do if all(one) == all(other) and math.abs(one.at - other.at) <= 1 and math.abs(one.y - other.y) <= 1 then found = i end end
            assert(found, why .. ", not on the picture: " .. all(one)); table.remove(mock, found)
        end
        assert(#real > 12, why); same(#mock, 0, why .. ", only on the picture: " .. all(mock[1]))
    end
    for _, theme in ipairs({ "forever", "modern" }) do
        local function save(seen) return { v = 1, theme = theme, miniSeen = true, noMini = true, pauseSeen = seen, runs = { T.farm(1, "Tanaris", "world", 60, 3600) } } end
        world.gear = { [5] = { T.link(21, "Plastron"), 75, 100 } }; login(save()); seconds(7); local mock = picture(); local going = parts(mock)
        for _ = 1, 30 do if not mock.light.halt:IsShown() then C.wait(.1); C.frame() end end; assert(mock.light.halt:IsShown()); local halted = parts(mock)
        login(save(true)); C.wait(1); ns.Recorder.start(); ns.Text.place = function() return NAME end; ns.Run.totals = function() return { vendor = 237800, ah = 237800 } end; ns.Sessions.farming = function(_, spent) return 2, 237800, spent end
        C.fire("UPDATE_INVENTORY_DURABILITY"); C.wait(32 * 60 + 22.01 - select(2, ns.Recorder.current())); local bar = picture(); assert(bar.more, "the real one")
        local function wide() bar:SetScript("OnUpdate", nil); bar:SetWidth(425); return parts(bar) end
        alike(wide(), going, theme); ns.Recorder.pause(); C.wait(.1); alike(wide(), halted, theme .. ", paused")
    end
    world.gear = nil
end

for _, theme in ipairs({ "forever", "modern" }) do
    -- It comes after five calm seconds, with its text, and is seen from then on
    login({ v = 1, theme = theme, miniSeen = true, runs = { T.farm(1, "Tanaris", "world", 60, 3600) } }); seconds(4); assert(not shown()); same(MurgoldDB.pauseSeen, nil); seconds(3); assert(shown() and has(WORDS) and has("OK"), theme); same(MurgoldDB.pauseSeen, true)
    same(#C.reported, 0, tostring(C.reported[1]))
    -- The red light, then the pause for one second, and again
    local states = {}
    for _ = 1, 70 do C.wait(.1); C.frame(); local now = has("En pause"); if now ~= (states[#states] or {})[1] then states[#states + 1] = { now, 0 } end; states[#states][2] = states[#states][2] + 1; same(picture().light.mark:IsShown(), not now, "the red light"); same(picture().light.halt:IsShown(), now, "the two bars"); if not now then assert(picture().light.mark.anim:IsPlaying(), "it glows") end end
    assert(#states >= 4, "a loop"); for i = 2, #states - 1 do local long = states[i][1] and 10 or 24; assert(math.abs(states[i][2] - long) <= 1, states[i][2]) end

    -- A picture: nothing in it is a button or takes the mouse, and a click anywhere on it changes nothing
    local mock = picture(); local box = C.box(mock); same(box[3], 425); same(box[4], 42)
    local function dead(w) for _, kid in ipairs(w.kids or {}) do if not kid.yes then assert(kid.kind ~= "Button" and not kid.mouse, "takes the mouse"); if kid.scripts then assert(not kid.scripts.OnClick and not kid.scripts.OnMouseDown and not kid.scripts.OnMouseUp and not kid.scripts.OnEnter) end; dead(kid) end end end
    assert(not mock.mouse); dead(mock)
    local before = text(MurgoldDB)
    for x = box[1] + 3, box[1] + box[3] - 3, 9 do for y = box[2] + 4, box[2] + box[4] - 4, 8 do local ok, why = pcall(C.click, x, y); assert(not ok and why:find("nothing to click"), "something takes the mouse") end end
    same(text(MurgoldDB), before, "a click on the picture"); same(ns.Recorder.current(), nil); assert(shown())
    -- The text is dragged, and both move; nothing of it is saved, and it still answers
    local words; for _, kid in ipairs(mock.kids) do if kid.yes then words = kid end end
    local moving; mock.StartMoving = function() moving = true end; mock.StopMovingOrSizing = function() moving = false end
    words.scripts.OnDragStart(words); same(moving, true, "the picture moves with its text"); words.scripts.OnDragStop(words); same(moving, false); assert(shown()); same(text(MurgoldDB), before, "its place is not saved")
    local low, top = C.box(mock), C.box(words); same(top[2] - low[2] - low[4], ns.Prompt.GAP, "the gap of the widget"); words.scripts.OnDragStart(words)
    -- OK closes it for good: in this session, after a /reload and after a login
    local buttons, stars = 0, 0; C.each(function(w) if w.kind == "Button" then buttons = buttons + 1 end; if tostring(w.file):find("Spark$") then stars = stars + 1 end end, mock); same(buttons, 3, "OK and two settings"); assert(stars > 0, "the stars")
    C.press("OK"); assert(not shown() and not has(WORDS)); same(moving, false, "gone in the middle of a drag"); words.scripts.OnDragStop(words); seconds(20); assert(not shown())
    for _, again in ipairs({ false, true }) do T.load(again); ns = T.ns(); seconds(20); assert(not shown(), "again") end
end
-- A /reload before the answer: seen
login(); seconds(8); assert(shown()); T.load(false); ns = T.ns(); seconds(20); assert(not shown())

-- Two settings below a line: they show what is set, a click changes it and closes nothing. The settings show the same
local START, END = "En solo, démarrer automatiquement en donjon", "En solo, arrêter une fois le boss final looté"
local function option(name) return select(3, C.find(name)).parent end
local function checked(name) return T.checked(name) end
login(); MurgoldDB.noAutoStart = nil; seconds(8); assert(shown() and checked(START) and not checked(END), "a new player"); C.press(START); C.press(END); same(MurgoldDB.noAutoStart, true); same(MurgoldDB.autoStop, true); assert(shown() and not checked(START) and checked(END))
C.press(START); same(MurgoldDB.noAutoStart, nil); C.press(END); same(MurgoldDB.autoStop, nil); C.press(END); C.press("OK"); assert(not shown()); same(MurgoldDB.autoStop, true); ns.open("opts"); ns.State.set("optTab", "farms"); assert(checked(START) and checked(END), "the page of the settings"); MurgoldWindow:Hide()
login({ v = 1, miniSeen = true, noAutoStart = true, autoStop = true }); seconds(8); assert(shown() and not checked(START) and checked(END), "what was chosen before")
login(); while not shown() do C.wait(1) end; C.press(END); same(MurgoldDB.autoStop, nil, "too early")
-- They stand between the text and the button, inside the panel
login(); seconds(8); do
    local panel, one, two, ok, row = C.box(option(START).parent), C.box(option(START)), C.box(option(END)), C.box(select(3, C.find("OK")).parent), C.box(select(3, C.find("Un farm de donjon ne peut pas reprendre en monde ouvert, ni un farm en monde ouvert dans un donjon%.")))
    assert(row[2] + row[4] + 14 < one[2] and one[2] + one[4] < two[2] and two[2] + two[4] + 14 <= ok[2] and ok[2] + ok[4] < panel[2] + panel[4], "in order")
    for _, name in ipairs({ START, END }) do local b = C.box(select(3, C.find(name))); assert(b[1] + b[3] <= panel[1] + panel[3] - ns.Prompt.EDGE, name .. " is too long") end
end

-- What speaks against it. It does not come while this lasts, and goes at once and for good when it begins
local reasons = {
    ["a fight"] = { function() combat = true end, function() combat = false end },
    ["a fight that the game hides"] = { function() combat = SECRET end, function() combat = false end },
    ["dead"] = { function() world.dead = true end, function() world.dead = nil end },
    ["dead or not, hidden"] = { function() world.dead = SECRET end, function() world.dead = nil end },
    ["the interface hidden"] = { function() UIParent:Hide() end, function() UIParent:Show() end },
    ["a loading screen"] = { function() C.fire("PLAYER_LEAVING_WORLD") end, function() C.fire("PLAYER_ENTERING_WORLD", false, false) end },
    ["the character hidden"] = { function() world.me = SECRET end, function() world.me = "Player-1" end },
    ["a farm"] = { function() ns.Recorder.start() end, function() ns.Recorder.stop() end },
    ["a paused farm"] = { function() ns.Recorder.start(); ns.Recorder.pause() end, function() ns.Recorder.stop() end },
    ["the window"] = { function() ns.open("all") end, function() MurgoldWindow:Hide() end },
    ["the result of a farm"] = { function() ns.Result.due = function() return true end end, function() ns.Result.due = function() return false end end },
    ["the question at a dungeon"] = { function() ns.Entry.asking = function() return true end end, function() ns.Entry.asking = function() return false end end },
    ["the presentation of the widget"] = { function() ns.Intro.open = function() return true end end, function() ns.Intro.open = function() return false end end },
    ["an answer that fails"] = { function() ns.Result.due = function() error("broken") end end, function() ns.Result.due = function() return false end end },
}
for why, one in pairs(reasons) do
    C.expects = true; login(); C.wait(1); pcall(one[1]); for _ = 1, 20 do pcall(C.wait, 1); C.frame(); assert(not shown(), why .. ": it came") end; same(MurgoldDB.pauseSeen, nil, why .. ": not seen yet"); C.expects = nil
    one[2](); seconds(3); assert(not shown(), why .. ": calm again, not long enough"); seconds(5); assert(shown(), why .. ": then it comes")
    login(); seconds(8); assert(shown(), why); pcall(one[1]); C.frame(); assert(not shown(), why .. ": gone before the next picture"); pcall(one[2]); seconds(20); assert(not shown(), why .. ": gone for good")
end
-- The calm seconds are in a row
login(); for _ = 1, 6 do seconds(3); combat = true; C.wait(1); combat = false end; assert(not shown()); same(MurgoldDB.pauseSeen, nil)
-- The event of a fight and a loading screen end it too
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_LEAVING_WORLD" }) do login(); seconds(8); assert(shown()); C.fire(event); assert(not shown(), event) end
-- An error in the animation ends it as well. So does nothing of the stars: the rest is there without them
C.expects = true; login(); seconds(8); C.reported = {}; picture().light.show = function() error("broken") end; for _ = 1, 4 do C.wait(1); C.frame() end; assert(not shown() and not has(WORDS)); same(#C.reported, 1, "told once"); C.expects = nil; C.reported = {}
C.expects = true; login(); ns.Shine.new = function() error("broken") end; for _ = 1, 8 do pcall(C.wait, 1); C.frame() end; assert(shown() and has("OK")); C.expects = nil
-- The second click of a double click on what was there before does not answer
login(); while not shown() do C.wait(1) end; C.press("OK"); assert(shown(), "too early"); C.wait(.5); C.press("OK"); assert(not shown())
-- A farm in progress of a character that the game hides after a login in a dungeon: not over it
login(); ns.Recorder.start(); C.wait(1); C.fire("CHAT_MSG_MONEY", "Vous ramassez 1 Or"); C.fire("PLAYER_LOGOUT"); world.me = SECRET; T.load(true); ns = T.ns(); MurgoldDB.pauseSeen = nil; seconds(20); assert(not shown()); same(MurgoldDB.pauseSeen, nil); world.me = "Player-1"; seconds(20); assert(ns.Recorder.current() and not shown())
-- The interface hidden, a farm started meanwhile: not there when it comes back
login(); seconds(8); UIParent:Hide(); ns.Recorder.start(); C.wait(5); UIParent:Show(); C.frame(); assert(not shown())
-- A first installation, with or without farms: the pause with "Next", then the widget. Never both, and the widget waits
local WIDGET = "Le widget de Murgold"
local function both() assert(not (shown() and has(WIDGET)), "both at once") end
local function player(save) world.unseen = true; login(save); world.unseen = nil end
local function passes(n, why) for _ = 1, n do C.wait(1); C.frame(); both(); assert(why or not has(WIDGET), "the widget came first") end end
for _, runs in ipairs({ {}, { T.farm(1, "Tanaris", "world", 60, 3600) } }) do
    player({ v = 1, runs = runs }); passes(4); assert(not shown()); passes(4); assert(shown() and has("Suivant") and not has("OK")); same(MurgoldDB.miniSeen, nil)
    C.press("Suivant"); assert(not shown()); C.wait(.1); C.frame(); assert(has(WIDGET) and not shown()); C.wait(1); C.press("Le garder"); same(MurgoldDB.miniSeen, true); passes(20, true); assert(not shown() and not has(WIDGET))
    T.load(true); ns = T.ns(); passes(20); assert(not shown())
end
-- However the first one ends, the widget comes when nothing speaks against it: a fight, a farm, a loading screen, the interface hidden, a /reload, an error
for why, ends in pairs({ fight = function() C.fire("PLAYER_REGEN_DISABLED") end, farm = function() ns.Recorder.start(); C.frame(); C.wait(5); ns.Recorder.stop() end, loading = function() C.fire("PLAYER_LEAVING_WORLD"); C.fire("PLAYER_ENTERING_WORLD", false, false) end,
    hidden = function() UIParent:Hide(); UIParent:Show() end, reload = function() local set = world.unseen; world.unseen = true; T.load(false); world.unseen = set; ns = T.ns() end }) do
    player({ v = 1 }); passes(8); assert(shown(), why); ends(); C.frame(); assert(not shown(), why); passes(3, true); assert(has(WIDGET), why .. ": the widget is lost")
end
C.expects = true; player({ v = 1 }); ns.Skin.halt = function() error("broken") end; for _ = 1, 10 do pcall(C.wait, 1); C.frame() end; assert(has(WIDGET) and not shown(), "after an error"); C.expects = nil
-- Hidden in the settings, or already known: "OK", and no other presentation
for _, save in ipairs({ { v = 1, noMini = true }, { v = 1, miniSeen = true } }) do player(save); passes(8); assert(shown() and has("OK") and not has("Suivant")); C.press("OK"); passes(9) end

-- An error while it is made: nothing on the screen, and it is not tried again
C.expects = true; C.reported = {}; login(); ns.Skin.halt = function() error("broken") end; for _ = 1, 20 do pcall(C.wait, 1); C.frame(); assert(not shown() and not has(WORDS)) end; same(MurgoldDB.pauseSeen, true); same(#C.reported, 1); C.expects = nil
-- The real bar works beside all that
ns.Recorder.start(); C.wait(2); assert(has("Stop") and not has(NAME)); C.press("Stop"); same(ns.Recorder.current(), nil)

print("ok")

-- How many dungeons the game still gives this character this hour: 5, all dungeons together. It tells no number, so each new copy is counted here, also without a farm.
-- Nobody knows when the hour of the game begins. Here it is the last moment: the way out or the reset. So it may say "wait" too long, not too short.
local _, ns = ...
local Read, say, L = ns.Read, ns.Text.say, ns.L
local plain = Read.plain
local Lockout = {}
ns.Lockout = Lockout

local MOST, HOUR = 5, 3600
local QUIET = 10 -- seconds between two lines in the chat: who stands in the entrance is refused again and again
local player -- the character's GUID, once the game shows it
local here -- the entry of the copy the player is in
local fresh -- a real login that was not looked at yet
local told = -QUIET

-- MurgoldDB.entered[guid]: { instance, at, over = it was reset }, the oldest first. What is older than an hour goes.
local function live()
    local saved, now, list = MurgoldDB.entered[player], time(), {}
    for _, one in ipairs(type(saved) == "table" and saved or {}) do
        if type(one) == "table" and type(one.at) == "number" then
            one.at = math.min(one.at, now) -- the clock may go back
            if one.at > now - HOUR then list[#list + 1] = one end
        end
    end
    table.sort(list, function(a, b) return a.at < b.at end)
    MurgoldDB.entered[player] = list
    return list
end

local function enter(instance)
    local list = live()
    for _, one in ipairs(list) do
        if one.instance == instance and not one.over then here = one end
    end
    if here then return end -- the same copy, as after a death
    if #list >= MOST then table.remove(list, 1) end -- the game let the player in: for it the oldest one is over
    here = { instance = instance, at = time() }
    list[#list + 1] = here
end

-- Every copy but the one the player is in. at: when, if it is known.
local function reset(at)
    for _, one in ipairs(live()) do
        if one ~= here and not one.over then one.over, one.at = true, at or one.at end
    end
end

local function look()
    player = player or plain(UnitGUID("player"))
    local kind, _, instance = Read.place()
    if not player then return end
    if kind ~= "dungeon" then here = nil elseif here then here.at = time() elseif instance then enter(instance) end
    if fresh and (here or Read.dungeon() == false) then -- a logout resets what was left behind
        fresh = nil
        reset()
    end
end

-- The game refuses. When it counts more than we do, some were entered without the addon: the next one comes with the oldest we know, or sooner.
local function refused()
    local list = live()
    if not list[1] then return end
    while #list < MOST do table.insert(list, 1, { at = list[1].at, over = true }) end
    if GetTime() - told < QUIET then return end
    told = GetTime()
    say(L("next dungeon in %1 min.", select(2, Lockout.left())))
end

-- How many are left, and the minutes until the next when there is none. nil: no dungeon in the last hour.
function Lockout.left()
    local list = player and live() or {}
    if not list[1] then return end
    local left = math.max(0, MOST - #list)
    return left, left == 0 and math.ceil((list[1].at + HOUR - time()) / 60) or nil
end

local events = CreateFrame("Frame")
local on = {}
function on.PLAYER_ENTERING_WORLD(login)
    here, fresh = nil, fresh or login
    look()
end
function on.CHAT_MSG_SYSTEM(text)
    local what = player and Read.copyLine(text)
    if what == "reset" then reset(time()) elseif what == "full" then refused() end
end
function on.UI_ERROR_MESSAGE(_, text) on.CHAT_MSG_SYSTEM(text) end -- which of the two brings the refusal is not known
for name in pairs(on) do events:RegisterEvent(name) end
events:SetScript("OnEvent", function(_, name, ...) on[name](...) end)

C_Timer.NewTicker(3, look) -- the game may hide the character or the dungeon for a moment

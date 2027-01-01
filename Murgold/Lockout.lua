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
local before -- its time before this entrance, when it was there already
local sure -- a corpse told which copy it is: once for each entrance is enough
local fresh -- a real login that was not looked at yet
local told = -QUIET

-- MurgoldDB.entered[guid]: since = when this character was first seen here, and { instance, at, over = it was reset: true, or "login" when that is only taken from one, copy, guess = nobody saw it }, the oldest first. What is older than an hour goes.
local function live()
    local saved, now = MurgoldDB.entered[player], time()
    if type(saved) ~= "table" then saved = { since = now } end
    local list = { since = type(saved.since) == "number" and math.min(saved.since, now) or nil }
    for _, one in ipairs(saved) do
        if type(one) == "table" and type(one.at) == "number" then
            one.at = math.min(one.at, now) -- the clock may go back
            if one.at > now - HOUR then list[#list + 1] = one end
        end
    end
    table.sort(list, function(a, b) return a.at < b.at or a.at == b.at and a.guess and not b.guess end) -- of the same time always in the same order: left reads one of them
    MurgoldDB.entered[player] = list
    return list
end

local function add(instance, copy)
    local list = live()
    for _, one in ipairs(list) do one.over = one.over and true end -- a reset told from now on is not one of these
    here = { instance = instance, at = time(), copy = copy }
    list[#list + 1] = here
end

local function enter(instance)
    for _, one in ipairs(live()) do
        if one.instance == instance and not one.over then here, before = one, one.at end
    end
    if not here then add(instance) end -- else the same copy, as after a death
end

-- A looted corpse knows its copy: in a dungeon the game hides the GUID of a live creature. So it corrects what the entrance was taken for: a reset that nobody told, or one that did not happen.
local function saw(guid)
    if sure or not here then return end
    local instance, copy = Read.copy(guid)
    if instance ~= here.instance then return end
    sure = true
    if copy == here.copy then return end
    if here.copy then here.over, here.at = true, before else here.at = 0 end -- 0: it was a guess, and goes with what is older than an hour
    here = nil
    for _, one in ipairs(live()) do
        if one.instance == instance and one.copy == copy then here, one.over, one.at = one, nil, time() end
    end
    if not here then add(instance, copy) end
end

-- Every copy but the one the player is in. at: when, if the game told it; it may still do so after a login.
local function reset(at)
    for _, one in ipairs(live()) do
        if one ~= here and one.over ~= true then one.over, one.at = at and true or "login", at or one.at end
    end
end

local function look()
    player = player or plain(UnitGUID("player"))
    local _, _, instance = Read.place() -- only a dungeon has an id
    if not player then return end
    if here then here.at = time() elseif instance then enter(instance) end
    live() -- the first hour of a new character begins now, not when somebody asks
    if fresh and (here or Read.dungeon() == false) then -- a logout resets what was left behind
        fresh = nil
        reset()
    end
end

-- The game refuses. When it counts more than we do, some were entered without the addon: the next one comes with the oldest we know, in an hour when we know none, or sooner.
local function refused()
    local list = live()
    local at = list[1] and list[1].at or time()
    while #list < MOST do table.insert(list, 1, { at = at, over = true, guess = true }) end
    if GetTime() - told < QUIET then return end
    told = GetTime()
    local _, minutes, guess = Lockout.left()
    say(guess and L("next dungeon in ~%1 min at most.", minutes) or L("next dungeon in ~%1 min.", minutes))
end

local NUMBER = L("WoW does not give this number.\nMurgold guesses until it has followed you for an hour.")
local TIME = L("WoW does not give this time: it is a guess.\nMurgold counts an hour from your way out or the reset.")
local MISSED = L("WoW does not give this time: it is a guess.\nMurgold missed some dungeons of this hour.")
-- How many are left, the minutes until the next when there is none, whether the number is a guess (in the first hour of a character there may be more than we saw), and for a guess or a time why it is not sure.
-- nil: no dungeon in the last hour.
-- With more than 5 the game let the player in: for it the oldest ones were over.
function Lockout.left()
    if not player then return end
    local list, now = live(), time()
    local last, guess = list[#list - MOST + 1], list.since and list.since > now - HOUR
    if last then guess = last.guess elseif not list[1] and not guess then return end
    return math.max(0, MOST - #list), last and math.ceil((last.at + HOUR - now) / 60) or nil, guess or nil, last and (guess and MISSED or TIME) or guess and NUMBER or nil
end

local events = CreateFrame("Frame")
local on = {}
function on.PLAYER_ENTERING_WORLD(login)
    here, sure, fresh = nil, nil, fresh or login
    look()
end
function on.CHAT_MSG_SYSTEM(text)
    local what = player and Read.copyLine(text)
    if what == "reset" then reset(time()) elseif what == "full" then refused() end
end
function on.UI_ERROR_MESSAGE(_, text) on.CHAT_MSG_SYSTEM(text) end -- which of the two brings the refusal is not known
function on.LOOT_READY() if (plain(GetNumLootItems()) or 0) > 0 then saw((GetLootSourceInfo(1))) end end
on.LOOT_OPENED = on.LOOT_READY -- the corpse may come only with this one
for name in pairs(on) do events:RegisterEvent(name) end
events:SetScript("OnEvent", ns.guard(function(_, name, ...) on[name](...) end))

C_Timer.NewTicker(3, ns.guard(look)) -- the game may hide the character or the dungeon for a moment

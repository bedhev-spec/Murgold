-- The buffs of a farm: a look at the player's buffs every 3 seconds, and from their end times what was there between two looks.
-- run.buffs = { { id = spell, t = seconds } }. No key: nobody looked, never "without". run.looked: seconds covered by looks, until Stop.
local _, ns = ...
local plain = ns.Read.plain
local Buffs = {}
ns.Buffs = Buffs

local SHORT, PART, MOST = 60, .05, 12 -- a shorter buff is an effect; kept from this part of the farm, at most this many
Buffs.MOST = MOST
local SKIP = {}
for _, id in ipairs({
    2383, 2580, 2481, -- Find Herbs, Minerals, Treasure
    1494, 19878, 19879, 19880, 19882, 19883, 19884, 19885, 5225, -- Track: hunter, and the druid's Humanoids
    5500, 5502, -- Sense Demons, Sense Undead
    17670, 23930, 24198, 29112, 29113, -- Argent Dawn: Commission, Seal and Rune of the Dawn, both Marks of the Champion
    8326, 20584, -- Ghost, Wisp Spirit
}) do SKIP[id] = true end

local of, at, seen -- the farm of the last good look, its GetTime, and { [id] = { ends, from } }

local function mount(id)
    local ok, one = pcall(function() return plain(C_MountJournal.GetMountFromSpell(id)) end)
    return ok and type(one) == "number" and one > 0
end

-- The buffs now, or nil when one of them is hidden: only a real nil ends the list.
local function auras()
    local found = {}
    for i = 1, 255 do
        local aura = C_UnitAuras.GetBuffDataByIndex("player", i)
        if issecretvalue and issecretvalue(aura) then return end
        if aura == nil then return found end
        local id, long, ends = plain(aura.spellId), plain(aura.duration), plain(aura.expirationTime)
        if not (id and long and ends) then return end
        if not SKIP[id] and (long == 0 or long >= SHORT) and not mount(id) then
            if long == 0 then ends = math.huge end
            if not found[id] or ends > found[id].ends then found[id] = { ends = ends, from = long > 0 and ends - long or nil } end
        end
    end
end

local function finite(n) return type(n) == "number" and n > -math.huge and n < math.huge end

-- The one reader of run.buffs: nil when nobody looked, else only the entries that are whole.
function Buffs.read(run)
    if type(run.buffs) ~= "table" then return end
    local list = {}
    for _, one in ipairs(run.buffs) do
        if type(one) == "table" and finite(one.id) and finite(one.t) and one.id > 0 and one.t >= 0 then list[#list + 1] = one end
    end
    return list
end

local function add(list, id, seconds)
    if seconds <= 0 then return end
    for _, one in ipairs(list) do
        if one.id == id then one.t = one.t + seconds return end
    end
    list[#list + 1] = { id = id, t = seconds }
end

local function look(run)
    if MurgoldDB.noBuffs then
        run.buffs, run.looked, of = nil, nil, nil
        return
    end
    local ok, found = pcall(auras)
    if not ok or not found then return end
    local now, list = GetTime(), Buffs.read(run) or {}
    if of == run then
        for id, new in pairs(found) do
            local old = seen[id]
            if not old then
                if new.from then add(list, id, now - math.max(at, new.from)) end
            elseif new.from and new.from > old.ends then -- it had run out, and came back
                add(list, id, old.ends - at)
                add(list, id, now - math.max(at, new.from))
            else
                add(list, id, now - at)
            end
        end
        for id, old in pairs(seen) do
            if not found[id] and old.ends < math.huge then add(list, id, math.min(old.ends, now) - at) end
        end
        run.looked = (run.looked or 0) + now - at
    end
    run.looked = run.looked or 0 -- also after one look: 1.0 keeps it, and the next login sees that the farm was not watched to its end
    run.buffs, of, at, seen = list, run, now, found
end

-- The last look for now. Returns the list, or nil when nobody looked.
local function finish(run)
    look(run)
    local list, now = Buffs.read(run), GetTime()
    if not list then return end
    -- No look just now, as in a fight: the buffs of the last one count until now, or until their end.
    if of == run and at < now then
        for id, one in pairs(seen) do add(list, id, math.min(one.ends, now) - at) end
        run.looked = (run.looked or 0) + now - at
    end
    run.buffs = list
    return list
end

local function keep(run)
    local list = finish(run)
    if not list then return end
    if (run.looked or 0) < run.seconds / 2 then
        run.buffs = nil
        return
    end
    local kept = {}
    for _, one in ipairs(list) do
        if one.t > 0 and one.t >= run.seconds * PART then kept[#kept + 1] = { id = one.id, t = math.min(one.t, run.seconds) } end
    end
    table.sort(kept, function(a, b)
        if a.t ~= b.t then return a.t > b.t end
        return a.id < b.id
    end)
    for i = #kept, MOST + 1, -1 do kept[i] = nil end
    for _, one in ipairs(kept) do one.t = math.floor(one.t + .5) end
    run.buffs = kept
end

-- Both keep their errors: recording goes on, and nothing is told every 3 seconds.
function Buffs.look(run) pcall(look, run) end

-- What comes until the next look does not count: the farm is paused.
function Buffs.pause(run)
    pcall(finish, run)
    of, seen = nil, nil
end

-- At Stop, of a farm already kept: an error loses only its buffs.
function Buffs.stop(run)
    if not pcall(keep, run) then run.buffs = nil end
    run.looked, of, seen = nil, nil, nil
end

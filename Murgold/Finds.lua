-- What a farm found, as the player remembers it: its items, what each boss left, who gave the gold, the story in order of time, the places. Nothing is saved. No game call here.
local _, ns = ...
local Run, Read, Path = ns.Run, ns.Read, ns.Path
local Finds = {}
ns.Finds = Finds

-- The order of the items of several farms.
function Finds.first(a, b)
    if a.ah ~= b.ah then return a.ah > b.ah end
    if a.count ~= b.count then return a.count > b.count end
    return (a.item and a.item.link or "") < (b.item and b.item.link or "")
end
local function richer(a, b) return a.ah > b.ah or a.ah == b.ah and (a.name or "") < (b.name or "") end

-- The items of a farm, or of a part of it (Gathered.split), the best first: { index (in run.items, 0 for coin), item (nil for coin), count, vendor, ah }.
function Finds.items(run, part)
    local list = {}
    for index, one in pairs((part or Run.totals(run)).items) do
        if one.count ~= 0 then list[#list + 1] = { index = index, item = run.items[index], count = one.count, vendor = one.vendor, ah = one.ah } end -- 0: it came out of a container
    end
    table.sort(list, function(a, b) return a.ah > b.ah or a.ah == b.ah and a.index < b.index end)
    return list
end

local function add(items, index, count, vendor, ah)
    local one = items[index] or { count = 0, vendor = 0, ah = 0 }
    items[index], one.count, one.vendor, one.ah = one, one.count + count, one.vendor + vendor, one.ah + ah
end

local NAMELESS = "Boss" -- the game may hide the name
local BEFORE, AFTER = 2, 90 -- seconds around a kill in which its corpse is opened

-- The loot sources of each boss, { [index in run.from] = true } by encounter id. Its name first. Else the first creature opened after the kill, if the farm never opened one of its kind
-- before and opened no more of them than it killed the boss: a dungeon may hide the name of a boss, and the lists of names may have it in English.
local function corpses(run)
    local first, kills, source, taken, names = {}, {}, {}, {}, {}
    for i = 1, #run.ev, 4 do first[run.ev[i + 1]] = first[run.ev[i + 1]] or run.ev[i] end
    for index, from in ipairs(run.boss[1] and run.from or {}) do names[index] = from.npc and Read.npcName(from.npc) end
    for _, boss in ipairs(run.boss) do
        kills[boss.id] = (kills[boss.id] or 0) + 1
        for index in ipairs(run.from) do
            if boss.name and names[index] == boss.name then
                source[boss.id], taken[index] = source[boss.id] or {}, true
                source[boss.id][index] = true
            end
        end
    end
    for _, boss in ipairs(run.boss) do
        local soon
        for index, from in ipairs(source[boss.id] and {} or run.from) do
            local t = first[index]
            if t and from.npc and not taken[index] and from.looted <= kills[boss.id] and t >= boss.t - BEFORE and t <= boss.t + AFTER and (not soon or t < first[soon]) then soon = index end
        end
        if soon then source[boss.id], taken[soon] = { [soon] = true }, true end
    end
    return source
end

-- Adds what the sources of one gave between two times, and npc, the one that gave first (nil when none did). Without the hide: the player gathered it.
-- by: where the events of each source are in run.ev.
local function fill(run, one, by, since, till)
    local gave, first = {}, nil
    one.vendor, one.ah = 0, 0
    for index in pairs(one.from or {}) do
        for _, i in ipairs(by[index] or {}) do
            local t, item, count = run.ev[i], run.ev[i + 2], run.ev[i + 3]
            if t >= since and t < till and not (item > 0 and Read.isHide(run.items[item].link)) then
                local vendor, ah = Run.value(run, item, count)
                add(gave, item, count, vendor, ah)
                first = math.min(first or i, i)
                one.t, one.vendor, one.ah = one.t or t, one.vendor + vendor, one.ah + ah
            end
        end
    end
    one.items, one.npc = Finds.items(run, { items = gave }), first and run.from[run.ev[first + 1]].npc
end

-- The bosses in order of time, each with what it gave from this kill to the next one: { t, id, name, from = its sources, or nil, npc, vendor, ah,
-- items = as Finds.items }. One npc for all the kills of a boss: others may have his name.
-- Then the rares, each once: rare = true, no id, kills = its corpses, t = of the first loot.
function Finds.bosses(run)
    local list, source, taken, by, npc = {}, corpses(run), {}, {}, {}
    for i = 1, #run.ev, 4 do -- once: a dungeon farmed for hours has a hundred bosses and thousands of events
        local index = run.ev[i + 1]
        by[index] = by[index] or {}
        by[index][#by[index] + 1] = i
    end
    for index, boss in ipairs(run.boss) do
        local one, till = { t = boss.t, id = boss.id, name = boss.name or NAMELESS, from = source[boss.id], kills = 1 }, math.huge
        for later = #run.boss, index + 1, -1 do if run.boss[later].id == boss.id then till = run.boss[later].t end end
        fill(run, one, by, boss.t - BEFORE, till - BEFORE)
        for from in pairs(one.from or {}) do taken[from] = true end
        list[index], npc[boss.id] = one, npc[boss.id] or one.npc
    end
    for _, one in ipairs(list) do
        local first -- when no kill left anything
        for index in pairs(one.from or {}) do first = math.min(first or index, index) end
        one.npc = npc[one.id] or first and run.from[first].npc
    end
    for index, from in ipairs(run.from) do
        if from.npc and MurgoldDB.rare[from.npc] and not taken[index] then
            local one = { rare = true, name = Read.npcName(from.npc), from = { [index] = true }, kills = from.looted or 0 }
            fill(run, one, by, -math.huge, math.huge)
            if one.t then list[#list + 1] = one end
        end
    end
    return list
end

-- Who gave the gold, without what was gathered, the best first: { id (of a boss), name (nil when not known), npc, kills, ah, boss (a rare too), rare, items = what a boss or a rare left }. A boss killed twice is one line; what others of his name gave before him is another.
function Finds.sources(run)
    local list, by, theirs, _, rest = {}, {}, {}, ns.Gathered.split(run)
    for _, kill in ipairs(Finds.bosses(run)) do
        local key = kill.id or kill
        local one = by[key] or { id = kill.id, name = kill.name, kills = 0, ah = 0, boss = true, rare = kill.rare, gave = {} }
        if not by[key] then by[key], list[#list + 1] = one, one end
        one.kills, one.ah = one.kills + kill.kills, one.ah + kill.ah
        for _, item in ipairs(kill.items) do add(one.gave, item.index, item.count, item.vendor, item.ah) end
        one.from, one.npc = kill.from or {}, kill.npc
        for index in pairs(one.from) do theirs[index] = true end
    end
    local first = {} -- where each source is in run.ev for the first time
    for i = #run.ev - 3, 1, -4 do first[run.ev[i + 1]] = i end
    for i = 1, #list do
        local one = list[i]
        one.items = Finds.items(run, { items = one.gave })
        local ah, kills = -one.ah, -one.kills
        for index in pairs(one.from) do ah, kills = ah + (rest.from[index] and rest.from[index].ah or 0), kills + (run.from[index].looted or 0) end
        if ah > 0 then -- it fell before the first kill: of the first one looted
            local lead
            for index in pairs(one.from) do if first[index] and (not lead or first[index] < first[lead]) then lead = index end end
            local npc = lead and run.from[lead].npc or one.npc
            list[#list + 1] = { name = Read.npcName(npc), npc = npc, kills = math.max(0, kills), ah = ah, items = {} }
        end
    end
    for index, part in pairs(rest.from) do
        local from = run.from[index]
        if not theirs[index] then list[#list + 1] = { name = from.npc and Read.npcName(from.npc), npc = from.npc, kills = from.looted or 0, ah = part.ah, items = {} } end
    end
    table.sort(list, richer)
    return list
end

-- The same item of two farms is one line, each at the price of its farm.
function Finds.add(list, item, count, ah)
    local key = item and item.link or "" -- "": coin
    local one = list[key] or { item = item, count = 0, ah = 0 }
    if not list[key] then list[key], list[#list + 1] = one, one end
    one.count, one.ah = one.count + count, one.ah + ah
end

-- Several farms as one, the best first: their items, { item (nil for coin), count, ah }, and who gave the gold, as in Finds.sources.
function Finds.together(runs)
    local items, sources, by = {}, {}, {}
    for _, run in ipairs(runs) do
        for _, one in ipairs(Finds.items(run)) do Finds.add(items, one.item, one.count, one.ah) end
        for _, one in ipairs(Finds.sources(run)) do
            local key = one.id and "boss " .. one.id or one.npc or ""
            local got = by[key] or { id = one.id, name = one.name, npc = one.npc, boss = one.boss, rare = one.rare, kills = 0, ah = 0, items = {} }
            if not by[key] then by[key], sources[#sources + 1] = got, got end
            if got.name == NAMELESS then got.name = one.name end
            if not got.npc or #got.items == 0 and #one.items > 0 then got.npc = one.npc end
            got.kills, got.ah = got.kills + one.kills, got.ah + one.ah
            for _, find in ipairs(one.items) do Finds.add(got.items, find.item, find.count, find.ah) end
        end
    end
    table.sort(items, Finds.first)
    table.sort(sources, richer)
    for _, one in ipairs(sources) do table.sort(one.items, Finds.first) end
    return items, sources
end

local ONCE, LEAST = 30, .02 -- the same item again within these seconds is one find; below this part of the farm, a find is not told

-- The largest find of each item, without those of some bosses, the best first and no more than most: { t, ah, item, count, from = its source }. only(t): of these times, or nil.
local function largest(run, most, bosses, only)
    local finds, last, sum, since = {}, {}, Run.totals(run), {} -- since: when each source became a boss
    for _, boss in ipairs(bosses) do for index in pairs(boss.from or {}) do since[index] = math.min(since[index] or math.huge, boss.t - BEFORE) end end
    for i = 1, #run.ev, 4 do
        local t, from, item, count = run.ev[i], run.ev[i + 1], run.ev[i + 2], run.ev[i + 3]
        local mine = item > 0 and count > 0 and sum.items[item].count > 0 -- 0: it came out of a container
        if mine and since[from] and t >= since[from] and not Read.isHide(run.items[item].link) then mine = false end -- a hide is not in what he left
        if mine and only and not only(t) then mine = false end
        if mine then
            local _, ah = Run.value(run, item, count)
            local one = last[item]
            if not one or t - one.t > ONCE then
                one = { t = t, ah = 0, item = run.items[item], count = 0, from = run.from[from] }
                last[item], finds[#finds + 1] = one, one
            end
            one.count, one.ah = one.count + count, one.ah + ah
        end
    end
    local large = {} -- before the sorting: a long farm has thousands of finds
    for _, one in ipairs(finds) do if one.ah > sum.ah * LEAST then large[#large + 1] = one end end
    table.sort(large, function(a, b) return a.ah > b.ah or a.ah == b.ah and a.t < b.t end)
    local list, seen = {}, {}
    for _, one in ipairs(large) do
        if #list < most and not seen[one.item] then seen[one.item], list[#list + 1] = true, one end
    end
    return list
end

-- The farm in order of time: every boss and rare, { t, ah, boss = as in Finds.bosses }, and the largest finds of the others, as above.
-- Second value: the gold of all the rest.
function Finds.story(run, most, bosses)
    bosses = bosses or Finds.bosses(run)
    local rest = Run.totals(run).ah
    local rows = largest(run, most, bosses)
    for _, boss in ipairs(bosses) do rows[#rows + 1] = { t = boss.t, ah = boss.ah, boss = boss } end
    for _, one in ipairs(rows) do rest = rest - one.ah end
    table.sort(rows, function(a, b) return a.t < b.t or a.t == b.t and a.ah > b.ah end)
    return rows, rest
end

local NEAR = 350 -- parts of 10000: gold that fell closer than this is one place

-- On one map of the farm: where gold fell, { x, y, gold }, the most of one place, and its best finds, { x, y, find }.
function Finds.places(run, map)
    local list, by, most, best, at = {}, {}, 0, {}, Path.walk(run)
    for i = 1, #run.ev, 4 do
        local where, x, y = at(run.ev[i])
        local _, ah = Run.value(run, run.ev[i + 2], run.ev[i + 3])
        if where == map and ah > 0 then
            local key = math.floor(x / NEAR) * 1000 + math.floor(y / NEAR)
            local one = by[key] or { x, y, 0 }
            if not by[key] then by[key], list[#list + 1] = one, one end
            one[3] = one[3] + ah
            most = math.max(most, one[3])
        end
    end
    for _, one in ipairs(largest(run, 3, {}, function(t) return at(t) ~= Path.NOWHERE end)) do
        local where, x, y = at(one.t)
        if where == map then best[#best + 1] = { x, y, one } end
    end
    return list, most, best
end

-- What a farm found, as the player remembers it: what each boss left. Nothing is saved. No game call here.
local _, ns = ...
local Run, Read = ns.Run, ns.Read
local Finds = {}
ns.Finds = Finds

local BEFORE, AFTER = 2, 90 -- seconds around a kill in which its corpse is opened

-- The loot sources of each boss, { [index in run.from] = true } by encounter id. Its name first. Else the first creature opened after the kill, if the farm never opened one of its kind
-- before and opened no more of them than it killed the boss: a dungeon may hide the name of a boss, and the lists of names may have it in English.
local function corpses(run)
    local first, kills, source, taken = {}, {}, {}, {}
    for i = 1, #run.ev, 4 do first[run.ev[i + 1]] = first[run.ev[i + 1]] or run.ev[i] end
    for _, boss in ipairs(run.boss) do
        kills[boss.id] = (kills[boss.id] or 0) + 1
        for index, from in ipairs(run.from) do
            if boss.name and from.npc and Read.npcName(from.npc) == boss.name then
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

-- The bosses in order of time, each with what it gave from this kill to the next one: { t, id, name, from = its sources, or nil, vendor, ah,
-- items = the best first, { index (in run.items, 0 for coin), count, vendor, ah } }.
function Finds.bosses(run)
    local list, source = {}, corpses(run)
    for index, boss in ipairs(run.boss) do
        local one = { t = boss.t, id = boss.id, name = boss.name or "Boss", from = source[boss.id], vendor = 0, ah = 0, items = {} }
        list[index] = one
        local till = math.huge
        for later = #run.boss, index + 1, -1 do if run.boss[later].id == boss.id then till = run.boss[later].t end end
        local count = {}
        for i = 1, #run.ev, 4 do
            if one.from and one.from[run.ev[i + 1]] and run.ev[i] >= boss.t - BEFORE and run.ev[i] < till - BEFORE then count[run.ev[i + 2]] = (count[run.ev[i + 2]] or 0) + run.ev[i + 3] end
        end
        for item, n in pairs(count) do
            if n ~= 0 then -- 0: it came out of a container
                local vendor, ah = Run.value(run, item, n)
                one.vendor, one.ah = one.vendor + vendor, one.ah + ah
                one.items[#one.items + 1] = { index = item, count = n, vendor = vendor, ah = ah }
            end
        end
        table.sort(one.items, function(a, b) return a.ah > b.ah or a.ah == b.ah and a.index < b.index end)
    end
    return list
end

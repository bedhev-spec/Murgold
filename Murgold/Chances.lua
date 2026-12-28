-- What a weapon or an armor gives when disenchanted, by quality and item level: the numbers published for the original game (warcraft.wiki.gg/wiki/Disenchanting_tables),
-- and what players got on Forever where that differs (wowhead.com/forever, December 2026): green weapons of level 21 to 30, and blue gear of level 16 to 20, which is no sure shard.
local _, ns = ...
local Chances = {}
ns.Chances = Chances

local WEAPON, GREEN, BLUE, NEXUS, GREATER_MAGIC = 2, 2, 3, 20725, 10939
-- Up to this item level: dust, fewest, most, essence, fewest, most, shard.
local STEPS = {
    { 15, 10940, 1, 2, 10938, 1, 2 },
    { 20, 10940, 2, 3, 10939, 1, 2, 10978 },
    { 25, 10940, 4, 6, 10998, 1, 2, 10978 },
    { 30, 11083, 1, 2, 11082, 1, 2, 11084 },
    { 35, 11083, 2, 5, 11134, 1, 2, 11138 },
    { 40, 11137, 1, 2, 11135, 1, 2, 11139 },
    { 45, 11137, 2, 5, 11174, 1, 2, 11177 },
    { 50, 11176, 1, 2, 11175, 1, 2, 11178 },
    { 55, 11176, 2, 5, 16202, 1, 2, 14343 },
    { 60, 16204, 1, 2, 16203, 1, 2, 14344 },
    { 65, 16204, 2, 5, 16203, 2, 3, 14344 },
}

-- Each count is as likely as the others.
local function add(list, chance, material, few, most)
    for count = few, most do
        list[#list + 1], list[#list + 2], list[#list + 3] = chance / (most - few + 1), count, material
    end
end

-- { chance in %, count, material, ... }. Empty for an epic, a blue below level 16 and outside these levels: not known well enough on Forever.
function Chances.of(class, quality, level)
    local list, step = {}, nil
    for i = #STEPS, 1, -1 do if level <= STEPS[i][1] then step = STEPS[i] end end
    if not step or level < 5 then return list end
    local till, dust, few, most, essence, low, high, shard = unpack(step)
    local early = quality == BLUE and till == 20 -- a blue that is no sure shard yet
    if quality == GREEN or early then
        local weapon = class == WEAPON
        local first, third = shard and 75 or 80, not shard and 0 or till == 25 and 10 or weapon and till > 50 and 3 or 5
        local second = 100 - first - third
        if weapon and (till == 25 or till == 30) then essence = GREATER_MAGIC end
        if early then -- as a green, with one more dust, and one more essence from a weapon
            few, most = few + 1, most + 1
            if weapon then low, high = low + 1, high + 1 end
        end
        add(list, weapon and second or first, dust, few, most)
        add(list, weapon and first or second, essence, low, high)
        if shard then add(list, third, shard, 1, 1) end
    elseif quality == BLUE and level > 20 then
        add(list, till > 55 and 99.5 or 100, shard, 1, 1)
        if till > 55 then add(list, .5, NEXUS, 1, 1) end
    end
    return list
end

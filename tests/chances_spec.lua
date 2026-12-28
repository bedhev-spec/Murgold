-- What a weapon or an armor gives when disenchanted: the whole table. Run from the repository root: python tests/run_tests.py
local ns = {}
unpack = unpack or table.unpack
assert(loadfile("Murgold/Chances.lua"))("Murgold", ns)
local function same(a, b, why) if a ~= b then error((why or "") .. ": " .. tostring(a) .. " is not " .. tostring(b), 2) end end
-- The rows of an item: "chance x count material", the chance rounded to a hundredth
local function told(class, quality, level)
    local row, out = ns.Chances.of(class, quality, level), {}
    for i = 1, #row, 3 do out[#out + 1] = ("%.2f"):format(row[i]):gsub("%.?0+$", "") .. "x" .. row[i + 1] .. " " .. row[i + 2] end
    return table.concat(out, ", ")
end
local WEAPON, ARMOR = 2, 4

-- Of each step: lowest and highest level, an armor and a weapon that are green, and what is blue: a weapon apart where it differs
for _, one in ipairs({
    { 1, 15, "40x1 10940, 40x2 10940, 10x1 10938, 10x2 10938", "10x1 10940, 10x2 10940, 40x1 10938, 40x2 10938",
        "40x2 10940, 40x3 10940, 10x1 10938, 10x2 10938", "10x2 10940, 10x3 10940, 40x2 10938, 40x3 10938" },
    { 16, 20, "37.5x2 10940, 37.5x3 10940, 10x1 10939, 10x2 10939, 5x1 10978", "10x2 10940, 10x3 10940, 37.5x1 10939, 37.5x2 10939, 5x1 10978",
        "37.5x3 10940, 37.5x4 10940, 10x1 10939, 10x2 10939, 5x1 10978", "10x3 10940, 10x4 10940, 37.5x2 10939, 37.5x3 10939, 5x1 10978" },
    { 21, 25, "25x4 10940, 25x5 10940, 25x6 10940, 7.5x1 10998, 7.5x2 10998, 10x1 10978", "5x4 10940, 5x5 10940, 5x6 10940, 37.5x1 10939, 37.5x2 10939, 10x1 10978", "100x1 10978" },
    { 26, 30, "37.5x1 11083, 37.5x2 11083, 10x1 11082, 10x2 11082, 5x1 11084", "10x1 11083, 10x2 11083, 37.5x1 10939, 37.5x2 10939, 5x1 11084", "100x1 11084" },
    { 31, 35, "18.75x2 11083, 18.75x3 11083, 18.75x4 11083, 18.75x5 11083, 10x1 11134, 10x2 11134, 5x1 11138", "5x2 11083, 5x3 11083, 5x4 11083, 5x5 11083, 37.5x1 11134, 37.5x2 11134, 5x1 11138", "100x1 11138" },
    { 36, 40, "37.5x1 11137, 37.5x2 11137, 10x1 11135, 10x2 11135, 5x1 11139", "10x1 11137, 10x2 11137, 37.5x1 11135, 37.5x2 11135, 5x1 11139", "100x1 11139" },
    { 41, 45, "18.75x2 11137, 18.75x3 11137, 18.75x4 11137, 18.75x5 11137, 10x1 11174, 10x2 11174, 5x1 11177", "5x2 11137, 5x3 11137, 5x4 11137, 5x5 11137, 37.5x1 11174, 37.5x2 11174, 5x1 11177", "100x1 11177" },
    { 46, 50, "37.5x1 11176, 37.5x2 11176, 10x1 11175, 10x2 11175, 5x1 11178", "10x1 11176, 10x2 11176, 37.5x1 11175, 37.5x2 11175, 5x1 11178", "100x1 11178" },
    { 51, 55, "18.75x2 11176, 18.75x3 11176, 18.75x4 11176, 18.75x5 11176, 10x1 16202, 10x2 16202, 5x1 14343", "5.5x2 11176, 5.5x3 11176, 5.5x4 11176, 5.5x5 11176, 37.5x1 16202, 37.5x2 16202, 3x1 14343", "100x1 14343" },
    { 56, 60, "37.5x1 16204, 37.5x2 16204, 10x1 16203, 10x2 16203, 5x1 14344", "11x1 16204, 11x2 16204, 37.5x1 16203, 37.5x2 16203, 3x1 14344", "99.5x1 14344, 0.5x1 20725" },
    { 61, 99, "18.75x2 16204, 18.75x3 16204, 18.75x4 16204, 18.75x5 16204, 10x2 16203, 10x3 16203, 5x1 14344", "5.5x2 16204, 5.5x3 16204, 5.5x4 16204, 5.5x5 16204, 37.5x2 16203, 37.5x3 16203, 3x1 14344", "99.5x1 14344, 0.5x1 20725" },
}) do
    for level = one[1], one[2] do
        same(told(ARMOR, 2, level), one[3], "armor " .. level); same(told(WEAPON, 2, level), one[4], "weapon " .. level)
        same(told(ARMOR, 3, level), one[5], "blue armor " .. level); same(told(WEAPON, 3, level), one[6] or one[5], "blue weapon " .. level)
    end
end
-- An epic: from level 40 on, the same for a weapon and an armor
for _, one in ipairs({ { 1, 39, "" }, { 40, 45, "33.33x2 11177, 33.33x3 11177, 33.33x4 11177" }, { 46, 50, "33.33x2 11178, 33.33x3 11178, 33.33x4 11178" }, { 51, 55, "33.33x2 14343, 33.33x3 14343, 33.33x4 14343" }, { 56, 60, "100x1 20725" }, { 61, 99, "50x1 20725, 50x2 20725" } }) do
    for level = one[1], one[2] do for _, class in ipairs({ WEAPON, ARMOR }) do same(told(class, 4, level), one[3], "epic " .. level) end end
end
-- Nothing is said outside these levels, nor of another quality
for _, class in ipairs({ WEAPON, ARMOR }) do
    for quality = 0, 7 do for _, level in ipairs({ -1, 0, 100, 300 }) do same(told(class, quality, level), "", quality .. ", " .. level) end end
    for _, quality in ipairs({ 0, 1, 5, 6, 7 }) do for level = 1, 90 do same(told(class, quality, level), "", quality .. ", " .. level) end end
end
-- 100 together
for _, class in ipairs({ WEAPON, ARMOR }) do for quality = 2, 4 do for level = quality == 4 and 40 or 1, 99 do
    local row, sum = ns.Chances.of(class, quality, level), 0; for i = 1, #row, 3 do sum = sum + row[i] end; assert(math.abs(sum - 100) < 1e-9, level)
end end end

print("ok")

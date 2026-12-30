-- A light around a frame, to show what is new: a halo that breathes, two sparks that go round it, a band of light that crosses it, and small stars.
local _, ns = ...
local Skin = ns.Skin
local Shine = {}
ns.Shine = Shine

local MEDIA = "Interface\\AddOns\\Murgold\\Media\\"
local OUT, CUT = 24, 40 -- of the halo: how far it goes around the frame, and the corners of its file
local ROUND = 3.6 -- seconds: one time round, one band, one flash of each star
local BAND = 54 -- its width
local STARS = { { "TOPRIGHT", 0, 1.5 }, { "BOTTOMLEFT", 0, 2.9 }, { "TOPLEFT", .62, 2.3 } } -- a corner, how far along the width, and when

local function light(frame, file, tint, width, height)
    local one = frame:CreateTexture(nil, "OVERLAY")
    one:SetTexture(MEDIA .. file)
    one:SetVertexColor(unpack(Skin.color[tint]))
    if width then one:SetSize(width, height) end
    return one
end

local function step(group, kind, order, seconds)
    local one = group:CreateAnimation(kind)
    one:SetOrder(order)
    one:SetDuration(seconds)
    return one
end
local function fade(group, order, seconds, from, to)
    local one = step(group, "Alpha", order, seconds)
    one:SetFromAlpha(from)
    one:SetToAlpha(to)
    return one
end

-- Goes round from a corner. Returns its animation and the four sides of its way.
local function spark(shine, corner)
    local one = CreateFrame("Frame", nil, shine)
    one:SetSize(1, 1)
    one:SetPoint("CENTER", shine, corner)
    for _, of in ipairs({ { "worth", 46, 14 }, { "glint", 24, 8 } }) do
        local part = light(one, "Spark", of[1], of[2], of[3])
        part:SetPoint("CENTER")
        part:SetBlendMode("ADD")
    end
    local group, sides = one:CreateAnimationGroup(), {}
    for order = 1, 4 do sides[order] = step(group, "Translation", order, 1) end
    group:SetLooping("REPEAT")
    return group, sides
end

local function star(shine, corner, wait)
    local one = CreateFrame("Frame", nil, shine)
    one:SetSize(18, 18)
    one:SetAlpha(0)
    for _, size in ipairs({ { 18, 3 }, { 3, 18 }, { 8, 8 } }) do
        local arm = light(one, "Spark", "glint", size[1], size[2])
        arm:SetPoint("CENTER")
        arm:SetBlendMode("ADD")
    end
    one:SetPoint("CENTER", shine, corner)
    local group = one:CreateAnimationGroup()
    fade(group, 1, .2, 0, 1):SetStartDelay(wait)
    fade(group, 2, .4, 1, 0):SetEndDelay(ROUND - .6 - wait)
    group:SetLooping("REPEAT")
    return group, one
end

-- The band stays inside the frame: it comes and goes by its alpha, so nothing has to cut it.
local PARTS = { { .3, 0, 1 }, { .84, 1, 1 }, { .3, 1, 0 } } -- seconds and alpha
local CROSS = 1.44
local function band(shine, high)
    local one = light(shine, "Sheen", "glint", BAND, high - 2)
    one:SetPoint("LEFT", 1, 0)
    one:SetBlendMode("ADD")
    one:SetAlpha(0)
    local group, moves = one:CreateAnimationGroup(), {}
    for order, part in ipairs(PARTS) do
        local seen = fade(group, order, part[1], part[2], part[3])
        moves[order] = step(group, "Translation", order, part[1])
        if order == 1 then
            seen:SetStartDelay(.9)
            moves[order]:SetStartDelay(.9)
        elseif order == #PARTS then seen:SetEndDelay(ROUND - .9 - CROSS) end
    end
    group:SetLooping("REPEAT")
    return group, moves
end

-- Hidden at first. shine.look(): at each look at the frame, for its width.
function Shine.new(frame)
    local shine = CreateFrame("Frame", nil, frame)
    shine:Hide()
    shine:SetAllPoints(frame)
    shine:SetFrameLevel(frame:GetFrameLevel() + 5)
    local high = frame:GetHeight()

    local halo = light(shine, "Halo", "worth") -- not added to the game behind it: it is seen on snow too
    halo:SetTextureSliceMargins(CUT, CUT, CUT, CUT)
    halo:SetPoint("TOPLEFT", -OUT, OUT)
    halo:SetPoint("BOTTOMRIGHT", OUT, -OUT)
    local breath = halo:CreateAnimationGroup()
    fade(breath, 1, 1.2, 1, .55)
    breath:SetLooping("BOUNCE")

    local one, there = spark(shine, "TOPLEFT")
    local two, back = spark(shine, "BOTTOMRIGHT")
    local cross, moves = band(shine, high)
    local groups, stars = { breath, one, two, cross }, {}
    for index, of in ipairs(STARS) do groups[4 + index], stars[index] = star(shine, of[1], of[3]) end

    local function play()
        if not shine:IsVisible() then return end
        for _, group in ipairs(groups) do if not group:IsPlaying() then group:Play() end end
    end
    shine:SetScript("OnShow", play)
    shine:SetScript("OnHide", function() for _, group in ipairs(groups) do group:Stop() end end)
    local width
    function shine.look()
        local now = frame:GetWidth()
        if width ~= now then
            width = now
            for side, way in ipairs({ { now, 0 }, { 0, -high }, { -now, 0 }, { 0, high } }) do
                local seconds = ROUND * (side % 2 == 1 and now or high) / (2 * (now + high))
                there[side]:SetOffset(way[1], way[2])
                back[side]:SetOffset(-way[1], -way[2])
                there[side]:SetDuration(seconds)
                back[side]:SetDuration(seconds)
            end
            for order, move in ipairs(moves) do move:SetOffset((now - BAND - 2) * PARTS[order][1] / CROSS, 0) end
            for index, of in ipairs(STARS) do stars[index]:SetPoint("CENTER", shine, of[1], now * of[2], 0) end
            for _, group in ipairs({ one, two, cross }) do group:Stop() end -- they go on with the new way
        end
        play()
    end
    return shine
end

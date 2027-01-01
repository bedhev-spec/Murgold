-- Small stars that twinkle on the edge of a frame, one after the other, to show what is new.
local _, ns = ...
local Skin = ns.Skin
local Shine = {}
ns.Shine = Shine

local ROUND, RISE, FALL = 3.6, .2, .4 -- seconds: between two flashes of a star, and of one flash
local STARS = { { "TOPRIGHT", 0, .3 }, { "TOP", 30, 1.5 }, { "BOTTOMLEFT", 0, 2.7 } } -- where, how far to the right of it, and when

local function star(shine, point, x, wait)
    local one = CreateFrame("Frame", nil, shine)
    one:SetSize(18, 18)
    one:SetPoint("CENTER", shine, point, x, 0)
    one:SetAlpha(0)
    for _, size in ipairs({ { 18, 3 }, { 3, 18 }, { 8, 8 } }) do
        local arm = one:CreateTexture(nil, "OVERLAY")
        arm:SetTexture("Interface\\AddOns\\Murgold\\Media\\Spark")
        arm:SetVertexColor(unpack(Skin.color.glint))
        arm:SetBlendMode("ADD")
        arm:SetSize(size[1], size[2])
        arm:SetPoint("CENTER")
    end
    local group = one:CreateAnimationGroup()
    local function fade(order, seconds, from, to)
        local step = group:CreateAnimation("Alpha")
        step:SetOrder(order)
        step:SetDuration(seconds)
        step:SetFromAlpha(from)
        step:SetToAlpha(to)
        return step
    end
    fade(1, RISE, 0, 1):SetStartDelay(wait)
    fade(2, FALL, 1, 0):SetEndDelay(ROUND - RISE - FALL - wait)
    group:SetLooping("REPEAT")
    return group
end

-- Hidden at first; they twinkle while it shows.
function Shine.new(frame)
    local shine, groups = CreateFrame("Frame", nil, frame), {}
    shine:Hide()
    shine:SetAllPoints(frame)
    shine:SetFrameLevel(frame:GetFrameLevel() + 5)
    for index, of in ipairs(STARS) do groups[index] = star(shine, of[1], of[2], of[3]) end
    shine:SetScript("OnShow", ns.guard(function() for _, group in ipairs(groups) do group:Play() end end))
    shine:SetScript("OnHide", ns.guard(function() for _, group in ipairs(groups) do group:Stop() end end))
    return shine
end

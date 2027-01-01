-- The button with the chosen period and the list that it opens, on "My gold" and on the sessions over a longer time.
local _, ns = ...
local Canvas, Plot, State, PERIODS = ns.Canvas, ns.Plot, ns.State, ns.History.PERIODS
local Periods = {}
ns.Periods = Periods

local LINE = 28 -- height of a name in the list

-- Its width: the longest name, so that it stays the same.
local function wide()
    local most = 0
    for _, one in ipairs(PERIODS) do most = math.max(most, Plot.width(one[2], 14, "picked")) end
    return math.ceil(most) + 52
end

-- The name of a period, as shown.
function Periods.name(span)
    for _, one in ipairs(PERIODS) do if one[1] == span then return one[2] end end
end

-- right: where it ends. span: the chosen one.
function Periods.button(c, right, y, high, span)
    local width = wide()
    local x = right - width
    c:rect(x, y, width, high, "well", -1)
    c:outline(x, y, width, high, State.menu and "rich" or "frame", 1)
    c:text(Periods.name(span), x + 14, y + high / 2, 14, "text")
    c:glyph("down", right - 23, y + high / 2 - 4, 9, "title", State.menu)
    c:area(x, y, width, high, function() State.drop(true) end)
end

-- What covers a page while its list is open: a click beside the list closes it. Returns what draws it: on, then right, y (the list begins there) and span as above,
-- and choose, that gets the new one.
function Periods.over(frame)
    local drop = CreateFrame("Button", nil, frame)
    drop:Hide()
    drop:SetAllPoints(frame)
    drop:SetFrameLevel(frame:GetFrameLevel() + 10)
    drop:SetScript("OnClick", function() State.drop(false) end)
    local canvas = Canvas.new(drop)
    return function(on, right, y, span, choose)
        drop:SetShown(on)
        if not on then return end
        canvas:draw(function(c)
            local width, high = wide(), #PERIODS * LINE + 8
            local x = right - width
            c:rect(x, y, width, high, "wide", -3, 1)
            c:rect(x, y, width, high, "well", -2)
            c:outline(x, y, width, high, "frame", 1)
            for i, one in ipairs(PERIODS) do
                local top, chosen = y + 4 + (i - 1) * LINE, one[1] == span
                if chosen then c:rect(x + 4, top, width - 8, LINE, "rich", 0) end
                c:text(one[2], x + 14, top + LINE / 2, 14, chosen and "picked" or "body")
                c:area(x + 4, top, width - 8, LINE, function()
                    choose(one[1])
                    State.drop(false)
                end)
            end
        end)
    end
end

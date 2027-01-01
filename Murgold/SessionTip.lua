-- What the small bar tells under the mouse: the session in numbers. Not the tooltip of the game, that chooses its own width: this one is as wide as the bar.
local _, ns = ...
local plain, Skin, Purse, Run, Sessions, Sources, Text, Prices, L = ns.Read.plain, ns.Skin, ns.Purse, ns.Run, ns.Sessions, ns.Sources, ns.Text, ns.Prices, ns.L
local SessionTip = {}
ns.SessionTip = SessionTip

local EDGE, LINE, GAP = 12, 18, 4 -- around the texts, height of a row, between the bar and the panel
SessionTip.LEAST = 220 -- its rows need this: the bar is never narrower

function SessionTip.new(bar)
    local tip = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    tip:SetFrameStrata("TOOLTIP")
    tip:SetClampedToScreen(true)
    Skin.panel(tip, "tip")
    tip:Hide()
    local title, foot, rows = Skin.label(tip, 14, "title"), Skin.label(tip, 12, "muted"), {}
    local band = Skin.fill(tip:CreateTexture(nil, "ARTWORK"), "band") -- behind the farms
    title:SetPoint("TOPLEFT", EDGE, -EDGE)
    title:SetText(L("Your session"))
    foot:SetJustifyH("LEFT")
    foot:SetWordWrap(true)
    foot:SetText(L("Per hour: quests, coin, vendor and AH sales. Time in town counts. Mail and trades do not."))

    local used, y
    local function row(name, amount, tint)
        used = used + 1
        local one = rows[used]
        if not one then
            one = { Skin.label(tip, 13, "muted"), Skin.number(tip, 13, "text") }
            rows[used] = one
        end
        one[1]:SetPoint("TOPLEFT", EDGE, -y)
        one[2]:SetPoint("TOPRIGHT", -EDGE, -y)
        one[1]:SetText(name)
        one[2]:SetText(amount)
        one[2]:SetTextColor(unpack(Skin.color[tint or "text"]))
        one[1]:Show()
        one[2]:Show()
        y = y + LINE
    end

    -- hourly: the one of the bar, not a newer one.
    function tip.tell(session, hourly)
        local earned, spent = Purse.totals(session)
        local up, down = Purse.sum(earned), Purse.sum(spent)
        used, y = 0, EDGE + 22
        row(L("Since login"), Text.duration(Purse.length(session)))
        row(L("Earned"), Prices.money(up))
        row(L("Spent"), Prices.money(down))
        row(L("Result"), Prices.signed(up - down), SessionTip.tint(up - down))
        row(L("Per hour"), hourly and Prices.money(hourly) or "—")
        local farms, worth, _, latest = Sessions.farming()
        band:SetShown(farms > 0)
        if farms > 0 then -- an estimate: never added to the gold above
            y = y + 11
            band:SetPoint("TOPLEFT", 2, 6 - y)
            band:SetPoint("BOTTOMRIGHT", tip, "TOPRIGHT", -2, -y - 2 * LINE - 2)
            row(L("%1, estimated", Text.farms(farms)), "~" .. Prices.money(worth))
            row(L("Latest farm"), "~" .. Prices.money(Run.totals(latest)[Sources.kind()]))
            y = y + 4
        end
        for index = used + 1, #rows do
            rows[index][1]:Hide()
            rows[index][2]:Hide()
        end
        local wide = bar:GetWidth()
        foot:SetPoint("TOPLEFT", EDGE, -y - 6)
        foot:SetWidth(wide - 2 * EDGE)
        local high = math.ceil(y + 6 + foot:GetStringHeight() + EDGE)
        tip:SetSize(wide, high)
        local above = (plain(bar:GetBottom()) or high) < high + GAP
        tip:ClearAllPoints()
        tip:SetPoint(above and "BOTTOM" or "TOP", bar, above and "TOP" or "BOTTOM", 0, above and GAP or -GAP)
    end
    return tip
end

-- The colour of a balance. "plus" is fuller than the "up" of the window: the bar stands over the game.
function SessionTip.tint(copper) return copper > 0 and "plus" or copper < 0 and "down" or "text" end

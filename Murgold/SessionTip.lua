-- What the small bar tells under the mouse: the session in numbers. Not the tooltip of the game, that chooses its own width: this one is as wide as the bar.
local _, ns = ...
local plain, Skin, Canvas, Purse, Run, Sessions, Sources, Text, Prices, L = ns.Read.plain, ns.Skin, ns.Canvas, ns.Purse, ns.Run, ns.Sessions, ns.Sources, ns.Text, ns.Prices, ns.L
local SessionTip = {}
ns.SessionTip = SessionTip

local EDGE, LINE, GAP = 12, 18, 4 -- around the texts, height of a row, between the bar and the panel
SessionTip.LEAST = 226 -- its rows need this: the bar is never narrower

local function newName(tip) return Skin.label(tip, 13, "muted") end
local function newAmount(tip) return Skin.number(tip, 13, "text") end
local function newWhy(tip) return Skin.words(tip, 12, "muted", 0) end

function SessionTip.new(bar)
    local tip = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    tip:SetFrameStrata("TOOLTIP")
    tip:SetClampedToScreen(true)
    Skin.panel(tip, "tip")
    tip:Hide()
    local title, note, canvas = Skin.label(tip, 14, "title"), Skin.label(tip, 12, "muted"), Canvas.new(tip)
    local band = Skin.fill(tip:CreateTexture(nil, "BACKGROUND", nil, 2), "farms") -- under the line around the panel. Solid: the scene behind the window would wash a tint out
    title:SetPoint("TOPLEFT", EDGE, -EDGE)
    title:SetText(L("Your session"))
    local line = Skin.fill(tip:CreateTexture(nil, "ARTWORK"), "line")
    line:SetPoint("TOPLEFT", EDGE, -EDGE - 21)
    line:SetPoint("TOPRIGHT", -EDGE, -EDGE - 21)
    line:SetHeight(1)
    note:SetJustifyH("LEFT")
    note:SetWordWrap(true)
    note:SetText(L("Per hour: quests, coin, vendor and AH sales. Time in town counts. Mail and trades do not."))

    local y
    local function row(name, amount, tint, words)
        local left, right = canvas:take("name", newName, EDGE, y), canvas:take("amount", newAmount)
        right:SetPoint("TOPRIGHT", -EDGE, -y)
        left:SetText(name)
        left:SetTextColor(unpack(Skin.color[words or "muted"]))
        right:SetText(amount)
        right:SetTextColor(unpack(Skin.color[tint or "text"]))
        y = y + LINE
    end

    local function draw(session, hourly)
        local earned, spent = Purse.totals(session)
        local up, down = Purse.sum(earned), Purse.sum(spent)
        y = EDGE + 29
        row(L("Since login"), Text.duration(Purse.length(session)))
        row(L("Earned"), Prices.money(up, up - down))
        row(L("Spent"), Prices.money(down, up - down))
        row(L("Result"), Prices.signed(up - down), SessionTip.tint(up - down))
        row(L("Per hour"), hourly and Prices.money(hourly) or "—")
        local wide = bar:GetWidth()
        note:SetPoint("TOPLEFT", EDGE, -y)
        note:SetWidth(wide - 2 * EDGE)
        y = y + math.ceil(note:GetStringHeight()) + EDGE
        local left, minutes, guess, why = ns.Lockout.left()
        if left then
            canvas:rect(EDGE, y - 3, wide - 2 * EDGE, 1, "line")
            y = y + 7
            local amount, tint = minutes and L("in ~%1 min", minutes) or left, minutes and not guess and "down"
            row(minutes and L("Next dungeon") or guess and L("Dungeons left") or L("Dungeons left this hour"), why and "" or amount, nil, tint)
            if why then -- told below: nobody can point at it here
                canvas:unsure(amount, wide - EDGE, y - LINE + 7, 13, tint or "few", "RIGHT")
                local words = canvas:take("why", newWhy, EDGE, y)
                words:SetWidth(wide - 2 * EDGE)
                words:SetText((why:gsub("\n", " ")))
                y = y + math.ceil(words:GetStringHeight())
            end
            y = y + 6
        end
        local farms, worth, _, latest = Sessions.farming()
        band:SetShown(farms > 0)
        if farms > 0 then -- an estimate: never added to the gold above
            band:SetPoint("TOPLEFT", 1, -y) -- up to the thin line around the panel, and one like it on top
            band:SetPoint("BOTTOMRIGHT", -1, 1)
            canvas:rect(1, y, wide - 2, 1, "frame", 1)
            y = y + 8
            row(L("%1, estimated", Text.farms(farms)), "~" .. Prices.money(worth), nil, "tip")
            row(L("Latest farm"), "~" .. Prices.money(Run.totals(latest)[Sources.kind()]), nil, "tip")
            y = y + 4
        end
        tip:SetSize(wide, y)
        local above = (plain(bar:GetBottom()) or y) < y + GAP
        tip:ClearAllPoints()
        tip:SetPoint(above and "BOTTOM" or "TOP", bar, above and "TOP" or "BOTTOM", 0, above and GAP or -GAP)
    end
    -- hourly: the one of the bar, not a newer one.
    function tip.tell(session, hourly) canvas:draw(function() draw(session, hourly) end) end
    return tip
end

-- The colour of a balance. "plus" is fuller than the "up" of the window: the bar stands over the game.
function SessionTip.tint(copper) return copper > 0 and "plus" or copper < 0 and "down" or "text" end

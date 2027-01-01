-- The parts that the pages of the detail share: figures, title of a graph, key, one line, one item.
local _, ns = ...
local Skin, State, Plot, Read, Text, money, signed, L = ns.Skin, ns.State, ns.Plot, ns.Read, ns.Text, ns.Prices.money, ns.Prices.signed, ns.L
local Blocks = {}
ns.Blocks = Blocks

local WIDTH = Plot.SMALL.width -- of the text, inside the card
local COLUMN = 179 -- where the second column starts
local SPACE = 4 -- between an amount and its words: two texts, as they have two fonts
Blocks.WIDTH, Blocks.COLUMN = WIDTH, COLUMN
-- What the buffs of a farm cannot show, on both pages that have them.
Blocks.HIDDEN = L("The game hides your buffs in a fight: one that\nstarts and ends in the same fight does not show.\nNor does a buff of less than a minute.")

-- The colour of a result: more, less, or nothing changed.
function Blocks.tint(copper) return copper > 0 and "up" or copper < 0 and "down" or "text" end

-- An amount per hour, or a dash and the reason in a tooltip.
function Blocks.average(gold, text)
    if not gold then return "—", L("Under 5 minutes: too short for an average.") end
    return text or money(gold)
end

-- A sentence and its amounts, in two fonts: "incl. %1 in coin", amounts. y: the middle of the line. A space of the sentence is SPACE wide.
function Blocks.sentence(c, x, y, text, ...)
    for words, index in (text .. "%0"):gmatch("(.-)%%(%d)") do
        local bare, amount = strtrim(words), select(tonumber(index) + 1, "", ...)
        if bare ~= "" then
            if words:find("^ ") then x = x + SPACE end
            x = x + c:text(bare, x, y, 13, "muted"):GetStringWidth()
        end
        if words:find(" $") then x = x + SPACE end
        if index ~= "0" then x = x + c:number(amount, x, y, 14, "body"):GetStringWidth() end
    end
end

-- One or two amounts side by side from y, at one size: the name above, what goes with it below. Each column: name, amount, colour, then lines { sentence, its amount, tooltip }. Returns the y below.
function Blocks.figures(c, y, columns)
    local lines = 0
    for index, column in ipairs(columns) do
        local x = (index - 1) * COLUMN
        c:text(column[1], x, y + 11, 13, "caption")
        c:number(column[2], x, y + 34, Skin.art.figure, column[3] or "text")
        for i = 4, #column do
            local low, line = y + 48 + (i - 4) * 18, column[i]
            Blocks.sentence(c, x, low + 9, line[1], line[2])
            if line[3] then c:area(x, low, 155, 18, nil, line[3]) end
            lines = math.max(lines, i - 3)
        end
    end
    return y + 52 + lines * 18
end

-- A gray line of text under the amounts, from y. tip: its tooltip, or nil. Returns the y below.
function Blocks.note(c, y, text, tip)
    c:text(text, 0, y + 9, 13, "muted")
    if tip then c:area(0, y, WIDTH, 18, nil, tip) end
    return y + 18
end

-- What the farm cost in repairs, on one line. left: the gold without them.
function Blocks.repairs(c, y, run, left)
    Blocks.sentence(c, 0, y, L("Repairs %1, leaves %2"), money(run.repair, left), left < 0 and signed(left) or money(left))
end

-- A few choices side by side in one frame, the chosen one filled to its edges. list: { name, chosen, click }. middle: of their height.
-- large: as high as a button. Returns how wide it is.
function Blocks.choices(c, x, middle, list, large)
    local size, high, widths, all = large and 14 or 13, large and 28 or 23, {}, 1
    for index, one in ipairs(list) do
        widths[index] = math.ceil(Plot.width(one[1], size, "picked")) + (large and 28 or 24)
        all = all + widths[index] + 1
    end
    local y = middle - math.ceil(high / 2)
    c:box(x, y, all, high, "well", "frame", -1)
    for index, one in ipairs(list) do
        local on, width = one[2], widths[index]
        if on then c:rect(x + 1, y + 1, width, high - 2, "rich", 0) end
        if index > 1 then c:rect(x, y + 1, 1, high - 2, "frame", 1) end
        c:text(one[1], x + 1 + width / 2, middle, size, on and "picked" or "body", "CENTER")
        c:area(x + 1, y + 1, width, high - 2, one[3])
        x = x + width + 1
    end
    return all
end

Blocks.LINE = 20 -- what a line of a list takes, with the air below it
Blocks.TITLE = 40 -- what a title takes: the air above its band, the band, and down to what is under it

-- A title in a band that sets its part apart from the one above. Returns it and the middle of the band.
local function band(c, y, text)
    c:rect(0, y + 10, WIDTH, 24, "well", -1, .75)
    c:rect(0, y + 10, WIDTH, 1, "line", 0)
    c:rect(0, y + 33, WIDTH, 1, "line", 0)
    return c:text(text, 7, y + 22, 14, "heading"), y + 22
end

-- The title of a graph with its button, the key of its colours at the right, and the graph. Returns the y below it.
function Blocks.graph(c, y, shown)
    local title, middle = band(c, y, shown.title)
    local x = 7 + math.ceil(title:GetStringWidth()) + 7
    c:glyph("grow", x, middle - 7, 14, "caption")
    c:area(x - 3, middle - 10, 20, 20, function() State.grow(shown.id) end, L("Enlarge the graph"))
    shown.key(c, WIDTH - 5, middle)
    return y + Blocks.TITLE + shown.draw(c, 0, y + Blocks.TITLE, false)
end

-- The sign of a line for who cannot go by its colour: "best", "worst" or "last", its middle here.
Blocks.MARK = 12
function Blocks.mark(c, name, x, y, tint) c:glyph(name == "last" and "dot" or "down", x - Blocks.MARK / 2, y - Blocks.MARK / 2, Blocks.MARK, tint, name == "best") end
-- Drawn from the right: { colour, text, square }. mark: the sign of its line, in place of a piece of it. most: a longer text is cut there.
function Blocks.key(parts, most)
    return function(c, right, y)
        for i = #parts, 1, -1 do
            local cut = most and Plot.width(parts[i][2], 12, "muted") > most and most
            local label = c:text(parts[i][2], right, y, 12, "muted", "RIGHT", cut or nil)
            local x = right - (cut or math.ceil(label:GetStringWidth()))
            if parts[i][3] then
                c:rect(x - 14, y - 4, 9, 9, parts[i][1], 1, parts[i][4])
                x = x - 14
            elseif parts[i].mark then
                Blocks.mark(c, parts[i].mark, x - 11, y, parts[i][1])
                x = x - 17
            else
                c:rect(x - 17, y - 1, 12, 3, parts[i][1], 1)
                x = x - 17
            end
            right = x - 12
        end
    end
end

-- A title over a part of a page: what is at its right is a unit, or an amount. Returns the y below.
function Blocks.title(c, y, text, unit, amount)
    local _, middle = band(c, y, text)
    if amount then c:number(amount, WIDTH - 5, middle, 14, "part", "RIGHT") elseif unit then c:text(unit, WIDTH - 5, middle, 12, "muted", "RIGHT") end
    return y + Blocks.TITLE
end

-- One line of a list: its name, what matters less, its amount. share, tint: of its bar, as in Blocks.row. Returns the y below.
function Blocks.line(c, y, name, more, amount, share, click, tint)
    Blocks.row(c, y + 9, name .. (more and Skin.paint(" · " .. more, "muted") or ""), amount, share, nil, tint)
    if click then c:area(0, y, WIDTH, 18, click) end
    return y + Blocks.LINE
end

-- share: of the best line, 0 to 1, as a bar behind the line. alpha: how solid it is.
function Blocks.row(c, y, name, amount, share, alpha, tint)
    local edge = share and 5 or 0
    if share then c:rect(0, y - 9, math.max(1, WIDTH * share), 18, tint or "ah", 0, alpha or .32) end
    local label = c:text(name, edge, y, 13, "body", "LEFT", WIDTH - 80)
    local room = WIDTH - 2 * edge - 8 - math.ceil(c:number(amount, WIDTH - edge, y, 14, "text", "RIGHT"):GetStringWidth())
    if room < WIDTH - 80 then label:SetWidth(room) end -- a long amount
end

-- A name, cut when it is long, and what stands after it, never cut. after may be nil.
function Blocks.named(c, name, after, x, y, size, width, tint)
    if after then width = width - math.ceil(Plot.width(after, size)) - SPACE end
    local label = c:text(name, x, y, size, tint or "body", "LEFT", Plot.width(name, size) > width and width or nil)
    if after then c:text(after, x + math.min(label:GetStringWidth(), width) + SPACE, y, size, "muted") end
end
local function times(count) return count > 1 and "× " .. count or nil end
-- The name of a find and its number, or nil. one: as in Finds.items.
function Blocks.words(one)
    if not one.item then return Skin.paint(L("Coin"), "coin") end
    return Text.item(one.item), times(one.count)
end

local COIN = "Interface\\Icons\\INV_Misc_Coin_01"
function Blocks.picture(c, item, x, y, size)
    if item then c:icon(Read.icon(item.link), x, y, size, Skin.rgb(Read.tint(item.link))) else c:icon(COIN, x, y, size, Skin.color.coin) end
end

-- One item on two lines, the second one about its price; coin has none. share: of the best one, as in Blocks.row. Returns the y below.
function Blocks.item(c, y, one, share, price)
    local middle = y + (price and 12 or 20)
    c:rect(0, y + 1, math.max(1, WIDTH * share), 37, "ah", 0, .2)
    Blocks.picture(c, one.item, 4, y + 4, 31)
    local gold = c:number(money(one.ah), WIDTH - 5, middle, 15, "text", "RIGHT")
    local name, count = Blocks.words(one)
    Blocks.named(c, name, count, 43, middle, 14, WIDTH - 43 - 5 - math.ceil(gold:GetStringWidth()) - 8)
    if price then c:text(price, 43, y + 29, 12, "muted", "LEFT", WIDTH - 48) end
    c:rect(0, y + 39, WIDTH, 1, "rule", 0)
    return y + 41
end

-- One find on one line, with the tooltip of the item. share: as in Blocks.row. Returns the y below.
function Blocks.find(c, y, one, share)
    c:rect(26, y + 1, math.max(1, (WIDTH - 26) * share), 24, "ah", 0, .28)
    Blocks.picture(c, one.item, 0, y + 2, 22)
    local gold = c:number(money(one.ah), WIDTH - 5, y + 13, 14, "text", "RIGHT")
    local name, count = Blocks.words(one)
    Blocks.named(c, name, count, 30, y + 13, 13, WIDTH - 30 - 5 - math.ceil(gold:GetStringWidth()) - 8)
    if one.item then c:area(0, y, WIDTH, 26, nil, nil, one.item.link) end
    return y + 27
end

-- A title and finds, the best first. most: no more than that, and no coin. none: the words when there are none. Returns the y below.
function Blocks.finds(c, y, title, unit, list, most, none)
    local top, left = nil, most or #list
    y = Blocks.title(c, y, title, unit)
    for _, one in ipairs(list) do
        if left > 0 and (one.item or not most) then
            top, left = top or one.ah, left - 1
            y = Blocks.find(c, y, one, top > 0 and one.ah / top or 0)
        end
    end
    if top then return y end
    c:text(none or L("Nothing yet"), 0, y + 10, 13, "muted")
    return y + 24
end

-- Who gave gold, as in Finds.sources: a boss or a rare with its dragon and the pictures of its three best finds. share: as in Blocks.row. Returns the y below.
function Blocks.source(c, y, one, share)
    c:rect(0, y, math.max(1, WIDTH * share), 22, "ah", 0, .32)
    local gold = c:number(one.ah ~= 0 and money(one.ah) or "—", WIDTH - 5, y + 11, 14, "text", "RIGHT")
    local left, right, finds = 5, WIDTH - math.max(76, math.ceil(gold:GetStringWidth()) + 13), {}
    for _, find in ipairs(one.items) do if find.item and #finds < 3 then finds[#finds + 1] = find.item end end
    for i = #finds, 1, -1 do
        right = right - 22
        Blocks.picture(c, finds[i], right, y + 1, 20)
    end
    if one.boss then
        c:badge(3, y + 2, 18, one.rare)
        left = 23
    end
    local count = one.boss and times(one.kills) or not one.boss and one.kills > 0 and "× " .. one.kills or nil
    if one.rare then count = L("rare") .. (count and " " .. count or "") end
    Blocks.named(c, (one.rare or not one.boss) and one.npc and Read.npcName(one.npc) or one.name or L("Other"), count, left, y + 11, 13, right - 7 - left, one.boss and "title" or "body")
    local click = one.npc and function() if State.calm() then State.set("mob", one.npc) end end
    local tip = one.boss and #one.items == 0 and L("No loot recorded for this boss.") or nil
    if click or tip then c:area(0, y, WIDTH, 22, click, tip) end
    return y + 24
end

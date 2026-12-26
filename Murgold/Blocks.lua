-- The parts that the pages of the detail share: figures, title of a graph, key, one line.
local _, ns = ...
local Skin, State, money = ns.Skin, ns.State, ns.Prices.money
local Blocks = {}
ns.Blocks = Blocks

local WIDTH = 329 -- of the text, inside the card
local COLUMN = 173 -- where the second column starts
local SPACE = 4 -- between an amount and its words: two texts, as they have two fonts
Blocks.WIDTH, Blocks.COLUMN = WIDTH, COLUMN

-- An amount per hour, or a dash and the reason in a tooltip.
function Blocks.average(gold, text)
    if not gold then return "—", "Moins de 5 minutes : trop peu pour une moyenne." end
    return text or money(gold)
end

-- One or two amounts side by side, at one size: the name above, what goes with it below. Each column: name, amount, colour, then lines { amount, words, tooltip, words before }.
function Blocks.figures(c, columns)
    local lines = 0
    for index, column in ipairs(columns) do
        local x = (index - 1) * COLUMN
        c:text(column[1], x, 11, 13, "caption")
        c:number(column[2], x, 34, Skin.art.figure, column[3] or "text")
        for i = 4, #column do
            local y, at, line = 48 + (i - 4) * 18, x, column[i]
            if line[4] then at = at + c:text(line[4], at, y + 9, 13, "muted"):GetStringWidth() + SPACE end
            at = at + c:number(line[1], at, y + 9, 14, "body"):GetStringWidth() + SPACE
            c:text(line[2], at, y + 9, 13, "muted")
            if line[3] then c:area(x, y, 155, 18, nil, line[3]) end
            lines = math.max(lines, i - 3)
        end
    end
    return 52 + lines * 18
end

-- What the farm cost in repairs, on one line.
function Blocks.repairs(c, y, run)
    local x = c:text("Réparations", 0, y, 13, "muted"):GetStringWidth() + SPACE
    x = x + c:number(money(run.repair), x, y, 14, "body"):GetStringWidth() + SPACE
    c:text("non déduites", x, y, 13, "muted")
end

-- The title of a graph with its button, the key of its colours at the right, and the graph. Returns the y below it.
function Blocks.graph(c, y, shown)
    local title = c:text(shown.title, 0, y + 18, 14, "heading")
    local x = math.ceil(title:GetStringWidth()) + 7
    c:glyph("grow", x, y + 11, 14, "caption")
    c:area(x - 3, y + 8, 20, 20, function() State.grow(shown.id) end, "Agrandir le graphique")
    shown.key(c, WIDTH, y + 18)
    return y + 30 + shown.draw(c, 0, y + 30, false)
end

-- Drawn from the right: { colour, text, square }.
function Blocks.key(parts)
    return function(c, right, y)
        for i = #parts, 1, -1 do
            local label = c:text(parts[i][2], right, y, 12, "muted", "RIGHT")
            local x = right - math.ceil(label:GetStringWidth())
            if parts[i][3] == "boss" then
                c:glyph("down", x - 10, y - 3, 6, "caption")
                x = x - 10
            elseif parts[i][3] then
                c:rect(x - 14, y - 4, 9, 9, parts[i][1], 1, parts[i][4])
                x = x - 14
            else
                c:rect(x - 17, y - 1, 12, 3, parts[i][1], 1)
                x = x - 17
            end
            right = x - 12
        end
    end
end

-- A title and lines { name, ah, click }, the best first, each with a bar for its part of the best one. Returns the y below.
function Blocks.bars(c, y, title, unit, list)
    c:text(title, 0, y + 18, 14, "heading")
    c:text(unit, WIDTH, y + 18, 12, "muted", "RIGHT")
    y = y + 30
    if #list == 0 then c:text("Rien pour l'instant", 0, y + 10, 13, "muted") end
    for _, one in ipairs(list) do
        Blocks.row(c, y + 9, one.name, money(one.ah), 13, list[1].ah > 0 and one.ah / list[1].ah or 0)
        if one.click then c:area(0, y, WIDTH, 18, one.click) end
        y = y + 20
    end
    return y - 2
end

-- share: of the best line, 0 to 1, as a bar behind the line.
function Blocks.row(c, y, name, amount, size, share)
    local edge = share and 5 or 0
    if share then c:rect(0, y - 9, math.max(1, WIDTH * share), 18, "ah", 0, .32) end
    c:text(name, edge, y, size, "body", "LEFT", WIDTH - 80)
    c:number(amount, WIDTH - edge, y, size + 1, "text", "RIGHT")
end

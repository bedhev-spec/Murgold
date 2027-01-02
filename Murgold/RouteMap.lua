-- The map of a zone, close to the route: the route, where the gold fell and the best finds.
local _, ns = ...
local Skin, Canvas, Plot, Path, Finds, Run, MapArt, Blocks, Text, money = ns.Skin, ns.Canvas, ns.Plot, ns.Path, ns.Finds, ns.Run, ns.MapArt, ns.Blocks, ns.Text, ns.Prices.money
local RouteMap = {}
ns.RouteMap = RouteMap

local WIDTH = Blocks.WIDTH
local EDGE = 1
local PIN = 22 -- the picture of a find
local WIDE = WIDTH - 2 * EDGE
local HIGH = WIDE * 2 / 3 -- of the whole picture of a zone: they are all 3 by 2
local CLOSEST = 3 -- one pixel of the picture is about one unit then, and two points of a route stand about 13 apart
local MARGIN, NEAR = 18, 8 -- around the route; how near to the edge the route of a farm in progress may come
local ROOM = 1.3 -- a farm in progress gets that much more, so its view seldom moves

-- The part of the zone to show, { left, top, width, height } in parts of 1: all of the route, on a map that grows up to a square for a tall one.
local function around(box, room)
    local across, down = (box[3] - box[1]) / 10000 * room * WIDE, (box[4] - box[2]) / 10000 * room * HIGH
    local free = WIDE - 2 * MARGIN
    local zoom = math.max(1, math.min(CLOSEST, free / math.max(across, 1), free / math.max(down, 1)))
    local tall = math.max(HIGH, math.min(HIGH * zoom, down * zoom + 2 * MARGIN))
    local w, h = 1 / zoom, tall / HIGH / zoom
    local function from(a, b, size) return math.max(0, math.min(1 - size, (a + b) / 20000 - size / 2)) end
    return { from(box[1], box[3], w), from(box[2], box[4], h), w, h }
end

-- The route is still inside, and not near to an edge that can move.
local function holds(view, box)
    for axis = 1, 2 do
        local from, size = view[axis], view[axis + 2]
        local near = NEAR * view[3] / (axis == 1 and WIDE or HIGH)
        if from > .0001 and box[axis] / 10000 < from + near or from + size < .9999 and box[axis + 2] / 10000 > from + size - near then return false end
    end
    return true
end

local function paintPicture(self, map)
    self.high = MapArt.paint(self, self.tiles, map, EDGE, EDGE, WIDE, 2, function() return self:CreateTexture(nil, "BACKGROUND", nil, 1) end, self.view)
        or HIGH * self.view[4] / self.view[3]
    self:SetHeight(math.floor(self.high + .5) + 2 * EDGE)
end

-- Beside a place: the first free spot on wider and wider rings around it. taken: what is there already, { left, top, right, bottom }.
local function beside(x, y, width, height, taken)
    local left, top
    for step = 0, 47 do
        local ring, turn = 25 + math.floor(step / 8) * 12, (step % 8 - 1) * math.pi / 4
        left, top = x + math.cos(turn) * ring - PIN / 2, y + math.sin(turn) * ring - PIN / 2
        local free = left >= 3 and top >= 3 and left + PIN <= width - 1 and top + PIN <= height - 1
        for _, box in ipairs(taken) do free = free and (left >= box[3] or left + PIN <= box[1] or top >= box[4] or top + PIN <= box[2]) end
        if free then break end
    end
    left, top = math.max(3, math.min(width - PIN - 1, left)), math.max(3, math.min(height - PIN - 1, top))
    taken[#taken + 1] = { left - 2, top - 2, left + PIN + 2, top + PIN + 2 }
    return left, top
end

-- from, to: the words beside the first and the last place.
local function paintRoute(self, run, map, from, to, lines, first, last)
    local width, height, view = WIDE, self.high, self.view
    local function at(place) return EDGE + (place[1] / 10000 - view[1]) / view[3] * width, EDGE + (place[2] / 10000 - view[2]) / view[4] * height end
    -- A farm in progress only adds lines: with as many as before, they are the same ones.
    local drawn = tostring(run) .. " " .. self.painted .. " " .. #lines
    for index, pen in ipairs(drawn ~= self.drawn and { { "ink", 5, .55 }, { "route", 2, 1 } } or {}) do
        self.layers[index]:draw(function(c)
            for _, line in ipairs(lines) do
                local x1, y1 = at(line[1])
                local x2, y2 = at(line[2])
                c:line(x1, y1, x2, y2, pen[1], pen[2], pen[3])
            end
        end)
    end
    self.drawn = drawn
    local taken, places, most, best = {}, Finds.places(run, map)
    self.layers[4]:draw(function(c)
        local other -- the word before: its left and right end, and the middle of its line
        local function mark(place, color, text, right)
            local x, y = at(place)
            c:glyph("dot", x - 7, y - 7, 14, "ink")
            c:glyph("dot", x - 5, y - 5, 10, color)
            if x > width - 60 then right = false elseif x < 60 then right = true end -- inside the map
            local long, line = Plot.width(text, 12), y
            local left = right and x + 10 or x - 10 - long
            if other and left < other[2] and left + long > other[1] and math.abs(y - other[3]) < 15 then -- at the edge both words are on the same side
                local way = y < other[3] and -15 or 15
                if other[3] + way < 9 or other[3] + way > height - 9 then way = -way end
                line = other[3] + way
            end
            other = { left, left + long, line }
            c:text(text, right and left or left + long, line, 12, "onMap", right and "LEFT" or "RIGHT")
            taken[#taken + 1] = { math.min(left, x - 8), math.min(line, y) - 9, math.max(left + long, x + 8), math.max(line, y) + 9 }
        end
        mark(first, "from", from, first[1] > last[1])
        mark(last, "to", to, first[1] <= last[1])
        for _, one in ipairs(best) do
            local find, x, y = one[3], at(one)
            one.left, one.top = beside(x, y, width, height, taken)
            Blocks.picture(c, find.item, one.left, one.top, PIN)
            c:area(one.left, one.top, PIN, PIN, nil, Text.clock(find.t) .. " · " .. money(find.ah), find.item.link)
        end
    end)
    self.layers[3]:draw(function(c) -- under the words and the pictures
        for _, one in ipairs(best) do
            local x, y = at(one)
            for _, pen in ipairs({ { "ink", 3, .7 }, { "onMap", 1, .9 } }) do c:line(x, y, one.left + PIN / 2, one.top + PIN / 2, unpack(pen)) end
        end
        for _, one in ipairs(places) do -- the more gold, the larger
            local x, y = at(one)
            local size = 4 + 4 * math.sqrt(one[3] / most)
            c:glyph("dot", x - size / 2 - 1, y - size / 2 - 1, size + 2, "ink")
            c:glyph("dot", x - size / 2, y - size / 2, size, "coin")
        end
    end)
end

-- Drawn again only when the farm, the zone, the route, the loot, a price or the picture changed. live: the farm is in progress.
local function show(self, run, map, from, to, live)
    local art, part, sum = MapArt.key(map), run.path[#run.path], Run.totals(run) -- another table after each change
    local route = table.concat({ tostring(run), art, #run.path, #part, #run.ev, from, to, tostring(live) }, " ")
    if route == self.route and sum == self.sum then return self:GetHeight() end
    if not self.route then self.painted, self.drawn = nil, nil end -- an error broke off the drawing before
    self.route = nil
    local lines, first, last, box = Path.lines(run, map)
    local place = live and tostring(run) .. " " .. map -- as text: a deleted farm must not stay in memory
    if not place or place ~= self.place or not holds(self.view, box) then self.view = around(box, live and ROOM or 1) end
    self.place = place
    local painted = art .. " " .. table.concat(self.view, " ")
    if painted ~= self.painted then paintPicture(self, map) end
    self.painted = painted
    paintRoute(self, run, map, from, to, lines, first, last)
    self.route, self.sum = route, sum
    return self:GetHeight()
end

function RouteMap.new(parent)
    local map = CreateFrame("Frame", nil, parent)
    map:SetWidth(WIDTH)
    Skin.fill(map:CreateTexture(nil, "BACKGROUND", nil, 0), "line"):SetAllPoints(map)
    local paper = Skin.fill(map:CreateTexture(nil, "BACKGROUND", nil, 1), "paper") -- for a zone without a picture
    paper:SetPoint("TOPLEFT", EDGE, -EDGE)
    paper:SetPoint("BOTTOMRIGHT", -EDGE, EDGE)
    map.tiles, map.layers, map.show = {}, {}, show
    for index = 1, 4 do -- the edge of the lines, the lines, the gold, the words with the pictures
        local layer = CreateFrame("Frame", nil, map)
        layer:SetAllPoints(map)
        layer:SetFrameLevel(map:GetFrameLevel() + index)
        map.layers[index] = Canvas.new(layer)
    end
    return map
end

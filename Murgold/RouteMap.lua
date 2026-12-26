-- The map of a zone with the route on it.
local _, ns = ...
local Skin, Canvas, Path, MapArt = ns.Skin, ns.Canvas, ns.Path, ns.MapArt
local RouteMap = {}
ns.RouteMap = RouteMap

local WIDTH = ns.Blocks.WIDTH
local EDGE = 1

local function paintPicture(self, map)
    local used, width, scale = 0, WIDTH - 2 * EDGE, 1
    local wide, high = MapArt.each(map, function(file, x, y, w, h, u, v, level)
        used = used + 1
        local tile = self.tiles[used]
        if not tile then
            tile = self:CreateTexture(nil, "BACKGROUND", nil, 1)
            -- Without this the game rounds each tile by itself, and thin seams show between them.
            tile:SetSnapToPixelGrid(false)
            tile:SetTexelSnappingBias(0)
            self.tiles[used] = tile
        end
        tile:SetDrawLayer("BACKGROUND", level + 2)
        tile:SetTexture(file)
        tile:SetTexCoord(0, u, 0, v)
        tile.at = { x, y, w, h }
        tile:Show()
    end)
    if wide then scale = width / wide end
    for index, tile in ipairs(self.tiles) do
        if index > used then tile:Hide() else
            local at = tile.at
            tile:SetPoint("TOPLEFT", EDGE + at[1] * scale, -EDGE - at[2] * scale)
            tile:SetSize(at[3] * scale, at[4] * scale)
        end
    end
    self:SetHeight(math.floor(wide and high * scale or width * 2 / 3) + 2 * EDGE)
end

-- from, to: the words beside the first and the last place.
local function paintRoute(self, run, map, art, from, to)
    local lines, first, last = Path.lines(run, map)
    local width, height = self:GetWidth() - 2 * EDGE, self:GetHeight() - 2 * EDGE
    local function at(place) return EDGE + place[1] / 10000 * width, EDGE + place[2] / 10000 * height end
    -- A farm in progress only adds lines: with as many as before, they are the same ones.
    local drawn = tostring(run) .. " " .. art .. " " .. #lines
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
    self.layers[3]:draw(function(c)
        local function mark(place, color, text, right)
            local x, y = at(place)
            c:glyph("dot", x - 7, y - 7, 14, "ink")
            c:glyph("dot", x - 5, y - 5, 10, color)
            if x > width - 60 then right = false elseif x < 60 then right = true end -- inside the map
            c:text(text, x + (right and 10 or -10), y, 12, "onMap", right and "LEFT" or "RIGHT")
        end
        mark(first, "from", from, first[1] > last[1])
        mark(last, "to", to, first[1] <= last[1])
    end)
end

-- Drawn again only when the farm, the zone, the route or the picture changed.
local function show(self, run, map, from, to)
    local art, part = MapArt.key(map), run.path[#run.path]
    if art ~= self.art then paintPicture(self, map) end
    local route = table.concat({ tostring(run), art, #run.path, #part, from, to }, " ")
    if route ~= self.route then paintRoute(self, run, map, art, from, to) end
    self.art, self.route = art, route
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
    for index = 1, 3 do -- the edge of the lines, the lines, the marks
        local layer = CreateFrame("Frame", nil, map)
        layer:SetAllPoints(map)
        layer:SetFrameLevel(map:GetFrameLevel() + index)
        map.layers[index] = Canvas.new(layer)
    end
    return map
end

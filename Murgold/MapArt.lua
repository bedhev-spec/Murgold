-- The picture of a zone, in pieces, as the game's own map draws it: the paper of the zone, then what this character has explored.
local _, ns = ...
local plain = ns.Read.plain
local MapArt = {}
ns.MapArt = MapArt

function MapArt.name(map)
    local info = C_Map.GetMapInfo(map)
    return info and plain(info.name) or "Zone #" .. map
end

local function explored(map) return C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures(map) or {} end

-- Changes when the picture does.
function MapArt.key(map) return map .. ":" .. #explored(map) end

-- The last tile of a row or a column is stored in a file of 16, 32, 64... pixels.
local function stored(size)
    local file = 16
    while file < size do file = file * 2 end
    return file
end

-- Width and height of the zone's picture, and add(file, x, y, width, height, u, v, level) called for each piece. Nil without a picture.
function MapArt.each(map, add)
    local layers = C_Map.GetMapArtLayers(map)
    local layer, files = layers and layers[1], C_Map.GetMapArtLayerTextures(map, 1)
    if not layer or not files then return end
    local wide, high, tile, tall = layer.layerWidth, layer.layerHeight, layer.tileWidth, layer.tileHeight
    local columns = math.ceil(wide / tile)
    for index, file in ipairs(files) do
        local x, y = (index - 1) % columns * tile, math.floor((index - 1) / columns) * tall
        local w, h = math.min(tile, wide - x), math.min(tall, high - y)
        if h > 0 then add(file, x, y, w, h, w / tile, h / tall, 0) end
    end
    for _, piece in ipairs(explored(map)) do
        local across = math.ceil(piece.textureWidth / tile)
        for index, file in ipairs(not piece.isShownByMouseOver and piece.fileDataIDs or {}) do
            local x, y = (index - 1) % across * tile, math.floor((index - 1) / across) * tall
            local w, h = math.min(tile, piece.textureWidth - x), math.min(tall, piece.textureHeight - y)
            if h > 0 then
                add(file, piece.offsetX + x, piece.offsetY + y, w, h, w == tile and 1 or w / stored(w), h == tall and 1 or h / stored(h), piece.isDrawOnTopLayer and 2 or 1)
            end
        end
    end
    return wide, high
end

local ALL = { 0, 0, 1, 1 }

-- Draws it from x, y of a frame, this wide. tiles: those made so far. make(): a new one. view: the part to draw, { left, top, width, height } in parts of 1,
-- or nil for all of it. layer: "BACKGROUND", or another one. Returns its height, or nil without a map or a picture.
function MapArt.paint(frame, tiles, map, x, y, width, level, make, view, layer)
    local used = 0
    local wide, high = nil, nil
    if map then
        wide, high = MapArt.each(map, function(file, left, top, w, h, u, v, over)
            used = used + 1
            local tile = tiles[used]
            if not tile then
                tile = make()
                -- Without this the game rounds each tile by itself, and thin seams show between them.
                tile:SetSnapToPixelGrid(false)
                tile:SetTexelSnappingBias(0)
                tiles[used] = tile
            end
            tile:SetDrawLayer(layer or "BACKGROUND", level + over)
            tile:SetTexture(file)
            tile.at = { left, top, w, h, u, v }
        end)
    end
    view = view or ALL
    local scale = wide and width / (wide * view[3])
    for index, tile in ipairs(tiles) do
        local inside = index <= used
        if inside then
            local left, top, w, h, u, v = unpack(tile.at)
            local west, north = view[1] * wide, view[2] * high
            local x1, y1 = math.max(left, west), math.max(top, north)
            local x2, y2 = math.min(left + w, west + view[3] * wide), math.min(top + h, north + view[4] * high)
            inside = x2 > x1 and y2 > y1
            if inside then
                tile:SetTexCoord((x1 - left) / w * u, (x2 - left) / w * u, (y1 - top) / h * v, (y2 - top) / h * v)
                tile:SetPoint("TOPLEFT", frame, "TOPLEFT", x + (x1 - west) * scale, -y - (y1 - north) * scale)
                tile:SetSize((x2 - x1) * scale, (y2 - y1) * scale)
            end
        end
        tile:SetShown(inside)
    end
    return wide and high * view[4] * scale
end

-- The picture of a place behind the top of the card: the game's own for a dungeon, the map of the zone for the open world. When there is none, a frame around the amounts.
local _, ns = ...
local Skin, MapArt = ns.Skin, ns.MapArt
local PlaceArt = {}
ns.PlaceArt = PlaceArt

-- By instance id: the end of the name of the picture that the client shows in its list of dungeons.
local NAMES = {
    [33] = "ShadowfangKeep", [34] = "Stormwindstockades", [36] = "Deadmines", [43] = "WailingCaverns", [47] = "RazorfenKraul", [48] = "BlackfathomDeeps",
    [70] = "Uldaman", [90] = "Gnomeregan", [109] = "SunkenTemple", [129] = "RazorfenDowns", [189] = "ScarletMonastery", [209] = "ZulFarak",
    [229] = "BlackrockSpire", [230] = "BlackrockDepths", [289] = "Scholomance", [309] = "ZulGurub", [329] = "Stratholme", [349] = "Maraudon",
    [389] = "RagefireChasm", [409] = "MoltenCore", [429] = "DireMaul", [469] = "BlackwingLair", [509] = "AQRuins", [531] = "AQTemple", [533] = "Naxxramas",
}
local HIGH = 210 -- of a picture, at least; as many lines under the amounts ask for
local ABOVE = 60 -- how much of a map is over the top of the card
local LEVEL = 4 -- over the ground of the card

local pane, box, picture, flat, mask -- box: where the theme has its picture, { x, width, top }
local rim = {}
local tiles, shown, found = {}, nil, nil
local high, name, map = HIGH, nil, nil -- of what is painted

local function make()
    local piece = pane:CreateTexture(nil, "BACKGROUND", nil, LEVEL)
    piece:AddMaskTexture(mask)
    return piece
end

function PlaceArt.build(parent)
    local x, less, top = unpack(Skin.art.page.picture)
    pane, box = parent, { x, Skin.SIDE - less, top }
    mask = pane:CreateMaskTexture()
    mask:SetTexture("Interface\\AddOns\\Murgold\\Media\\Fade", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetPoint("TOPLEFT", box[1], -box[3])
    picture = make()
    picture:SetVertexColor(.85, .85, .85)
    for i = 1, 4 do rim[i] = Skin.fill(pane:CreateTexture(nil, "BACKGROUND", nil, LEVEL + 1), "line") end
    flat = Skin.fill(pane:CreateTexture(nil, "BACKGROUND", nil, LEVEL), "plot")
end

-- The picture of the dungeon of a farm, or nil.
local function file(name) return name and "Interface\\LFGFrame\\UI-LFG-BACKGROUND-" .. name end
function PlaceArt.file(run) return file(NAMES[run.instance]) end

-- The zone where the farm lasted longest.
local function zone(run)
    local best
    for map, seconds in pairs(run.zones) do
        if not best or seconds > run.zones[best] or seconds == run.zones[best] and map < best then best = map end
    end
    return best
end

local function newPicture(frame)
    local art = frame:CreateTexture(nil, "ARTWORK", nil, -1)
    art:SetVertexColor(.85, .85, .85)
    return art
end
local function newShade(frame)
    local shade, c = frame:CreateTexture(nil, "ARTWORK", nil, 2), Skin.color.well
    shade:SetColorTexture(1, 1, 1)
    shade:SetGradient("HORIZONTAL", CreateColor(c[1], c[2], c[3], 1), CreateColor(c[1], c[2], c[3], .3))
    return shade
end

-- For a wide cell of a canvas: draw(c, x, y, run) puts the place of that farm behind it, dark on the left for a text. It is the picture of the dungeon, or the middle of the
-- map of the zone; both are higher than the cell. The cell stays where it is: the map is painted again only when it changes. run may be nil.
function PlaceArt.strip(width, height)
    local pieces, last = {}, nil -- of the map
    return function(c, x, y, run)
        local file = run and PlaceArt.file(run)
        local id = run and run.kind == "world" and zone(run) or nil
        local key = id and MapArt.key(id) or ""
        if not last or last.key ~= key then
            last = { key = key } -- first: an error is told once
            for _, piece in ipairs(pieces) do piece:Hide() end -- an error must not leave the map of another zone
            local tall = height / width * 1.5 -- the maps are 3 by 2
            last.found = MapArt.paint(c.frame, pieces, id, x, y, width, -1, function()
                local piece = c.frame:CreateTexture(nil, "ARTWORK")
                piece:SetVertexColor(.7, .7, .7)
                return piece
            end, { 0, (1 - tall) / 2, 1, tall }, "ARTWORK") ~= nil
        end
        local found = last.found
        if id and found == false then last = nil end -- the client may have it later; after an error it is nil
        if file then
            local art, tall = c:take("picture", newPicture, x, y), 2 * height / width -- it is twice as wide as high
            local top = (1 - tall) * .35
            art:SetSize(width, height)
            art:SetTexture(file)
            art:SetTexCoord(0, 1, top, top + tall)
        end
        if file or found then c:take("shade", newShade, x, y):SetSize(width, height) end
    end
end

local function paint()
    picture:SetShown(name ~= nil)
    if name then picture:SetTexture(file(name)) end
    picture:SetPoint("TOPLEFT", box[1] + box[2] / 2 - high, -box[3])
    picture:SetSize(2 * high, high)
    local wide = (high + ABOVE) * 1.5 + 85 -- the maps are 3 by 2, and end a little below the fade
    found = MapArt.paint(pane, tiles, map, box[1] + (box[2] - wide) / 2, box[3] - ABOVE, wide, LEVEL, function()
        local tile = make()
        tile:SetVertexColor(.45, .45, .45)
        return tile
    end) or name
end

-- run: a farm in that place, or nil. Returns if there is a picture.
function PlaceArt.show(run)
    if not flat then return end -- build failed, and said so
    local dungeon, world = run and NAMES[run.instance], run and run.kind == "world" and zone(run) or nil
    local key = world and MapArt.key(world) or dungeon or ""
    if key ~= shown then
        shown, found, name, map = key, nil, dungeon, world -- first: an error is told once
        paint()
    end
    return found ~= nil
end

-- low: where the picture has faded out. tall: where it would with the amounts: its size must not change from one tab to the other.
-- frame: { y, height } of the one around the amounts, or nothing.
function PlaceArt.fit(low, tall, frame)
    if not flat then return end
    local need = math.max(HIGH, tall - box[3])
    if need ~= high then
        high = need
        if found then paint() end
    end
    mask:SetSize(box[2], low - box[3])
    flat:SetShown(frame ~= nil)
    for i = 1, 4 do rim[i]:SetShown(frame ~= nil) end
    if not frame then return end
    local x, width, y, height = Skin.art.page.side[3], ns.Blocks.WIDTH, frame[1], frame[2]
    local function put(piece, dx, dy, w, h)
        piece:SetPoint("TOPLEFT", x + dx, -y - dy)
        piece:SetSize(w, h)
    end
    put(flat, 0, 0, width, height)
    put(rim[1], 0, 0, width, 1)
    put(rim[2], 0, height - 1, width, 1)
    put(rim[3], 0, 0, 1, height)
    put(rim[4], width - 1, 0, 1, height)
end

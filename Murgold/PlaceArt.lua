-- The picture of a place behind the top of the card: the game's own for a dungeon, the map of the zone for the open world. A flat ground when there is none.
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
local WIDE, HIGH = 420, 210 -- of the picture of a dungeon, always the same: it must not move from one tab to the other
local MAP = 490 -- the width of a map
local LEVEL = 4 -- over the ground of the card

local pane, box, picture, flat, mask -- box: where the theme has its picture, { x, width, top }
local tiles, shown, found = {}, nil, nil

local function make()
    local piece = pane:CreateTexture(nil, "BACKGROUND", nil, LEVEL)
    piece:AddMaskTexture(mask)
    return piece
end

function PlaceArt.build(parent)
    pane, box = parent, Skin.art.page.picture
    mask = pane:CreateMaskTexture()
    mask:SetTexture("Interface\\AddOns\\Murgold\\Media\\Fade", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetPoint("TOPLEFT", box[1], -box[3])
    picture = make()
    picture:SetPoint("TOPLEFT", box[1] + (box[2] - WIDE) / 2, -box[3])
    picture:SetSize(WIDE, HIGH)
    picture:SetVertexColor(.85, .85, .85)
    flat = Skin.fill(pane:CreateTexture(nil, "BACKGROUND", nil, LEVEL), "plot")
end

-- The zone where the farm lasted longest.
local function zone(run)
    local best
    for map, seconds in pairs(run.zones) do
        if not best or seconds > run.zones[best] or seconds == run.zones[best] and map < best then best = map end
    end
    return best
end

local function paint(name, map)
    picture:SetShown(name ~= nil)
    if name then picture:SetTexture("Interface\\LFGFrame\\UI-LFG-BACKGROUND-" .. name) end
    found = MapArt.paint(pane, tiles, map, box[1] + (box[2] - MAP) / 2, box[3] - 60, MAP, LEVEL, function()
        local tile = make()
        tile:SetVertexColor(.45, .45, .45)
        return tile
    end) or name
end

-- run: a farm in that place, or nil. low: where the picture has faded out. from: where the flat ground starts, when there is no picture.
function PlaceArt.show(run, low, from)
    if not flat then return end -- build failed, and said so
    local name, map = run and NAMES[run.instance], run and run.kind == "world" and zone(run) or nil
    local key = map and MapArt.key(map) or name or ""
    if key ~= shown then
        shown, found = key, nil -- first: an error is told once
        paint(name, map)
    end
    mask:SetSize(box[2], math.min(HIGH, low - box[3])) -- many lines under the amounts: never past the picture
    flat:SetShown(not found and low > from)
    flat:SetPoint("TOPLEFT", box[1], -from)
    flat:SetSize(box[2], math.max(1, low - 10 - from)) -- it does not fade: it stops above the next line
end

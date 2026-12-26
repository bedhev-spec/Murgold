-- The look: colours, fonts, panels, icons and the client's art.
local _, ns = ...
local Skin = {}
ns.Skin = Skin

local function rgb(hex) return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 } end
local color, code = {}, {}
for name, hex in pairs({
    title = "ffd100", text = "ffffff", body = "efe6d6", muted = "bcaa90", caption = "e8cfa5", up = "5fe04a", down = "ff8b7d", old = "ff8a4c",
    delete = "e06a52", record = "ff3b30", ground = "0e0a08", list = "120d0a", head = "2a221e", dialogLine = "8a6238",
    line = "5e4d37", rule = "33281d", thumb = "8a6a44", ah = "c98500", vendor = "3987e5", gain = "1f9e5a", loss = "e66767",
    axis = "7a6148", grid = "3a2d22", flag = "8a6d4a", ink = "1a0f07", route = "ffd100", to = "ff6b57", paper = "a98246", tip = "f0e6d6",
}) do color[name], code[name] = rgb(hex), "|cff" .. hex end
Skin.color = color
Skin.white = "Interface\\Buttons\\WHITE8X8"

-- "|cffbcaa90...|r": a part of a text in another colour.
function Skin.paint(text, name) return code[name] .. text .. "|r" end

local function label(font, parent, size, name)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    Skin.size(text, size)
    text:SetTextColor(unpack(color[name or "title"]))
    text:SetWordWrap(false)
    return text
end
function Skin.label(...) return label("GameFontNormal", ...) end
-- An amount or a time alone: the font the game keeps for numbers.
function Skin.number(...) return label("NumberFont_Shadow_Med", ...) end
-- Only when it changes: the client builds the font again at every call.
function Skin.size(text, size)
    if text.size == size then return end
    text.size = size
    local file, _, flags = text:GetFont()
    text:SetFont(file, size, flags)
end

function Skin.fill(texture, name, alpha)
    local c = color[name]
    texture:SetColorTexture(c[1], c[2], c[3], alpha or 1)
    return texture
end

-- Client art stretched with whole corners. Its own cut wins: margins by hand would stay on it.
function Skin.slice(texture, atlas, x, y)
    texture:ClearTextureSlice()
    texture:SetAtlas(atlas)
    local info = C_Texture.GetAtlasInfo(atlas)
    if not (info and info.sliceData) then texture:SetTextureSliceMargins(x, y, x, y) end
end

-- One of the addon's own icons, white in the file.
local GLYPHS = { ses = 0, all = 1, dungeon = 2, world = 3, bin = 4, grow = 5, down = 6, dot = 7, mobs = 8 }
function Skin.glyph(texture, name, tint, upsideDown)
    local x, y = GLYPHS[name] % 4 / 4, math.floor(GLYPHS[name] / 4) / 4
    texture:SetTexture("Interface\\AddOns\\Murgold\\Media\\Glyphs")
    texture:SetTexCoord(x, x + .25, upsideDown and y + .25 or y, upsideDown and y or y + .25)
    texture:SetVertexColor(unpack(color[tint]))
end

-- A small panel: flat ground, thin line.
function Skin.panel(frame, alpha, line)
    frame:SetBackdrop({ bgFile = Skin.white, edgeFile = Skin.white, edgeSize = 1 })
    frame:SetBackdropColor(color.ground[1], color.ground[2], color.ground[3], alpha)
    frame:SetBackdropBorderColor(unpack(color[line]))
end

-- The game's stone, repeated both ways.
function Skin.stone(texture)
    texture:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
    texture:SetHorizTile(true)
    texture:SetVertTile(true)
end

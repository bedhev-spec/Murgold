-- The Forever look: the client's own art, wood and stone. Modern has the same functions; Skin picks one before anything is drawn.
local _, ns = ...
local Forever = {}
ns.Forever = Forever

-- The last two digits of eight are how solid it is.
Forever.colors = {
    title = "ffd100", text = "ffffff", body = "efe6d6", muted = "bcaa90", caption = "e8cfa5", up = "5fe04a", down = "ff8b7d", old = "ff8a4c",
    page = "ffd100", heading = "ffd100", name = "ffd100", nameOn = "ffffff", column = "e8cfa5", columnOn = "ffd100", total = "ffffff", part = "efe6d6", onMap = "ffffff",
    tip = "f0e6d6", ask = "f0e6d6", nav = "ffd100", navOn = "ffffff", tab = "ffd100", tabOver = "ffffff", tabOn = "ffffff",
    section = "ffd100", option = "ffffff",
    onMain = "ffd100", onDanger = "ffd100", onSecond = "ffd100", mark = "ffd100", delete = "e06a52", medal = "e2bd74",
    rail = "0e0a08cc", mid = "120d0a8c", side = "0e0a08", wide = "120d0a", head = "2a221e", headLine = "2a221e", foot = "2a221e", footLine = "5e4d37", columnLine = "00000000",
    line = "5e4d37", rule = "33281d", track = "33281d", thumb = "8a6a44", axis = "7a6148", grid = "4a3a2b", plot = "281b14", well = "1a120d", rich = "c79a3a", flag = "8a6d4a", band = "ffd10017", bandKey = "ffd10059", shade = "000000ab",
}
Forever.head = 1 -- where the first line of the result stands: in the middle of its ribbon
Forever.figure, Forever.numbers = 22, 0 -- size of the big amounts; what is added to the size of every amount
Forever.badge = { 65, 27.3, -15.8 } -- size and centre: the coin of the logo, low and left in the art, fills the ring of the frame
Forever.top, Forever.menu = 24, 44 -- height of the head of the window, and where Start farm stands below it
Forever.title = { 13, "CENTER", "TOP", 0, -12 } -- the name in the head: its size, its point, the one of the window, x, y
Forever.page = { side = { 5, -3, 13 }, name = 26, about = 67, tabs = 84, bin = 12, picture = { 2, 11, 45 } } -- side: left and right of the card in its part of the window, and of the text in the card; heights in the detail; line: the one below the name, where the theme has one; picture: x, how much narrower than Skin.SIDE, and top of the one behind the head

-- The file of the font for a colour name and a size; none here: each text keeps the client's own.
function Forever.font() end
Forever.fonts = {} -- to load at login: the client has its own

-- Client art stretched with whole corners. Its own cut wins: margins by hand would stay on it.
local function slice(texture, atlas, x, y)
    texture:ClearTextureSlice()
    texture:SetAtlas(atlas)
    local info = C_Texture.GetAtlasInfo(atlas)
    if not (info and info.sliceData) then texture:SetTextureSliceMargins(x, y, x, y) end
end

-- The game's stone, repeated both ways.
local function stone(texture)
    texture:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
    texture:SetHorizTile(true)
    texture:SetVertTile(true)
end
-- In brown: the detail and the small panels.
local function brownStone(texture)
    stone(texture)
    texture:SetVertexColor(.92, .7, .55)
end

-- Each of these dresses a button and returns what paints it for a state: "normal", "hover", "pressed" or "disabled".

-- The big red button. Its ends keep the shape of their art, 114x128 and 292x128, so on a narrow button the right one is cut.
function Forever.main(b, width, height)
    local left, middle, right = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND")
    local scale = height / 128
    local start, full = math.floor(114 * scale), 292 * scale
    local rest = math.min(full, width - start)
    left:SetPoint("TOPLEFT")
    left:SetSize(start, height)
    right:SetPoint("TOPRIGHT")
    right:SetSize(rest, height)
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
    middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    middle:SetShown(width - start > rest)
    local light = b:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints(b)
    light:SetAtlas("128-RedButton-Highlight")
    light:SetBlendMode("ADD")
    return function(state)
        state = state == "pressed" and "-Pressed" or ""
        left:SetAtlas("128-RedButton-Left" .. state)
        middle:SetAtlas("_128-RedButton-Center" .. state)
        right:SetAtlas("128-RedButton-Right" .. state)
        right:SetTexCoord(1 - rest / full, 1, 0, 1) -- again: SetAtlas shows the whole piece
    end
end
Forever.danger = Forever.main -- all its main buttons are red

function Forever.second(b)
    local plate = b:CreateTexture(nil, "BACKGROUND")
    plate:SetAllPoints(b)
    return function(state)
        slice(plate, "common-button-tertiary-" .. state, math.min(14, b:GetWidth() / 2), 11) -- the page buttons are smaller than two edges
        b.text:SetAlpha(state == "disabled" and .45 or 1)
    end
end

-- A text field in the game's search border, gold with the focus: on or not. The art has twice its size on the screen. It is cut in nine
-- by hand, because a slice stretches the lines above and below with the width.
function Forever.field(box)
    local light, EDGE = {}, 6
    local left, right = C_Texture.GetAtlasInfo("common-search-border-left"), C_Texture.GetAtlasInfo("common-search-border-right")
    local a, b, cut = left.width / 2, -right.width / 2, 2 * EDGE / left.height
    local rows = { { "TOP", 0, "TOP", -EDGE, 0, cut }, { "TOP", -EDGE, "BOTTOM", EDGE, cut, 1 - cut }, { "BOTTOM", EDGE, "BOTTOM", 0, 1 - cut, 1 } }
    for _, column in ipairs({ { "left", "LEFT", 0, "LEFT", a }, { "middle", "LEFT", a, "RIGHT", b }, { "right", "RIGHT", b, "RIGHT", 0 } }) do
        for _, row in ipairs(rows) do
            for level = 1, 2 do
                local piece = box:CreateTexture(nil, "BACKGROUND", nil, level)
                piece:SetAtlas("common-search-border-" .. column[1])
                piece:SetTexCoord(0, 1, row[5], row[6])
                piece:SetPoint("TOPLEFT", box, row[1] .. column[2], column[3], row[2])
                piece:SetPoint("BOTTOMRIGHT", box, row[3] .. column[4], column[5], row[4])
                if level == 2 then
                    piece:SetBlendMode("ADD")
                    piece:SetVertexColor(unpack(ns.Skin.color.title))
                    light[#light + 1] = piece
                end
            end
        end
    end
    return function(on) for _, piece in ipairs(light) do piece:SetShown(on) end end
end

-- The picture of a page: one of the game's, round, in the gold ring of its map. size: of the ring, which is returned to be placed.
local ICONS = "Interface\\Icons\\INV_Misc_"
local PICTURES = { gold = "Coin_17", ses = "Book_09", all = "Bag_10", world = "Map_01", mobs = "Bone_HumanSkull_01", opts = "Gear_01" }
local function medal(b, page, size)
    local picture, ring, mask = b:CreateTexture(nil, "ARTWORK"), b:CreateTexture(nil, "OVERLAY"), b:CreateMaskTexture()
    ring:SetAtlas("Map_Faction_Ring")
    ring:SetSize(size, size)
    if PICTURES[page] then
        picture:SetTexture(ICONS .. PICTURES[page])
        picture:SetTexCoord(.07, .93, .07, .93)
    else
        picture:SetAtlas("Dungeon")
    end
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    for _, piece in ipairs({ picture, mask }) do
        piece:SetSize(size * 21 / 26, size * 21 / 26)
        piece:SetPoint("CENTER", ring)
    end
    picture:AddMaskTexture(mask)
    return ring
end

-- glyph: "places" opens a page of the menu, so it has the picture of that entry.
function Forever.square(b, glyph)
    local plate = b:CreateTexture(nil, "BACKGROUND")
    plate:SetAllPoints()
    if glyph == "places" then
        medal(b, glyph, 22):SetPoint("CENTER")
        b.icon:Hide()
    end
    return function(state) plate:SetAtlas("common-button-square-gray-" .. (state == "pressed" and "down" or "up")) end
end

-- A menu entry or a list row. Returns what paints it, chosen or not.
function Forever.plate(b)
    local plate, glow = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "HIGHLIGHT")
    plate:SetAllPoints(b)
    glow:SetAllPoints(b)
    slice(glow, "Legacy-Challenge-Left-Sub-Tab-selected", 14, 10)
    glow:SetBlendMode("ADD")
    glow:SetAlpha(.35)
    return function(on)
        slice(plate, "Legacy-Challenge-Left-Sub-Tab" .. (on and "-selected" or ""), 14, 10)
        glow:SetShown(not on)
    end
end
Forever.row = Forever.plate

-- A menu entry. Returns what paints it, open or not.
function Forever.entry(b, page)
    medal(b, page, 26):SetPoint("CENTER", b, "LEFT", 25, 0)
    return function() end -- its plate is enough
end

-- The game's small tabs. Returns what paints it: open or not, under the mouse or not.
function Forever.tab(b)
    local left, middle, right = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND")
    left:SetPoint("BOTTOMLEFT")
    right:SetPoint("BOTTOMRIGHT")
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
    middle:SetPoint("TOPRIGHT", right, "TOPLEFT")
    return function(on, over)
        local kind = on and "Options_Tab_Active_" or "Options_Tab_"
        left:SetAtlas(kind .. "Left", true)
        middle:SetAtlas(kind .. "Middle", true)
        right:SetAtlas(kind .. "Right", true)
        ns.Skin.dress(b.text, 14, on and "tabOn" or over and "tabOver" or "tab")
    end
end

-- A small panel: "bar" (the farm bar and its graph), "offer" or "dialog". Brown stone in a thin line, with a dark one inside it.
local PANELS = { bar = { .93, "7a6148" }, offer = { .96, "8a6a44" }, dialog = { 1, "8a6238" } }
function Forever.panel(frame, kind)
    local alpha, line = unpack(PANELS[kind])
    ns.Skin.backdrop(frame, "0e0a08", alpha, line)
    local ground = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    ns.Skin.try(brownStone, ground)
    ground:SetPoint("TOPLEFT", 2, -2)
    ground:SetPoint("BOTTOMRIGHT", -2, 2)
end

-- The blue band behind a name. The art fades out on its right: its left half, and the same half mirrored.
function Forever.ribbon(frame, bottom)
    local atlas = "Legacy-Challenge-Cards-Ribbon-Blue"
    local size = C_Texture.GetAtlasInfo(atlas)
    local u, v = 2 / size.width, 2 / size.height -- its empty edge
    local one, two = frame:CreateTexture(nil, "BACKGROUND", nil, 7), frame:CreateTexture(nil, "BACKGROUND", nil, 7)
    one:SetAtlas(atlas)
    two:SetAtlas(atlas)
    one:SetTexCoord(u, .5, v, 1 - v)
    two:SetTexCoord(.5, u, v, 1 - v)
    one:SetPoint("TOPLEFT", 3, -4)
    one:SetPoint("BOTTOMRIGHT", frame, "TOP", 0, -bottom)
    two:SetPoint("TOPRIGHT", -3, -4)
    two:SetPoint("BOTTOMLEFT", frame, "TOP", 0, -bottom)
end

-- The card behind the detail, in the client's three pieces, its grain covered with the brown stone of the list.
function Forever.card(pane)
    local function art(atlas, level)
        local piece = pane:CreateTexture(nil, "BACKGROUND", nil, level)
        piece:SetAtlas(atlas)
        return piece
    end
    local middle = art("Legacy-Challenge-Cards-tiled-vertical-Disable", 1)
    middle:SetPoint("TOPLEFT", 0, -10)
    middle:SetPoint("BOTTOMRIGHT", 0, 10)
    for _, edge in ipairs({ "top", "bottom" }) do
        local atlas = "Legacy-Challenge-Cards-tiled-" .. edge .. "-Disable"
        local piece = art(atlas, 2)
        piece:SetPoint(edge:upper() .. "LEFT")
        piece:SetPoint(edge:upper() .. "RIGHT")
        piece:SetHeight(C_Texture.GetAtlasInfo(atlas).height)
    end
    local cover = pane:CreateTexture(nil, "BACKGROUND", nil, 3)
    brownStone(cover)
    cover:SetPoint("TOPLEFT", 5, -5)
    cover:SetPoint("BOTTOMRIGHT", -5, 5)
    Forever.ribbon(pane, 50)
end

-- The window's ground, frame and title strip. front, top: frames over its content.
function Forever.window(win, front, top)
    local rock, dim = win:CreateTexture(nil, "BACKGROUND", nil, 0), win:CreateTexture(nil, "BACKGROUND", nil, 1)
    stone(rock)
    dim:SetColorTexture(0, 0, 0, .45)
    for _, piece in ipairs({ rock, dim }) do
        piece:SetPoint("TOPLEFT", 2, -21)
        piece:SetPoint("BOTTOMRIGHT", -2, 2)
    end
    NineSliceUtil.ApplyLayoutByName(front, "PortraitFrameTemplate")
    local strip = top:CreateTexture(nil, "BACKGROUND")
    strip:SetColorTexture(.129, .075, .043)
    strip:SetPoint("TOPLEFT", 56, -3)
    strip:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", -5, -18)
end

-- The page of the settings: the band with the name of a section, and the card of a choice.
function Forever.section(band)
    local plate = band:CreateTexture(nil, "BACKGROUND")
    plate:SetAllPoints(band)
    slice(plate, "common-button-list-collapseExpand", 12, 10)
end

Forever.option = Forever.plate

-- Returns what paints it: checked or not, and whether it can be changed.
function Forever.check(box)
    local face, mark = box:CreateTexture(nil, "ARTWORK", nil, 1), box:CreateTexture(nil, "ARTWORK", nil, 2)
    for _, piece in ipairs({ face, mark }) do
        piece:SetSize(21, 20)
        piece:SetPoint("CENTER")
    end
    face:SetAtlas("checkbox-minimal")
    return function(on, usable)
        mark:SetAtlas(usable and "checkmark-minimal" or "checkmark-minimal-disabled")
        mark:SetShown(on)
        box:SetAlpha(usable and 1 or .6)
    end
end

-- Two choices side by side in one frame. Returns what dresses one of them, and that returns what paints it: chosen or not.
function Forever.switch(both)
    local track = both:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("TOPLEFT", -7, 4) -- the art has an empty edge
    track:SetPoint("BOTTOMRIGHT", 7, -7)
    slice(track, "common-dropdown-bg", 12, 12)
    return function(b)
        local lit = b:CreateTexture(nil, "BACKGROUND", nil, 1)
        lit:SetPoint("TOPLEFT", -3, 3) -- so has this one
        lit:SetPoint("BOTTOMRIGHT", 3, -3)
        slice(lit, "Legacy-Challenge-Left-Sub-Tab-selected", 14, 10)
        return function(on)
            lit:SetShown(on)
            ns.Skin.dress(b.text, 14, on and "tabOn" or "tab")
        end
    end
end

-- A card on a wide page, drawn by a canvas.
local function newStone(frame)
    local ground = frame:CreateTexture(nil, "ARTWORK", nil, -7)
    ns.Skin.try(brownStone, ground)
    return ground
end
function Forever.box(c, x, y, width, height)
    c:take("stone", newStone, x, y):SetSize(width, height)
    c:rect(x, y, width, height, "mid", -6, .3)
    c:outline(x, y, width, height, "line", -4)
end

function Forever.divider(texture)
    texture:SetAtlas("Legacy-Tree-Frame-divider-Vertical")
    texture:SetWidth(12)
end

-- The red light of the farm bar, that breathes.
function Forever.light(bar)
    local dot = bar:CreateTexture(nil, "ARTWORK")
    dot:SetSize(20, 20)
    dot:SetAtlas("common-radiobutton-dot")
    dot:SetDesaturated(true)
    dot:SetVertexColor(unpack(ns.Skin.color.record))
    local blink = dot:CreateAnimationGroup()
    local fade = blink:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(.35)
    fade:SetDuration(.8)
    blink:SetLooping("BOUNCE")
    bar:SetScript("OnShow", function() blink:Play() end)
    blink:Play()
    return dot
end

function Forever.close(b)
    b:SetSize(24, 24)
    b:SetPoint("TOPRIGHT", 1, 0)
    b:SetNormalAtlas("RedButton-Exit")
    b:SetPushedAtlas("RedButton-exit-pressed")
    b:SetHighlightAtlas("RedButton-Highlight", "ADD")
end

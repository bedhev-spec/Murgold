-- The look of Murgold, for a new player too: flat grounds, thin lines, copper, and its own fonts. Same functions as Forever, where each one is explained.
local _, ns = ...
local Modern = {}
ns.Modern = Modern
local MEDIA = "Interface\\AddOns\\Murgold\\Media\\"

Modern.colors = {
    title = "f2eee5", text = "f2eee5", strong = "d5dbd9", body = "d5dbd9", muted = "b0bcbc", caption = "b0bcbc", up = "b7d58d", plus = "8fd163", down = "e8968b", old = "f4cb7b",
    page = "f2eee5", heading = "f2eee5", name = "f2eee5", nameOn = "f2eee5", column = "b0bcbc", columnOn = "f2eee5", total = "f2eee5", part = "d5dbd9", onMap = "ffffff",
    tip = "ffe6b2", ask = "d5dbd9", nav = "d5dbd9", navOn = "f2eee5", tab = "b0bcbc", tabOver = "f2eee5", tabOn = "f2eee5",
    section = "b0bcbc", option = "f2eee5", swap = "c29a78", grow = "c29a78",
    onMain = "281b14", picked = "281b14", frame = "68777c", onDanger = "f2eee5", onSecond = "e4e8e6", mark = "b08a68", delete = "c98279", medal = "b98e6a",
    rail = "111619", mid = "171d20", side = "242c30", wide = "171d20", head = "20282b", headLine = "465055", foot = "242c30", footLine = "b08a68", columnLine = "465055",
    line = "465055", rule = "343f44", axis = "68777c", grid = "343f44", plot = "171d20", well = "171d20", rich = "b08a68", flag = "66777d", band = "b08a6833", bandKey = "b08a6899", farms = "4a3c31", shade = "000000b3",
}
Modern.figure, Modern.numbers = 21, -1 -- its font is wider than the one of the game's numbers
Modern.beside = { 29, 30 } -- the middles of a dot and of words beside the name of a page: measured in the game, where the letters of a font do not stand on the middle of their line
Modern.sign = 1 -- how much higher the warning sign stands than the middle of its line: so do the letters of this font in the game
Modern.badge = { 58, 53, -36 }
Modern.stop = 28
Modern.more = 22 -- the button of the graph beside it
Modern.top, Modern.menu = 72, 20
Modern.title = { 27, "LEFT", "TOPLEFT", 94, -36 }
Modern.page = { side = { 11, -8, 2 }, name = 22, about = 58, tabs = 73, bin = 8, line = 41, picture = { -11, 0, 0, 338 } }

local PLAIN, BOLD, BRAND = MEDIA .. "NotoSans-Regular.ttf", MEDIA .. "NotoSans-SemiBold.ttf", MEDIA .. "Gelasio-Regular.ttf"
local FONTS = { page = BRAND, strong = BOLD, heading = BOLD, name = BOLD, nameOn = BOLD, column = BOLD, columnOn = BOLD, total = BOLD, part = BOLD, navOn = BOLD, tabOn = BOLD, onMain = BOLD, picked = BOLD, coin = BOLD, onDanger = BOLD }
-- How far a name in a list moves to stand under the others: these capitals have no free pixel at their left in this font.
function Modern.lead(text) return text:find("^[ATVWY]") and 1 or 0 end
Modern.fonts = { [PLAIN] = { 11, 12, 13, 14, 16, 17, 25, 27 }, [BOLD] = { 11, 12, 13, 14, 15, 16, 17, 20 }, [BRAND] = { 18, 20, 25, 27 } } -- theme_spec checks that no size is missing
function Modern.font(name, size) return FONTS[name] or size == Modern.figure and BOLD or PLAIN end

local function tint(texture, hex, alpha)
    local c = ns.Skin.rgb(hex)
    texture:SetVertexColor(c[1], c[2], c[3], alpha or 1)
end
local function fill(texture, hex, alpha)
    local c = ns.Skin.rgb(hex)
    texture:SetColorTexture(c[1], c[2], c[3], alpha or 1)
    return texture
end
-- One of the addon's white shapes, stretched with whole corners.
local function shape(frame, name, margin, level)
    local piece = frame:CreateTexture(nil, "BACKGROUND", nil, level)
    piece:SetTexture(MEDIA .. name)
    piece:SetTextureSliceMargins(margin, margin, margin, margin)
    piece:SetAllPoints(frame)
    return piece
end
-- Rounded, with a line around.
local function slab(frame) return shape(frame, "LedgerFlatFill", 5, 0), shape(frame, "LedgerFlatEdge", 5, 1) end

-- The game's scrollbar, flat: a rail as high as the view, a thumb, no arrows. Its art is hidden by alpha, as the game sets the thumb's again at each state.
function Modern.scrollBar(bar)
    local track, thumb = bar.Track, bar.Track.Thumb
    ns.Skin.fill(track:CreateTexture(nil, "BACKGROUND"), "line"):SetAllPoints()
    local knob, held = thumb:CreateTexture(nil, "ARTWORK"), false
    knob:SetWidth(6)
    knob:SetPoint("TOP")
    knob:SetPoint("BOTTOM")
    local function paint(bright) ns.Skin.fill(knob, bright and "text" or "muted") end
    thumb:HookScript("OnEnter", ns.guard(function() paint(true) end))
    thumb:HookScript("OnLeave", ns.guard(function() paint(held) end))
    thumb:HookScript("OnMouseDown", ns.guard(function(_, button) held = held or button == "LeftButton" end)) -- bright already: the mouse is on it
    -- Released elsewhere, or still on the 4 px around it that also take the mouse.
    thumb:HookScript("OnMouseUp", ns.guard(function(_, button) if button == "LeftButton" then held = false; paint(ns.Read.plain(thumb:IsMouseOver(4, -4, -4, 4))) end end))
    thumb:HookScript("OnHide", ns.guard(function() held = false; paint(false) end))
    paint(false)
    for _, part in ipairs({ track.Begin, track.Middle, track.End, thumb.Begin, thumb.Middle, thumb.End }) do part:SetAlpha(0) end
    bar.Back:Hide() -- hidden, not gone: the bar still updates them
    bar.Forward:Hide()
    track:ClearAllPoints()
    track:SetAllPoints(bar)
end

-- looks: per state { ground, line }.
local function flat(looks)
    return function(b)
        local ground, line = slab(b)
        return function(state)
            local look = looks[state] or looks.normal
            tint(ground, look[1])
            tint(line, look[2])
        end
    end
end
Modern.main = flat({ normal = { "b08a68", "8e6c50" }, hover = { "c29a78", "8e6c50" }, pressed = { "a28062", "8e6c50" } })
Modern.lone = Modern.main
Modern.danger = flat({ normal = { "8c3d36", "6e2f2a" }, hover = { "a84c43", "6e2f2a" }, pressed = { "6f302b", "6e2f2a" } })
Modern.second = flat({ normal = { "263033", "66777d" }, hover = { "2e393d", "66777d" }, pressed = { "1e272a", "66777d" } })

function Modern.field(box)
    local ground, line = slab(box)
    tint(ground, "12181b")
    return function(on) tint(line, on and "c79a6b" or "56686d") end
end

function Modern.square(b)
    local ground, line = slab(b)
    tint(line, "465055")
    return function(state) tint(ground, "ffffff", state == "hover" and .075 or 0) end
end

-- light: added to the ground under the mouse.
local function plate(b, light)
    local ground, glow = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "HIGHLIGHT")
    ground:SetAllPoints(b)
    glow:SetAllPoints(b)
    glow:SetBlendMode("ADD")
    fill(glow, light)
    return ground, glow
end
function Modern.plate(b)
    local ground, glow = plate(b, "191e20")
    fill(ground, "18292d")
    return function(on)
        ground:SetShown(on)
        glow:SetShown(not on)
    end
end
function Modern.entry(b, page)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", 16, 0)
    return function(on) ns.Skin.glyph(icon, page, on and "mark" or "muted") end
end
function Modern.row(b)
    local ground, glow = plate(b, "131719")
    fill(ground, "23363a")
    local edge, rule = b:CreateTexture(nil, "BORDER"), b:CreateTexture(nil, "BORDER")
    fill(edge, "b08a68")
    edge:SetPoint("TOPLEFT")
    edge:SetPoint("BOTTOMLEFT")
    edge:SetWidth(3)
    fill(rule, "465055")
    rule:SetPoint("TOPLEFT", b, "BOTTOMLEFT")
    rule:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT")
    rule:SetHeight(1)
    return function(on)
        ground:SetShown(on)
        edge:SetShown(on)
        glow:SetShown(not on)
    end
end

-- A closed one has a dark plate of its own: its words are read over any picture.
function Modern.tab(b)
    local ground, line = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BORDER", nil, 1)
    ground:SetAllPoints(b)
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", "SetHeight" }, { "TOPLEFT", "BOTTOMLEFT", "SetWidth" }, { "TOPRIGHT", "BOTTOMRIGHT", "SetWidth" } }) do
        local rim = fill(b:CreateTexture(nil, "BORDER"), "465055")
        rim:SetPoint(side[1])
        rim:SetPoint(side[2])
        rim[side[3]](rim, 1)
    end
    fill(line, "b08a68")
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(2)
    return function(on, over)
        fill(ground, on and "1d3a40" or "14191b", on and 1 or .88)
        line:SetShown(on)
        ns.Skin.dress(b.text, 14, on and "tabOn" or over and "tabOver" or "tab")
    end
end

-- The offer is a plain rectangle, asked by the user; the dialog has the cut corners of the window.
local SOLID = { bar = 1, mini = .9, tip = .9 } -- their grounds: the farm bar, the small bar, what that one tells
function Modern.panel(frame, kind)
    if kind == "offer" then return ns.Skin.backdrop(frame, "1c2225", 1, "b08a68") end
    if SOLID[kind] then
        local ground, line = slab(frame)
        line:SetDrawLayer("BACKGROUND", 3) -- its round corners stay over what fills the panel, see SessionTip
        tint(ground, "1c2225", SOLID[kind])
        return tint(line, "68777c")
    end
    tint(shape(frame, "LedgerDialogFill", 20, 0), "242c30")
    shape(frame, "LedgerRimThin", 20, 1)
end

function Modern.card() end -- the side is its ground

function Modern.window(win, front, top)
    local case = win:CreateTexture(nil, "BACKGROUND")
    case:SetTexture(MEDIA .. "LedgerCase")
    case:SetTextureSliceMargins(16, 72, 16, 40) -- its first 72 rows are the head, with the line below it
    case:SetAllPoints(win)
    shape(front, "LedgerRim", 20, 0)
    local line = fill(top:CreateTexture(nil, "BORDER"), "465055") -- before the cross
    line:SetPoint("TOPRIGHT", -57, -21)
    line:SetSize(1, 30)
end

function Modern.section(band)
    fill(band:CreateTexture(nil, "BACKGROUND"), "1c2428"):SetAllPoints(band)
    for _, side in ipairs({ "TOP", "BOTTOM" }) do
        local rule = fill(band:CreateTexture(nil, "BORDER"), "343f44")
        rule:SetPoint(side .. "LEFT")
        rule:SetPoint(side .. "RIGHT")
        rule:SetHeight(1)
    end
end

function Modern.option(b)
    local ground, glow = plate(b, "060809")
    fill(ground, "465055")
    local face = fill(b:CreateTexture(nil, "BACKGROUND", nil, 1), "242c30")
    face:SetPoint("TOPLEFT", 1, -1)
    face:SetPoint("BOTTOMRIGHT", -1, 1)
    return function(on) glow:SetShown(not on) end
end

function Modern.check(box)
    local ground, line = slab(box)
    local mark = ns.Skin.tick(box)
    return function(on, usable)
        tint(ground, on and (usable and "b08a68" or "465055") or "1c2428")
        tint(line, usable and (on and "8e6c50" or "68777c") or "465055")
        for _, stroke in ipairs(mark) do
            stroke:SetShown(on)
            fill(stroke, usable and "281b14" or "889396")
        end
    end
end

function Modern.box(c, x, y, width, height)
    c:box(x, y, width, height, "side", "line", -6)
end

function Modern.divider(texture)
    fill(texture, "465055")
    texture:SetWidth(1)
end

function Modern.close(b)
    b:SetSize(36, 36)
    b:SetPoint("TOPRIGHT", -12, -18)
    local wash = b:CreateTexture(nil, "HIGHLIGHT")
    wash:SetAllPoints(b)
    fill(wash, "ffffff", .075)
    for _, way in ipairs({ { 10.5, 25.5 }, { 25.5, 10.5 } }) do
        local line = b:CreateLine(nil, "ARTWORK")
        line:SetThickness(2)
        line:SetStartPoint("TOPLEFT", b, way[1], -10.5)
        line:SetEndPoint("TOPLEFT", b, way[2], -25.5)
        fill(line, "d5dbd9")
    end
end

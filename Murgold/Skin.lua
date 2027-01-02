-- The look that every part of the addon draws with: the colours and fonts of the theme in use, the shared colours, the addon's icons.
-- Skin.art is the theme, Modern (the player reads "Murgold") or Forever: it draws the buttons, panels and frames.
local _, ns = ...
local Skin = { color = {} }
ns.Skin = Skin

local color, code, apart = Skin.color, {}, nil
local SHARED = { -- what stands for something in the graphs and on the map
    record = "ff3b30", worth = "ffbf26", ah = "c98500", vendor = "3987e5", gain = "1f9e5a", loss = "e66767", coin = "ffd100", guess = "c9b2ff", ink = "1a0f07", route = "ffd100", from = "5fe04a", to = "ff6b57", paper = "a98246", glint = "fff6d0",
    who1 = "2370cd", who2 = "d95926", who3 = "b07ae8", who4 = "00a888", others = "b9b0a5", -- the characters: apart in every pair, on the ground of both themes
    fit = "5fe04a", worn = "ffc23d", tired = "f07a1c", broken = "ff3b30",
    enough = "a9d6a0", few = "f2b880", none = "f39c91", -- the dungeons left this hour, light beside a title; few: a guess too
}
-- In place of those above with the colorblind mode of the game or one of its filters. A new colour there: check every pair for colour-blind eyes too.
local APART = { gain = "419977", loss = "f24e71", who3 = "c48af2", others = "6f685c" }
local NUMBER = "NumberFont_Shadow_Med"
Skin.white = "Interface\\Buttons\\WHITE8X8"
Skin.MIDDLE = 686 -- width of the list: the pages over it, the large graph, the graph under it and the cards of the settings follow
Skin.SIDE = 418 -- width of the right side of the window: its texts, the graphs, the picture of a place and the settings follow

-- "ffd100", or with how solid it is: "ffd10080".
function Skin.rgb(hex)
    local c = {}
    for i = 1, #hex, 2 do c[#c + 1] = tonumber(hex:sub(i, i + 1), 16) / 255 end
    return c
end

-- name: MurgoldDB.theme, "forever" or nothing. Anything else is the look of Murgold, also the "modern" of older saves. Another one only before the first drawing: what is drawn keeps its art.
function Skin.use(name)
    Skin.theme = name == "forever" and name or nil
    Skin.art = Skin.theme and ns.Forever or ns.Modern
    apart = ns.Read.colorblind()
    for _, list in ipairs({ SHARED, Skin.art.colors, apart and APART or nil }) do
        for key, hex in pairs(list) do color[key], code[key] = Skin.rgb(hex), "|cff" .. hex:sub(1, 6) end
    end
end
Skin.use()
-- Before each drawing of the window: the player may have changed the colorblind mode since.
function Skin.follow() if ns.Read.colorblind() ~= apart then Skin.use(Skin.theme) end end

-- For what is only a look: an error there must not keep away what stands on it, such as Stop farm. The game is told of it.
-- Returns false after an error, else true and what fn returns.
Skin.try = ns.try

-- The ground of a small panel.
function Skin.panel(frame, kind) Skin.try(Skin.art.panel, frame, kind) end

-- "|cffbcaa90...|r": a part of a text in another colour.
function Skin.paint(text, name) return code[name] .. text .. "|r" end

-- The size and the colour of a text; the theme may also give a colour its own font. The font only when it changes: the client builds it again at every call.
function Skin.dress(text, size, name)
    local font = Skin.art.font(name, size)
    if text.number then size = size + Skin.art.numbers end
    local changed = text.size ~= size or text.face ~= font
    if changed then
        text.size, text.face = size, font
        local file, _, flags = text:GetFont()
        local ok, done
        if font then ok, done = pcall(text.SetFont, text, font, size, "") end -- a file it cannot read: false, nothing or an error
        if not (ok and done) then text:SetFont(file, size, flags) end
        if font then text:SetShadowOffset(name == "onMap" and 1 or 0, name == "onMap" and -1 or 0) end
    end
    local bare = (name == "picked" or name == "strong" or name == "coin") and name or false -- bold without a black shadow: dark on gold it would smear
    if bare ~= (text.bare or false) then
        text.bare, changed = bare, true
        if font then text:SetShadowColor(0, 0, 0, bare and 0 or 1)
        else -- the game's font has no bold: its shadow is the same letters again, a little to the right
            local c = color[bare or name]
            if bare then text:SetShadowColor(c[1], c[2], c[3], 1) else text:SetShadowColor(0, 0, 0, 1) end
            text:SetShadowOffset(bare and .8 or 1, bare and 0 or -1)
        end
    end
    if changed then -- the client draws nothing new for a text that stays the same, also in another font or size
        local words = text:GetText()
        if words and words ~= "" then
            text:SetText("")
            text:SetText(words)
        end
    end
    text:SetTextColor(unpack(color[name]))
end

local function label(font, parent, size, name)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text.number = font == NUMBER
    Skin.dress(text, size, name or "title")
    text:SetWordWrap(false)
    return text
end
function Skin.label(...) return label("GameFontNormal", ...) end
-- One that goes on over several lines, from the left. width: where a line ends. spacing: more room between the lines, or nil.
function Skin.words(parent, size, name, width, spacing)
    local text = Skin.label(parent, size, name)
    text:SetWidth(width)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(true)
    if spacing then text:SetSpacing(spacing) end
    return text
end
-- An amount or a time alone: the font the game keeps for numbers.
function Skin.number(...) return label(NUMBER, ...) end

function Skin.fill(texture, name, alpha)
    local c = color[name]
    texture:SetColorTexture(c[1], c[2], c[3], alpha or c[4] or 1)
    return texture
end

-- One of the addon's own icons, white in the file.
local GLYPHS = { ses = 0, all = 1, places = 2, world = 3, bin = 4, grow = 5, down = 6, dot = 7, mobs = 8, opts = 9, ring = 10, armor = 11, search = 12, close = 13, gold = 14, swap = 15, warn = 16 }
function Skin.glyph(texture, name, tint, upsideDown)
    local x, y = GLYPHS[name] % 4 / 4, math.floor(GLYPHS[name] / 4) / 8
    texture:SetTexture("Interface\\AddOns\\Murgold\\Media\\Glyphs")
    texture:SetTexCoord(x, x + .25, upsideDown and y + .125 or y, upsideDown and y or y + .125)
    texture:SetVertexColor(unpack(color[tint]))
end

-- One of them as a new picture of this size. The caller places it.
function Skin.icon(frame, name, size, tint)
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    Skin.glyph(icon, name, tint)
    return icon
end

-- A ring, 16 px, with a dot in the middle of the frame. Returns the ring.
function Skin.target(frame, tint)
    local parts = {}
    for name, size in pairs({ ring = 16, dot = 8 }) do -- both even, and not moved to whole pixels: else the dot is not in the middle
        local part = frame:CreateTexture(nil, "OVERLAY")
        part:SetSnapToPixelGrid(false)
        part:SetTexelSnappingBias(0)
        part:SetSize(size, size)
        part:SetPoint("CENTER")
        Skin.glyph(part, name, tint)
        parts[name] = part
    end
    return parts.ring
end

-- A check mark in a frame of 18 px: its two lines, that the caller colours.
function Skin.tick(frame)
    local mark = {}
    for index, way in ipairs({ { 4.5, 9.5, 7.5, 12.5 }, { 7.5, 12.5, 13.5, 5.5 } }) do
        local stroke = frame:CreateLine(nil, "ARTWORK")
        stroke:SetThickness(2)
        stroke:SetStartPoint("TOPLEFT", frame, way[1], -way[2])
        stroke:SetEndPoint("TOPLEFT", frame, way[3], -way[4])
        mark[index] = stroke
    end
    return mark
end

-- What is in progress: that in red, fading slowly in and out. tint: another colour, for something else.
function Skin.mark(parent, tint)
    local mark = CreateFrame("Frame", nil, parent)
    mark:SetSize(16, 16)
    Skin.target(mark, tint or "record")
    local breath = mark:CreateAnimationGroup()
    local fade = breath:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(.35)
    fade:SetDuration(1.2)
    breath:SetLooping("BOUNCE")
    -- At each drawing too: the window that shows itself again in its OnHide may leave the animation stopped.
    function mark.play()
        if mark.still then return breath:Stop() end
        if mark:IsVisible() and not breath:IsPlaying() then breath:Play() end
    end
    mark:SetScript("OnShow", ns.guard(mark.play))
    return mark
end

-- In its place while the farm is paused: the ring with two bars, that do not glow.
function Skin.halt(parent)
    local halt = CreateFrame("Frame", nil, parent)
    halt:SetSize(16, 16)
    local ring = halt:CreateTexture(nil, "OVERLAY")
    ring:SetAllPoints(halt)
    Skin.glyph(ring, "ring", "worth")
    for _, x in ipairs({ -2, 2 }) do
        local stroke = Skin.fill(halt:CreateTexture(nil, "OVERLAY"), "worth")
        stroke:SetSize(2, 6)
        stroke:SetPoint("CENTER", x, 0)
    end
    return halt
end

-- The light of a farm in progress: the mark and its halt at one place, given as for SetPoint. light.show(on, paused) shows the right one, or none.
function Skin.light(parent, ...)
    local light = { mark = Skin.mark(parent), halt = Skin.halt(parent) }
    light.mark:SetPoint(...)
    light.halt:SetPoint(...)
    function light.show(on, paused)
        light.mark:SetShown(on and not paused)
        light.halt:SetShown(on and paused)
        light.mark.play()
    end
    return light
end

-- Makes a frame fade in, once. The frame is shown already: without the animation it is only there at once.
function Skin.arrive(frame)
    frame.gone = nil
    if not frame.arrival then
        frame.arrival = frame:CreateAnimationGroup()
        local fade = frame.arrival:CreateAnimation("Alpha")
        fade:SetFromAlpha(0)
        fade:SetToAlpha(1)
        fade:SetDuration(.2)
    end
    if frame.departure then frame.departure:Stop() end
    frame.arrival:Stop()
    frame.arrival:Play()
end
local function fade(frame)
    if not frame.departure then
        frame.departure = frame:CreateAnimationGroup()
        local fade = frame.departure:CreateAnimation("Alpha")
        fade:SetFromAlpha(1)
        fade:SetToAlpha(0)
        fade:SetDuration(.2)
        frame.departure:SetScript("OnFinished", ns.guard(function() frame:Hide() end))
        frame:HookScript("OnHide", ns.guard(function() if frame.gone and not frame:IsVisible() then frame:Hide() end end)) -- the whole interface was hidden: this fade would never end
    end
    if frame.arrival then frame.arrival:Stop() end
    frame.departure:Play()
    C_Timer.After(.5, ns.guard(function() if frame.gone and not frame.departure:IsPlaying() then frame:Hide() end end)) -- the client may have stopped it, then nothing would hide the frame
end
-- The other way: it fades out, then hides. It counts as gone from the start.
function Skin.leave(frame)
    frame.gone = true
    if not (frame:IsVisible() and Skin.try(fade, frame)) then frame:Hide() end
end
-- Shown, and not on its way out.
function Skin.here(frame) return frame:IsShown() and not frame.gone end

-- A frame comes up from below, or goes down and hides, as it fades. The caller draws the state it ends in.
local WAY, SECONDS = 28, .25
function Skin.slide(frame, away)
    local name = away and "leaving" or "coming"
    if not frame[name] then
        local group = frame:CreateAnimationGroup()
        local function step(kind, order, seconds)
            local one = group:CreateAnimation(kind)
            one:SetOrder(order)
            one:SetDuration(seconds)
            return one
        end
        if not away then -- first, in no time: down and out of sight
            step("Translation", 1, 0):SetOffset(0, -WAY)
            local out = step("Alpha", 1, 0)
            out:SetFromAlpha(0)
            out:SetToAlpha(0)
        end
        local move, fade = step("Translation", 2, SECONDS), step("Alpha", 2, SECONDS)
        move:SetOffset(0, away and -WAY or WAY)
        move:SetSmoothing(away and "IN" or "OUT")
        fade:SetFromAlpha(away and 1 or 0)
        fade:SetToAlpha(away and 0 or 1)
        if away then group:SetScript("OnFinished", ns.guard(function() frame:Hide() end)) end
        frame[name] = group
    end
    if frame.leaving then frame.leaving:Stop() end -- its end must not hide what comes back
    frame:Show()
    frame[name]:Play()
end

-- A flat ground and a thin line, for a frame with BackdropTemplate.
function Skin.backdrop(frame, ground, alpha, line)
    local g, l = Skin.rgb(ground), Skin.rgb(line)
    frame:SetBackdrop({ bgFile = Skin.white, edgeFile = Skin.white, edgeSize = 1 })
    frame:SetBackdropColor(g[1], g[2], g[3], alpha)
    frame:SetBackdropBorderColor(l[1], l[2], l[3])
end

-- The client builds the letters of a font in a size when a text on the screen first asks for them, and that text can stay blank. So they are
-- all drawn once at login, too faint to see. Hidden texts would build nothing.
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ\nabcdefghijklmnopqrstuvwxyz0123456789\nÀÂÇÈÉÊËÎÏÔÙÛÜŒàâçèéêëîïôùûüœÄÖÜäöß +-~#?!.,:;/%()'\"<>·…–—×‹›«»“”„"
local function load()
    if not next(Skin.art.fonts) then return end
    local frame, drawn = CreateFrame("Frame", nil, UIParent), 0
    frame:SetSize(1, 1)
    frame:SetPoint("TOPLEFT")
    frame:SetAlpha(.01)
    for file, sizes in pairs(Skin.art.fonts) do
        for _, size in ipairs(sizes) do
            local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            text:SetPoint("TOPLEFT")
            pcall(text.SetFont, text, file, size, "")
            text:SetText(LETTERS)
        end
    end
    frame:SetScript("OnUpdate", ns.guard(function() -- before each drawing: the third one comes after two of them
        drawn = drawn + 1
        if drawn < 3 then return end
        frame:SetScript("OnUpdate", nil)
        frame:Hide()
    end))
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN") -- the saved choice is there, and nothing is drawn yet
events:SetScript("OnEvent", ns.guard(function()
    Skin.use(MurgoldDB.theme)
    load()
    MurgoldDB.theme = Skin.theme -- an unknown one is forgotten: the options would ask for a /reload for ever
end))

-- The search fields over the list: by place, date and character. State keeps the words, Finder looks for them.
local _, ns = ...
local Read, Skin, Controls, State = ns.Read, ns.Skin, ns.Controls, ns.State
local Search = {}
ns.Search = Search

local RIGHT = -20 -- from the right side of the list
local HINTS = { all = ns.L("Place, date, character"), world = ns.L("Zone, date, character"), places = ns.L("Dungeon, date, character"), ses = ns.L("Date, place, character") }
local boxes = {}

local function clearer(box)
    local b = CreateFrame("Button", nil, box)
    b:SetSize(28, 28)
    b:SetPoint("RIGHT", -1, 0)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(10, 10)
    icon:SetPoint("CENTER")
    local function tint(name) return function() Skin.glyph(icon, "close", name) end end
    tint("muted")()
    b:SetScript("OnEnter", tint("text"))
    b:SetScript("OnLeave", tint("muted"))
    b:SetScript("OnHide", tint("muted")) -- a hidden one may not be told that the mouse left
    b:SetScript("OnClick", function() box:SetText("") end)
    Controls.tip(b, function(tip) tip:SetText(ns.L("Clear the search"), unpack(Skin.color.tip)) end)
    return b
end

local function field(frame, page, about)
    local box = CreateFrame("EditBox", nil, frame)
    box:SetSize(page == "ses" and 200 or 300, 30) -- a button stands beside the one of the sessions
    box:SetPoint("TOPRIGHT", RIGHT, -16)
    box:SetAutoFocus(false)
    box:SetMaxLetters(40)
    box:SetTextInsets(30, 30, 0, 0)
    box:SetFontObject("GameFontNormal")
    Skin.dress(box, 13, "text")
    local ok, paint = Skin.try(Skin.art.field, box)
    if not ok then paint = function() end end
    local lens = box:CreateTexture(nil, "ARTWORK")
    lens:SetSize(14, 14)
    lens:SetPoint("LEFT", 9, 0)
    Skin.glyph(lens, "search", "muted")
    local hint, clear = Skin.label(box, 13, "muted"), clearer(box)
    hint:SetPoint("LEFT", 30, 0)
    hint:SetText(about)
    local on = false
    local function look()
        local empty = box:GetText() == ""
        paint(on)
        hint:SetShown(empty and not on)
        clear:SetShown(not empty)
    end
    box.words = ""
    box:SetScript("OnTextChanged", function()
        look()
        local words = box:GetText()
        if words == box.words then return end -- the client also calls this without a change
        box.words = words
        State.search(page, words)
    end)
    -- A field that keeps the focus keeps the keys of the game: a click anywhere else and a fight give them back.
    box:SetScript("OnEditFocusGained", function()
        on = true
        look()
        box:RegisterEvent("GLOBAL_MOUSE_DOWN")
        box:RegisterEvent("PLAYER_REGEN_DISABLED")
    end)
    box:SetScript("OnEditFocusLost", function()
        on = false
        look()
        box:UnregisterAllEvents()
    end)
    box:SetScript("OnEvent", function(_, event) if event ~= "GLOBAL_MOUSE_DOWN" or not Read.plain(box:IsMouseOver()) then box:ClearFocus() end end)
    for _, name in ipairs({ "OnEscapePressed", "OnEnterPressed", "OnHide" }) do box:SetScript(name, function() box:ClearFocus() end) end
    box.look = look
    look()
    return box
end

function Search.build(frame) for page, about in pairs(HINTS) do boxes[page] = field(frame, page, about) end end

-- room: what the button at the right of the sessions takes.
function Search.place(room) boxes.ses:SetPoint("TOPRIGHT", RIGHT - room, -16) end

function Search.draw()
    for page, box in pairs(boxes) do
        box:SetShown(State.page == page and not State.big)
        if State.ask then box:ClearFocus() end
        local words = State.find[page] or ""
        if words ~= box.words then -- emptied from elsewhere. Not compared with the text: the client may tell a new letter a moment later
            box.words = words
            box:SetText(words)
            box.look() -- the client may not tell a hidden field
        end
    end
end

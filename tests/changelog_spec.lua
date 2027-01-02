-- The tab of the settings with the change log: its data, its lines, and the way between the two tabs. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, card, checked = T.C, T.same, T.has, T.card, T.checked
C.letters = dofile("tests/letters.lua") -- lines wrap as with the fonts
local ns
local function open(language) C.locale = language; MurgoldDB, UIParent.kids = nil, {}; T.load(true); ns = T.ns(); ns.open("opts") end

-- The data: final versions, the newest first; the parts in one order, none twice, none empty; each text on one line
open("enUS")
local last, ORDER = math.huge, { ["New features"] = 1, Improvements = 2, ["Improvements: farms"] = 3, ["Improvements: gold and sessions"] = 4, ["Improvements: settings and language"] = 5, Fixed = 6, ["Fixed: farms and window"] = 7, ["Fixed: gold and sessions"] = 8 }
assert(#ns.Changelog >= 3)
for _, entry in ipairs(ns.Changelog) do
    local major, minor, patch = entry.version:match("^(%d+)%.(%d+)%.(%d+)$"); assert(major, entry.version)
    local rank = major * 1e6 + minor * 1e3 + patch; assert(rank < last, entry.version .. " is not below a newer one"); last = rank
    local before = 0; assert(#entry > 0, entry.version)
    for _, part in ipairs(entry) do
        assert(ORDER[part[1]] and ORDER[part[1]] > before, entry.version .. ": " .. part[1]); before = ORDER[part[1]]
        assert(#part > 1, entry.version .. ": empty"); assert(#part <= 9, entry.version .. ": too long a list under " .. part[1]); for _, text in ipairs(part) do assert(text:find("%S") and not text:find("[\n|]"), text) end
    end
end

local FIRST = "Version 1%.0%.0"
for language, words in pairs({ enUS = { "General", "Change log", "Theme", "Show the minimap button", "All farms", "Settings" }, frFR = { "Général", "Nouveautés", "Thème", "Afficher le bouton de la minicarte", "Tous les farms", "Réglages" }, deDE = { "Allgemein", "Neuerungen", "Design", "Minimap-Button anzeigen", "Alle Farms", "Optionen" } }) do
    open(language); local GENERAL, LOG, THEME, MINI, FARMS, SETTINGS = unpack(words)
    local function tab(name) return select(3, C.find(name)).parent end
    -- The settings open on the cards
    assert(tab(GENERAL).on and not tab(LOG).on and has(THEME) and not has(FIRST), language)
    local view = card(MINI).parent.parent.parent
    C.press(LOG); C.wheel(view, -1); assert(view.offset > 0); ns.State.set("optTab", "farms"); same(view.offset, 0); assert(not has(FIRST) and not tab(LOG).on and not tab(GENERAL).on, language)
    C.press(LOG); assert(tab(LOG).on and not tab(GENERAL).on and not has(THEME) and not has(MINI), language); same(view.offset, 0, "the other tab: from its top")
    assert(has("Version 0.2.0"), "the version in use stays")

    -- Every version, title and line, one below the other, in the width of the page
    C.layout(); local child, low = C.box(view.child), 0
    local function below(text, from)
        local at
        C.each(function(w) if not at and w.kind == "FontString" and w.text == text and C.box(w)[2] >= low then at = C.box(w) end end, view.child)
        assert(at, language .. ", not below the one before: " .. text); same(at[1] - child[1], from, text)
        assert(at[1] + at[3] <= child[1] + child[3], text); low = at[2] + at[4]
        return at
    end
    local dashes, wrapped = 0, 0; C.each(function(w) if w.kind == "FontString" and w.text == "-" then dashes = dashes + 1 end end, view.child)
    for _, entry in ipairs(ns.Changelog) do
        below("Version " .. entry.version, 9)
        for _, part in ipairs(entry) do
            below(part[1], 9)
            for i = 2, #part do if below(part[i], 23)[4] > 20 then wrapped = wrapped + 1 end; dashes = dashes - 1 end
        end
    end
    same(dashes, 0, "one dash for each line"); assert(wrapped > 0)
    -- The end of the last one can be reached, with a little room and no more
    local room = child[2] + view.child.h - low; assert(room >= 4 and room <= 24, language .. ": " .. room)
    for _ = 1, 100 do C.wheel(view, -1) end; same(view.offset, view.child.h - view.h)

    -- A drawing during a farm does not move it. It is there again after another page, from its top; the game's options open that page too
    local was = view.offset; ns.Window.draw(); same(view.offset, was)
    C.press(FARMS); assert(not has(FIRST)); C.press(SETTINGS); assert(has(FIRST) and not has(THEME)); same(view.offset, 0)
    C.escape(); ns.open("opts"); assert(has(FIRST))
    -- The cards that a gamepad hides stay away too
    Enum.InputDeviceInterfaceType, C_InputInterfaceStyle = { Gamepad = 2 }, { GetCurrentStyle = function() return 2 end }; ns.Window.draw(); assert(has(FIRST) and not has(THEME)); C_InputInterfaceStyle = nil
    -- Back: the cards answer again
    C.wheel(view, -1); assert(view.offset > 0)
    C.press(GENERAL); assert(tab(GENERAL).on and has(THEME) and not has(FIRST)); same(view.child.h, 478); same(view.offset, 0)
    assert(checked(MINI)); C.press(MINI); same(MurgoldDB.noMinimap, true); assert(not checked(MINI) and tab(GENERAL).on)
    same(C.reported and C.reported[1], nil)
end
-- After a login: the cards again
open("frFR"); C.press("Nouveautés"); T.load(true); T.ns().open("opts"); assert(has("Thème") and not has(FIRST))
print("ok")

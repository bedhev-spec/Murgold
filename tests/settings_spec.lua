-- The page of the settings: version, theme, question at a dungeon. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm, card, checked = T.C, T.same, T.has, T.farm, T.card, T.checked
local HINT = "Recharge l'interface pour changer de thème."
local ns

-- The addon after a login or a /reload, with what was saved; the window on its settings.
local function open()
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, nil, nil, {}, nil
    GameTooltip:Hide()
    T.load(true); ns = T.ns()
    ns.open(); C.press("Réglages")
end
local MINI, QUIET, PICTURE = "Afficher le bouton de la minicarte", "Proposer un farm à l'entrée d'un donjon", "Montrer une image sur les plantes et les minerais"
local BUFFS, PRICES = "Noter mes buffs et consommables pendant un farm", "Prix de l'HV"
local function tab(name) ns.State.set("optTab", name) end
-- One of the two themes. The name of the window is also the one of a theme: the second one is the button.
local function nth(name) return name == "Murgold" and 2 or 1 end
local function pick(name) C.press(name, nth(name)) end
local function chosen(name) return T.picked(select(3, C.find(name, nth(name)))) end

MurgoldDB = nil; open()
assert(has("Version 0.2.0") and has("Les mêmes réglages pour tous tes personnages.") and has("Réglages", MurgoldWindow), table.concat(C.texts(), "\n"))

-- The theme: the one of Murgold until the other is chosen, and first; the page says how to apply it, and only while it must be
same(MurgoldDB.theme, nil); assert(chosen("Murgold") and not chosen("Forever") and not has(HINT)); same(ns.Skin.art, ns.Modern); assert(T.at("Murgold", 2)[1] < T.at("Forever")[1])
pick("Forever"); same(MurgoldDB.theme, "forever"); assert(chosen("Forever") and not chosen("Murgold") and has(HINT)); same(ns.Skin.art, ns.Modern, "nothing changes before /reload")
pick("Forever"); same(MurgoldDB.theme, "forever", "twice"); pick("Murgold"); same(MurgoldDB.theme, nil); assert(chosen("Murgold") and not has(HINT), "back: nothing to apply")
-- Alone on its card the button that reloads has the colour of our main button, and in Forever that of the game for a second one
local function ground(text) for _, w in ipairs(select(3, C.find(text)).parent.kids) do if w.kind == "Texture" and w.layer == "BACKGROUND" then return w.atlas or table.concat(w.tint, " ") end end end
for _, name in ipairs({ "Forever", "Murgold" }) do
    pick(name); assert(has(HINT)); if ns.Skin.art == ns.Forever then same(ground("Recharger"), "common-button-tertiary-normal") else same(ground("Recharger"), ground("Démarrer")) end; open(); same(ns.Skin.art, name == "Forever" and ns.Forever or ns.Modern); assert(chosen(name) and not chosen(name == "Forever" and "Murgold" or "Forever") and not has(HINT), "applied")
    assert(checked(MINI) and not checked(PICTURE)); C.press(MINI); assert(not checked(MINI)); C.press(MINI)
end
-- The button beside it reloads the interface, from the click and never in combat
local reloads, combat = 0, true; function ReloadUI() reloads = reloads + 1 end; function InCombatLockdown() return combat end
local REFUSED = "Impossible en combat. Réessaie après."
local low = T.at(MINI)[2]; assert(not has("Recharger")); pick("Forever"); assert(has("Recharger")); same(T.at(MINI)[2], low, "nothing below moves"); C.press("Recharger"); same(reloads, 0); assert(has(REFUSED) and not has(HINT) and has("Recharger"))
pick("Forever"); assert(has(HINT) and not has(REFUSED), "chosen again"); C.press("Recharger"); assert(has(REFUSED)); combat = false; ns.Window.draw(); assert(has(HINT) and not has(REFUSED), "the fight is over"); combat = true; ns.Window.draw(); assert(has(HINT) and not has(REFUSED), "another fight, no other click"); C.press("Recharger"); assert(has(REFUSED)); combat = false; C.press("Recharger"); same(reloads, 1)
local hint, button = T.at(REFUSED), T.at("Recharger"); assert(button[1] > hint[1] + hint[3])
local plate = C.box(select(3, C.find("Recharger")).parent); assert(plate[2] + plate[4] <= C.box(card(MINI))[2], "clear of the next card")
local wide = C.box(card("Thème")); C.click(wide[1] + wide[3] - 20, wide[2] + 20); C.click(wide[1] + 20, wide[2] + 20); same(MurgoldDB.theme, "forever", "only its two names take a click"); same(reloads, 1); same(C.move(wide[1] + 20, wide[2] + 20), card("Thème").parent.parent.parent.parent, "and it stays dark under the mouse") -- the page, above the scroll view of the cards
pick("Murgold"); assert(not has("Recharger") and not has(HINT) and not has(REFUSED))
for _, old in ipairs({ "modern", "ancien" }) do MurgoldDB.theme = old; open(); assert(chosen("Murgold") and not has(HINT), "its name in older saves, or one that no longer exists"); same(MurgoldDB.theme, nil); same(ns.Skin.art, ns.Modern) end

-- The minimap button: there unless hidden, at once and after a login. Without it /murgold opens the window
local function mini() return MurgoldMinimapButton:IsVisible() end
same(MurgoldDB.noMinimap, nil); assert(checked(MINI) and mini())
-- The button in the game's own options opens the window over itself: its second click is not for the card that came there
do
    local b, over = C.box(card(MINI)), CreateFrame("Button", nil, UIParent); over:SetFrameStrata("HIGH"); over:SetFrameLevel(999); over:SetPoint("TOPLEFT", UIParent, b[1], -b[2]); over:SetSize(b[3], b[4]); ns.Controls.click(over, function() over:Hide() end)
    local x, y = b[1] + b[3] / 2, b[2] + b[4] / 2; same(C.click(x, y), over); assert(not over:IsShown()); C.click(x, y); same(MurgoldDB.noMinimap, nil); C.wait(1); C.click(x, y); same(MurgoldDB.noMinimap, true); C.click(x, y); same(MurgoldDB.noMinimap, nil, "the same card, quickly again")
end
C.press(MINI); same(MurgoldDB.noMinimap, true); assert(not checked(MINI) and not mini(), "at once")
open(); assert(not checked(MINI) and not mini(), "after a login"); C.escape(); same(MurgoldWindow:IsShown(), false); SlashCmdList.MURGOLD(""); assert(MurgoldWindow:IsShown() and has(MINI))
C.press(MINI); same(MurgoldDB.noMinimap, nil); assert(checked(MINI) and mini(), "back at once"); open(); assert(mini())
-- The words at the right end inside the card
do
    local left = T.at("Raccourcis")[1]; local _, _, words = C.find("Glisser", 1, MurgoldWindow); local pane = words.parent; while pane.w ~= 418 do pane = pane.parent end
    pane = C.box(pane); local right = 0; C.each(function(w) if w.kind == "Texture" and w.h == 1 and w:IsVisible() and C.box(w)[1] == left and w.w > 300 then right = C.box(w)[1] + w.w end end, MurgoldWindow)
    assert(right > 0 and right <= pane[1] + pane[3] - 10, right .. " of " .. pane[1] + pane[3])
end
-- The card at the right says what opens and starts Murgold; nothing about a button that is hidden
assert(has("Raccourcis") and has("/murgold") and has("/murgold rec") and has("/murgold pause") and has("Met en pause ou reprend un farm") and has("/murgold gold") and has("Bouton de la minicarte") and has("Maj+clic") and has("Glisser"))
C.press(MINI); assert(has("Raccourcis") and has("/murgold gold") and not has("Bouton de la minicarte") and not has("Maj+clic") and not has("Glisser")); C.press(MINI); assert(has("Maj+clic"))
MurgoldMinimapButton.scripts.OnEnter(); same(T.tooltip(), "Murgold | Clic pour ouvrir | Maj+clic pour commencer ou arrêter un farm | Glisser pour déplacer"); MurgoldMinimapButton.scripts.OnLeave()
-- Two tabs of cards: what shows on the screen, and the farms. All fit, without a bar and nothing to scroll, above the bottom line of the window
local BAGS = "Y afficher la place dans les sacs"
local function fits(last)
    C.layout(); local view, bar = card(last).parent.parent.parent, nil; for _, kid in ipairs(view.parent.kids) do if kid.template == "MinimalScrollBar" then bar = kid end end
    same(view.child.h, 478); same(view.range or 0, 0); assert(not bar:IsShown(), "no bar"); C.wheel(view, -1); same(view.offset or 0, 0)
    local seen, low, whole = C.box(view), C.box(card(last)), C.box(MurgoldWindow); assert(low[2] + low[4] + 12 <= seen[2] + seen[4] and seen[2] + seen[4] <= whole[2] + whole[4] - 36)
end
fits(BAGS); assert(has("Apparence") and has("Widget de session") and has(PICTURE) and not has("Démarrage et arrêt") and not has(QUIET) and not has(BUFFS) and not has(PRICES))
C.press("Farms"); same(ns.State.optTab, "farms"); fits(BUFFS); assert(has("Démarrage et arrêt") and has("Prix et notes") and has(QUIET) and has(PRICES) and not has("Apparence") and not has(MINI) and not has(PICTURE) and not has("Widget de session"))
C.press("Tous les farms"); C.press("Réglages"); assert(has(BUFFS), "the tab stays while the window lives"); C.press("Général"); fits(BAGS); assert(not has(BUFFS))

-- The question at a dungeon: asked unless told not to
tab("farms"); assert(checked(QUIET)); C.press(QUIET); same(MurgoldDB.quiet, true); assert(not checked(QUIET)); open(); tab("farms"); assert(not checked(QUIET))
C.press(QUIET); same(MurgoldDB.quiet, nil); assert(checked(QUIET))
-- The whole card takes the click, from its edge to its box
local whole_ = C.box(card(QUIET)); for _, x in ipairs({ 3, whole_[3] / 2, whole_[3] - 20 }) do local was = checked(QUIET); C.click(whole_[1] + x, whole_[2] + whole_[4] - 5); same(checked(QUIET), not was) end
C.press(QUIET); same(MurgoldDB.quiet, nil); MurgoldDB.quiet = false; ns.Window.draw(); assert(checked(QUIET), "as the question reads it"); C.press(QUIET); same(MurgoldDB.quiet, true); C.press(QUIET); same(MurgoldDB.quiet, nil)

-- With a gamepad the question is never asked and the picture never shown: their cards go, and what follows takes their place
Enum.InputDeviceInterfaceType, C_InputInterfaceStyle = { Gamepad = 2 }, { GetCurrentStyle = function() return 2 end }
local child, END = card(BUFFS).parent.parent, "En solo, arrêter une fois le boss final looté"
local was = T.at(QUIET)[2]; ns.Window.draw(); assert(not has(QUIET) and has(BUFFS) and has(PRICES)); same(T.at(END)[2], was); same(child.h, 414)
local band = "Widget de session"; tab("cards"); assert(has("Forever") and has(MINI) and not has(PICTURE)); was = T.at(band)[2]; same(child.h, 414)
C_InputInterfaceStyle = nil; ns.Window.draw(); assert(has(PICTURE)); same(T.at(band)[2], was + 64); same(child.h, 478); tab("farms"); assert(has(QUIET)); same(T.at(END)[2], T.at(QUIET)[2] + 64)

-- The buffs of a farm: noted unless told not to
open(); tab("farms"); assert(checked(BUFFS) and has("Un donjon dit ensuite si un buff t'a fait gagner du temps%.")); same(MurgoldDB.noBuffs, nil)
C.press(BUFFS); same(MurgoldDB.noBuffs, true); assert(not checked(BUFFS)); open(); tab("farms"); assert(not checked(BUFFS)); C.press(BUFFS); same(MurgoldDB.noBuffs, nil); assert(checked(BUFFS))

-- The farm that ends by itself: off unless asked for
open(); tab("farms"); same(MurgoldDB.autoStop, nil); assert(not checked(END)); C.press(END); same(MurgoldDB.autoStop, true); assert(checked(END)); open(); tab("farms"); assert(checked(END)); C.press(END); same(MurgoldDB.autoStop, nil); assert(not checked(END))

-- The farm that starts by itself: on unless told not to. While it is on, the question at the entrance has no effect and takes no click
local START, IDLE = "En solo, démarrer automatiquement en donjon", "Inutile : en solo, les farms démarrent automatiquement%."
MurgoldDB.noAutoStart = nil; ns.Window.draw(); assert(checked(START) and has(IDLE)); assert(has("Quand tu entres sans groupe%. Si tu ressors sans butin, le farm n'est pas gardé%."), "told, not a secret"); C.press(QUIET); same(MurgoldDB.quiet, nil, "without effect")
C.press(START); same(MurgoldDB.noAutoStart, true); assert(not checked(START) and not has(IDLE)); C.press(QUIET); same(MurgoldDB.quiet, true); C.press(QUIET); same(MurgoldDB.quiet, nil)

-- Nothing below it answers: a click on what the list has there changes nothing
MurgoldDB.runs = { farm(1, "Tanaris", "world", 0, 600), farm(2, "Zul'Farrak", "dungeon", 90, 600) }; C.press("Tous les farms"); local run, rx, ry = ns.State.run, C.find(ns.State.run == MurgoldDB.runs[1] and "Zul'Farrak" or "Tanaris")
local right = C.box(MurgoldWindow)[1] + 184 + 600; C.click(right, ry); assert(ns.State.run ~= run, "the row is that wide"); ns.State.set("run", run)
C.press("Réglages"); C.click(right, ry); same(ns.State.run, run); same(ns.State.page, "opts")
-- And nothing below it is drawn for nothing
local drawn, List = 0, ns.List.draw; ns.List.draw = function() drawn = drawn + 1 end; ns.Window.draw(); same(drawn, 0); ns.List.draw = List
-- Another page takes its place, also with the large graph
C.press("Tous les farms"); assert(not has("Version 0.2.0") and has("2 farms")); ns.State.grow(); C.wait(1); C.press("Réglages"); same(ns.State.big, false); assert(has("Version 0.2.0") and not has("Réduire"))
C.escape(); same(MurgoldWindow:IsShown(), false, "Escape closes the window"); ns.open(); assert(has("Version 0.2.0"), "the page it had")

-- The game's options open it there, whatever it showed, open or not
C.press("Sessions"); ns.State.set("big", true); ns.open("opts"); assert(has("Version 0.2.0") and not has("Réduire")); C.press("Ennemis"); C.escape(); ns.open("opts"); assert(has("Version 0.2.0")); C.press("Ennemis"); C.escape(); ns.open(); same(ns.State.page, "mobs"); C.press("Réglages")

-- A farm that starts from here or from the macro leaves the page, and Stop always works
C.press("Démarrer"); assert(ns.Recorder.current()); same(ns.State.page, "opts"); C.wait(5); same(ns.State.page, "opts"); C.press("Stop farm"); same(ns.Recorder.current(), nil); assert(has("Version 0.2.0"))
C.wait(5); SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current()); C.wait(5); same(ns.State.page, "opts"); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil)
-- No page left without its farm
C.press("Réglages"); C.press("Monde ouvert"); same(ns.State.run, MurgoldDB.runs[1]); C.press("Réglages"); C.press("Sessions"); assert(has("Or maintenant"))

-- Opened from the game's options over a delete question: the question goes, it never moves to another thing
local runs = #MurgoldDB.runs; ns.State.set("ask", true); assert(has("Supprimer la session de .*")); ns.open("opts")
assert(has("Version 0.2.0") and not has("Annuler") and not has("Supprimer.*")); same(#MurgoldDB.runs, runs); C.press("Tous les farms"); assert(not has("Annuler"))

-- The right side stands where the one of another page stands, in both themes: its card, its texts and where they end
for _, theme in ipairs({ "forever", "modern" }) do
    MurgoldDB.theme = theme == "forever" and theme or nil; open()
    local function side(name)
        local title, ends = nil, 0; C.each(function(w) if w.text == name and w.size == 20 and w:IsVisible() then title = w end end, MurgoldWindow)
        for _, w in ipairs(title.parent.kids) do if w.kind == "Texture" and w.h == 1 and w:IsVisible() then ends = math.max(ends, C.box(w)[1] + C.box(w)[3]) end end
        local card = C.box(title.parent.parent); return { card[1], card[2], card[3], card[4], C.box(title)[1], ends }
    end
    local own = side("Raccourcis"); C.press("Tous les farms"); ns.State.set("run", MurgoldDB.runs[1]); local other = side("Tanaris")
    for i, what in ipairs({ "card x", "card y", "card width", "card height", "start of the texts", "end of the texts" }) do same(own[i], other[i], theme .. ": " .. what) end
end

print("ok")

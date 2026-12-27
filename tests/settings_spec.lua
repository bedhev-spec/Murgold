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
-- The chosen theme is lit.
local function chosen(name)
    local lit = false
    for _, kid in ipairs(card(name).kids) do lit = lit or kid.kind == "Texture" and kid.shown end
    return lit
end

MurgoldDB = nil; open()
assert(has("Version 0.2.0") and has("Les mêmes réglages pour tous tes personnages.") and has("Réglages", MurgoldWindow), table.concat(C.texts(), "\n"))

-- The theme: Forever until another is chosen; the page says how to apply it, and only while it must be
same(MurgoldDB.theme, nil); assert(chosen("Forever") and not chosen("Modern") and not has(HINT)); same(ns.Skin.art, ns.Forever)
C.press("Modern"); same(MurgoldDB.theme, "modern"); assert(chosen("Modern") and not chosen("Forever") and has(HINT)); same(ns.Skin.art, ns.Forever, "nothing changes before /reload")
C.press("Modern"); same(MurgoldDB.theme, "modern", "twice"); C.press("Forever"); same(MurgoldDB.theme, nil); assert(chosen("Forever") and not has(HINT), "back: nothing to apply")
C.press("Modern"); open(); same(ns.Skin.art, ns.Modern); assert(chosen("Modern") and not chosen("Forever") and not has(HINT), "applied"); assert(checked(MINI) and checked(QUIET) and not checked(PICTURE)); C.press(MINI); assert(not checked(MINI)); C.press(MINI); C.press("Forever"); assert(has(HINT)); open(); same(ns.Skin.art, ns.Forever); assert(not has(HINT))
-- The button beside it reloads the interface, from the click and never in combat
local reloads, combat = 0, true; function ReloadUI() reloads = reloads + 1 end; function InCombatLockdown() return combat end
local REFUSED = "Impossible en combat. Réessaie après."
local low = T.at(MINI)[2]; assert(not has("Recharger")); C.press("Modern"); assert(has("Recharger")); same(T.at(MINI)[2], low, "nothing below moves"); C.press("Recharger"); same(reloads, 0); assert(has(REFUSED) and not has(HINT) and has("Recharger"))
C.press("Modern"); assert(has(HINT) and not has(REFUSED), "chosen again"); C.press("Recharger"); assert(has(REFUSED)); combat = false; ns.Window.draw(); assert(has(HINT) and not has(REFUSED), "the fight is over"); combat = true; ns.Window.draw(); assert(has(HINT) and not has(REFUSED), "another fight, no other click"); C.press("Recharger"); assert(has(REFUSED)); combat = false; C.press("Recharger"); same(reloads, 1)
local hint, button = T.at(REFUSED), T.at("Recharger"); assert(button[1] > hint[1] + hint[3])
local plate = C.box(select(3, C.find("Recharger")).parent); assert(plate[2] + plate[4] <= C.box(card(MINI))[2], "clear of the next card")
local wide = C.box(card("Thème")); C.click(wide[1] + wide[3] - 20, wide[2] + 20); C.click(wide[1] + 20, wide[2] + 20); same(MurgoldDB.theme, "modern", "only its two names take a click"); same(reloads, 1); same(C.move(wide[1] + 20, wide[2] + 20), card("Thème").parent.parent, "and it stays dark under the mouse")
C.press("Forever"); assert(not has("Recharger") and not has(HINT) and not has(REFUSED))
MurgoldDB.theme = "ancien"; open(); assert(chosen("Forever") and not has(HINT), "a theme that no longer exists")

-- The minimap button: there unless hidden, at once and after a login. Without it /murgold opens the window
local function mini() return MurgoldMinimapButton:IsVisible() end
same(MurgoldDB.noMinimap, nil); assert(checked(MINI) and mini())
C.press(MINI); same(MurgoldDB.noMinimap, true); assert(not checked(MINI) and not mini(), "at once")
open(); assert(not checked(MINI) and not mini(), "after a login"); C.escape(); same(MurgoldWindow:IsShown(), false); SlashCmdList.MURGOLD(""); assert(MurgoldWindow:IsShown() and has(MINI))
C.press(MINI); same(MurgoldDB.noMinimap, nil); assert(checked(MINI) and mini(), "back at once"); open(); assert(mini())
-- The card at the right says what opens and starts Murgold; nothing about a button that is hidden
assert(has("Raccourcis") and has("/murgold") and has("/murgold rec") and has("/murgold gold") and has("Bouton de la minicarte") and has("Maj+clic") and has("Glisser"))
C.press(MINI); assert(has("Raccourcis") and has("/murgold gold") and not has("Bouton de la minicarte") and not has("Maj+clic") and not has("Glisser")); C.press(MINI); assert(has("Maj+clic"))
MurgoldMinimapButton.scripts.OnEnter(); same(T.tooltip(), "Murgold | Clic pour ouvrir | Maj+clic pour commencer ou arrêter un farm | Glisser pour déplacer"); MurgoldMinimapButton.scripts.OnLeave()
-- The last line of the page stays above the bottom line of the window
local low, whole = T.at(".*Tes réglages reviennent ensuite%."), C.box(MurgoldWindow); assert(low[2] + low[4] <= whole[2] + whole[4] - 36)

-- The question at a dungeon: asked unless told not to
assert(checked(QUIET)); C.press(QUIET); same(MurgoldDB.quiet, true); assert(not checked(QUIET)); open(); assert(not checked(QUIET))
C.press(QUIET); same(MurgoldDB.quiet, nil); assert(checked(QUIET))
-- The whole card takes the click, from its edge to its box
local whole_ = C.box(card(QUIET)); for _, x in ipairs({ 3, whole_[3] / 2, whole_[3] - 20 }) do local was = checked(QUIET); C.click(whole_[1] + x, whole_[2] + whole_[4] - 5); same(checked(QUIET), not was) end
C.press(QUIET); same(MurgoldDB.quiet, nil); MurgoldDB.quiet = false; ns.Window.draw(); assert(checked(QUIET), "as the question reads it"); C.press(QUIET); same(MurgoldDB.quiet, true); C.press(QUIET); same(MurgoldDB.quiet, nil)

Enum.InputDeviceInterfaceType, C_InputInterfaceStyle = { Gamepad = 2 }, { GetCurrentStyle = function() return 2 end }; ns.Window.draw(); assert(has("Modern") and has(MINI) and not has("En jeu") and not has(QUIET) and not has(PICTURE), "gamepad: never asked")
C_InputInterfaceStyle = nil; ns.Window.draw(); assert(has("En jeu") and has(QUIET) and has(PICTURE))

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

-- A farm that starts from here is shown; one from the macro too, and Stop always works
C.press("Start farm"); assert(ns.Recorder.current()); same(ns.State.page, "all"); C.press("Réglages"); C.wait(5); same(ns.State.page, "opts"); C.press("Stop farm"); same(ns.Recorder.current(), nil); assert(has("Version 0.2.0"))
C.wait(5); SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current()); C.wait(5); same(ns.State.page, "all"); SlashCmdList.MURGOLD("rec"); same(ns.Recorder.current(), nil)
-- No page left without its farm
C.press("Réglages"); C.press("Monde ouvert"); same(ns.State.run, MurgoldDB.runs[1]); C.press("Réglages"); C.press("Sessions"); assert(has("Or maintenant"))

-- Opened from the game's options over a delete question: the question goes, it never moves to another thing
local runs = #MurgoldDB.runs; ns.State.set("ask", true); assert(has("Supprimer la session de .*")); ns.open("opts")
assert(has("Version 0.2.0") and not has("Annuler") and not has("Supprimer.*")); same(#MurgoldDB.runs, runs); C.press("Tous les farms"); assert(not has("Annuler"))

print("ok")

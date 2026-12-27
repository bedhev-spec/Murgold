-- The page of the settings: version, theme, question at a dungeon. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, farm = T.C, T.same, T.has, T.farm
local HINT = "Recharge l'interface pour changer de thème."
local ns

-- The addon after a login or a /reload, with what was saved; the window on its settings.
local function open()
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow = {}, {}, {}, {}, nil, nil, {}, nil
    GameTooltip:Hide()
    T.load(true); ns = T.ns()
    ns.open(); C.press("Réglages")
end
-- The chosen one of each group has a dot in its ring.
local function chosen(name)
    local _, y = C.find(name); local rings, dots = 0, 0
    C.each(function(w)
        if w.kind == "Texture" and tostring(w.file):find("Glyphs") and w.parent == select(3, C.find(name)).parent then
            local b = C.box(w)
            if math.abs(b[2] + b[4] / 2 - y) < 2 and b[3] == 16 then rings = rings + 1 elseif math.abs(b[2] + b[4] / 2 - y) < 2 and b[3] == 8 then dots = dots + 1 end
        end
    end, MurgoldWindow)
    same(rings, 1, name)
    return dots == 1
end

MurgoldDB = nil; open()
assert(has("Version 0.2.0") and has("Les mêmes réglages pour tous tes personnages.") and has("Réglages", MurgoldWindow), table.concat(C.texts(), "\n"))

-- The theme: Forever until another is chosen; the page says how to apply it, and only while it must be
same(MurgoldDB.theme, nil); assert(chosen("Forever") and not chosen("Modern") and not has(HINT)); same(ns.Skin.art, ns.Forever)
C.press("Modern"); same(MurgoldDB.theme, "modern"); assert(chosen("Modern") and not chosen("Forever") and has(HINT)); same(ns.Skin.art, ns.Forever, "nothing changes before /reload")
C.press("Modern"); same(MurgoldDB.theme, "modern", "twice"); C.press("Forever"); same(MurgoldDB.theme, nil); assert(chosen("Forever") and not has(HINT), "back: nothing to apply")
C.press("Modern"); open(); same(ns.Skin.art, ns.Modern); assert(chosen("Modern") and not has(HINT), "applied"); C.press("Forever"); assert(has(HINT)); open(); same(ns.Skin.art, ns.Forever); assert(not has(HINT))
-- The button beside it reloads the interface, from the click and never in combat
local reloads, combat = 0, true; function ReloadUI() reloads = reloads + 1 end; function InCombatLockdown() return combat end
local REFUSED = "Impossible en combat. Réessaie après."
assert(not has("Recharger")); C.press("Modern"); assert(has("Recharger")); C.press("Recharger"); same(reloads, 0); assert(has(REFUSED) and not has(HINT) and has("Recharger"))
C.press("Modern"); assert(has(HINT) and not has(REFUSED), "chosen again"); C.press("Recharger"); assert(has(REFUSED)); combat = false; ns.Window.draw(); assert(has(HINT) and not has(REFUSED), "the fight is over"); combat = true; ns.Window.draw(); assert(has(HINT) and not has(REFUSED), "another fight, no other click"); C.press("Recharger"); assert(has(REFUSED)); combat = false; C.press("Recharger"); same(reloads, 1)
local hint, button = T.at(REFUSED), T.at("Recharger"); assert(button[1] > hint[1] + hint[3])
local plate = C.box(select(3, C.find("Recharger")).parent); assert(plate[2] + plate[4] <= T.at("Bouton de la minicarte")[2], "clear of the next choice")
C.press("Forever"); assert(not has("Recharger") and not has(HINT) and not has(REFUSED))
MurgoldDB.theme = "ancien"; open(); assert(chosen("Forever") and not has(HINT), "a theme that no longer exists")

-- The minimap button: there unless hidden, at once and after a login. Without it /murgold opens the window
local function mini() return MurgoldMinimapButton:IsVisible() end
same(MurgoldDB.noMinimap, nil); assert(chosen("Afficher") and not chosen("Masquer") and mini())
C.press("Masquer"); same(MurgoldDB.noMinimap, true); assert(chosen("Masquer") and not chosen("Afficher") and not mini(), "at once")
open(); assert(chosen("Masquer") and not mini(), "after a login"); C.escape(); same(MurgoldWindow:IsShown(), false); SlashCmdList.MURGOLD(""); assert(MurgoldWindow:IsShown() and has("Masquer"))
C.press("Afficher"); same(MurgoldDB.noMinimap, nil); assert(chosen("Afficher") and mini(), "back at once"); open(); assert(mini())
MurgoldMinimapButton.scripts.OnEnter(); same(T.tooltip(), "Murgold | Clic pour ouvrir | Maj+clic pour commencer ou arrêter un farm | Glisser pour déplacer"); MurgoldMinimapButton.scripts.OnLeave()
-- The last line of the page stays above the bottom line of the window
local low, whole = T.at(".*Tes réglages reviennent ensuite%."), C.box(MurgoldWindow); assert(low[2] + low[4] <= whole[2] + whole[4] - 36)

-- The question at a dungeon: asked unless told not to
assert(chosen("Proposer un farm")); C.press("Ne rien demander"); same(MurgoldDB.quiet, true); assert(chosen("Ne rien demander") and not chosen("Proposer un farm")); open(); assert(chosen("Ne rien demander"))
C.press("Proposer un farm"); same(MurgoldDB.quiet, nil); assert(chosen("Proposer un farm"))

Enum.InputDeviceInterfaceType, C_InputInterfaceStyle = { Gamepad = 2 }, { GetCurrentStyle = function() return 2 end }; ns.Window.draw(); assert(has("Modern") and has("Masquer") and not has("Proposer un farm") and not has("Ne rien demander"), "gamepad: never asked")
C_InputInterfaceStyle = nil; ns.Window.draw(); assert(has("Proposer un farm"))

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

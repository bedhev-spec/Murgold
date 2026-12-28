-- Sessions: the switch between the character being played and the others. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, HOUR = T.C, T.same, T.has, T.at, T.HOUR
local ns, State
local MINE, OTHERS, ME = "Ce personnage", "Autres personnages", "Player-1"

local function session(ago, who, guid) local from = T.start - ago * HOUR; return { rules = 1, guid = guid, who = who, start = from, stop = from + 1800, from = 1000, to = 1500, gold = { 60, 500 }, days = { [tonumber(date("%Y%m%d", from))] = { earned = { loot = 500 }, spent = {} } } } end
local function open(theme, ...)
    MurgoldDB, C.focus = { v = 1, theme = theme }, nil; T.load(true); ns = T.ns(); State = ns.State
    MurgoldDB.sessions = { ... }; C.wait(600); SlashCmdList.MURGOLD("")
end
local function names() local list = {}; C.each(function(w) if w.name and w.cells then list[#list + 1] = C.plain(w.name.text) end end); return table.concat(list, "|") end
local function field() local found; C.each(function(w) if w.kind == "EditBox" then found = w end end); return found end
local function when(of) return C.plain(ns.Text.when(of.start)) end
local function lit() local list = {}; C.each(function(w) if w.cells and w.on then list[#list + 1] = C.plain(w.name.text) end end); return table.concat(list, "|") end
local function delete() State.set("ask", true); C.press("Supprimer") end
local function crowd() -- ten of this character, ten of two others, in turns
    local list = {}; for i = 1, 20 do list[i] = i % 2 == 0 and session(100 - i, "Rexxar Mok'Nathal", ME) or session(100 - i, i > 10 and "Jaina" or "Thrall", i > 10 and "Player-2" or "Player-3") end; return unpack(list)
end

-- It opens on the character being played: dates in place of the name. The others: the name, then the date
for _, theme in ipairs({ "forever", "modern" }) do
    local old, jaina = session(30, "Rexxar Mok'Nathal", ME), session(20, "Jaina", "Player-2"); open(theme, old, jaina)
    same(names(), "Maintenant|" .. when(old)); assert(has("2 sessions") and has("En cours · 10 min") and has("30 min") and not has("Personnage") and field()); same(State.ses, ns.Purse.current()); same(lit(), "Maintenant")
    C.press(OTHERS); same(names(), "Jaina"); same(State.ses, jaina); same(lit(), "Jaina"); assert(has("1 session") and has(when(jaina) .. " · 30 min") and field() and not has("Personnage"))
    local one, two, gold = at(MINE), at(OTHERS), at("Gagné"); assert(one[1] + one[3] < two[1] and two[1] + two[3] + 7 < gold[1], "in the line of the columns"); assert(math.abs(one[2] + one[4] / 2 - gold[2] - gold[4] / 2) < 2)
    C.press(MINE); same(State.ses, ns.Purse.current()); same(lit(), "Maintenant")
    -- Its sessions are one page, without tabs, as "My gold" has them all; those of the others have both
    assert(not has("Cette session") and not has("Toutes ses sessions")); C.press(when(old)); same(State.ses, old); assert(not has("Toutes ses sessions")); C.press(OTHERS); C.press("Toutes ses sessions"); assert(State.long() and has("Période")); C.press(MINE); assert(not State.long() and not has("Période") and has("Résultat"))
    State.sesTab = "days"; ns.Window.draw(); assert(not State.long() and not has("Période")); State.sesTab = "one"; C.press(MINE); C.press("Maintenant")
end

-- The other side opens on its newest one, on page 1. The side that is open stays as it is, also at the second click of a double click
open(nil, crowd()); C.press("›"); same(State.at, 2); C.press(when(MurgoldDB.sessions[2])); local chosen = State.ses; C.press(MINE); same(State.ses, chosen); same(State.at, 2)
C.press(OTHERS); same(State.ses, MurgoldDB.sessions[19]); same(State.at, 1); assert(has("10 sessions") and has("1 sur 2")); C.press("›"); C.press("Thrall"); chosen = State.ses; C.press(OTHERS); same(State.ses, chosen); same(State.at, 2)
C.press(MINE); same(State.ses, ns.Purse.current()); same(State.at, 1); assert(has("11 sessions"))

-- An old search hides nothing of this character, and is over on the way back
C.press(OTHERS); field():SetText("thrall"); assert(has("5 sessions")); C.press(MINE); assert(has("11 sessions") and not has("Aucun personnage trouvé.")); C.press(OTHERS); same(field():GetText(), ""); assert(has("10 sessions"))
field():SetText("thrall"); State.set("ses", ns.Purse.current()); assert(has("11 sessions")); same(field():GetText(), "", "from elsewhere: words that would hide it are gone"); C.press(OTHERS); assert(has("10 sessions")); same(State.ses, MurgoldDB.sessions[19])
-- The keys go back to the game when the field hides
field():SetFocus(); State.set("page", "mobs"); same(C.focus, nil); State.set("page", "ses"); State.set("ses", ns.Purse.current())

-- A session opened from elsewhere brings its side and its page
State.set("ses", MurgoldDB.sessions[1]); same(lit(), "Thrall"); same(State.at, 2); State.set("ses", MurgoldDB.sessions[2]); same(lit(), when(MurgoldDB.sessions[2])); same(State.at, 2)
State.set("ses", MurgoldDB.sessions[19]); local x, y = C.find(when(MurgoldDB.sessions[17]) .. " · 30 min", 2); C.click(x, y); same(State.ses, MurgoldDB.sessions[17]); same(lit(), "Jaina")

-- A delete goes on with the newest one of the same side
C.press(OTHERS); State.set("ses", MurgoldDB.sessions[17]); delete(); same(State.ses, MurgoldDB.sessions[18]); same(State.ses.guid, "Player-2"); assert(has("9 sessions"))
C.press(MINE); C.press(when(MurgoldDB.sessions[16])); delete(); same(State.ses, ns.Purse.current()); assert(has("10 sessions"))
C.press("›"); C.press(when(MurgoldDB.sessions[2])); same(State.at, 2); delete(); same(State.at, 1); same(lit(), "Maintenant")
-- The last one of the others: back to this character, without the switch and without the search that found it
open(nil, session(30, "Rexxar Mok'Nathal", ME), session(20, "Jaina", "Player-2")); C.press(OTHERS); field():SetText("jaina"); delete()
same(State.ses, ns.Purse.current()); assert(has("2 sessions") and not has(MINE) and not has(OTHERS) and has("Personnage") and not has("Tous les personnages")); same(names(), "Rexxar Mok'Nathal|Rexxar Mok'Nathal"); same(field():GetText(), "")

-- One character alone: no switch, and the list as ever
open(nil, session(30, "Rexxar Mok'Nathal", ME)); assert(not has(MINE) and has("Personnage") and field()); same(names(), "Rexxar Mok'Nathal|Rexxar Mok'Nathal"); State.set("sesTab", "days"); State.turn("others"); same(State.ses, ns.Purse.current()); same(State.sesTab, "days", "nothing to turn to"); assert(has("2 sessions"))

-- All characters: the list keeps its side; the other side closes it, as a click on a session does
open(nil, crowd()); C.press("Tous les personnages"); assert(State.all and has("11 sessions") and has(MINE)); same(lit(), ""); C.press(OTHERS); same(State.all, false); same(State.ses, MurgoldDB.sessions[19]); C.wait(1); C.press("Tous les personnages"); assert(has("10 sessions")); C.wait(1); C.press("Revenir à la session"); same(State.ses, MurgoldDB.sessions[19])
C.wait(1); C.press("Tous les personnages"); same(lit(), ""); C.press("Thrall"); same(State.all, false); same(lit(), "Thrall"); State.set("ses", MurgoldDB.sessions[19])
-- The side stays over another page, the large graph and a closed window
C.press("Tous les farms"); C.press("Sessions"); assert(has("10 sessions")); State.grow(); C.escape(); assert(has("10 sessions")); C.escape(); ns.open(); assert(has("10 sessions")); same(lit(), "Jaina")

-- The game hides who is played: only the session in progress is known to be theirs; no other session without a character is
open(nil, session(30, "Rexxar Mok'Nathal", ME), session(20, "Jaina", "Player-2"), session(10, nil, nil)); ns.Purse.current().guid = nil; ns.Window.draw(); same(names(), "Maintenant"); C.press(OTHERS); same(names(), "Ton personnage|Jaina|Rexxar Mok'Nathal")
-- Shown later, the sessions change sides and the list still has the chosen one
C.press("Rexxar Mok'Nathal"); ns.Purse.current().guid = ME; ns.Window.draw(); same(names(), "Maintenant|" .. when(MurgoldDB.sessions[1])); same(lit(), when(MurgoldDB.sessions[1])); C.press(OTHERS); same(names(), "Ton personnage|Jaina")
-- Hidden, with one other character saved: nobody to choose between, so all are there
MurgoldDB.sessions = { session(20, "Jaina", "Player-2"), session(10, nil, nil) }; ns.Purse.current().guid = nil; State.set("ses", ns.Purse.current()); assert(not has(MINE) and has("3 sessions")); ns.Purse.current().guid = ME

-- The mouse button is held on the switch while the others go: nothing is filtered, nothing breaks
open(nil, session(20, "Jaina", "Player-2")); local top = C.move(C.find(OTHERS)); top.scripts.OnMouseDown(top); MurgoldDB.sessions = {}; ns.Window.draw(); top.scripts.OnClick(top); same(State.ses, ns.Purse.current()); same(names(), "Rexxar Mok'Nathal")
-- Held while the time draws the window again: the click counts once
open(nil, session(20, "Jaina", "Player-2")); top = C.move(C.find(OTHERS)); top.scripts.OnMouseDown(top); C.wait(10); same(State.side(), "mine"); top.scripts.OnClick(top); same(names(), "Jaina")

assert(not C.reported[1], C.reported[1])
print("ok")

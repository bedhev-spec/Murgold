-- The searches of the sessions and the dungeons: what they find, the keys, and what they never hide. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, farm, tooltip = T.C, T.same, T.has, T.at, T.farm, T.tooltip
local ns, State
local CHARACTER, DUNGEON = "Date, lieu, personnage", "Donjon, date, personnage"

local function session(ago, who, guid) local from = T.start - ago * T.HOUR; return { rules = 1, guid = guid, who = who, start = from, stop = from + 1800, from = 1000, to = 1500, gold = { 60, 500 }, days = { [tonumber(date("%Y%m%d", from))] = { earned = { loot = 500 }, spent = {} } } } end
local function open(theme, more)
    MurgoldDB, C.focus = { v = 1, theme = theme }, nil; T.load(true); ns = T.ns(); State = ns.State
    for i = 1, 9 do MurgoldDB.sessions[i] = session(300 - i, "Jaina Portvaillant", "Player-2") end
    for i = 10, 12 do MurgoldDB.sessions[i] = session(300 - i, "Hélène Œilnoir", "Player-3") end
    MurgoldDB.runs = {}
    for i, place in ipairs({ "Zul'Farrak", "Zul'Farrak", "Monastère écarlate", "Uldaman", "Scholomance", "Stratholme", "Maraudon", "Gnomeregan", "Mortemines", "Ombrecroc" }) do MurgoldDB.runs[i] = farm(i, place, "dungeon", 100 - i, 3600, { party = i == 2 and { 60, 60, 60 } or { 3600 }, ev = { 60, 1, 0, 1000 * i } }) end
    ns.Run.changed(MurgoldDB.runs); if more then more() end
    SlashCmdList.MURGOLD(""); if State.side() then C.press("Autres personnages") end -- the search is on their side
end
local function field() local found; C.each(function(w) if w.kind == "EditBox" then assert(not found, "one at a time"); found = w end end); return found end
local function into(text) local b = C.box(field()); C.click(b[1] + 60, b[2] + 15); if text then C.type(text) end end
-- The names in the list, on the page that is shown.
local function names() local list = {}; C.each(function(w) if w.name and w.cells and w.name.text ~= "" then list[#list + 1] = C.plain(w.name.text) end end); return list end
local function lens() local b = C.box(field()); return b[1] + b[3] - 15, b[2] + 15 end -- the middle of the cross

-- Sessions: every letter counts, without capitals or accents, anywhere in the name; the count and the pager follow, the detail stays
open(); assert(has(CHARACTER) and has("12 sessions") and has("1 sur 2")); local chosen = State.ses
C.press("›"); same(State.at, 2); into("h"); same(State.at, 1, "back on the first page"); assert(not has(CHARACTER) and has("3 sessions"), "Rexxar Mok'Nathal is not one of the others"); C.type("ELE"); same(table.concat(names(), ","), "Hélène Œilnoir,Hélène Œilnoir,Hélène Œilnoir"); assert(has("3 sessions") and has("1 sur 1")); same(State.ses, chosen); assert(has("Tous les personnages"), "it counts everyone")
C.click(lens()); assert(has("12 sessions")); C.press("›"); into("j"); assert(has("9 sessions") and has("1 sur 2"), "back on the first of two pages"); field():SetText(""); for typed, count in pairs({ ["œil"] = 3, OEIL = 3, ["hé"] = 3, ["  jaina "] = 9, ["port"] = 9, [" "] = 12, ["%a"] = 0, [".."] = 0 }) do into(typed); same(#State.sessions(), count, typed); field():SetText("") end
-- Nothing found; the detail and the sessions of everyone are still there
into("zzz"); assert(has("Aucune session trouvée.") and has("0 session") and has("1 sur 1") and #names() == 0); same(State.ses, chosen); assert(has("Résultat")); C.press("Tous les personnages"); assert(State.all and has("Tous les personnages") and has("Aucune session trouvée.")); C.wait(1); C.press("Revenir à la session")
-- Its cross, only when there is something to empty
into(); local x, y = lens(); C.move(x, y); same(tooltip(), "Effacer la recherche"); C.click(x, y); same(field():GetText(), ""); assert(has("12 sessions") and field():HasFocus() and not has(CHARACTER), "still typing"); same(tooltip(), nil); C.key("Escape"); assert(has(CHARACTER)); C.click(x, y); same(field():HasFocus(), true, "no cross on an empty field")

-- Escape and Enter leave the field and keep the words; the next Escape closes the window, and the words are gone when it opens again
for _, key in ipairs({ "Escape", "Enter" }) do into("jaina"); C.key(key); same(C.focus, nil); assert(MurgoldWindow:IsShown() and has("9 sessions") and not has(CHARACTER)); field():SetText("") end
into("jaina"); C.key("Escape"); C.escape(); assert(not MurgoldWindow:IsShown()); SlashCmdList.MURGOLD(""); assert(has("12 sessions") and has(CHARACTER)); same(field():GetText(), ""); field():SetText("jaina"); C.press("Donjons"); C.escape(); SlashCmdList.MURGOLD(""); C.press("Sessions"); same(field():GetText(), ""); assert(has(CHARACTER), "emptied while it was hidden")
-- A click anywhere else gives the keys back to the game, on a row too: the row is chosen
into("jaina"); C.press("Jaina Portvaillant"); same(C.focus, nil); same(State.ses.who, "Jaina Portvaillant"); assert(has("9 sessions")); into(); C.fire("GLOBAL_MOUSE_DOWN", "LeftButton"); assert(field():HasFocus(), "a click in the field"); C.mouse = { 5, 5 }; C.fire("GLOBAL_MOUSE_DOWN", "LeftButton"); same(C.focus, nil, "in the world")
into(); C.fire("PLAYER_REGEN_DISABLED"); same(C.focus, nil, "a fight, with the mouse on the field"); into(); field().IsMouseOver = function() return "hidden" end; issecretvalue = function(v) return v == "hidden" end; C.fire("GLOBAL_MOUSE_DOWN", "LeftButton"); same(C.focus, nil, "the game hides where the mouse is"); field().IsMouseOver = nil; issecretvalue = function() return false end; same(next(field().events), nil, "it listens only while it has the keys")
-- So does all that hides the field, and the question before a delete
for _, away in ipairs({ function() State.set("ask", true) end, function() State.set("page", "opts") end, function() State.set("page", "ses"); State.set("sesTab", "days"); State.grow() end, function() MurgoldWindow:Hide() end }) do
    into(); assert(C.focus); away(); same(C.focus, nil); C.wait(1); State.big, State.ask = false, false; MurgoldWindow:Show(); State.set("page", "ses")
end
-- A delete goes on with a session that is found
State.set("sesTab", "one"); field():SetText("hélène"); C.press("Hélène Œilnoir"); State.set("ask", true); C.press("Supprimer"); same(State.ses.who, "Hélène Œilnoir"); assert(has("2 sessions")); field():SetText("zzz"); State.set("ask", true); C.press("Supprimer"); assert(State.ses ~= nil and has("Aucune session trouvée."))

-- The client tells a change again, or a moment late: neither moves the list nor loses a letter
open(); C.press("›"); field().scripts.OnTextChanged(field()); same(State.at, 2); into("jain"); local box = field(); box.text = "jaina"; ns.Window.draw(); same(box:GetText(), "jaina"); box.scripts.OnTextChanged(box); same(State.find.ses, "jaina"); C.press("›"); same(State.at, 2); C.wait(10); same(State.at, 2, "what is in progress draws it again"); same(#names(), 2)

-- Dungeons: their own words, that wait while another page is open
C.press("Donjons"); assert(has(DUNGEON) and not has(CHARACTER) and has("1 sur 3")); same(field():GetText(), ""); C.press("Ombrecroc"); into("ZUL"); same(table.concat(names(), ","), "Zul'Farrak,Zul'Farrak", "alone and in a group"); same(State.place, ns.Run.spot(MurgoldDB.runs[10]), "the detail stays"); C.press("Farms"); same(#names(), 2, "in another order")
C.press("Sessions"); same(field():GetText(), "jaina"); assert(has("9 sessions")); C.press("Ennemis"); same(field(), nil); C.press("Donjons"); same(field():GetText(), "ZUL"); same(#names(), 2); field():SetText("ecarl"); same(table.concat(names(), ","), "Monastère écarlate"); field():SetText("zz"); assert(has("Aucun donjon trouvé."))
-- From a farm to its dungeon: the search is emptied only when it hides that dungeon, and the list is on its page
State.farm(MurgoldDB.runs[1]); State.set("place", ns.Run.spot(MurgoldDB.runs[1])); same(State.find.places, nil); same(field():GetText(), ""); same(State.at, 3, "the least gold"); field():SetText("zul"); State.farm(MurgoldDB.runs[1]); State.set("place", ns.Run.spot(MurgoldDB.runs[2])); same(State.find.places, "zul"); same(field():GetText(), "zul"); same(State.at, 1)
-- The chosen dungeon is gone and nothing is found: the detail shows one that is there
field():SetText("zz"); State.place = "gone"; ns.Window.draw(); assert(ns.Dungeons.get(State.place) and has("Aucun donjon trouvé."))
-- No dungeon at all is not a search that failed; the first one chosen is one that is found
open(nil, function() MurgoldDB.runs = {}; ns.Run.changed(MurgoldDB.runs) end); C.press("Donjons"); assert(has("Aucun donjon%. Termine.*") and not has("Aucun donjon trouvé."))
open(nil, function() State.find.places = "ulda" end); State.find.places = "ulda"; C.press("Donjons"); same(State.place, ns.Run.spot(MurgoldDB.runs[4]))

-- Its place in both themes: on the title band, clear of the title, the count and the button; gold or copper with the focus
for _, theme in ipairs({ "forever", "modern" }) do
    open(theme); local function band(left, wide) local b = C.box(field()); same(b[3], wide); same(b[4], 30); assert(b[1] >= left + 20, theme .. " " .. b[1] .. " " .. left); return b end
    local count, all = at("12 sessions"), select(3, C.find("Tous les personnages")).parent; local b = band(count[1] + count[3], 200); all = C.box(all); same(b[1] + b[3] + 10, all[1]); same(b[2], all[2]); same(b[4], all[4])
    local hint = at(CHARACTER); assert(hint[1] + hint[3] < b[1] + b[3] - 8, "the hint fits")
    C.press("Donjons"); local title = select(3, C.find("Donjons", 2)); local d = band(C.box(title)[1] + C.box(title)[3], 300); same(d[1] + d[3], all[1] + all[3]); same(d[2], b[2])
    local function gold() local n = 0; for _, kid in ipairs(field().kids) do if kid.kind == "Texture" and (kid.blend == "ADD" and kid.shown or theme == "modern" and tostring(kid.file):find("FlatEdge") and kid.tint[1] > .7) then n = n + 1 end end return n end
    same(gold(), 0); into(); same(gold(), theme == "forever" and 9 or 1); C.key("Escape"); same(gold(), 0)
    if theme == "forever" then -- nine pieces that cover the field once, the corners as in the art
        local area = 0; for _, kid in ipairs(field().kids) do if tostring(kid.atlas):find("search%-border") and not kid.blend then local p = C.box(kid); area = area + p[3] * p[4]; same(kid.slice, nil); local top, tall = p[2] - d[2], p[4]; same(tall, top == 6 and 18 or 6); assert(math.abs(kid.coord[3] - (top == 0 and 0 or top == 6 and .3 or .7)) < .001 and math.abs(kid.coord[4] - (top == 0 and .3 or top == 6 and .7 or 1)) < .001) end end; same(area, 300 * 30)
    end
end
-- One character: no button beside it, so it stands at the right
open(nil, function() MurgoldDB.sessions = {} end); local b, w = C.box(field()), C.box(MurgoldWindow); same(b[1] + b[3], w[1] + 6 + 184 + 686 - 20); into("mok’n"); same(#State.sessions(), 1); C.type("z"); assert(has("Aucune session trouvée."))

-- Art that the client no longer has: the window opens and the search works
local info = C_Texture.GetAtlasInfo; C_Texture.GetAtlasInfo = function(name) if not name:find("search") then return info(name) end end
open(); into("jaina"); assert(has("9 sessions")); C.key("Escape"); C_Texture.GetAtlasInfo = info
print("ok")

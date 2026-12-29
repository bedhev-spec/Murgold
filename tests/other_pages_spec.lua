-- The pages of a dungeon, an enemy and a session: finds with their pictures, who gave the gold, the farms and sessions to go to.
local T = dofile("tests/window_support.lua")
local C, same, has, at, farm, link, tooltip = T.C, T.same, T.has, T.at, T.farm, T.link, T.tooltip
MurgoldDB = nil; T.load(true); C.wait(5); T.ns().open()
local ns = T.ns()
local State = ns.State
local function money(copper) return C.plain(ns.Prices.money(copper)) end
MurgoldDB.npc = { [1] = "Troll", [2] = "Chef", [3] = "Ogre" }
local FROM = { { npc = 1, looted = 5 }, { npc = 2, looted = 1 }, { npc = 3, looted = 2 }, { kind = "gather" } }
local function items(...) local list = {}; for index, copper in ipairs({ ... }) do list[index] = { link = link(20 + index, "Objet " .. index), vendor = copper, unsellable = true } end return list end
local function made(id, ago, ev, more)
    local run = farm(id, "ZF", "dungeon", ago, 3600, { ev = ev, from = FROM, items = items(100, 50, 10), boss = { { t = 500, id = 7, name = "Chef" } } })
    for key, value in pairs(more or {}) do run[key] = value end
    return run
end
local function changed() ns.Run.changed(MurgoldDB.runs[1]); ns.Window.draw() end
-- The line of the page a text is on: only the right side
local function right(text) for index = 1, 9 do local _, _, w = C.find(text, index); if not w then return end; if C.box(w)[1] > C.box(MurgoldWindow)[1] + 700 then return w end end end

-- Several farms as one: the same item once, each at the price of its farm; a boss by its number, also when the game hid its name; what was gathered is an item, but nobody gave it
local first = made(1, 50, { 10, 1, 1, 1, 20, 1, 0, 7, 510, 2, 2, 1, 511, 2, 3, 1, 600, 4, 3, 5 })
local second = made(2, 40, { 10, 1, 1, 2, 30, 3, 0, 9, 510, 2, 2, 2 }, { boss = { { t = 500, id = 7 } }, items = items(30, 50) })
MurgoldDB.runs = { first, second }; changed()
local function told(list, name) local out = {}; for index, one in ipairs(list) do out[index] = name(one) .. " " .. one.ah end return table.concat(out, ", ") end
local all, who = ns.Finds.together({ second, first })
same(told(all, function(one) return (one.item and one.item.link:match("Objet %d") or "coin") .. " x" .. one.count end), "Objet 1 x3 160, Objet 2 x3 150, Objet 3 x6 60, coin x16 16")
same(told(who, function(one) return (one.boss and "*" or "") .. one.name .. " x" .. one.kills .. " " .. #one.items .. " " .. one.npc end), "Troll x10 0 1 167, *Chef x2 2 2 160, Ogre x2 0 3 9"); same(who[2].items[1].count, 3)

-- The page of the dungeon: both parts, the best first; no coin among the finds; the farms with a bar. Its graphs are under the list
ns.State.set("page", "places"); State.set("place", ns.Run.spot(first))
assert(has("Meilleures trouvailles ici") and has("Qui rapporte ici") and has("Derniers farms") and has("Farm par farm") and not has("Pièces"))
assert(C.line("Objet 1 × 3") and C.line("Objet 3 × 6") and C.line("Troll × 10") and C.line("Chef × 2") and C.line("Ogre × 2")); assert(at("Objet 1")[2] < at("Objet 2")[2] and at("Objet 3")[2] < at("Qui rapporte ici")[2] and at("Troll")[2] < at("Chef")[2] and at("Ogre")[2] < at("Derniers farms")[2]); assert(has("HV") and has(money(167)) and has(money(160)))
C.move(C.find("Objet 1")); same(tooltip(), "[Objet 1]")
-- A name that the game tells later: soon after, also on this page, which is kept until a farm changes; an enemy, then a rare
for _, rare in ipairs({ false, true }) do
    MurgoldDB.npc[1], MurgoldDB.rare[1] = nil, rare or nil; changed(); assert(right("Créature #1") and not right("Troll"))
    local ask = C_TooltipInfo.GetHyperlink; C_TooltipInfo.GetHyperlink = function(text) return text:find("-0-1-0000000000", 1, true) and { lines = { { leftText = "Troll" } } } or nil end
    C.wait(21); assert(right("Troll") and not right("Créature #1"), tostring(rare)); C_TooltipInfo.GetHyperlink = ask
end
MurgoldDB.rare[1] = nil; changed()
-- A click on one who gives gold opens it, a click on a farm too
local place = ns.Run.spot(first); C.press("Chef"); same(State.page, "mobs"); same(State.mob, 2); State.set("place", place); C.press((C.plain(ns.Text.when(first.start)):gsub("%p", "%%%0")) .. " · 1 h 00"); same(State.run, first); State.set("place", place)
-- Six of each at most, and the 20 latest farms
local many, froms, ev = {}, {}, {}; for index = 1, 9 do many[index] = 100 - index; froms[index] = { npc = 30 + index, looted = 1 }; MurgoldDB.npc[30 + index] = "Bête " .. index; for _, v in ipairs({ index, index, index, 1 }) do ev[#ev + 1] = v end end
local old = made(1, 90, { 10, 1, 1, 1 }, { items = { { link = link(90, "Vieux"), vendor = 99999, unsellable = true } }, boss = {} }); MurgoldDB.runs = { old }; for index = 2, 21 do MurgoldDB.runs[index] = made(index, 60 - index, ev, { items = items(unpack(many)), from = froms, boss = {} }) end; changed()
assert(has("Objet 6") and not has("Objet 7") and has("Bête 6") and not has("Bête 7") and not has("Vieux") and has("Farm par farm")); MurgoldDB.runs[21] = nil; changed(); assert(has("Vieux"))
-- Without auction prices the unit is the vendor. A farm that gave nothing
MurgoldDB.runs = { made(1, 5, { 10, 1, 1, 1 }, { noAH = true }) }; changed(); State.set("place", ns.Run.spot(MurgoldDB.runs[1])); assert(has("Vendeur") and C.line("Objet 1 100") == nil and has("Objet 1")); MurgoldDB.runs[1].ev, MurgoldDB.runs[1].boss = {}, {}; changed(); assert(has("Rien trouvé") and not has("Qui rapporte ici"))
-- Its third farm is deleted: the usual amount goes from the graph, as nothing is left to compare
MurgoldDB.runs = {}; for index = 1, 3 do MurgoldDB.runs[index] = made(index, 60 - index, { 10, 1, 1, 1 }) end; changed(); State.set("place", ns.Run.spot(MurgoldDB.runs[1])); MurgoldDB.byFarm = true; ns.Window.draw(); assert(has("Habituel")); ns.Farms.delete(MurgoldDB.runs[3]); ns.Window.draw(); assert(not has("Habituel") and has("2 derniers farms")); MurgoldDB.byFarm = nil

-- An enemy: where, in the head when there is one place, as a list when there are more. Its coin has a picture too
MurgoldDB.runs = { made(1, 5, { 10, 1, 1, 2, 20, 1, 0, 7 }) }; changed(); State.set("mob", 1); assert(right("ZF") and not has("Où")); assert(C.line("Objet 1 × 2") and has("Pièces")); C.move(C.find("Objet 1")); same(tooltip(), "[Objet 1]")
MurgoldDB.runs[2] = farm(2, "Tanaris", "world", 4, 3600, { ev = { 10, 1, 1, 1 }, from = FROM, items = items(100) }); changed(); assert(has("Où") and right("ZF") and right("Tanaris") and at("Où")[2] < C.box(right("Tanaris"))[2])

-- A session just begun: the ones before it with their result, then the last farms of this character; no empty graph and no empty reasons
local HOUR, now = 3600, ns.Purse.current().start
local function session(ago, up, down, guid) local from = now - ago * HOUR; return { rules = 1, guid = guid or "Player-1", who = "Rexxar Mok'Nathal", start = from, stop = from + 1800, from = 5000, to = 5000 + up - down, gold = {}, days = { [tonumber(date("%Y%m%d", from))] = { earned = { loot = up > 0 and up or nil }, spent = { repair = down > 0 and down or nil } } } } end
MurgoldDB.runs = { farm(1, "Tanaris", "world", 30, 600), farm(2, "Durotar", "world", 20, 600, { noAH = true }), farm(3, "Ailleurs", "world", 10, 600, { guid = "Player-2" }) }
MurgoldDB.sessions = { session(30, 100, 0), session(20, 0, 300), session(15, 0, 0), session(12, 700, 0, "Player-2") }; ns.Run.changed(MurgoldDB.runs[1]); State.set("page", "ses"); State.set("ses", ns.Purse.current())
assert(has("Pas d'or gagné ni dépensé%.") and not has("Depuis la connexion") and not has("D'où vient l'or") and has("Sessions précédentes") and has("Tes derniers farms") and not has("Farms de cette session"))
local function when(of) return C.plain(ns.Text.when(of.start)):gsub("%p", "%%%0") .. " · 30 min" end
assert(right(when(MurgoldDB.sessions[1])) and right(when(MurgoldDB.sessions[2])) and not right(when(MurgoldDB.sessions[3])) and not right(when(MurgoldDB.sessions[4])), "nothing moved, or another character"); assert(right("%+" .. money(100)) and right("%-" .. money(300)))
local colors = {}; C.each(function(w) if w.kind == "Texture" and w.color and w.color[4] == .32 then for _, name in ipairs({ "gain", "loss", "ah" }) do local c = ns.Skin.color[name]; if c[1] == w.color[1] and c[2] == w.color[2] then colors[#colors + 1] = name .. math.floor(C.box(w)[3]) end end end end, MurgoldWindow); same(table.concat(colors, " "), "loss380 gain126 ah1 ah380")
assert(right("Tanaris · 10 min") and right("Durotar · 10 min") and not right("Ailleurs · 10 min") and at("Durotar · 10 min")[2] < at("Tanaris · 10 min")[2]); assert(right("—"), "no auction price")
C.press("Tanaris · 10 min"); same(State.page, "all"); same(State.run, MurgoldDB.runs[1]); State.set("page", "ses"); C.click(C.box(right(when(MurgoldDB.sessions[2])))[1] + 5, C.box(right(when(MurgoldDB.sessions[2])))[2] + 5); same(State.ses, MurgoldDB.sessions[2])
-- An older one, with gold: its graph and its reasons, and only what came before it
assert(has("Depuis la connexion") and has("D'où vient l'or") and not has("Pas d'or gagné ni dépensé%.") and not has("Tes derniers farms") and right(when(MurgoldDB.sessions[1])))
State.set("ses", MurgoldDB.sessions[1]); assert(not has("Sessions précédentes"))
-- A session on another page of the list: the list goes there
for i = 5, 14 do MurgoldDB.sessions[i] = session(16 - i / 100, 0, 0) end; ns.Run.changed(MurgoldDB.runs[1]); State.set("ses", ns.Purse.current()); same(State.at, 1); local older = C.box(right(when(MurgoldDB.sessions[1]))); C.click(older[1] + 5, older[2] + 5); same(State.ses, MurgoldDB.sessions[1]); same(State.at, 3); do local shown = 0; C.each(function(w) if w.cells and w.on and w:IsVisible() then shown = shown + 1 end end); same(shown, 1, "the page that has it") end
for i = 5, 14 do MurgoldDB.sessions[i] = nil end; ns.Run.changed(MurgoldDB.runs[1])
-- The farms of the session, the one in progress too
local run = farm(4, "Uldaman", "dungeon", 30, 600); run.clock = { 0, MurgoldDB.sessions[1].start + 60 }; run.start, run.stop = MurgoldDB.sessions[1].start + 60, MurgoldDB.sessions[1].start + 660; MurgoldDB.runs = { run }; ns.Run.changed(run); ns.Window.draw(); assert(has("Farms de cette session") and right("Uldaman · 10 min") and right(money(T.AH))); C.press("Uldaman · 10 min"); same(State.run, run)
MurgoldDB.sessions, MurgoldDB.runs = {}, {}; ns.Run.changed(run); SlashCmdList.MURGOLD("rec"); C.wait(3); State.set("page", "ses"); State.set("ses", ns.Purse.current()); assert(has("Farms de cette session") and right("Tanaris · 0 min") and has("Pas d'or gagné ni dépensé%.") and not has("Tes derniers farms"))
MurgoldDB.runs = { farm(1, "Durotar", "world", 30, 600) }; ns.Run.changed(MurgoldDB.runs[1]); ns.Window.draw(); assert(has("Farms de cette session") and not has("Tes derniers farms"), "a farm of its own is enough")

-- As many lines as fill the page, without scrolling: farms, then sessions
C.press("Stop farm"); same(ns.Recorder.current(), nil)
local function at_page() local view; C.each(function(w) if w.kind == "ScrollFrame" and w:IsVisible() and C.box(w)[1] > C.box(MurgoldWindow)[1] + 700 then view = w end end, MurgoldWindow); return view end
local function low(pattern) local count, last = 0, 0; for index = 1, 99 do local _, _, w = C.find(pattern, index); if not w then break end; if C.box(w)[1] > C.box(MurgoldWindow)[1] + 700 then count, last = count + 1, math.max(last, C.box(w)[2] + C.box(w)[4]) end end return count, last end
local function full(pattern) local count, last = low(pattern); local page = C.box(at_page()); local free = page[2] + page[4] - last; assert(count > 3 and free >= 0 and free < 40, pattern .. " " .. count .. " " .. free); C.layout(); same(at_page().range or 0, 0, "nothing under the page") end
MurgoldDB.sessions, MurgoldDB.runs = {}, {}; for index = 1, 40 do MurgoldDB.runs[index] = farm(index, "Tanaris", "world", 90 - index, 600) end; ns.Run.changed(MurgoldDB.runs[1]); State.set("page", "ses"); State.set("ses", ns.Purse.current()); full("Tanaris · 10 min")
now = ns.Purse.current().start; for index = 1, 40 do MurgoldDB.sessions[index] = session(90 - index, 100, 0) end; ns.Run.changed(MurgoldDB.runs[1]); ns.Window.draw(); full(".* · 30 min"); assert(not has("Tes derniers farms"))
-- Whatever stands above them, the rows of the previous sessions never go under the page: more reasons, another height each time
for count = 1, 8 do
    local of = session(0, 100, 0); for _, day in pairs(of.days) do day.earned = {}; for i, reason in ipairs({ "loot", "quest", "mail", "trade", "merchant", "auction", "other", "gap" }) do if i <= count then day.earned[reason] = 100 end end end
    MurgoldDB.sessions[41] = of; ns.Run.changed(MurgoldDB.runs[1]); State.set("ses", of); C.layout(); assert(count > 4 or has("Sessions précédentes")); same(at_page().range or 0, 0, count .. " reasons")
end
MurgoldDB.sessions[41] = nil

print("ok")

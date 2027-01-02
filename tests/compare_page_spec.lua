-- Sell or disenchant on the screen: the tab of a farm, the page with the chances, and the setting. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, tooltip, farm = T.C, T.same, T.has, T.at, T.tooltip, T.farm
local ns
local BET, NEVER, SEE, BACK, WARN = "Désenchanter, c'est un pari", "Jamais compté dans l'or de ce farm%.", "Voir les chances", "Retour", "Pas garanti : .*"

-- de: chance, count, material, price. After the cut: 40 % 19s, 40 % 38s, 15 % 95s, 5 % 2g 85s; and one shard, 95s
local MANY, SHARD = { 40, 1, 901, 2000, 40, 2, 901, 2000, 15, 1, 902, 10000, 5, 1, 903, 30000 }, { 100, 1, 903, 10000 }
local function item(id, name, more) local one = { link = T.link(id, name, "1eff00"), vendor = 1000 }; for key, value in pairs(more) do one[key] = value end; return one end
local function gear()
    return { item(1, "Robe", { de = MANY }), item(2, "Lame", { ah = 100000, de = MANY }), item(3, "Heaume", { vendor = 5000, unsellable = true, de = SHARD }), item(4, "Bottes", { vendor = 8500, de = SHARD }),
        item(5, "Cape", { de = {} }), item(6, "Gants", { ah = 20000, de = { 100, 1, 903, 0 } }), item(7, "Tissu", { ah = 500000 }), item(8, "Anneau", { vendor = 20000, de = SHARD }) }
end
local function events(count) local ev = {}; for i = 1, count do for _, v in ipairs({ 60 * i, 1, i, 1 }) do ev[#ev + 1] = v end end return ev end
local function load_(more)
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse = {}, {}, {}, {}, nil, nil; GameTooltip:Hide()
    local one = { enchanter = true, items = gear(), ev = events(8) }; for key, value in pairs(more or {}) do one[key] = value end
    MurgoldDB = { v = 1, runs = { farm(1, "Uldaman", "dungeon", 90, 3600, { noAH = true }), farm(2, "Zul'Farrak", "dungeon", 50, 3600, one) } }
    T.load(true); ns = T.ns(); ns.open("all"); C.press("Zul'Farrak")
    return MurgoldDB.runs[2]
end
local function painted(name, w)
    local list, c = {}, ns.Skin.color[name]
    C.each(function(one) if one.kind == "Texture" and one.color and one.color[1] == c[1] and one.color[2] == c[2] and one.color[3] == c[3] then list[#list + 1] = C.box(one) end end, w)
    return list
end
-- What stands on the line of a text, from the left. w: only in that part.
local function beside(name, index, w)
    local b, list = C.box(select(3, C.find(name, index or 1, w))), {}
    C.each(function(one)
        local box = one.kind == "FontString" and one.text ~= "" and C.box(one)
        if box and box[1] >= b[1] and math.abs(box[2] + box[4] / 2 - b[2] - b[4] / 2) < 4 then list[#list + 1] = { box[1], C.plain(one.text) } end
    end, w or MurgoldWindow)
    table.sort(list, function(x, y) return x[1] < y[1] end); for i, one in ipairs(list) do list[i] = one[2] end
    return table.concat(list, " | ")
end
-- The cells under the name of an item on the tab, from the left: each word and its amount.
local function under(name)
    local label = select(3, C.find(name)); local b, list = C.box(label), {}
    C.each(function(one)
        local box = one.kind == "FontString" and one.text ~= "" and C.box(one)
        if box and math.abs(box[2] + box[4] / 2 - b[2] - b[4] / 2 - 32.5) < 4 then list[#list + 1] = { box[1], C.plain(one.text) } end
    end, label.parent)
    table.sort(list, function(x, y) return x[1] < y[1] end); for i, one in ipairs(list) do list[i] = one[2] end
    return table.concat(list, " | ")
end
-- The blocks of a colour behind the amounts, by the words in each. A cell of the tab is 25 high, an amount of the page 22.
local function lit(name)
    local list = {}
    for _, b in ipairs(painted(name, MurgoldWindow)) do
        if b[4] == 25 or b[4] == 22 then local in_ = {}; C.each(function(one) local box = one.kind == "FontString" and one.text ~= "" and C.box(one); if box and box[1] >= b[1] and box[1] + box[3] <= b[1] + b[3] + .5 and box[2] >= b[2] - 1 and box[2] + box[4] <= b[2] + b[4] + 1 then in_[#in_ + 1] = { box[1], C.plain(one.text) } end end, MurgoldWindow); table.sort(in_, function(x, y) return x[1] < y[1] end); for _, one in ipairs(in_) do list[#list + 1] = one[2] end end
    end
    return table.concat(list, ", ")
end

-- The tab: after the loot, only the gear, what sells first. No copper in an amount, "~" before a guess
load_(); assert(at("Résumé")[1] < at("Butin")[1] and at("Butin")[1] < at("Désenchantement")[1]); assert(not has(BET)); C.press("Désenchantement")
assert(has(BET) and has(WARN) and has(NEVER) and has("Dez%.") and has("HV") and not has("Désenchanter %?") and not has("Total, taxe.*") and not has("Or estimé avec HV"), table.concat(C.texts(), "\n"))
assert(not has("Tissu")); local before = 0; for _, name in ipairs({ "Lame", "Gants", "Anneau", "Bottes", "Cape", "Heaume", "Robe" }) do local y = at(name)[2]; assert(y > before, name); before = y end
same(under("Lame"), "HV | 9g 50s | Vendeur | 10s | Dez. | ~19s à 2g 85s"); same(under("Gants"), "HV | 1g 90s | Vendeur | 10s | Dez. | —", "a material without a price"); same(under("Anneau"), "HV | — | Vendeur | 2g 00s | Dez. | ~95s")
same(lit("gain"), "HV, 9g 50s, HV, 1g 90s, Vendeur, 2g 00s, Vendeur, 85s, Vendeur, 10s"); same(lit("guess"), "Dez., ~95s, Dez., ~19s à 2g 85s", "dashes and all")
C.move(at("Lame")[1] + 5, at("Lame")[2] + 5); same(tooltip(), "[Lame]", "the one of the game")
-- The copper of a sale counts under 10 silver only; a guess is to the nearest silver
load_({ items = { item(1, "Robe", { vendor = 150, de = { 100, 1, 903, 201 } }), item(2, "Lame", { vendor = 999, de = {} }), item(3, "Bottes", { vendor = 1099, ah = 5250, de = {} }), item(4, "Cape", { vendor = 10, de = { 100, 1, 903, 40 } }) }, ev = events(4) }); C.press("Désenchantement")
same(under("Robe"), "HV | — | Vendeur | 1s 50c | Dez. | ~2s"); same(lit("guess"), "Dez., ~2s, Dez., ~38c"); assert(has("9s 99c")); same(under("Bottes"), "HV | 49s | Vendeur | 10s | Dez. | —")
-- A card for each item, three cells in it, in line over all cards. The bet has its dashes: around its whole cell
load_(); C.press("Désenchantement"); local function right(b) return b[1] + b[3] end
local NAMES = { "Lame", "Gants", "Anneau", "Bottes", "Cape", "Heaume", "Robe" }
local function sized(name, high) local list = {}; for _, b in ipairs(painted(name, MurgoldWindow)) do if b[4] == high then list[#list + 1] = b end end return list end
local function cells() local list = sized("side", 25); table.sort(list, function(a, b) return a[2] < b[2] or a[2] == b[2] and a[1] < b[1] end); return list end
local function inline()
    local cards, list = sized("well", 72), cells(); same(#list, 3 * #cards)
    for n, card in ipairs(cards) do
        same(card[3], ns.Blocks.WIDTH); if n > 1 then same(card[2] - cards[n - 1][2], 79) end
        for i = 1, 3 do local b = list[3 * n - 3 + i]; same(b[2] - card[2], 40); same(b[1], list[i][1], "in line"); same(b[3], list[i][3]) end
        local function is(v, w) assert(math.abs(v - w) < .01, v .. " for " .. w) end; is(list[3 * n - 2][1] - card[1], 7); is(right(card) - right(list[3 * n]), 7); for i = 1, 2 do is(list[3 * n - 2 + i][1] - right(list[3 * n - 3 + i]), 4) end
    end
    return #cards, list[1][3], list[2][3], list[3][3]
end
local function lines() local n = 0; for _, b in ipairs(painted("line", MurgoldWindow)) do if b[3] == ns.Blocks.WIDTH and b[4] <= 1.5 then n = n + 1 end end return n end
do local count, a, b, c = inline(); same(count, 7); same(a, b); assert(math.abs(a - c) < .01, "thirds"); assert(lines() >= 2 * count, "frames") end
do local see = C.box(select(3, C.find(SEE))); assert(math.abs(see[2] + see[4] / 2 - sized("guess", 52)[1][2] - 52 - 18) < 1, "18 under the warning") end; same(sized("well", 72)[1][2], sized("guess", 52)[1][2] + 52 + 34)
local function dashed(x, y, w, h) local n = 0; for _, b in ipairs(painted("guess", MurgoldWindow)) do if math.min(b[3], b[4]) <= 1.5 and b[1] >= x - 1 and right(b) <= x + w + 1 and b[2] >= y - 1 and b[2] + b[4] <= y + h + 1 then n = n + 1 end end return n end
do local bets = sized("guess", 25); same(#bets, 2); assert(dashed(unpack(sized("guess", 52)[1])) >= 12, "the warning has its dashes"); for _, b in ipairs(bets) do same(b[3], cells()[3][3], "the whole cell"); assert(dashed(unpack(b)) >= 12, "dashes") end end
C.move(sized("well", 72)[1][1] + 3, sized("well", 72)[1][2] + 68); same(tooltip(), "[Lame]", "the whole card")
-- As high as its cards: one needs no bar, twelve do, and the last is not cut
local function view() local found; C.each(function(w) if w.kind == "ScrollFrame" and w.w == ns.Blocks.WIDTH then found = w end end, MurgoldWindow); return found end
for _, count in ipairs({ 1, 12 }) do
    local list = {}; for i = 1, count do list[i] = item(i, "Objet " .. i, { vendor = 1000, de = SHARD }) end
    load_({ items = list, ev = events(count) }); C.press("Désenchantement"); local tab = view(); same(tab.child.h, 90 + 79 * count - 7 + 1)
    for _ = 1, 40 do C.wheel(tab, -1) end; local cards, window = sized("well", 72), C.box(tab); local last = cards[#cards]; assert(last[2] + last[4] <= window[2] + window[4] + .5, "cut")
    same(tab:GetVerticalScroll() > 0, count > 1)
end
-- A wide range makes the third cell wider and the two others narrower, on every card; a long price then takes from the other one
local far = { 50, 1, 901, 123400, 50, 1, 902, 567800 }
load_({ items = { item(1, "Robe", { de = far }), item(2, "Lame", { de = SHARD }) }, ev = events(2) }); C.press("Désenchantement")
do local _, a, b, c = inline(); assert(c > a + 20 and math.abs(a - b) < .01, "wider") end
load_({ items = { item(1, "Robe", { de = { 50, 1, 901, 1234000000, 50, 1, 902, 5678000000 } }), item(2, "Lame", { ah = 999999999999, de = SHARD }) }, ev = events(2) }); C.press("Désenchantement")
do local _, a, b = inline(); assert(a > b + 5, "the long price has its room") end
-- The words of the cells in each language
for locale, one in pairs({ enUS = { "Disenchanting", "AH | 9g 50s | Vendor | 10s | Dez. | ~19s to 2g 85s" }, deDE = { "Entzaubern", "AH | 9g 50s | Händler | 10s | Entz. | ~19s bis 2g 85s" } }) do
    C.locale = locale; load_(); C.press(one[1]); same(under("Lame"), one[2], locale)
end
-- With the real letters, in the theme of Murgold: a word never touches its amount, when all three are too long together or the vendor alone is
C.letters, C.locale = dofile("tests/letters.lua"), "deDE"
for _, ah in ipairs({ 12636316, false }) do
    load_({ items = { item(1, "Robe", { ah = ah or nil, vendor = 122300, de = { 50, 1, 901, 110000, 50, 1, 902, 1600000 } }) }, ev = events(1) }); MurgoldDB.theme = "modern"; UIParent.kids, C.frames, C.tickers, C.timers, C.over = {}, {}, {}, {}, nil; T.load(true); ns = T.ns(); ns.open("all"); C.press("Zul'Farrak"); C.press("Entzaubern"); same(inline(), 1)
    for _, cell in ipairs(cells()) do
        local in_ = {}; C.each(function(one) local b = one.kind == "FontString" and one.text ~= "" and C.box(one); if b and b[1] >= cell[1] and b[1] < cell[1] + cell[3] and math.abs(b[2] + b[4] / 2 - cell[2] - cell[4] / 2) < 4 then in_[#in_ + 1] = b end end, MurgoldWindow)
        table.sort(in_, function(x, y) return x[1] < y[1] end); same(#in_, 2); assert(right(in_[1]) < in_[2][1] and right(in_[2]) <= right(cell), "touching: " .. right(in_[1]) - in_[2][1])
    end
end
C.letters, C.locale = nil, nil
-- In both themes
for _, theme in ipairs({ "forever", "modern" }) do
    load_(); MurgoldDB.theme = theme; UIParent.kids, C.frames, C.tickers, C.timers, C.over = {}, {}, {}, {}, nil; T.load(true); ns = T.ns(); ns.open("all"); C.press("Zul'Farrak"); C.press("Désenchantement"); same(inline(), 7, theme); same(#sized("gain", 25), 5, theme); same(#sized("guess", 25), 2, theme)
end
load_(); C.press("Désenchantement")
-- Another farm keeps the tab, and says why it has nothing
MurgoldDB.runs[1].noAH = nil; C.press("Uldaman"); assert(has("Enregistré avant l'arrivée de cette page%.") and not has(BET) and not has(SEE) and has(NEVER)); C.press("Zul'Farrak"); assert(has(BET)); C.press("Résumé"); assert(has("Or estimé avec HV") and not has(NEVER))
for more, why in pairs({ [{ items = { item(1, "Tissu", {}) }, ev = events(1) }] = "Aucune arme ni armure à comparer dans ce farm%.", [{ items = {}, ev = { 60, 1, 0, 500 } }] = "Aucune arme ni armure à comparer dans ce farm%." }) do load_(more); C.press("Désenchantement"); assert(has(why), why); assert(not has(BET)) end
-- Without auction prices a farm has no such tab: from it, or from its page, the summary shows. A farm with them keeps it when the addon is gone
load_(); C.press("Désenchantement"); C.press("Uldaman"); assert(not has("Désenchantement") and has("Butin") and not has(NEVER) and has("Or via vendeur")); same(ns.State.tab, "sum"); C.press("Zul'Farrak"); assert(has("Désenchantement")); C.press("Désenchantement"); C.press(SEE); same(ns.State.big, "compare")
Auctionator = nil; C.wait(1); ns.Window.draw(); same(ns.State.big, "compare"); MurgoldDB.runs[2].noAH = true; ns.Run.changed(MurgoldDB.runs[2]); ns.Window.draw(); same(ns.State.big, false); assert(not has(BACK) and not has("Désenchantement"))
-- The farm in progress: with the addon only
SlashCmdList.MURGOLD("rec"); C.wait(3); ns.State.set("run", (ns.Recorder.current())); assert(not has("Désenchantement")); Auctionator = T.shop; C.wait(1); ns.Window.draw(); assert(has("Désenchantement"))
load_({ items = { item(1, "Relique", { vendor = 0, unsellable = true, de = {} }) }, ev = events(1) }); C.press("Désenchantement"); same(under("Relique"), "HV | — | Vendeur | — | Dez. | —"); same(lit("gain") .. lit("guess"), "", "nobody wants it"); same(#painted("gain", MurgoldWindow), 0)
load_(); C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); ns.State.set("run", (ns.Recorder.current())); C.press("Désenchantement"); assert(has("Farm en cours : compare après Stop farm%.") and not has(BET)); C.press("Stop farm"); C.press("Désenchantement"); assert(has(BET) and not has("Farm en cours : .*"), "the farm before it: an empty one is not kept")

-- The page: over the list, with the chances of what may be worth a try, and the reason of the others
load_(); C.press("Désenchantement"); C.press(SEE); same(ns.State.big, "compare"); assert(has(BACK) and not has("Réduire") and has("Vendre ou désenchanter %? · .*") and has("Le résultat n'est jamais garanti : .*") and has("Hôtel des ventes") and has("moins qu'à la vente"))
local function page() return select(3, C.find(BACK)).parent.parent end -- the tab is still behind it
local function row(name) return beside(name, 1, page()) end
same(row("Lame"), "Lame | 9g 50s | 10s | ~51s"); same(row("Gants"), "Gants | 1g 90s | 10s | — | Un matériau n'a pas de prix HV"); same(row("Bottes"), "Bottes | — | 85s | ~95s | Trop juste pour tenter"); same(row("Cape"), "Cape | — | 10s | — | Ses chances ne sont pas connues"); same(row("Anneau"), "Anneau | — | 2g 00s | ~95s")
same(row("Heaume"), "Heaume | — | 50s | ~95s"); assert(has("Devrait donner un éclat, environ 95s")); same(row("Robe"), "Robe | — | 10s | ~51s"); assert(has("100 %%  19s à 2g 85s"), "all better than the vendor")
for heading, amount in pairs({ ["Hôtel des ventes"] = "9g 50s", ["Vendeur"] = "2g 00s", ["Désenchanter %?"] = "~51s" }) do local function on(text) return right(C.box(select(3, C.find(text, 1, page())))) end; same(on(heading), on(amount), heading) end
assert(has("Vendre ou désenchanter %? · " .. ns.Text.when(MurgoldDB.runs[2].start):gsub("%p", "%%%0"))); do local b = C.box(select(3, C.find("Lame", 1, page()))); C.move(b[1] + 5, b[2] + 5); same(tooltip(), "[Lame]", "on the page too") end
-- Red for how often it brings less, green for more, over the whole width
local function bars() local list = {}; for _, name in ipairs({ "loss", "gain" }) do for _, b in ipairs(painted(name, MurgoldWindow)) do if b[4] == 8 then list[#list + 1] = name .. " " .. math.floor(b[3] + .5) end end end return table.concat(list, ", ") end
local whole = ns.Plot.BIG.width - 710; same(bars(), "gain " .. whole .. ", gain " .. whole)
local run = load_(); run.items[1].vendor = 3800; ns.Run.changed(run); C.press("Désenchantement"); C.press(SEE); assert(has("80 %%  19s à 38s") and has("20 %%  95s à 2g 85s")); same(bars(), ("loss %.0f, gain %d, gain %.0f"):format(whole * .8 - 1, whole, whole * .2))
for name, start in pairs({ down = "80 %%  19s", up = "20 %%  95s" }) do same(select(3, C.find(start .. ".*")).text:find(ns.Skin.paint("", name):sub(1, 10), 1, true), 1, name) end
-- Back, Escape and the menu close it; the large graph is still the graph
C.press(BACK); same(ns.State.big, false); assert(has(BET) and not has(BACK)); C.wait(1); C.press(SEE); C.escape(); assert(MurgoldWindow:IsShown() and not has(BACK) and has(SEE)); C.wait(1); C.press(SEE); C.press("Donjons"); assert(not has(BACK)); C.press("Tous les farms")
C.press("Zul'Farrak"); C.press("Résumé"); ns.State.grow(); assert(has("Réduire") and not has(BACK) and not has(BET) and has("Or au cours du farm") and not has("Devrait donner un éclat.*")); C.press("Réduire"); C.wait(1); C.press("Désenchantement"); C.press(SEE); assert(has(BACK) and not has("Réduire")); C.press(BACK)
-- The second click of a double click on "Retour" presses none of the buttons under it; a click later does
C.wait(1); C.press(SEE); local bx, by = C.find(BACK); for _, dx in ipairs({ -16, 24 }) do C.click(bx + dx, by); C.click(bx + dx, by); assert(ns.State.page == "all" and not has(BACK) and not has("Supprimer le farm.*"), "double click " .. dx); C.wait(1); C.press(SEE) end
C.click(bx - 16, by); C.wait(1); C.click(bx - 16, by); same(ns.State.page, "places")
-- A farm that starts leaves the page open
load_(); C.wait(5); C.press("Désenchantement"); C.press(SEE); assert(has(BACK)); SlashCmdList.MURGOLD("rec"); C.wait(3); same(ns.State.big, "compare"); assert(has(BACK)); C.press("Stop farm"); C.wait(3); same(ns.State.big, "compare"); assert(has(BACK))
-- Many items: the lines scroll, and another farm starts at its top
local list = {}; for i = 1, 14 do list[i] = item(i, "Objet " .. i, { vendor = 1000 * i, de = SHARD }) end
run = load_({ items = list, ev = events(14) }); run.enchanter = false; for _, one in ipairs(list) do one.unsellable = true end; ns.Run.changed(run); C.press("Désenchantement")
do -- the tab too: from its top again after the loot
    local top, tab = at("Objet 14")[2]; C.each(function(w) if w.kind == "ScrollFrame" and w.w == ns.Blocks.WIDTH then tab = w end end, MurgoldWindow)
    for _ = 1, 3 do C.wheel(tab, -1) end; assert(at("Objet 14")[2] < top - 100); C.press("Butin"); C.press("Désenchantement"); same(at("Objet 14")[2], top)
end
C.press(SEE); local view; C.each(function(w) if w.kind == "ScrollFrame" and w.w == ns.Plot.BIG.width then view = w end end, MurgoldWindow)
same(view.child.h, 14 * 50 + 1); local x, y = at("Objet 14", 2)[1], at("Objet 14", 2)[2]; C.wheel(view, -1); assert(at("Objet 14", 2)[2] < y, "down"); for _ = 1, 20 do C.wheel(view, -1) end; local last = at("Objet 1", 2); local win = C.box(MurgoldWindow); assert(last[2] + 30 < win[2] + win[4] - 36, "the last one can be read")
ns.Window.draw(); same(at("Objet 1", 2)[2], last[2], "a new drawing keeps the place"); C.press(BACK); C.wait(1); MurgoldDB.runs[1].enchanter, MurgoldDB.runs[1].noAH = true, nil; MurgoldDB.runs[1].items = list; MurgoldDB.runs[1].ev = events(14); ns.Run.changed(MurgoldDB.runs[1]); ns.State.set("run", MurgoldDB.runs[1]); C.press(SEE); same(at("Objet 14", 2)[2], y, "another farm")

-- Without Enchanting everything is shown: what can be sent keeps its advice, what is bound is sold, and the page says why
load_({ items = { item(1, "Robe", { de = { 100, 1, 20725, 10000 } }) }, ev = events(1) }); C.press("Désenchantement"); C.press(SEE); same(row("Robe"), "Robe | — | 10s | ~95s | Un épique peut ne pas donner de cristal"); C.press(BACK)
load_({ enchanter = false }); C.press("Désenchantement"); same(lit("guess"), "Dez., ~19s à 2g 85s"); same(under("Heaume"), "HV | — | Vendeur | 50s | Dez. | ~95s"); C.press(SEE); same(row("Heaume"), "Heaume | — | 50s | ~95s | Lié, et ce personnage n'est pas enchanteur"); C.press(BACK)
-- Found twice: said beside the name, the amounts are those of one
run = load_({ ev = { 60, 1, 1, 1, 90, 1, 1, 1 } }); C.press("Désenchantement"); assert(C.line("Robe × 2")); same(under("Robe"), "HV | — | Vendeur | 10s | Dez. | ~19s à 2g 85s")

-- Prices of another addon and no Auctionator: the same page, and an item whose chances are not known says so
C.addons.Auctionator = nil
local blank = { item(1, "Robe", { ah = 2000, de = {} }), item(2, "Lame", { de = {} }) }
load_({ source = "tsm", items = blank, ev = events(2) }); C.press("Désenchantement"); assert(has(BET) and has(WARN)); C.press(SEE); assert(has("Le résultat n'est jamais garanti : .*")); same(row("Lame"), "Lame | — | 10s | — | Ses chances ne sont pas connues"); C.press(BACK)
load_({ source = "tsm" }); C.press("Désenchantement"); assert(has(WARN)); C.press(SEE); assert(has("Prix HV du .* %(TSM%), fixés à la fin de ce farm%. .*")); C.press(BACK); C.addons.Auctionator = true
-- The items are compared once for a drawing of the page
load_(); C.press("Désenchantement"); C.press(SEE); do local items, count = ns.Compare.items, 0; ns.Compare.items = function(run) count = count + 1; return items(run) end; ns.Large.draw(); same(count, 1); ns.Compare.items = items end; C.press(BACK)

-- The setting: on for a new player. Off, the tab is gone for all, an open one or its page closes, and nothing else changes; the values stay for later
local SET = "Comparer la vente et le désenchantement"
load_(); same(MurgoldDB.noCompare, nil); C.press("Désenchantement"); C.press("Réglages"); assert(not has(SET)); ns.State.set("optTab", "farms"); assert(has("Prix et notes") and T.checked(SET)); assert(at("Prix de l'HV")[2] < at(SET)[2] and at(SET)[2] < at("Noter mes buffs et consommables pendant un farm")[2])
T.pressCard(SET); same(MurgoldDB.noCompare, true); assert(not T.checked(SET)); C.press("Tous les farms"); assert(not has("Désenchantement") and has("Butin") and has("Or estimé avec HV") and not has(BET)); assert(MurgoldDB.runs[2].items[1].de == MANY)
C.press("Réglages"); T.pressCard(SET); same(MurgoldDB.noCompare, nil); C.press("Tous les farms"); assert(has("Désenchantement") and has("Or estimé avec HV")); C.press("Désenchantement"); assert(has(BET)); C.press(SEE); MurgoldDB.noCompare = true; ns.Window.draw(); same(ns.State.big, false); assert(not has(BACK) and not has(BET) and has("Or estimé avec HV"))
C.press("Sessions"); assert(has("Or maintenant") and not has("Désenchantement"))
-- Nothing of it is in the other pages: the same words with and without the values
local function words(with)
    local run = load_(); if not with then for _, one in ipairs(run.items) do one.de = nil end; run.enchanter = nil; ns.Run.changed(run) end
    local all = {}; for _, tab in ipairs({ "Résumé", "Butin" }) do C.press(tab); all[#all + 1] = table.concat(C.texts(), "\n") end
    for _, page in ipairs({ "Donjons", "Ennemis", "Sessions" }) do C.press(page); all[#all + 1] = table.concat(C.texts(), "\n") end
    return table.concat(all, "\n")
end
same(words(true), words(false)); same(#C.reported, 0, C.reported[1])

-- A golden mark on the tab when something is better disenchanted. It breathes until the tab was open, then it is still
local function dot() local found; C.each(function(w) if w.anim and w:IsVisible() then assert(not found, "one mark"); found = w end end, MurgoldWindow); return found end
for _, theme in ipairs({ "forever", "modern" }) do
    load_(); MurgoldDB.theme = theme; UIParent.kids, C.frames, C.tickers, C.timers, C.over = {}, {}, {}, {}, nil; T.load(true); ns = T.ns(); C.wait(1); ns.open("all"); C.press("Zul'Farrak") -- the small bar is made first
    local mark = dot(); local tab, b, gold = C.box(select(3, C.find("Désenchantement")).parent), C.box(mark), ns.Skin.color.worth
    assert(mark.anim:IsPlaying() and not mark.mouse); assert(b[1] < tab[1] + tab[3] and b[1] + b[3] > tab[1] + tab[3] and b[2] < tab[2] and b[1] > C.box(select(3, C.find("Désenchantement")))[1] + C.box(select(3, C.find("Désenchantement")))[3], "on the corner, clear of the word")
    for _, part in ipairs(mark.kids) do for i = 1, 3 do same(part.tint[i], gold[i]) end end
    local plays, made = mark.anim.plays, C.made; for _ = 1, 3 do C.wait(10) end; same(mark.anim.plays, plays); same(C.made, made)
    C.press("Désenchantement"); same(dot(), mark); assert(not mark.anim:IsPlaying(), "seen"); C.press("Résumé"); assert(not dot().anim:IsPlaying()); C.escape(); ns.open("all"); assert(not dot().anim:IsPlaying())
    C.press("Uldaman"); same(dot(), nil); C.press("Zul'Farrak"); assert(dot() and not mark.anim:IsPlaying())
    -- Another farm has its own; one whose tab was open while it was in progress saw nothing yet
    local seen, twin = ns.State.run, {}; for k, v in pairs(ns.State.run) do twin[k] = v end; twin.id, twin.stop = 900, nil; MurgoldDB.runs[#MurgoldDB.runs + 1] = twin; ns.Run.changed(twin)
    ns.State.farm(twin); same(dot(), nil); C.press("Désenchantement"); C.press("Résumé"); twin.stop = seen.stop; ns.Run.changed(twin); ns.Window.draw(); assert(dot().anim:IsPlaying()); ns.State.farm(seen); assert(not dot().anim:IsPlaying())
end
-- Not where a sale is better, without the tab, on a dungeon, an enemy or a session; nor after an error, that is told once
local plain = gear(); for _, one in ipairs(plain) do one.vendor = 9000000 end
load_({ items = plain }); same(dot(), nil); load_(); assert(dot()); C.press("Réglages"); ns.State.set("optTab", "farms"); T.pressCard(SET); C.press("Tous les farms"); same(dot(), nil); C.press("Réglages"); T.pressCard(SET); C.press("Tous les farms"); assert(dot())
for _, page in ipairs({ "places", "mobs" }) do ns.State.set("page", page); same(dot(), nil, page) end
C.expects = true; ns.State.set("page", "all"); local items = ns.Compare.items; ns.Compare.items = function() error("broken") end; ns.Run.changed(MurgoldDB.runs[2]); C.reported = {}; for _ = 1, 3 do ns.Window.draw() end; C.expects = nil
same(#C.reported, 1); same(dot(), nil); assert(has("Or estimé avec HV")); ns.Compare.items, C.reported = items, {}

print("ok")

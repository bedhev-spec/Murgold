-- The two looks: same parts, same places, each with its own art, colours and fonts. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, at, farm = T.C, T.same, T.has, T.at, T.farm
local ns

-- Both themes have every part and every colour, of the same kind
T.load(true); ns = T.ns()
for _, pair in ipairs({ { ns.Forever, ns.Modern }, { ns.Modern, ns.Forever }, { ns.Forever.colors, ns.Modern.colors }, { ns.Modern.colors, ns.Forever.colors } }) do
    for name, one in pairs(pair[1]) do same(type(pair[2][name]), type(one), "in both: " .. name) end
end
for _, theme in ipairs({ ns.Forever, ns.Modern }) do for name, hex in pairs(theme.colors) do assert(hex:match("^%x%x%x%x%x%x$") or hex:match("^%x%x%x%x%x%x%x%x$"), name) end end
for _, name in ipairs({ "x", 5, true, {} }) do ns.Skin.use(name); same(ns.Skin.art, ns.Modern, "an unknown name"); same(ns.Skin.theme, nil) end
ns.Skin.use("modern"); same(ns.Skin.art, ns.Modern); same(ns.Skin.paint("a", "title"), "|cfff2eee5a|r"); same(ns.Skin.paint("a", "band"), "|cffb08a68a|r", "no alpha inside a text"); assert(math.abs(ns.Skin.color.band[4] - .2) < .01)
ns.Skin.use(); same(ns.Skin.art, ns.Modern, "a new player"); ns.Skin.use("forever"); same(ns.Skin.art, ns.Forever); same(ns.Skin.paint("a", "title"), "|cffffd100a|r")

-- Where a text stands: in its scroll view, in the list below the head of the window, or on the screen. Nil in the head, the menu, the top of the detail and the dialog, which each theme places.
local function height(w, dialog)
    local b, up, win = C.box(w), w, MurgoldWindow and MurgoldWindow:IsShown() and C.box(MurgoldWindow)
    local y = b[2] + b[4] / 2
    while up and up ~= MurgoldWindow do
        if up.scrollOf then return math.floor(y - C.box(up.scrollOf)[2] + .5) end
        up = up.parent
    end
    if up ~= MurgoldWindow or not win then return math.floor(y + .5) end
    y = y - win[2] - ns.Skin.art.top
    if ns.Skin.theme and (w.text == "Général" or w.text == "Farms" or w.text == "Nouveautés") and w.parent.on == false then y = y - 3 end -- the art of a closed tab is lower in Forever
    return not dialog and y > 0 and b[1] > win[1] + 190 and b[1] < win[1] + 870 and math.floor(y + .5) or nil
end

-- Everything the addon can show, in one theme. Returns the place of each text, and each art, font and file that was used.
local function boss(t, id, name) return { t = t, id = id, name = name } end
local function tour(theme)
    C.now = 1000; UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow, MurgoldResult = {}, {}, {}, {}, nil, nil, {}, nil, nil
    GameTooltip:Hide()
    MurgoldDB = { v = 1, theme = theme, miniArmor = true, miniBags = true }
    T.load(true); ns = T.ns(); C.fonts = {}
    same(ns.Skin.theme, theme)
    MurgoldDB.npc = { [8127] = "Antu'sul" }
    MurgoldDB.runs = { farm(1, "Tanaris", "world", 200, 3600, { ev = { 60, 1, 0, 60000 }, zones = { [1446] = 3600 }, path = { { map = 1446, 0, 5000, 5000, 60, 5300, 5000, 120, 5300, 5400 } } }),
        farm(4, "Zul'Farrak", "dungeon", 90, 3600, { ev = { 60, 1, 0, 60000 }, boss = { boss(300, 595, "Theka"), boss(3000, 600, "Ukorz Scalpessable") } }) }
    local places, used = {}, { atlas = {}, file = {}, font = {}, words = {} }
    local function look(where, small)
        C.each(function(w)
            if w.atlas and not (w.alpha == 0 and w.atlas:find("minimal%-scrollbar")) then used.atlas[w.atlas] = true end -- Murgold keeps the game's bar, its art unseen
            if w.file then used[(w.kind == "FontString" or w.kind == "EditBox") and "font" or "file"][w.file] = true end
            if w.kind == "FontString" and w.text ~= "" and w.file then used.words[#used.words + 1] = w.text end
            if w.kind == "FontString" and w.text ~= "" and not (w.text:find("^Premier farm ici") or w.text:find("^Le prochain sera") or w.text:find("^Trop court pour")) then -- in the middle of what is left of the page
                assert(not w.stale, where .. ": not drawn again in its font: " .. w.text)
                places[#places + 1] = where .. " " .. C.plain(w.text) .. (small and "" or " " .. tostring((height(w, where == "ask")))) -- a small panel has another title in each theme
            end
        end)
    end
    C.wait(1); MurgoldDB.miniSeen = nil; C.wait(1); assert(has("Le widget de Murgold")); look("intro", true); MurgoldDB.miniSeen = true; C.wait(1); assert(not has("Le widget de Murgold"))
    T.change(5000); SlashCmdList.MURGOLD(""); look("ses"); T.another(); look("tabs")
    -- The head of the window over its parts, and in the detail the name, its line, the text and the tabs, one below the other
    local win, last = C.box(MurgoldWindow), 0; assert(win[4] <= 768, "fits the smallest screen of the client"); same(win[4], ns.Skin.art.top + 646, "a taller head takes no room from the pages")
    local function next_(box, why) assert(box[2] - win[2] >= last, why); last = box[2] + box[4] - win[2] end
    next_(at("Murgold")); assert(last < ns.Skin.art.top); last = ns.Skin.art.top; next_(at("Démarrer"), "Démarrer")
    last = ns.Skin.art.top; next_(at("Rexxar Mok'Nathal", 2), "name")
    local lines = {}; C.each(function(w) if w.kind == "Texture" and w.shown and w.h == 1 and w.w == 380 and w.layer ~= "BACKGROUND" and C.box(w)[2] < at("Résultat", 2)[2] then lines[#lines + 1] = C.box(w) end end, MurgoldWindow); same(#lines, theme and 1 or 2, "a line below the name in Modern, and one below the tabs")
    table.sort(lines, function(a, b) return a[2] < b[2] end); if not theme then next_(lines[1], "line") end
    do -- the same room at both sides of the text, in the right part of the window
        local side, text, from = ns.Skin.art.page.side, C.box(select(3, C.find(".* à maintenant · .*"))), 6 + 184 + 686
        -- A closed tab has a plate of its own, a little apart from the open one
        local one, two = select(3, C.find("Cette session")).parent, select(3, C.find("Toutes ses sessions")).parent; same(C.box(two)[1] - C.box(one)[1] - C.box(one)[3], 4)
        if not theme then local function plate(b) for _, w in ipairs(b.kids) do if w.layer == "BACKGROUND" then return table.concat(w.color, " ") end end end; assert(plate(two) and plate(one) ~= plate(two)); local open, closed = plate(one), plate(two); C.press("Toutes ses sessions"); same(plate(two), open); same(plate(one), closed); C.press("Cette session") end
        same(text[1] - win[1] - from, side[1] + side[3], "left"); same(418 - side[1] - side[3] - ns.Blocks.WIDTH - (side[1] + side[3]), 12, "right: the room of the scrollbar")
    end
    next_(at(".* à maintenant · .*"), "text"); next_(C.box(select(3, C.find("Cette session")).parent), "tabs"); next_(lines[#lines], "line below the tabs"); next_(at("Résultat", 2), "page")
    C.press("Toutes ses sessions"); look("days"); C.press("Cette session")
    C.press("Tous les farms"); look("all"); C.press("Par lieu"); look("by place"); ns.State.fold(ns.Run.spot(MurgoldDB.runs[2])); look("folded"); C.press("Par date"); C.press("Butin"); look("loot"); C.press("Résumé")
    ns.State.grow(); look("big"); C.wait(1); ns.State.grow(); C.wait(1)
    ns.State.set("run", MurgoldDB.runs[1]); C.press("Butin"); look("way"); C.press("Résumé")
    ns.State.set("run", MurgoldDB.runs[2]); C.press("Butin"); look("boss")
    local gear = MurgoldDB.runs[2]; gear.enchanter, gear.items[1].de, gear.items[3].de = true, {}, { 70, 1, 901, 100, 30, 1, 902, 90000 }; local ev = gear.ev; gear.ev = { 60, 1, 0, 60000, 600, 1, 1, 1, 1500, 3, 3, 1 }; ns.Run.changed(gear); C.press("Désenchantement"); look("compare"); C.press("Voir les chances"); look("chances"); C.press("Retour"); C.wait(1); gear.ev = ev; ns.Run.changed(gear)
    C.press("Résumé"); C.press("Donjons"); look("places"); C.press("Farm par farm"); look("bars"); MurgoldDB.byFarm = nil; C.press("Ennemis"); look("mobs"); C.press("Mon or"); look("gold"); C.press("Gagné et dépensé"); look("gold bars"); C.press("Réglages"); look("opts"); ns.State.set("optTab", "farms"); look("opts farms"); C.press("Nouveautés"); look("change log"); C.press("Général"); C.press("Tous les farms")
    ns.State.set("ask", true); look("ask"); C.press("Annuler"); C.escape()
    SlashCmdList.MURGOLD("rec"); MurgoldDB.graph = true; ns.Recorder.current().offer = "Le dernier boss est mort."; C.wait(1); C.wait(1); look("bar")
    C.press("Continuer"); C.wait(5); C.press("Stop"); same(ns.Recorder.current(), nil, "stops")
    -- A result with an answer, then the question at the entrance of a dungeon
    local saved = MurgoldDB.runs; MurgoldDB.runs = {}; for i = 1, 3 do MurgoldDB.runs[i] = farm(i, "Tanaris", "world", 100 - i, 3600, { items = {}, ev = { 1, 1, 0, 60000 } }) end
    SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); C.wait(400); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, 50000); C.press("Stop"); C.wait(1); assert(has(".* de mieux que d'habitude ici")); look("result", true); MurgoldResult:Hide()
    local was = { T.world.kind, T.world.name }; T.world.kind, T.world.name = "party", "Uldaman"; C.fire("PLAYER_ENTERING_WORLD", false, false); C.wait(2); assert(has("Non merci")); look("entry", true); T.world.kind, T.world.name = unpack(was)
    MurgoldDB.runs, used.size = saved, C.fonts; ns.Run.changed(saved); T.gold(-5000)
    same(C.reported[1], nil, "no part of the look fails")
    return places, used
end
local forever, old = tour("forever")
local modern, new = tour(nil)

-- Forever: the coin of the logo fills the ring of the client's frame. Its place in the art of 256: centre 118, 148, radius 101. The ring, measured on a screenshot: centre 25, 21, radius 24 inside, 29 outside.
local size, x, y = unpack(ns.Forever.badge); local cx, cy, radius = x + (118.2 / 256 - .5) * size, -y + (147.7 / 256 - .5) * size, 100.6 / 256 * size
assert(math.abs(cx - 24.8) < .5 and math.abs(cy - 20.8) < .5 and radius > 24.4 and radius < 28.9, cx .. " " .. cy .. " " .. radius)

-- Same words at the same heights: only the look changes
same(#forever, #modern); for i, place in ipairs(forever) do same(modern[i], place) end
-- Nothing of one theme in the other
assert(old.atlas["128-RedButton-Left"] and old.atlas["Legacy-Challenge-Cards-Ribbon-Blue"] and old.atlas["Options_Tab_Left"]); assert(new.atlas["nameplates-icon-elite-gold"]); new.atlas["nameplates-icon-elite-gold"] = nil; assert(new.atlas["gamepad-radialgamemenu-icon-main-bags"], "the backpack of the small bar: the choice of the user"); new.atlas["gamepad-radialgamemenu-icon-main-bags"] = nil; same(next(new.atlas), nil, "no other client art in Modern")
for file in pairs(old.file) do assert(not tostring(file):find("Ledger"), file) end
for file in pairs(old.font) do assert(file == "ARIALN" or file == "FRIZQT__", file) end
local fonts = 0; for file in pairs(new.font) do fonts = fonts + 1; assert(file:find("Media\\.*%.ttf$"), file) end; same(fonts, 3)
-- Each of its fonts is drawn at login in every size it is used in, on the screen but too faint to see, for two drawings; Forever has the client's
local function first(theme)
    local all = {}; C.frame, all.frame = function() end, C.frame; MurgoldDB.theme = theme; T.load(true); C.frame = all.frame
    for _, kid in ipairs(UIParent.kids) do if kid.alpha == .01 then assert(not all.box, "once"); all.box = kid; for _, text in ipairs(kid.kids) do all[tostring(text.file) .. " " .. text.font] = true; all.text = text.text; assert(text.points.TOPLEFT) end end end
    return all
end
local loaded = first("modern"); local missing = {}; for key in pairs(new.size) do if not loaded[key] then missing[#missing + 1] = key end end; table.sort(missing); same(table.concat(missing, ", "), "", "not loaded")
local without = {}; for letter in table.concat(new.words):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do if letter ~= "\n" and not loaded.text:find(letter, 1, true) then without[letter] = true end end; for letter in pairs(without) do missing[#missing + 1] = letter end; same(table.concat(missing, " "), "", "letters not loaded")
assert(loaded.box:IsVisible()); C.frame(); C.frame(); assert(loaded.box:IsVisible(), "two drawings"); C.frame(); assert(not loaded.box:IsVisible() and not loaded.box.scripts.OnUpdate); same(first("forever").box, nil)
C.broken = function() error("no font") end; assert(first("modern").box); C.broken = nil; tour(nil)
-- Every file it asks for: package_test checks that the addon has them
local names = {}
for _, kind in ipairs({ "file", "font" }) do for file in pairs(new[kind]) do names[#names + 1] = tostring(file):match("^Interface\\AddOns\\Murgold\\Media\\(.+)$") end end
table.sort(names); same(table.concat(names, " "), "Fade Gelasio-Regular.ttf Glyphs Icon LedgerCase LedgerDialogFill LedgerFlatEdge LedgerFlatFill LedgerRim LedgerRimThin NotoSans-Regular.ttf NotoSans-SemiBold.ttf Spark")

-- Modern, in detail. The window is still loaded with it.
local color = ns.Skin.color
local function hex(c) return ("%02x%02x%02x"):format(math.floor(c[1] * 255 + .5), math.floor(c[2] * 255 + .5), math.floor(c[3] * 255 + .5)) end
local function button(text, index) local _, _, label = C.find(text, index); return label.parent, label end
local function ground(b) for _, kid in ipairs(b.kids) do if kid.kind == "Texture" and tostring(kid.file):find("LedgerFlatFill") then return kid end end end
SlashCmdList.MURGOLD(""); C.press("Tous les farms")
local start, label = button("Démarrer"); same(hex(label.tint), "281b14"); assert(label.file:find("SemiBold")); same(label.shadow[1], 0, "no shadow")
same(hex(ground(start).tint), "b08a68"); start.scripts.OnEnter(start); same(hex(ground(start).tint), "c29a78", "under the mouse"); start.scripts.OnMouseDown(start); same(hex(ground(start).tint), "a28062", "pressed"); start.scripts.OnMouseUp(start); start.scripts.OnLeave(start); same(hex(ground(start).tint), "b08a68")
local back, text = button("‹"); same(back.enabled, false); same(text.alpha, .3, "nothing before the first page"); same(hex(text.tint), "f2eee5")
ns.State.set("ask", true); local yes = button("Supprimer"); same(hex(ground(yes).tint), "8c3d36", "a delete is red"); C.press("Annuler")
local box = CreateFrame("Frame", nil, MurgoldWindow); box:SetSize(18, 18); local check = ns.Modern.check(box)
for _, one in ipairs({ { true, true, "b08a68" }, { true, false, "465055" }, { false, true, "1c2428" }, { false, false, "1c2428" } }) do check(one[1], one[2]); same(hex(ground(box).tint), one[3], "the box of a setting") end; box:Hide()
box = CreateFrame("Frame", nil, MurgoldWindow); check = ns.Forever.check(box); local tick = box.kids[2]; check(true, true); same(tick.atlas, "checkmark-minimal"); same(box.alpha, 1); check(true, false); same(tick.atlas, "checkmark-minimal-disabled", "grey in Forever too"); assert(tick.shown and box.alpha < 1); check(false, false); same(tick.shown, false); box:Hide()
-- The chosen menu entry, row and tab: one at a time
local function lit(name) return button(name).on end
assert(lit("Tous les farms") and not lit("Sessions")); local _, entry = button("Tous les farms"); assert(entry.file:find("SemiBold")); _, entry = button("Sessions"); assert(entry.file:find("Regular"))
local tab, words = button("Butin"); tab.scripts.OnEnter(tab); same(hex(words.tint), "f2eee5"); assert(words.file:find("Regular")); C.press("Butin"); assert(words.file:find("SemiBold")); tab.scripts.OnLeave(tab); same(hex(words.tint), "f2eee5"); C.press("Résumé"); C.move(5, 5); same(hex(words.tint), "b0bcbc"); assert(words.file:find("Regular"))
-- Amounts: bold when they are the big ones, a size smaller than in Forever, whose font for numbers is narrower
local _, _, big = C.find("6g 00s", 1); local sizes = {}; C.each(function(w) if w.number and w.text:find("%d") then sizes[w.font .. (w.file:find("SemiBold") and "b" or "")] = true end end, MurgoldWindow)
assert(big and sizes["20b"] and sizes["14"] and not sizes["20"] and not sizes["21b"], "20 and bold, 14 in the rows")
-- The chosen row: copper on its left, its name in the colour of a chosen one; no other row
local function row(name) local b = button(name); local edge; for _, kid in ipairs(b.kids) do if kid.kind == "Texture" and kid.w == 3 then edge = kid end end; return b, edge.shown end
ns.State.set("run", MurgoldDB.runs[1]); color.nameOn[1] = .5; ns.Window.draw()
local on, edge = row("Tanaris"); same(on.on, true); same(edge, true); same(on.name.tint[1], .5); on, edge = row("Zul'Farrak"); same(on.on, false); same(edge, false); assert(on.name.tint[1] ~= .5)
-- What is half clear stays so: the bands of the farms in a session
local patch = MurgoldWindow:CreateTexture(nil, "ARTWORK"); ns.Skin.fill(patch, "band"); assert(math.abs(patch.color[4] - .2) < .01); ns.Skin.fill(patch, "band", .5); same(patch.color[4], .5); ns.Skin.fill(patch, "line"); same(patch.color[4], 1); patch:Hide()
-- A file that the client cannot read: the text keeps the client's font
for _, answer in ipairs({ function() return false end, function() end, function() error("no font") end }) do
    C.broken = answer; local plain = ns.Skin.label(MurgoldWindow, 13, "body"); plain:SetText("lisible"); C.broken = nil
    same(plain.text, "lisible"); same(plain.font, 13, "at the right size"); assert(not tostring(plain.file):find("ttf"), plain.file); plain:Hide()
end
-- Bold in Forever: the same letters again beside them, in their own colour, also when the text was drawn for something else before
do
    local Skin, plain = ns.Skin, ns.Skin.label(MurgoldWindow, 13, "onMain"); Skin.use("forever")
    local function seen(name) Skin.dress(plain, 13, name); return hex(plain.dark) .. " " .. table.concat(plain.shadow, " ") end
    same(seen("strong"), "efe6d6 0.8 0"); same(seen("picked"), "1a0f07 0.8 0"); same(seen("strong"), "efe6d6 0.8 0"); same(seen("body"), "000000 1 -1"); Skin.use(MurgoldDB.theme); plain:Hide()
end
-- The reasons of a session stand under each other: V has no free pixel at its left in the font of Murgold, the others have one
do
    local quest, sales = "Quêtes", "Ventes marchand"; local of, page = ns.Purse.current(), ns.State.page; of.days[date("%Y%m%d", of.start)] = { earned = { quest = 500, merchant = 400 }, spent = {} }; C.press("Sessions"); C.wait(12); ns.Window.draw()
    local function left(name) return C.box(select(3, C.find(name)))[1] end
    same(left(sales) - left(quest), 1); ns.Skin.use("forever"); ns.Window.draw(); same(left(sales) - left(quest), 0, "the font of the game"); ns.Skin.use(MurgoldDB.theme); ns.State.set("page", page); C.wait(1); ns.Window.draw()
end
-- Lines and grounds of the approved pictures
local function painted(tint, w, h) local n = 0; C.each(function(t) if t.kind == "Texture" and t.color and hex(t.color) == tint then local b = C.box(t); if (not w or b[3] == w) and (not h or b[4] == h) then n = n + 1 end end end, MurgoldWindow); return n end
local width = C.box(MurgoldWindow)[3] - 12; same(painted("242c30", width), 1, "the ground of the footer"); same(painted("b08a68", width, 1), 1, "copper above it")
local function shown(b, tint) for _, kid in ipairs(b.kids) do if kid.kind == "Texture" and kid.color and hex(kid.color) == tint and kid.shown ~= false then return true end end return false end
local chosen, other = button("Résumé"), button("Butin"); assert(shown(chosen, "b08a68") and shown(chosen, "1d3a40"), "the open tab is underlined"); assert(not shown(other, "b08a68") and shown(other, "14191b") and shown(other, "465055"), "a plate behind a closed one")
assert(shown(row("Zul'Farrak"), "131719") and not shown(row("Tanaris"), "131719"), "light under the mouse, not on the chosen row")
local flag = ns.Skin.label(MurgoldWindow, 12, "onMap"); same(flag.shadow[1], 1, "readable on a map"); flag:Hide()
local panel = CreateFrame("Frame", nil, MurgoldWindow, "BackdropTemplate"); ns.Modern.panel(panel, "offer"); same(#panel.kids, 0, "the offer is a plain rectangle"); same(panel.backdrop.edgeSize, 1); same(hex(panel.edge), "b08a68"); panel:Hide()
-- Forever: stone over the flat ground
panel = CreateFrame("Frame", nil, MurgoldWindow, "BackdropTemplate"); ns.Forever.panel(panel, "bar"); same(#panel.kids, 1); assert(panel.kids[1].file:find("Rock")); same(panel.kids[1].sub, 1); assert(panel.edge, "the thin line stays"); panel:Hide()
-- The small bar lets a little of the game through, 15 %, and what it tells 10 %, in both; the farm bar does not change, and no line does
do
    local function made(look, kind) local one = CreateFrame("Frame", nil, MurgoldWindow, "BackdropTemplate"); look.panel(one, kind); one:Hide(); return one end
    local function solid(w) return (w.alpha or 1) * (w.tint and w.tint[4] or 1) end
    local small, large = made(ns.Modern, "mini"), made(ns.Modern, "bar"); same(solid(small.kids[1]), .9); same(solid(made(ns.Modern, "tip").kids[1]), .9); same(solid(small.kids[2]), 1); same(solid(large.kids[1]), 1); same(solid(large.kids[2]), 1)
    small, large = made(ns.Forever, "mini"), made(ns.Forever, "bar"); assert(math.abs(1 - (1 - small.ground[4]) * (1 - solid(small.kids[1])) - .9) < 1e-9); local tip = made(ns.Forever, "tip"); assert(math.abs(1 - (1 - tip.ground[4]) * (1 - solid(tip.kids[1])) - .9) < 1e-9); same(small.edge[4] or 1, 1); same(solid(large.kids[1]), 1); same(large.ground[4], .93)
end

-- The result of a farm in both themes: its first line in the picture of the place, over the amounts; in Forever on brown stone
for _, theme in ipairs({ "forever", "modern" }) do
    MurgoldDB.theme = theme; T.load(true); ns = T.ns(); C.wait(5); SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 1), 0, 500); C.wait(3); SlashCmdList.MURGOLD("rec"); C.wait(1)
    local box, stone = C.box(MurgoldResult), nil
    local line, amount = C.box(select(3, C.find(run.place, 1, MurgoldResult))), C.box(select(3, C.find("Or .*", 1, MurgoldResult)))
    assert(line[2] > box[2] + 20 and line[2] + line[4] < box[2] + 64 and amount[2] > box[2] + 64, theme)
    for _, kid in ipairs(MurgoldResult.kids) do
        if kid.kind == "Texture" and tostring(kid.file):find("Rock") then stone = kid end
    end
    same(stone ~= nil, theme == "forever")
    if stone then local ground = C.box(stone); same(ground[3], box[3] - 4); same(ground[4], box[4] - 4); assert(stone.tint[1] > stone.tint[2] and stone.tint[2] > stone.tint[3], "brown") end
end

-- Art that the client no longer has: the farm bar comes with its Stop button, and the farm has its result
MurgoldDB.theme = "forever"; T.load(true); ns = T.ns(); C.wait(5)
local made, info = CreateFrame, C_Texture.GetAtlasInfo
CreateFrame = function(...) local frame = made(...); local texture = frame.CreateTexture; frame.CreateTexture = function(...) local one = texture(...); one.SetHorizTile = function() error("gone") end; return one end return frame end
C_Texture.GetAtlasInfo = function(name) if not name:find("Ribbon") then return info(name) end end
local function farm() C.wait(3); SlashCmdList.MURGOLD("rec"); local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 1), 0, 500); C.wait(3); C.press("Stop"); same(ns.Recorder.current(), nil) end
C.expects = true; farm(); C.wait(1); assert(MurgoldResult:IsShown() and T.has("Voir le farm")); C.expects = nil
CreateFrame, C_Texture.GetAtlasInfo = made, info

-- The menu of Forever has the game's pictures, round, one for each entry; the one of Modern has the icons of the addon
local function entries(theme)
    MurgoldDB.theme = theme; T.load(true); T.ns().open(); local seen, count = {}, 0
    for _, name in ipairs({ "Sessions", "Tous les farms", "Donjons", "Monde ouvert", "Ennemis", "Réglages" }) do
        for _, kid in ipairs(select(3, C.find(name, 1, MurgoldWindow)).parent.kids) do
            local round, glyph = kid.mask, tostring(kid.file):find("Glyphs")
            local art = round and (kid.file or kid.atlas) or glyph and table.concat(kid.coord, " ")
            if art then assert(not seen[art], name); seen[art], count = true, count + 1; same(round ~= nil, theme == "forever", name) end
        end
    end
    same(count, 6, theme)
end
entries("forever"); entries("modern")
-- The button from a dungeon farm to its dungeon has the picture of that page in the menu: the game's in Forever, the icon of the addon in Modern. The bin keeps its icon.
local function drawn(b)
    local art, count = nil, 0
    for _, kid in ipairs(b.kids) do
        if kid.mask then C.box(kid) end -- it has a place
        if kid.shown ~= false and (kid.mask or tostring(kid.file):find("Glyphs")) then art, count = kid.mask and (kid.atlas or kid.file) or table.concat(kid.coord, " "), count + 1 end
    end
    same(count, 1, "one picture"); return art
end
for _, theme in ipairs({ "forever", "modern" }) do
    MurgoldDB.theme = theme; T.load(true); ns = T.ns(); ns.open(); C.press("Tous les farms"); ns.State.set("run", MurgoldDB.runs[2]); local squares = {}
    C.each(function(w) if w.kind == "Button" and w.icon and w.w == 27 then squares[#squares + 1] = w end end, MurgoldWindow); same(#squares, 2)
    table.sort(squares, function(a, b) return C.box(a)[1] < C.box(b)[1] end)
    same(drawn(squares[1]), drawn(select(3, C.find("Donjons", 1, MurgoldWindow)).parent), theme); same(drawn(squares[1]) == "Dungeon", theme == "forever", theme); same(squares[2].icon.shown ~= false, true, "bin")
    squares[1].scripts.OnMouseDown(squares[1]); same(squares[1].kids[2].atlas, theme == "forever" and "common-button-square-gray-down" or nil, "pressed"); squares[1].scripts.OnMouseUp(squares[1])
    C.wait(1); squares[1].scripts.OnClick(squares[1]); same(ns.State.page, "places"); C.escape()
end
-- The tabs of Forever stand on the picture of a place: each has a dark ground, inside its art and below it
MurgoldDB.theme = "forever"; T.load(true); T.ns().open(); C.press("Tous les farms")
-- A closed tab is lower than the open one, and so is its text
do
    local function high(name) local text = select(3, C.find(name)); return C.box(text)[2] - C.box(text.parent)[2] end
    local open, closed = high("Résumé"), high("Butin"); same(closed - open, 3); C.press("Butin"); same(high("Butin"), open); same(high("Résumé"), closed); C.press("Résumé"); same(high("Résumé"), open)
end
-- The bold of the chosen name goes with the choice, and the other one gets its shadow back
C.wait(1); assert(T.picked(select(3, C.find("Par date"))) and not T.picked(select(3, C.find("Par lieu")))); C.press("Par lieu"); assert(T.picked(select(3, C.find("Par lieu"))) and not T.picked(select(3, C.find("Par date")))); C.wait(1); C.press("Par date"); assert(T.picked(select(3, C.find("Par date"))) and not T.picked(select(3, C.find("Par lieu"))))
for _, name in ipairs({ "Résumé", "Butin" }) do
    local b = select(3, C.find(name)).parent; local ground, art; for _, w in ipairs(b.kids) do if w.color and w.sub == -1 then ground = w elseif tostring(w.atlas):find("Options_Tab") then art = art or w end end
    assert(ground.color[4] >= .8 and ground.layer == art.layer, name); local g, t = C.box(ground), C.box(b); assert(g[1] > t[1] and g[1] + g[3] < t[1] + t[3] and g[4] > 15, name)
end
-- The edges of a button in Forever are never wider than the button
MurgoldDB.theme = "forever"; T.load(true); T.ns().open(); C.press("Réglages"); MurgoldDB.theme = nil; T.ns().State.set("ask", true); local cut = 0
C.each(function(w) if w.slice and w.atlas and w.atlas:find("tertiary") then local b = C.box(w); cut = cut + 1; assert(w.slice[1] + w.slice[3] <= b[3] and w.slice[2] + w.slice[4] <= b[4], b[3]) end end, MurgoldWindow); assert(cut >= 2)
-- One that cannot be drawn: its name is there and opens its page
do
    C.expects = true; MurgoldDB.theme = "forever"; T.load(true); ns = T.ns(); local home, told, calls = ns.Forever.entry, #C.reported, 0; ns.Forever.entry = function() calls = calls + 1; error("no art") end; ns.open(); ns.Forever.entry = home; C.expects = nil
    same(calls, 7, "each one is tried"); same(#C.reported, told + 1, "the game is told, once"); C.press("Donjons"); same(ns.State.page, "places"); C.escape()
end

-- The colorblind mode of the game or a filter has its own green, red, purple and gray, in both themes; no other colour changes, and everybody else keeps the old ones
do
    local OLD, NEW = { gain = "1f9e5a", loss = "e66767", who3 = "b07ae8", others = "b9b0a5" }, { gain = "419977", loss = "f24e71", who3 = "c48af2", others = "6f685c" }
    local cvar = {}; C_CVar = { GetCVar = function(name) return cvar[name] end }
    local function hex(key) local c = ns.Skin.color[key]; return ("%02x%02x%02x"):format(math.floor(c[1] * 255 + .5), math.floor(c[2] * 255 + .5), math.floor(c[3] * 255 + .5)) end
    local function are(list, why) for key, one in pairs(list) do same(hex(key), one, why); same(ns.Skin.paint("a", key), "|cff" .. one .. "a|r", why) end end
    for _, theme in ipairs({ "modern", "forever" }) do
        for _, on in ipairs({ { colorblindMode = "1" }, { colorblindSimulator = "2" } }) do
            cvar = on; MurgoldDB.theme = theme; T.load(true); ns = T.ns(); are(NEW, "on since the login"); local rest = {}; for key in pairs(ns.Skin.color) do rest[key] = not OLD[key] and hex(key) or nil end
            cvar = { colorblindMode = "0", colorblindSimulator = "0" }; MurgoldDB.theme = theme == "modern" and "forever" or nil; ns.Skin.follow(); are(OLD, "turned off"); for key, one in pairs(rest) do same(hex(key), one, key) end; same(ns.Skin.theme, theme == "forever" and theme or nil)
            cvar = on; ns.Skin.follow(); are(NEW, "turned on"); for key, one in pairs(rest) do same(hex(key), one, key) end; same(ns.Skin.theme, theme == "forever" and theme or nil)
        end
    end
    C_CVar.GetCVar = function() error("gone") end; ns.Skin.follow(); are(OLD, "not to be read"); C_CVar, MurgoldDB.theme = nil, nil; T.load(true); ns = T.ns(); are(OLD, "a game without the setting")
end

print("ok")

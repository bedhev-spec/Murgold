-- The red mark of what is in progress: where it stands, and its animation, that a drawing never starts again. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, HOUR = T.C, T.same, T.has, T.HOUR
local ns, State

local function session(ago, who, guid) local from = T.start - ago * HOUR; return { rules = 1, guid = guid, who = who, start = from, stop = from + 1800, from = 1000, to = 1500, gold = { 60, 500 }, days = { [tonumber(date("%Y%m%d", from))] = { earned = { loot = 500 }, spent = {} } } } end
-- The marks on the screen: the one of the list, the one of the detail.
local function marks()
    local list, detail
    C.each(function(w)
        if w.kind == "Frame" and w.anim then
            if w.parent.cells then assert(not list, "one row"); list = w else assert(not detail, "one line"); detail = w end
        end
    end, MurgoldWindow)
    return list, detail
end
local function left(text, frame) return C.box(select(3, C.find(text, 1, frame)))[1] end

for _, theme in ipairs({ "forever", "modern" }) do
    MurgoldDB = { v = 1, theme = theme }; T.load(true); ns = T.ns(); State = ns.State
    MurgoldDB.sessions = { session(20, "Jaina", "Player-2") }; for i = 2, 10 do MurgoldDB.sessions[i] = session(30 + i, "Rexxar Mok'Nathal", "Player-1") end
    MurgoldDB.runs = { T.farm(1, "Tanaris", "world", 60, 3600) }; ns.Run.changed(MurgoldDB.runs[1]); C.wait(600); SlashCmdList.MURGOLD("")

    -- A ring and a dot in it, in red, before the name in the list and before the words in the detail
    local list, detail = marks()
    for _, mark in ipairs({ list, detail }) do
        local b, red = C.box(mark), ns.Skin.color.record; same(b[3], 16); same(b[4], 16); same(#mark.kids, 2)
        for _, part in ipairs(mark.kids) do local p = C.box(part); assert(tostring(part.file):find("Glyphs$")); same(part.tint[1], red[1]); same(part.tint[2], red[2]); same(p[1] + p[3] / 2, b[1] + 8); same(p[2] + p[4] / 2, b[2] + 8); same((16 - p[3]) % 2 + (16 - p[4]) % 2, 0, "the same whole room on each side"); same(part.snap, false); same(part.bias, 0) end
        same(mark.anim.looping, "BOUNCE"); local fade = mark.anim.fade; same(fade.kind, "Alpha"); same(fade.from, 1); assert(fade.to >= .2 and fade.to <= .5 and fade.seconds >= .8 and fade.seconds <= 2, "discreet"); assert(not mark.mouse, "the row below takes the click"); same(mark.anim:IsPlaying(), true); same(mark.anim.plays, 1)
    end
    same(left("Maintenant", list.parent) - C.box(list)[1], 23); assert(math.abs(left("En cours", detail.parent) - C.box(detail)[1] - 23) < 1)
    local about = select(3, C.find(".* à maintenant .*", 1, detail.parent)); assert(C.box(about)[1] + C.box(about)[3] < C.box(detail)[1])

    same(list.parent.name.w + 35, 322, "a long name ends where the others do"); same(about.w + 4, C.box(detail)[1] - C.box(about)[1])

    -- Drawn again and again it goes on, and nothing new is made
    local made = C.made; for _ = 1, 5 do C.wait(10) end; same(list.anim.plays, 1); same(detail.anim.plays, 1); same(C.made, made)
    -- Another session in the detail: only the mark of the list is left, and it goes on
    local old = C.plain(ns.Text.when(MurgoldDB.sessions[2].start)); C.press(old); local a, b = marks(); same(a, list); same(b, nil); same(list.anim.plays, 1); same(left(old, MurgoldWindow), left("En cours .*", list.parent), "no room is kept for it")
    -- Back: it plays again. The row of the next page has none
    C.press("Maintenant"); a, b = marks(); same(b, detail); same(detail.anim:IsPlaying(), true); same(detail.anim.plays, 2)
    C.press("›"); same((marks()), nil); C.press("‹"); same((marks()), list); same(list.anim:IsPlaying(), true); same(list.anim.plays, 2)
    C.press("Autres personnages"); a, b = marks(); same(a, nil); same(b, nil); C.press("Ce personnage")
    -- The window closed and opened, the whole interface hidden and shown: it plays, without waiting for a drawing
    C.escape(); same(list.anim:IsPlaying(), false); SlashCmdList.MURGOLD(""); same(list.anim:IsPlaying(), true); same(detail.anim:IsPlaying(), true)
    -- Escape on the large graph: the window shows itself again while it is being hidden. A drawing later both play
    State.grow(); C.escape(); assert(MurgoldWindow:IsShown() and not State.big); C.wait(10); same(list.anim:IsPlaying(), true); same(detail.anim:IsPlaying(), true)
    UIParent:Hide(); UIParent:Show(); assert(not MurgoldWindow:IsShown(), "the game closes it"); SlashCmdList.MURGOLD(""); same(list.anim:IsPlaying(), true); same(detail.anim:IsPlaying(), true)

    -- A farm in progress has the same mark, a finished one none
    C.press("Tous les farms"); a, b = marks(); same(a, nil); same(b, nil); SlashCmdList.MURGOLD("rec"); C.wait(3); ns.State.set("run", (ns.Recorder.current())); a, b = marks(); assert(a and b and a.anim:IsPlaying() and b.anim:IsPlaying())
    -- So has the bar, left of the place; it goes on when the bar was hidden with the whole interface
    local bar, light; for _, one in ipairs(UIParent.kids) do if one ~= MurgoldWindow and one.shown and C.find("Stop", 1, one) then bar = one end end; for _, dot in ipairs(bar.kids) do for _, kid in ipairs(dot.kids or {}) do if kid.anim then assert(not light); light = kid end end end
    local b = C.box(light); same(b[3], 16); assert(b[1] >= C.box(bar)[1] + 4 and b[1] + b[3] + 4 <= left("Tanaris", bar), "clear of the edge and of the place"); same(light.anim.looping, "BOUNCE"); assert(light.anim:IsPlaying() and not light.mouse)
    local before = light.anim.plays; UIParent:Hide(); UIParent:Show(); same(light.anim:IsPlaying(), true); SlashCmdList.MURGOLD(""); light.anim:Stop(); C.wait(1); same(light.anim:IsPlaying(), true); before = light.anim.plays; C.wait(10); same(light.anim.plays, before)
    local plays = a.anim.plays; for _ = 1, 3 do C.wait(10) end; same(a.anim.plays, plays); C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(3); a, b = marks(); same(a, nil); same(b, nil)
end

-- On any canvas: the animation stays on the mark, never on an icon that is drawn in its place
local frame = CreateFrame("Frame", nil, UIParent); frame:SetPoint("TOPLEFT", 10, -10); frame:SetSize(100, 100)
local canvas = ns.Canvas.new(frame); local mark, icon
canvas:draw(function(c) mark = c:record(5, 7) end); local b = C.box(mark); same(b[1], 15); same(b[2], 17)
canvas:draw(function(c) icon = c:glyph("dot", 5, 7, 9, "record") end); assert(icon ~= mark and not icon.anim and not mark:IsShown() and not mark.anim:IsPlaying())
canvas:draw(function(c) same(c:record(20, 7), mark); c:glyph("dot", 5, 7, 9, "record") end); same(mark.anim:IsPlaying(), true); same(mark.anim.plays, 2); same(C.box(mark)[1], 30)
-- Drawn while nobody sees it: it starts when it is seen
frame:Hide(); canvas:draw(function(c) c:record(20, 7) end); same(mark.anim.plays, 2); frame:Show(); same(mark.anim.plays, 3); same(mark.anim:IsPlaying(), true)
-- A client that lets it go on while it is hidden: it is not started again
mark:Hide(); mark.anim:Play(); local plays = mark.anim.plays; mark:Show(); same(mark.anim.plays, plays)

assert(not C.reported[1], C.reported[1])
print("ok")

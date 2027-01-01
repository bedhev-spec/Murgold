-- The scrollbar of the game beside each view that scrolls. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, farm = T.C, T.same, T.farm
local ns

local function load_()
    UIParent.kids, C.frames, C.tickers, C.timers, C.over, C.mouse, UISpecialFrames, MurgoldWindow, C.reported = {}, {}, {}, {}, nil, nil, {}, nil, {}
    GameTooltip:Hide()
    T.load(true); ns = T.ns()
end
local function near(got, want, why) if math.abs(got - want) > .01 then error((why or "") .. ": " .. tostring(got) .. " instead of " .. tostring(want), 2) end end
local function barOf(parent) for _, kid in ipairs(parent.kids) do if kid.template == "MinimalScrollBar" then return kid end end end
-- A view of 300 x 200 at the corner of the screen. The track of its bar: y 19 to 181.
local function make()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
    frame:SetSize(400, 400)
    local view = ns.Controls.scroll(frame, 300, 200)
    view:SetPoint("TOPLEFT", 0, 0)
    return view, barOf(frame), frame
end
local function middle(w) local b = C.box(w); return b[1] + b[3] / 2, b[2] + b[4] / 2 end
local function down(x, y) local top = C.move(x, y); top.scripts.OnMouseDown(top, "LeftButton"); return top end
local function up(top) top.scripts.OnMouseUp(top, "LeftButton") end
local function move(x, y) C.mouse = { x, y }; C.frame() end

-- In both looks: the track of Murgold's is longer, over the whole view, and it has no arrows
for _, theme in ipairs({ false, "forever" }) do
MurgoldDB = { v = 1, theme = theme or nil }
load_()
local view, bar = make()
view:Fit(1000); C.layout()
assert(bar:IsShown()); same(view:GetVerticalScroll(), 0)
local track, thumb = bar.Track, bar.Track.Thumb
local x = middle(track)
local from, long = C.box(track)[2], C.box(track)[4]
same(from, theme and 19 or 0, "the track"); same(long, theme and 162 or 200)
assert(C.box(bar)[1] - C.box(view)[1] >= 300, "beside the view")
same(table.concat(track.insets, " "), "-4 -4 0 0", "a wider zone to click")

-- A click on the track moves one page toward the mouse, not to it
local page = .95 * 200
C.click(x, from + long - 6); near(view:GetVerticalScroll(), page, "a page down"); C.frame(1); near(view:GetVerticalScroll(), page, "released")
C.click(x, from + long - 6); near(view:GetVerticalScroll(), 2 * page, "a second page")
C.click(x, from + 2); near(view:GetVerticalScroll(), page, "a page up")
-- Held, it goes on until the thumb is under the mouse
local held = down(x, from + long - 6); near(view:GetVerticalScroll(), 2 * page); C.frame(.6); near(view:GetVerticalScroll(), 3 * page, "repeated"); up(held); C.frame(.6); near(view:GetVerticalScroll(), 3 * page)
view:Top(); same(view:GetVerticalScroll(), 0)

-- The thumb keeps the point it was taken by
local top = C.box(thumb)[2]
local grabbed = down(x, top + 5); same(grabbed, thumb); move(x, top + 5); same(view:GetVerticalScroll(), 0, "taken: nothing moves")
move(x, top + 25); near(C.box(thumb)[2], top + 20, "the thumb follows"); local at = view:GetVerticalScroll(); near(at, 20 / (long - C.box(thumb)[4]) * 800)
-- A redraw during a drag neither moves the page nor ends the drag
view:Fit(1000); C.layout(); near(view:GetVerticalScroll(), at, "drawn again"); move(x, top + 45); near(C.box(thumb)[2], top + 40, "still dragged")
move(x, 900); near(view:GetVerticalScroll(), 800, "not past the end"); up(grabbed); move(x, 30); near(view:GetVerticalScroll(), 800, "released")

-- The wheel moves 44, the arrows too, where they show
view:Top(); C.wheel(view, -1); near(view:GetVerticalScroll(), 44); C.wheel(view, -1); near(view:GetVerticalScroll(), 88); C.wheel(view, 1); near(view:GetVerticalScroll(), 44)
if theme then
    view:Top(); C.wheel(view, -1); C.wheel(view, -1); C.wheel(view, 1)
    local arrow = down(middle(bar.Forward)); near(view:GetVerticalScroll(), 88); C.frame(.6); near(view:GetVerticalScroll(), 132, "held"); up(arrow); C.frame(.6); near(view:GetVerticalScroll(), 132)
    arrow = down(middle(bar.Back)); up(arrow); near(view:GetVerticalScroll(), 88)
end
-- Content that gets shorter: the page stays inside, at once
for _ = 1, 30 do C.wheel(view, -1) end; near(view:GetVerticalScroll(), 800)
view:Fit(500); near(view:GetVerticalScroll(), 300, "before the client has its new range"); C.layout(); near(view:GetVerticalScroll(), 300); near(C.box(thumb)[2] + C.box(thumb)[4], from + long, "the thumb at the end")
view:Fit(150); same(view:GetVerticalScroll(), 0); assert(not bar:IsShown(), "it all fits: no bar"); C.layout(); assert(not bar:IsShown())
view:Fit(200); assert(not bar:IsShown(), "just as tall")
view:Fit(1000); assert(bar:IsShown(), "shown at once")
-- Top, also when the bar is hidden
view:Fit(150); C.layout(); view:SetVerticalScroll(50); view:Top(); same(view:GetVerticalScroll(), 0)
-- Hidden in the middle of a drag: the drag ends
view:Fit(1000); C.layout(); down(middle(thumb)); assert(bar.scripts.OnUpdate); view:Fit(150); same(bar.scripts.OnUpdate, nil)
same(C.reported[1], nil)

end

-- The look of Murgold: a flat rail and thumb, none of the game's art, no arrows. That of Forever is left as it is
local function art(bar)
    local list = {}
    local function walk(w, seen)
        seen = seen and w.shown and (w.alpha or 1) > 0
        if w.kind == "Texture" and w.atlas and seen then list[#list + 1] = w.atlas end
        for _, kid in ipairs(w.kids) do walk(kid, seen) end
    end
    walk(bar, true)
    return #list
end
local function flat(w) local list = {}; for _, kid in ipairs(w.kids) do if kid.kind == "Texture" and not kid.atlas and kid.color then list[#list + 1] = kid end end return list end
local function tinted(knob, name, why) for i = 1, 3 do same(knob.color[i], ns.Skin.color[name][i], why) end end
MurgoldDB = { v = 1, theme = "forever" }
load_()
view, bar = make(); view:Fit(1000); C.layout()
same(art(bar), 8, "the game's art"); same(#flat(bar.Track), 0); same(#flat(bar.Track.Thumb), 0); assert(bar.Back:IsShown() and bar.Forward:IsShown())
MurgoldDB = { v = 1 }
load_()
view, bar = make(); view:Fit(1000); C.layout()
local track, thumb = bar.Track, bar.Track.Thumb
same(art(bar), 0, "none of the game's art"); assert(not bar.Back:IsShown() and not bar.Forward:IsShown(), "no arrows")
local rail, knob = flat(track)[1], flat(thumb)[1]
for i = 1, 4 do same(C.box(rail)[i], ({ C.box(bar)[1], C.box(view)[2], 8, 200 })[i], "the rail, as high as the view") end; tinted(rail, "line")
same(C.box(knob)[3], 6); same(C.box(knob)[2], C.box(thumb)[2]); same(C.box(knob)[4], C.box(thumb)[4]); near(C.box(knob)[1] + 3, C.box(thumb)[1] + 4, "in the middle")
tinted(knob, "muted", "at rest")
local x, y = middle(thumb)
C.move(x, y); tinted(knob, "text", "under the mouse"); same(art(bar), 0, "the game sets its art again, still unseen"); assert(thumb.Middle.atlas:find("over$"), "the game's own scripts still run")
C.move(x + 100, y); tinted(knob, "muted", "left")
local held = down(x, y); tinted(knob, "text", "taken"); C.move(x + 100, y + 50); tinted(knob, "text", "dragged, the mouse elsewhere"); same(art(bar), 0)
up(held); tinted(knob, "muted", "released outside")
C.move(5, 5); held = down(x, C.box(thumb)[2] + 4); up(held); tinted(knob, "text", "released on it")
-- Released on the 4 px around it, which also take the mouse, it stays bright; further off it does not
for _, one in ipairs({ { 2, true }, { 6, false } }) do
    local off, on = one[1], one[2]
    for _, at in ipairs({ { -off, 4 }, { C.box(thumb)[3] + off, 4 }, { 4, -off }, { 4, C.box(thumb)[4] + off } }) do
        C.move(5, 5); held = down(x, C.box(thumb)[2] + 4); local b = C.box(thumb); C.move(b[1] + at[1], b[2] + at[2]); up(held); tinted(knob, on and "text" or "muted", off .. " px off: " .. at[1] .. " " .. at[2])
    end
end
-- Another button let go during a drag does not end it
C.move(5, 5); held = down(x, C.box(thumb)[2] + 4); C.move(x + 100, y); held.scripts.OnMouseUp(held, "RightButton"); tinted(knob, "text", "still taken"); up(held); tinted(knob, "muted")
-- The game may hide where the mouse is: at rest, without an error
local secret = {}; C.hidden[secret] = true; held = down(x, C.box(thumb)[2] + 4); rawset(thumb, "IsMouseOver", function() return secret end); up(held); tinted(knob, "muted", "hidden"); rawset(thumb, "IsMouseOver", nil); C.hidden[secret] = nil
C.move(x + 100, y); held = down(middle(thumb)); view:Fit(150); assert(not bar:IsShown()); view:Fit(1000); C.layout(); tinted(knob, "muted", "hidden during a drag")
same(C.reported[1], nil)
-- An error in the painting keeps the bar, with the game's look
load_()
ns.Modern.scrollBar = function() error("no paint") end
C.expects = true; view, bar = make(); view:Fit(1000); C.layout(); same(#C.reported, 1); assert(bar:IsShown() and bar.Forward:IsShown()); C.wheel(view, -1); near(view:GetVerticalScroll(), 44); C.expects = nil
MurgoldDB = nil

-- Without the template, or without the script that ties the two: no error at a drawing, and the wheel still works
for _, missing in ipairs({ "noScrollBar", "ScrollUtil" }) do
    load_()
    local kept = ScrollUtil
    if missing == "ScrollUtil" then ScrollUtil = nil else C.noScrollBar = true end
    C.expects = true; local plain, orphan = make(); C.expects = nil
    same(#C.reported, 1, missing .. ": the game is told once")
    for _ = 1, 3 do plain:Fit(1000) end; C.layout(); same(#C.reported, 1, "no error at each drawing")
    assert(not orphan or not orphan:IsShown(), "no bar that does nothing")
    plain.scripts.OnMouseWheel(plain, -1); same(plain:GetVerticalScroll(), 44); plain.scripts.OnMouseWheel(plain, 1); plain.scripts.OnMouseWheel(plain, 1); same(plain:GetVerticalScroll(), 0, "not above the top")
    for _ = 1, 30 do plain.scripts.OnMouseWheel(plain, -1) end; same(plain:GetVerticalScroll(), 800, "not under the end")
    plain:Fit(300); same(plain:GetVerticalScroll(), 100, "shorter"); plain:Top(); same(plain:GetVerticalScroll(), 0)
    ScrollUtil, C.noScrollBar = kept, nil
end

-- In both themes, in the window: the bar inside its card, clear of the text, under the question and the large page
for _, theme in ipairs({ false, "forever" }) do
    MurgoldDB = { v = 1, theme = theme or nil }
    load_()
    local long = farm(1, "Zul'Farrak", "dungeon", 2, 3600, { ev = {}, items = {} })
    for i = 1, 30 do long.items[i] = { link = T.link(100 + i, "Objet " .. i), vendor = 10 }; for _, v in ipairs({ i, 1, i, 1 }) do long.ev[#long.ev + 1] = v end end
    MurgoldDB.runs = { long }; ns.open(); ns.State.farm(long); ns.State.set("tab", "loot"); C.layout()
    local views = {}; C.each(function(w) if w.kind == "ScrollFrame" then views[#views + 1] = w end end, MurgoldWindow)
    same(#views, 1)
    local detail = views[1]
    local one = barOf(detail.parent); assert(one:IsShown(), "a long loot")
    local text, card, track_ = C.box(detail), C.box(detail.parent), C.box(one.Track)
    local border = theme and 5 or 0 -- of the card of Forever
    assert(track_[1] + track_[3] <= card[1] + card[3] - border + .5, "the track inside the card")
    if not theme then same(track_[2], text[2], "the rail from the top of the view"); near(track_[4], text[4], "to its end") end
    for _, arrowOf in ipairs({ one.Back, one.Forward }) do
        local b = C.box(arrowOf)
        assert(b[1] >= text[1] + text[3], "clear of the text")
        assert(b[1] + b[3] <= card[1] + card[3] - border + .5, "inside the card: " .. b[1] + b[3] - card[1] - card[3])
    end
    assert(text[1] - card[1] >= border + 2 or not theme, "the text clear of the border")
    assert(track_[1] + one.Track.insets[1] >= text[1] + text[3], "its zone is not over the text")
    assert(one:GetFrameLevel() > detail:GetFrameLevel() + 2 and one.Forward:GetFrameLevel() < MurgoldWindow:GetFrameLevel() + 20, "over the rows, under the rest")
    ns.State.set("page", "opts"); ns.State.set("optTab", "log"); C.layout() -- the cards of the other tabs all fit
    local cards; C.each(function(w) if w.kind == "ScrollFrame" then cards = w end end, MurgoldWindow)
    local settings = barOf(cards.parent); assert(settings:IsShown())
    local view_, forward = C.box(cards), C.box(settings.Forward)
    assert(forward[1] >= view_[1] + view_[3] and forward[1] + forward[3] <= C.box(MurgoldWindow)[1] + C.box(MurgoldWindow)[3], "beside the cards")
    assert(settings.Forward:GetFrameLevel() < MurgoldWindow:GetFrameLevel() + 60, "under the question")
    same(C.reported[1], nil)
end
print("ok")

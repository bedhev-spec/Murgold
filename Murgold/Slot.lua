-- The place that the small bar, the farm bar and the result share, from its left edge, so one turns into the other without a jump. It cannot be seen; dragging one of them moves it.
local _, ns = ...
local Controls = ns.Controls
local Slot = {}
ns.Slot = Slot

Slot.WIDTH, Slot.HEIGHT = 410, 42 -- never another width, also when a bar has one: the saved places are for this size
local PLACE = { "TOP", "TOP", 0, -14 }
local slot, room, tall
local kept -- in the middle of the screen: { the place it had then, x, y }

local function get()
    if not slot then
        slot = CreateFrame("Frame", nil, UIParent)
        slot:SetSize(Slot.WIDTH, Slot.HEIGHT)
        Controls.movable(slot, "bar", PLACE)
        slot:EnableMouse(false) -- only what stands in it takes the mouse
    end
    return slot
end

-- point: "TOPLEFT", or "LEFT" for a lower one in the middle of its height.
function Slot.hold(frame, point)
    frame:ClearAllPoints()
    frame:SetPoint(point, get(), point, 0, 0)
end
-- A part that is dragged to move it.
function Slot.handle(part) Controls.movable(get(), "bar", nil, part) end
-- For a part that is dragged and clicked: it follows the mouse, so letting go of it may count as a click.
local function still(part, act)
    local dragged
    part:HookScript("OnMouseDown", ns.guard(function(_, button) if button == "LeftButton" then dragged = false end end)) -- another one may come during a drag
    part:HookScript("OnDragStart", ns.guard(function() dragged = true end))
    return function() if not dragged then act() end end
end
-- A part that is no button: a click acts, a drag moves it.
function Slot.click(part, act)
    Slot.handle(part)
    act = still(part, act)
    part:HookScript("OnMouseUp", ns.guard(function(_, button, inside) if button == "LeftButton" and inside ~= false then act() end end)) -- as a button: not when the mouse left it
end
-- The round button at the left: a click acts, a drag moves it.
function Slot.button(parent, act)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(28, 28)
    b:SetPoint("CENTER", parent, "LEFT", 17, 0)
    Slot.handle(b)
    local glow = b:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints(b)
    ns.Skin.fill(glow, "record", .18)
    Controls.click(b, still(b, act))
    return b
end
local looks = {}
-- Who stands here by turns gives how it looks whether it is its turn. Who goes calls next, so that the next one comes in at the same time and not at its own next look.
function Slot.turn(look) looks[#looks + 1] = look end
function Slot.next() for _, look in ipairs(looks) do ns.try(look) end end
-- In the middle of the screen with what hangs below it, for a while: not saved, unless the player drags it or it stays there.
function Slot.center(width, high)
    kept = { MurgoldDB.bar, -width / 2, math.floor(high / 2) }
    get():ClearAllPoints()
    slot:SetPoint("TOPLEFT", UIParent, "CENTER", kept[2], kept[3])
end
-- Back to its own place, or nothing. stay: when the player never chose one, the middle is it from now on. Returns true when it moved.
function Slot.home(stay)
    if not kept then return false end
    local was, x, y = kept[1], kept[2], kept[3]
    kept = nil
    if MurgoldDB.bar ~= was then return false end -- dragged meanwhile: it stays there
    if stay and not was then
        MurgoldDB.bar = { "TOPLEFT", "CENTER", x, y }
        return false
    end
    local at = was or PLACE
    slot:ClearAllPoints()
    slot:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    return true
end
-- How wide what stands in it is: a narrow one may go up to the right edge of the screen. high: of one that is higher than the bar, so that it stops with it at the lower edge.
function Slot.room(width, high)
    if room == width and tall == high then return end
    room, tall = width, high
    get():SetClampRectInsets(0, width - Slot.WIDTH, 0, high and Slot.HEIGHT - high or 0)
end

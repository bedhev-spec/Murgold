-- The place that the small bar, the farm bar and the result share, from its left edge, so one turns into the other without a jump. It cannot be seen; dragging one of them moves it.
local _, ns = ...
local Controls = ns.Controls
local Slot = {}
ns.Slot = Slot

Slot.WIDTH, Slot.HEIGHT = ns.Prompt.WIDTH, 42 -- of the farm bar: the places saved before 1.2 are for this size
local PLACE = { "TOP", "TOP", 0, -14 }
local slot, room
local kept -- in the middle of the screen: { the place it had then }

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
function Slot.handle(part) Controls.movable(get(), "bar", PLACE, part) end
-- In the middle of the screen with what hangs below it, for a while: this place is not saved, unless the player drags it.
function Slot.center(width, high)
    kept = { MurgoldDB.bar }
    get():ClearAllPoints()
    slot:SetPoint("TOPLEFT", UIParent, "CENTER", -width / 2, high / 2)
end
-- Back to its own place, or nothing. Returns true when it moved.
function Slot.home()
    if not kept then return false end
    local was = kept[1]
    kept = nil
    if MurgoldDB.bar ~= was then return false end -- dragged meanwhile: it stays there
    local at = was or PLACE
    slot:ClearAllPoints()
    slot:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    return true
end
-- How wide what stands in it is: a narrow one may go up to the right edge of the screen.
function Slot.room(width)
    if room == width then return end
    room = width
    get():SetClampRectInsets(0, width - Slot.WIDTH, 0, 0)
end

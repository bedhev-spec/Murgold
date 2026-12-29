-- The place that the small bar, the farm bar and the result share, from its left edge, so one turns into the other without a jump. It cannot be seen; dragging one of them moves it.
local _, ns = ...
local Controls = ns.Controls
local Slot = {}
ns.Slot = Slot

Slot.WIDTH, Slot.HEIGHT = ns.Prompt.WIDTH, 42 -- of the farm bar: the places saved before 1.2 are for this size
local PLACE = { "TOP", "TOP", 0, -14 }
local slot, room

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
-- How wide what stands in it is: a narrow one may go up to the right edge of the screen.
function Slot.room(width)
    if room == width then return end
    room = width
    get():SetClampRectInsets(0, width - Slot.WIDTH, 0, 0)
end

-- The wear of the equipment: what the damage taken during a run will cost to repair, and the item closest to breaking. The game gives the cost of each worn item away from a merchant too.
local _, ns = ...
local plain = ns.Read.plain
local Wear = {}
ns.Wear = Wear

local worn = {} -- [slot] = { link, durability, cost }
local rate, rest = 1, .5 -- what is paid of a cost, and the part of a copper not returned yet

local function price(slot)
    local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slot)
    return ok and type(data) == "table" and plain(data.repairCost) or 0
end

-- Copper added by wear since the last call, less the discount of the last repair. A repair or a change of equipment adds nothing.
-- Wear.low, Wear.item: the durability of the most worn item, in percent, and its link. Nil when nothing worn can break.
function Wear.read()
    local rise, low, item = 0, nil, nil
    for slot = 1, 18 do
        local link, now, max = ns.Read.link(GetInventoryItemLink("player", slot)), GetInventoryItemDurability(slot)
        now, max = plain(now), plain(max)
        if now and max and max > 0 then
            local left = math.floor(now * 100 / max)
            if not low or left < low then low, item = left, link end
        end
        local before = worn[slot]
        local same = before and before.link == link
        -- Same durability: nothing to add, and a merchant's discount must not look like a change.
        if link and now and max and not (same and before.now == now) then
            local cost = 0
            if now < max then cost = price(slot) end
            -- Damaged but free: the client has not loaded the item. The next call counts it.
            if cost > 0 or now == max then
                if same and now < before.now then rise = rise + math.max(0, cost - before.cost) end
                worn[slot] = { link = link, now = now, cost = cost }
            end
        end
    end
    Wear.low, Wear.item = low, item
    local whole = math.floor(rest + rise * rate)
    rest = rest + rise * rate - whole
    return whole
end

-- At a merchant who repairs everything for this much. Only a merchant takes off the discount of the reputation; the costs read before do not have it.
-- all: also counts what is damaged in the bags, so the prices of the worn items come first. A discount is a multiple of 5 %: anything else is no answer.
-- opened: the window only opened. The prices may not have the discount yet, so "no discount" waits for the repair.
-- shortcut: a damaged item put on, or a farm started, while the window is open is read with the discount, and can spoil the answer until the next repair. Mark it if a player reports it.
function Wear.paid(all, opened)
    local full, here, count = 0, 0, 0
    for slot = 1, 18 do
        local now, max = GetInventoryItemDurability(slot)
        now, max = plain(now), plain(max)
        if now and max and now < max then
            local before = worn[slot]
            if not before or before.now ~= now or before.link ~= ns.Read.link(GetInventoryItemLink("player", slot)) then return end
            local cost = price(slot)
            if cost == 0 then return end
            full, here, count = full + before.cost, here + cost, count + 1
        end
    end
    local paid = here < full and here or all
    local share = full > 0 and math.floor(paid / full * 20 + .5) / 20 or 0
    -- Each item is rounded: a small bill says nothing.
    if count > full * .02 or share < .5 or share > 1 or opened and share == 1 or math.abs(paid - full * share) > count then return end
    local guid = plain(UnitGUID("player"))
    if guid then rate, MurgoldDB.discount[guid] = share, share end
end

-- Another item in this slot. A twin has the same link, also in the other hand, and its older damage is no wear; what the others still wait for stays.
function Wear.forget(slot)
    local link = ns.Read.link(GetInventoryItemLink("player", slot))
    for at, one in pairs(worn) do if at == slot or one.link == link then worn[at] = nil end end
end

-- Damage from before the run does not count. guid: the character, for its discount.
function Wear.reset(guid)
    local share = MurgoldDB.discount[guid]
    worn, rest = {}, .5
    rate = type(share) == "number" and share >= .5 and share <= 1 and share or 1
    Wear.read()
end

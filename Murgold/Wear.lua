-- The wear of the equipment: what the damage taken during a run will cost to repair, and the item closest to breaking. The game gives the cost of each worn item away from a merchant too.
local _, ns = ...
local plain = ns.Read.plain
local Wear = {}
ns.Wear = Wear

local worn = {} -- [slot] = { link, durability, cost }

-- Copper added by wear since the last call. A repair or a change of equipment adds nothing.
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
            if now < max then
                local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slot)
                cost = ok and type(data) == "table" and plain(data.repairCost) or 0
            end
            -- Damaged but free: the client has not loaded the item. The next call counts it.
            if cost > 0 or now == max then
                if same and now < before.now then rise = rise + math.max(0, cost - before.cost) end
                worn[slot] = { link = link, now = now, cost = cost }
            end
        end
    end
    Wear.low, Wear.item = low, item
    return rise
end

-- Another item in this slot. A twin has the same link, also in the other hand, and its older damage is no wear; what the others still wait for stays.
function Wear.forget(slot)
    local link = ns.Read.link(GetInventoryItemLink("player", slot))
    for at, one in pairs(worn) do if at == slot or one.link == link then worn[at] = nil end end
end

-- Damage from before the run does not count.
function Wear.reset()
    worn = {}
    Wear.read()
end

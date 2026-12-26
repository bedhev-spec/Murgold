-- What the damage taken during a run will cost to repair. The game gives the cost of each worn item away from a merchant too.
local _, ns = ...
local plain = ns.Read.plain
local Wear = {}
ns.Wear = Wear

local worn = {} -- [slot] = { link, durability, cost }

-- Copper added by wear since the last call. A repair or a change of equipment adds nothing.
function Wear.read()
    local rise = 0
    for slot = 1, 18 do
        local link, now, max = ns.Read.link(GetInventoryItemLink("player", slot)), GetInventoryItemDurability(slot)
        now, max = plain(now), plain(max)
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
    return rise
end

-- Damage from before the run does not count.
function Wear.reset()
    worn = {}
    Wear.read()
end

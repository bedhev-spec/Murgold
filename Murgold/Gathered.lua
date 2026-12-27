-- What the player gathered in a farm, apart from what the enemies gave: plants, ore, hides, fish and chests.
local _, ns = ...
local Run, Read = ns.Run, ns.Read
local Gathered = {}
ns.Gathered = Gathered

local function add(part, vendor, ah) part.vendor, part.ah = part.vendor + vendor, part.ah + ah end

-- Two parts, what was gathered and the rest: { vendor, ah, items = { [item] = { count, vendor, ah } } }. The rest also has from = { [source] = { vendor, ah } }.
-- A hide is saved under its beast, like its loot: only the kind of item tells it.
function Gathered.split(run)
    local mine, rest = { vendor = 0, ah = 0, items = {} }, { vendor = 0, ah = 0, items = {}, from = {} }
    for index, part in pairs(Run.totals(run).from) do
        local kind = run.from[index].kind
        for item, count in pairs(part.gave) do
            if count ~= 0 then -- 0: it came out of a container
                local to = (kind == "gather" or kind == "fish" or item > 0 and Read.isHide(run.items[item].link)) and mine or rest
                local vendor, ah = Run.value(run, item, count)
                local one = to.items[item] or { count = 0, vendor = 0, ah = 0 }
                to.items[item], one.count = one, one.count + count
                add(one, vendor, ah)
                add(to, vendor, ah)
                if to == rest then
                    rest.from[index] = rest.from[index] or { vendor = 0, ah = 0 }
                    add(rest.from[index], vendor, ah)
                end
            end
        end
    end
    return mine, rest
end

-- Sell or disenchant? The rules, from what Prices.read kept at Stop. A disenchant is a bet: it never counts in the gold of a farm. No game call here.
local _, ns = ...
local Run, Finds, Chances = ns.Run, ns.Finds, ns.Chances
local Compare = {}
ns.Compare = Compare

local WORTH = 1.2 -- the average must be this much better than a sure sale
local RARE = 1 -- in %: a result below it is left out, or a crystal once in 200 times would decide

local function widen(side, gold) side[1], side[2] = math.min(side[1] or gold, gold), math.max(side[2] or gold, gold) end

-- One item with item.de, amounts for one piece and after the cut: { ah (or nil), vendor, best = "ah", "vendor" or "de", note = why it is not "de": "unknown", "price",
-- "close", "bound", "unsure" (an epic does not always give its crystal on Forever, and nobody knows how often) or nil }. With known chances also mean, all = { lowest, highest }, less and more = the same for the results that bring less than a sale or more,
-- odds = how often it is more, in steps of 5 %, and sure when there is one result only.
function Compare.guess(item, enchanter)
    local g, de = { ah = Run.auction(item), vendor = item.vendor or 0 }, item.de
    local unsure = false
    local sale, sum, chances, wins, count = math.max(g.vendor, g.ah or 0), 0, 0, 0, 0
    local all, less, more = {}, {}, {}
    g.best = sale > g.vendor and "ah" or "vendor"
    for i = 1, #de, 4 do
        local chance, price = de[i], de[i + 3]
        if chance >= RARE then
            if price == 0 then
                g.note = "price"
                return g
            end
            local gold = Run.auction({ ah = de[i + 1] * price })
            unsure = unsure or de[i + 2] == Chances.NEXUS
            sum, chances, count = sum + chance * gold, chances + chance, count + 1
            widen(all, gold)
            widen(gold > sale and more or less, gold)
            if gold > sale then wins = wins + chance end
        end
    end
    if count == 0 then
        g.note = "unknown"
        return g
    end
    g.mean, g.all, g.less, g.more, g.sure = math.floor(sum / chances + .5), all, less, more, count == 1
    g.odds = wins == 0 and 0 or wins == chances and 100 or math.max(5, math.min(95, math.floor(wins / chances * 20 + .5) * 5))
    if g.mean >= sale * WORTH then
        if not enchanter and item.unsellable then g.note = "bound" elseif unsure then g.note = "unsure" else g.best = "de" end
    elseif g.mean > sale then
        g.note = "close"
    end
    return g
end

-- The gear of a farm as Finds.items, each with its guess: what sells at the auction house, then at the vendor, then what may be worth a try. Or nil and why:
-- "open" (not stopped yet), "old" (stopped before this was kept), "noAH", "none" (no gear).
local ORDER = { ah = 1, vendor = 2, de = 3 }
function Compare.items(run)
    local why, list = not run.stop and "open" or run.enchanter == nil and "old" or run.noAH and "noAH", {}
    if why then return nil, why end
    for index, one in ipairs(Finds.items(run)) do
        if one.item and one.item.de then
            one.guess, one.rank = Compare.guess(one.item, run.enchanter), index
            list[#list + 1] = one
        end
    end
    if #list == 0 then return nil, "none" end
    table.sort(list, function(a, b)
        local first, second = ORDER[a.guess.best], ORDER[b.guess.best]
        return first < second or first == second and a.rank < b.rank
    end)
    return list
end

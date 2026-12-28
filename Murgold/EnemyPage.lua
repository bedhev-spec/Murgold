-- The detail of one enemy: what it gave in all farms, where, and which items.
local _, ns = ...
local Blocks, State, Enemies, money, L = ns.Blocks, ns.State, ns.Enemies, ns.Prices.money, ns.L
local EnemyPage = {}
ns.EnemyPage = EnemyPage

function EnemyPage.figures(c, y)
    local of = Enemies.get(State.mob)
    local perCorpse, why = money(of.each or 0), nil
    if not of.each then perCorpse, why = "—", L("Under 10 corpses: too few for an average.") end
    if not of.priced then perCorpse, why = "—", L("The price addon was not loaded: no AH prices.") end
    return Blocks.figures(c, y, {
        { L("Estimated gold (AH)"), of.priced and money(of.gold) or "—", "text", { L("%1 per corpse"), perCorpse, why } },
        { L("Gold at vendor"), money(of.vendor), "text" },
    })
end

function EnemyPage.draw(c)
    local of, y = Enemies.get(State.mob), 0
    local unit, places = of.priced and L("AH") or L("Vendor"), of.places
    if #places > 1 then -- one is in the head
        y = Blocks.title(c, y, L("Where"), unit)
        for _, place in ipairs(places) do y = Blocks.line(c, y, ns.Text.place(place[1]), nil, money(place[2]), places[1][2] > 0 and place[2] / places[1][2] or 0) end
    end
    return Blocks.finds(c, y, L("What it dropped"), unit, Enemies.items(State.mob))
end

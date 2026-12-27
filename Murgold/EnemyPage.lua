-- The detail of one enemy: what it gave in all farms, where, and which items.
local _, ns = ...
local Blocks, State, Enemies, money = ns.Blocks, ns.State, ns.Enemies, ns.Prices.money
local EnemyPage = {}
ns.EnemyPage = EnemyPage

function EnemyPage.figures(c, y)
    local of = Enemies.get(State.mob)
    local perCorpse, why = money(of.each or 0), nil
    if not of.each then perCorpse, why = "—", "Moins de 10 cadavres : trop peu pour une moyenne." end
    if not of.priced then perCorpse, why = "—", "Auctionator n'était pas chargé : pas de prix HV." end
    return Blocks.figures(c, y, {
        { "Or estimé avec HV", of.priced and money(of.ah) or "—", "text", { perCorpse, "par cadavre", why } },
        { "Or via vendeur", money(of.vendor), "text" },
    })
end

function EnemyPage.draw(c)
    local of, y = Enemies.get(State.mob), 0
    local unit, places = of.priced and "HV" or "Vendeur", of.places
    if #places > 1 then -- one is in the head
        y = Blocks.title(c, y, "Où", unit)
        for _, place in ipairs(places) do y = Blocks.line(c, y, place[1], nil, money(place[2]), places[1][2] > 0 and place[2] / places[1][2] or 0) end
    end
    return Blocks.finds(c, y, "Ce qu'il a donné", unit, Enemies.items(State.mob))
end

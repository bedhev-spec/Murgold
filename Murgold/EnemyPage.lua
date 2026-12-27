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
    local unit, places = of.priced and "HV" or "Vendeur", {}
    for index, place in ipairs(of.places) do places[index] = { name = place[1], ah = place[2] } end
    if #places > 1 then y = Blocks.bars(c, y, "Où", unit, places) + 2 end -- one is in the head
    return Blocks.finds(c, y, "Ce qu'il a donné", unit, Enemies.items(State.mob))
end

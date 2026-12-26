-- The detail of one enemy: what it gave in all farms, where, and which items.
local _, ns = ...
local Blocks, State, Enemies, Text, money = ns.Blocks, ns.State, ns.Enemies, ns.Text, ns.Prices.money
local paint = ns.Skin.paint
local EnemyPage = {}
ns.EnemyPage = EnemyPage

function EnemyPage.draw(c)
    local of = Enemies.get(State.mob)
    local perCorpse, why = money(of.each or 0), nil
    if not of.each then perCorpse, why = "—", "Moins de 10 cadavres : trop peu pour une moyenne." end
    if not of.priced then perCorpse, why = "—", "Auctionator n'était pas chargé : pas de prix HV." end
    local y = Blocks.figures(c, {
        { "Or estimé avec HV", of.priced and money(of.ah) or "—", "text", { perCorpse .. " " .. paint("par cadavre", "muted"), why } },
        { "Or via vendeur", money(of.vendor), "text" },
    })
    local unit, places, items = of.priced and "HV" or "Vendeur", {}, {}
    for index, place in ipairs(of.places) do places[index] = { name = place[1], ah = place[2] } end
    for index, one in ipairs(Enemies.items(State.mob)) do
        items[index] = { name = one.item and Text.item(one.item) .. " " .. paint("× " .. one.count, "muted") or paint("Pièces", "title"), ah = one.ah }
    end
    y = Blocks.bars(c, y + 5, "Où", unit, places)
    return Blocks.bars(c, y + 2, "Ce qu'il a donné", unit, items)
end

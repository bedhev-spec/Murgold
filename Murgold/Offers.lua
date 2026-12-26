-- When to offer to stop a dungeon farm. No game call here. The text of the offer is kept in run.offer, so a /reload does not lose it.
local _, ns = ...
local Offers = {}
ns.Offers = Offers

-- Encounter ids of the last boss, by instance id. Others may still live: the order is often free. A dungeon that is not here gets an offer after each boss.
local LAST = {
    [33] = { [2755] = true }, -- Shadowfang Keep, Arugal
    [36] = { [2747] = true }, -- The Deadmines, VanCleef
    [47] = { [2778] = true }, -- Razorfen Kraul, Charlga
    [48] = { [2910] = true }, -- Blackfathom Deeps, Aku'mai
    [70] = { [554] = true }, -- Uldaman, Archaedas
    [109] = { [3584] = true }, -- Sunken Temple, Eranikus
    [129] = { [2785] = true }, -- Razorfen Downs, Amnennar
    [189] = { [2779] = true, [447] = true, [448] = true, [450] = true }, -- Scarlet Monastery, one for each wing
    [209] = { [600] = true }, -- Zul'Farrak, Ukorz
    [389] = { [2735] = true }, -- Ragefire Chasm, Bazzalan
    [2959] = { [3303] = true }, -- City of Dalaran, Shade of the Archmage
    [2994] = { [3409] = true, [3415] = true }, -- Alcaz Prison, Zarla Ober and Blazeroar, or The Questioner
    [3039] = { [3451] = true }, -- Krol'dok Stronghold, Mugg
}

-- instance: the dungeon where the boss died, nil when the game hides it.
function Offers.boss(run, instance, id, name)
    local last = LAST[instance]
    if last and not last[id] then return end
    run.offer = "|cffffd100" .. (name or "Le boss") .. "|r" .. (last and ", le boss final, est mort.\nRamasse ton butin. Plus rien à tuer ? Clique Stop farm."
        or " est mort.\nSi c'était le dernier boss, ramasse ton butin, puis clique Stop farm.")
end

-- After a real login. An offer that still waits already asks, but the one of a boss goes outside a dungeon (out).
local STILL = "Ton farm est toujours en cours.\nLe continuer ou l'arrêter ?"
function Offers.login(run, out) if out or not run.offer then run.offer = STILL end end

local LEFT = "Tu es sorti du donjon.\nArrêter le farm ?"
-- inside: in the dungeon of the farm. out: in no dungeon, so a boss offer goes.
-- Asked once for each time the player leaves. Back inside, this question has no sense any more; another one stays.
function Offers.place(run, inside, out)
    if out and run.offer ~= STILL and run.offer ~= LEFT then run.offer = nil end
    if run.kind ~= "dungeon" or inside ~= (run.away == true) then return end
    run.away = not inside or nil
    if run.away then run.offer = LEFT elseif run.offer == LEFT then run.offer = nil end
end

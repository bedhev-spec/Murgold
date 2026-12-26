-- When to offer to stop a dungeon farm. No game call here. The text of the offer is kept in run.offer, so a /reload does not lose it.
local _, ns = ...
local Offers = {}
ns.Offers = Offers

-- Encounter ids of the last boss, by instance id. A dungeon that is not here gets an offer after each boss.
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
    [2994] = { [3415] = true }, -- Alcaz Prison, The Questioner
    [3039] = { [3451] = true }, -- Krol'dok Stronghold, Mugg
}

function Offers.boss(run, id, name)
    if run.kind ~= "dungeon" then return end
    local last = LAST[run.instance]
    if last and not last[id] then return end
    run.offer = "|cffffd100" .. (name or "Le boss") .. "|r" .. (last and ", le dernier boss, est mort.\nRamasse ton butin, puis clique Stop farm."
        or " est mort.\nSi c'était le dernier boss, ramasse ton butin, puis clique Stop farm.")
end

-- After a real login. An offer that still waits already asks.
function Offers.login(run) run.offer = run.offer or "Ton farm est toujours en cours.\nLe continuer ou l'arrêter ?" end

local LEFT = "Tu es sorti du donjon.\nArrêter le farm ?"
-- Asked once for each time the player leaves. Back inside, this question has no sense any more; another one stays.
function Offers.place(run, inside)
    if run.kind ~= "dungeon" or inside ~= (run.away == true) then return end
    run.away = not inside or nil
    if run.away then run.offer = LEFT elseif run.offer == LEFT then run.offer = nil end
end

-- When to offer to stop a dungeon farm. No game call here. The offer is kept in the run, so a /reload does not lose it:
-- run.offer is "last" (last boss dead), "boss" (a boss is dead, the last one is not known) or "left" (out of the dungeon).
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

function Offers.boss(run, id)
    if run.kind ~= "dungeon" then return end
    local last = LAST[run.instance]
    if not last or last[id] then run.offer = last and "last" or "boss" end
end

-- Asked once for each time the player leaves. Back inside, the question has no sense any more.
function Offers.place(run, inside)
    if run.kind ~= "dungeon" or inside ~= (run.away == true) then return end
    run.away = not inside or nil
    run.offer = run.away and "left" or nil
end

function Offers.text(run)
    if not run.offer then return end
    if run.offer == "left" then return "Tu es sorti du donjon.\nArrêter le farm ?" end
    local boss = run.boss[#run.boss]
    local name = "|cffffd100" .. (boss.name or "Le boss") .. "|r"
    if run.offer == "last" then return name .. ", le dernier boss, est mort.\nRamasse ton butin, puis clique Stop farm." end
    return name .. " est mort.\nSi c'était le dernier boss, ramasse ton butin, puis clique Stop farm."
end

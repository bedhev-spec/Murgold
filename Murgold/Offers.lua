-- The last bosses and the wings of the dungeons, and when to offer to stop a farm there. No game call here. The text of the offer is kept in run.offer, so a /reload does not lose it.
local _, ns = ...
local Offers = {}
ns.Offers = Offers

-- Encounter ids of the last boss, by instance id, one for each part of a dungeon that has several. Others may still live: the order is often free. A dungeon that is not here gets an offer after each boss.
-- Ids: the client's own tables Map and DungeonEncounter, build 1.60.1.71619. The same boss can have other ids there, of other versions of the game: a wrong one here gives no offer at all.
local LAST = {
    [33] = { [2755] = true }, -- Shadowfang Keep, Arugal
    [34] = { [2760] = true }, -- The Stockade, Bazil Thredd
    [36] = { [2747] = true }, -- The Deadmines, VanCleef
    [43] = { [592] = true }, -- Wailing Caverns, Mutanus
    [47] = { [2778] = true }, -- Razorfen Kraul, Charlga
    [48] = { [2910] = true }, -- Blackfathom Deeps, Aku'mai
    [70] = { [554] = true }, -- Uldaman, Archaedas
    [90] = { [2772] = true }, -- Gnomeregan, Thermaplugg
    [109] = { [3584] = true }, -- Sunken Temple, Eranikus
    [129] = { [2785] = true }, -- Razorfen Downs, Amnennar
    [189] = { [2779] = true, [447] = true, [448] = true, [450] = true }, -- Scarlet Monastery, one for each wing
    [209] = { [600] = true }, -- Zul'Farrak, Ukorz
    [229] = { [275] = true, [3069] = true }, -- Blackrock Spire, Wyrmthalak below and Drakkisath above
    [230] = { [2790] = true }, -- Blackrock Depths, Emperor Thaurissan
    [289] = { [2801] = true }, -- Scholomance, Gandling
    [329] = { [478] = true, [484] = true }, -- Stratholme, Balnazzar on the living side and Baron Rivendare on the undead one
    [349] = { [429] = true }, -- Maraudon, Princess Theradras
    [389] = { [2735] = true }, -- Ragefire Chasm, Bazzalan
    [429] = { [346] = true, [361] = true, [368] = true }, -- Dire Maul, Alzzin in the east, Tortheldrin in the west, King Gordok in the north
    [2959] = { [3303] = true }, -- City of Dalaran, Shade of the Archmage
    [2970] = { [3479] = true }, -- The Drowned City, Min'loth
    [2974] = { [3334] = true }, -- Blackmaw Hold, Varrox Bleakhoof
    [2994] = { [3409] = true }, -- Alcaz Prison, Zarla Ober and Blazeroar. The Questioner may die before or after
    [2998] = { [3482] = true }, -- Excavation Site: Wetlands, Relic Guardian
    [2999] = { [3354] = true }, -- Ruins of Lordaeron, Rath'mael
    [3001] = { [3502] = true }, -- The Shaper's Terrace, Nanaya
    [3039] = { [3451] = true }, -- Krol'dok Stronghold, Mugg
    [3065] = { [3496] = true }, -- The Hall of Thanes, Durgen Dirgehammer
}

-- Dungeons whose wings share one name: the last boss tells the wing.
local WINGS = { [189] = true }

-- The wing of a farm: the id of its last boss and its name (nil when the game hid it). false when there is none or several, nil when the dungeon has no wings.
function Offers.wing(run)
    if not WINGS[run.instance] then return end
    local id, name = false, nil
    for _, boss in ipairs(run.boss) do
        if LAST[run.instance][boss.id] then
            if id and id ~= boss.id then return false end
            id, name = boss.id, name or boss.name
        end
    end
    return id, name
end

-- The offers are saved in French, whatever the language: Offers.text shows them.
local BOSS, FINAL, MAYBE = "Le boss", ", le boss final, est mort.\nRamasse ton butin. Plus rien à tuer ? Clique Stop farm.", " est mort.\nSi c'était le dernier boss, ramasse ton butin, puis clique Stop farm."
local STILL, LEFT = "Ton farm est toujours en cours.\nLe continuer ou l'arrêter ?", -- STILL: of a paused farm, after a login or back in its dungeon. The words of 1.3, that knows it by them
    "Tu es sorti du donjon.\nArrêter le farm ?"
local AWAY, ENTER = "Ce farm est celui d'un autre endroit.\nL'arrêter, ou le garder en pause ?", "Un farm est en pause.\nL'arrêter et enregistrer ce donjon ?" -- of a paused farm
local GOING = "Un farm est en cours.\nL'arrêter et enregistrer ce donjon ?"

function Offers.text(offer, place)
    local L = ns.L
    if offer == AWAY then return L("This farm only goes on here.\nStop it, or keep it paused until you are back?") end
    if offer == ENTER then return L("Your farm in %1 is paused.\nStop it and record this dungeon?", ns.Text.place(place)) end
    if offer == GOING then return L("Your farm in %1 is still in progress.\nStop it and record this dungeon?", ns.Text.place(place)) end
    if offer == STILL then return L("Your previous farm is still paused.\nKeep it or stop it?") end
    if offer == LEFT then return L("You left the dungeon.\nStop the farm, or pause it?") end
    local name, rest = offer:match("^|cffffd100(.-)|r(.*)$")
    name = "|cffffd100" .. (name == BOSS and L("The boss") or name or "") .. "|r"
    if rest == FINAL then return L("%1, the final boss, is dead.\nTake your loot. Nothing left to kill? Click Stop farm.", name) end
    if rest == MAYBE then return L("%1 is dead.\nIf it was the last boss, take your loot, then click Stop farm.", name) end
    return offer -- of an older version
end

-- The player wants to end a pause where the farm cannot go on.
function Offers.elsewhere(run, dungeon) run.offer = dungeon and ENTER or AWAY end
-- What a button does with the offer: "pause" the farm, "resume" it, or "record" the dungeon. nil: stop, or leave the farm as it is.
function Offers.choice(offer) return offer == LEFT and "pause" or offer == STILL and "resume" or (offer == ENTER or offer == GOING) and "record" or nil end

-- Dungeons where the player can go on from one last boss to the next, unlike the wings above, that have a door each.
local SIDES = { [229] = true, [329] = true, [429] = true }

-- Is no last boss left in the dungeon of the farm? False for a farm of the open world, and when the game hid which dungeon it is.
function Offers.whole(run)
    if not SIDES[run.instance or 0] then return run.instance ~= nil end
    local dead = {}
    for _, boss in ipairs(run.boss) do dead[boss.id or 0] = true end
    for id in pairs(LAST[run.instance]) do if not dead[id] then return false end end
    return true
end

-- The name of the final boss in its offer, nil for another offer.
function Offers.final(offer)
    local name, rest = (offer or ""):match("^|cffffd100(.-)|r(.*)$")
    return rest == FINAL and name or nil
end

-- instance: the dungeon where the boss died, nil when the game hides it. Does it ask, and is the boss a final one?
function Offers.boss(run, instance, id, name)
    local last = LAST[instance]
    if last and not last[id] then return end
    run.offer = "|cffffd100" .. (name or BOSS) .. "|r" .. (last and FINAL or MAYBE)
    return true, last ~= nil
end

-- After a real login, in place of what was asked before it.
function Offers.login(run) run.offer = STILL end

-- The player arrives somewhere: what this place asks takes the place of what the last one asked. Only the question of a login is not about a place.
-- Back in its dungeon a paused farm asks too: nothing of the visit counts until it goes on, and no other farm starts by itself.
-- home: the farm belongs here. ask: it can be told to record this dungeon.
function Offers.arrive(run, home, ask)
    local offer
    if home then
        if run.paused and run.kind == "dungeon" then offer = STILL end
    elseif ask then offer = run.paused and ENTER or GOING
    elseif run.kind == "dungeon" and not run.paused then offer = LEFT end
    if offer or run.offer ~= STILL then run.offer = offer end
end

-- Stops a farm by itself once the final boss is looted, when the player chose it in the settings (MurgoldDB.autoStop).
-- It only does what the offer of that boss asks: without that offer, as after "Continue", nothing ends.
local _, ns = ...
local Read, Offers, Loot = ns.Read, ns.Offers, ns.Loot
local plain = Read.plain
local Ending = {}
ns.Ending = Ending

local WAIT = 5 -- seconds without a loot window: the loot lines come after it, and there may be other corpses to open

local boss -- the encounter id of the last final boss
local units = {} -- the ids of its creatures, when the game tells them

-- A final boss just died.
function Ending.wait(id)
    boss, units = id, {}
    Loot.forget()
end

-- From ENCOUNTER_END, that may come before or after BOSS_KILL. Never seen in the client yet, so nothing depends on it.
function Ending.units(id, list)
    list = plain(list)
    if plain(id) ~= boss or type(list) ~= "table" then return end
    for _, unit in ipairs(list) do
        local npc = plain(unit) and plain(unit.creatureID)
        if npc then units[npc] = true end
    end
end

-- Is the farm over? The name also finds the boss after a /reload, or when the game hides its creatures.
function Ending.due(run)
    local name = MurgoldDB.autoStop and Offers.final(run.offer)
    if not name or plain(InCombatLockdown()) ~= false then return false end
    for guid, npc in pairs(Loot.opened()) do
        if (units[npc] or Read.npcName(npc) == name) and Loot.over(guid, WAIT) then return true end
    end
    return false
end

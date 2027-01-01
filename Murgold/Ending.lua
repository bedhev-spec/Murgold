-- Alone, stops a farm by itself once the final boss is looted, when the player chose it in the settings (MurgoldDB.autoStop).
-- It needs the offer of that boss, that the bar does not show then (Ending.asked): without it, as after a pause or outside, nothing ends.
local _, ns = ...
local Read, Run, Offers, Loot = ns.Read, ns.Run, ns.Offers, ns.Loot
local plain = Read.plain
local Ending = {}
ns.Ending = Ending

local WAIT = 4 -- seconds without a loot window, and out of a fight: the loot lines come after it, and there may be other corpses to open

local boss -- the encounter id of the last final boss
local units = {} -- the ids of its creatures, when the game tells them
local calm = 0 -- when the last fight ended
local events = CreateFrame("Frame")
events:SetScript("OnEvent", ns.guard(function() calm = GetTime() end))

-- A final boss just died.
function Ending.wait(id)
    boss, units = id, {}
    Loot.forget()
    if MurgoldDB.autoStop then events:RegisterEvent("PLAYER_REGEN_ENABLED") end -- also sees a fight between two looks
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

-- The offer of the final boss, when the farm waits for its loot and nobody has to be asked. Not a farm of the open world: nothing asks it on the way out.
-- Nor after one side of a dungeon that has several: only the player knows whether he goes on to the next. Nor in the dungeon of another farm (run.at).
local function waits(run) return MurgoldDB.autoStop and Read.alone() and run.at == Run.here(run.kind, run.place) and Offers.whole(run) and Offers.final(run.offer) end
-- The question that the player sees, nil without one. What is missed here is asked on the way out of the dungeon.
function Ending.asked(run) if not waits(run) then return run.offer end end

-- Is the farm over? The name also finds the boss after a /reload, or when the game hides its creatures.
function Ending.due(run)
    local name = waits(run)
    if not name then return false end
    events:RegisterEvent("PLAYER_REGEN_ENABLED") -- after a /reload no boss dies again
    if plain(InCombatLockdown()) ~= false then calm = GetTime() end
    if GetTime() - calm < WAIT then return false end
    for guid, npc in pairs(Loot.opened()) do
        if (units[npc] or Read.npcName(npc) == name) and Loot.over(guid, WAIT) then return true end
    end
    return false
end

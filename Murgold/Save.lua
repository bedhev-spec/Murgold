-- MurgoldDB: made at the first login, completed when a version adds a part.
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, name)
    if name ~= "Murgold" then return end
    if type(MurgoldDB) ~= "table" then MurgoldDB = { v = 1 } end
    for _, part in ipairs({ "npc", "rare", "active", "runs", "open", "sessions", "sales" }) do
        if type(MurgoldDB[part]) ~= "table" then MurgoldDB[part] = {} end
    end
end)

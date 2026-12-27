-- MurgoldDB: made at the first login, completed when a version adds a part.
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, name)
    if name ~= "Murgold" then return end
    MurgoldDB = MurgoldDB or { v = 1 }
    for _, part in ipairs({ "npc", "rare", "active", "runs", "open", "sessions", "sales" }) do MurgoldDB[part] = MurgoldDB[part] or {} end
end)

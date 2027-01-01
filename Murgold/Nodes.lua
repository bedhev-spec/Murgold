-- A medallion over the plant or the ore that the game's interact key would pick: the only one the game tells about. Off until it is chosen.
-- Nothing here touches a farm. The player's settings are never written: only temporary values go over them.
local _, ns = ...
local Read, Skin = ns.Read, ns.Skin
local plain = Read.plain
local Nodes = {}
ns.Nodes = Nodes

local SETTLE = 2 -- seconds: the game clears the temporary values of these settings itself at login and when it leaves the gamepad, and other addons put theirs back after a cast or a fight
local SIZE, ICON = 46, 30
local ART = 64 -- the texture is wider than the disc, whose middle is 4 above its own
-- The least each setting must be: always, 15 yards, all around, with an icon on objects. The game shows a nameplate over an object only for that icon.
local WANTED = { SoftTargetInteract = 3, SoftTargetInteractRange = 15, SoftTargetInteractArc = 2, SoftTargetIconGameObject = 1, SoftTargetIconInteract = 1 }
local set = {} -- the settings that have a temporary value from here
local medal, unit -- unit: the nameplate it is on

local events, look = CreateFrame("Frame"), CreateFrame("Frame")

-- Blackthornes_Farmer changes the same settings for its sparkles (on unless told not to), its beams and its fishing key, and keeps what it finds in them as the values of the player.
function Nodes.rival()
    local saved = BlackthornesFarmer and BlackthornesFarmerDB
    return type(saved) == "table" and (saved.nodeSparkle ~= false or saved.lootBeacon == true or saved.oneKeyFishing == true)
end

-- With a gamepad the game sets them itself.
local function wanted() return MurgoldDB.nodes == true and not Read.gamepad() and not Nodes.rival() end

local function hide()
    unit = nil
    if medal then medal:Hide() end
end

local function build()
    medal = CreateFrame("Frame", nil, UIParent)
    medal:SetSize(SIZE, SIZE)
    local disc = medal:CreateTexture(nil, "BACKGROUND")
    disc:SetTexture("Interface\\AddOns\\Murgold\\Media\\Medal")
    disc:SetVertexColor(unpack(Skin.color.medal))
    disc:SetSize(ART, ART)
    disc:SetPoint("CENTER", 0, -4)
    medal.icon = medal:CreateTexture(nil, "ARTWORK")
    medal.icon:SetSize(ICON, ICON)
    medal.icon:SetPoint("CENTER")
    medal:Hide() -- until it has its icon and its place
end

-- The game's icon for the object, or false when it is no plant or ore. Its grey one means "too far": the coloured one is easier to see.
local function dress(icon)
    icon:SetTexture(nil)
    icon:SetTexCoord(0, 1, 0, 1) -- the one of the last atlas would stay
    SetUnitCursorTexture(icon, "softinteract")
    local file = plain(icon:GetTextureFilePath()) or ""
    local kind = file:find("GatherHerbs", 1, true) and "GatherHerbs" or file:find("Mine", 1, true) and "Mine"
    local atlas = kind and "Crosshair_" .. kind .. "_64"
    if atlas and C_Texture.GetAtlasInfo(atlas) then icon:SetAtlas(atlas) end
    return kind ~= nil
end

local function picked(token) return plain(UnitIsUnit(token, "softinteract")) == true end

local function show(plate, token)
    if not medal then build() end
    if not dress(medal.icon) then return hide() end
    unit = token
    medal:SetParent(plate)
    medal:SetFrameStrata("LOW") -- over the nameplates, under the windows
    -- Its only point: over the small icon of the game, or where Platynator puts it.
    local small = plate.UnitFrame and plate.UnitFrame.SoftTargetFrame
    if small and small:IsVisible() then medal:SetPoint("CENTER", small, "CENTER") else medal:SetPoint("CENTER", plate, "CENTER", 0, 46) end
    medal:Show()
end

look:SetScript("OnEvent", ns.guard(function(_, event, token)
    if not wanted() then return Nodes.sync() end -- Blackthornes_Farmer was just told to show its own
    if event == "NAME_PLATE_UNIT_REMOVED" then
        if token == unit then hide() end
        return
    end
    if event == "NAME_PLATE_UNIT_ADDED" then
        if not picked(token) then return end
    else
        hide()
    end
    if plain(UnitIsGameObject("softinteract")) ~= true then return end
    if event == "NAME_PLATE_UNIT_ADDED" then
        local plate = C_NamePlate.GetNamePlateForUnit(token)
        return plate and show(plate, token)
    end
    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        local own = plate.GetUnit and plain(plate:GetUnit())
        if own and picked(own) then return show(plate, own) end
    end
end))

local function release()
    for name in pairs(set) do C_CVar.RemoveTempCVar(name) end
    set = {}
end

-- At the start of a channel: BetterFishing writes its own values in these settings for the time of a cast, before or after this.
local function giveWay()
    if InCombatLockdown() then return end
    for name in pairs(set) do
        if tonumber((plain(C_CVar.GetCVar(name)))) ~= WANTED[name] then return end -- its values took the place of the ones from here
    end
    release()
end

-- To call when the choice changes. The settings wait for the end of a fight; the picture does not.
function Nodes.sync()
    local on = wanted()
    for _, name in ipairs({ "PLAYER_SOFT_INTERACT_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED" }) do
        if on then look:RegisterEvent(name) else look:UnregisterEvent(name) end
    end
    if not on then hide() end
    if InCombatLockdown() then return events:RegisterEvent("PLAYER_REGEN_ENABLED") end
    events:UnregisterEvent("PLAYER_REGEN_ENABLED")
    if not on then return release() end
    if plain(UnitChannelInfo("player")) then return end -- the end of the channel calls this again
    for name, least in pairs(WANTED) do
        local now = tonumber((plain(C_CVar.GetCVar(name))))
        if now and now < least then
            C_CVar.SetTempCVar(name, tostring(least))
            set[name] = true
        elseif now and now > least then
            set[name] = nil -- raised by the player or another addon since: no longer the one from here
        end
    end
end

for _, name in ipairs({ "PLAYER_ENTERING_WORLD", "VARIABLES_LOADED", "INPUT_DEVICE_INTERFACE_TRANSITION", "PLAYER_LOGOUT" }) do events:RegisterEvent(name) end
-- From the start, to hear of a cast before Blackthornes_Farmer, which reads the settings then and listens from the login on. The order is assumed: the game does not document it.
for _, name in ipairs({ "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP" }) do events:RegisterUnitEvent(name, "player") end
events:SetScript("OnEvent", ns.guard(function(_, event, login, reload)
    if event == "PLAYER_LOGOUT" then
        release()
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
        giveWay()
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        if MurgoldDB.nodes then C_Timer.After(SETTLE, ns.guard(Nodes.sync)) end
    elseif event == "PLAYER_REGEN_ENABLED" then
        C_Timer.After(SETTLE, ns.guard(Nodes.sync))
    elseif event == "INPUT_DEVICE_INTERFACE_TRANSITION" then
        set = {} -- the game replaced or cleared them
        C_Timer.After(SETTLE, ns.guard(Nodes.sync))
    elseif MurgoldDB and MurgoldDB.nodes and (event == "VARIABLES_LOADED" or login or reload) then -- not at each loading screen: a setting the player changed since stays
        C_Timer.After(SETTLE, ns.guard(Nodes.sync))
    end
end))

-- Safe reads of the client. A secret value becomes nil. Text patterns come from the client's own sentences.
local _, ns = ...
local Read = {}
ns.Read = Read

function Read.plain(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end
local plain = Read.plain
ns.Locale.use(plain(GetLocale()))

-- The parts of a client sentence around its %s and %d, as a Lua pattern.
local function pattern(sentence)
    sentence = sentence:gsub("%%%d%$", "%%"):gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0")
    return "^" .. sentence:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)") .. "$"
end
local function match(text, name)
    local sentence = _G[name]
    if type(sentence) == "string" then return text:match(pattern(sentence)) end
end

-- A link holds the player's level: without this, the same item is another one after a level-up.
local TO_LEVEL = "(item:" .. ("[^:]*:"):rep(8) .. ")%d*"
function Read.link(link)
    link = plain(link)
    return link and (link:gsub(TO_LEVEL, "%1"))
end

-- Item link and quantity of the player's own loot line. Quest rewards, crafts and purchases use other sentences.
function Read.lootLine(text)
    text = plain(text)
    if type(text) ~= "string" then return end
    local link, count = match(text, "LOOT_ITEM_SELF_MULTIPLE")
    if not link then link, count = match(text, "LOOT_ITEM_SELF"), 1 end
    if link and link:find("|Hitem:%d") then return Read.link(link), tonumber(count) end
end

-- "12 Or 3 Argent" in copper, or nil.
function Read.coins(text)
    text = plain(text)
    if type(text) ~= "string" then return end
    local total
    for name, worth in pairs({ GOLD_AMOUNT = 10000, SILVER_AMOUNT = 100, COPPER_AMOUNT = 1 }) do
        local word = type(_G[name]) == "string" and _G[name]:match("^%%d(.+)$")
        local at = word and text:find("%d+" .. word:gsub("%p", "%%%0"))
        if at then total = (total or 0) + tonumber(text:match("%d+", at)) * worth end
    end
    return total
end

-- Copper in the player's own loot money line. Second value: the line may be one, but its text is not readable.
-- Third: it is the player's share of a group's coin.
function Read.moneyLine(text)
    if plain(text) == nil then return nil, true end
    for _, name in ipairs({ "YOU_LOOT_MONEY_GUILD", "YOU_LOOT_MONEY", "LOOT_MONEY_SPLIT_GUILD", "LOOT_MONEY_SPLIT" }) do
        local coins = match(text, name)
        if coins then
            local copper = Read.coins(coins)
            return copper, copper == nil, name:find("SPLIT") ~= nil
        end
    end
end

-- The item in the subject of an auction house mail that brings the gold of a sale.
function Read.soldItem(subject)
    subject = plain(subject)
    return type(subject) == "string" and match(subject, "AUCTION_SOLD_MAIL_SUBJECT") or nil
end

-- What a line of the game says about the copies of dungeons: "reset", or "full" when it refuses one more for now.
-- "Players are still inside" is a reset too: who is outside gets a new copy.
function Read.copyLine(text)
    text = plain(text)
    if type(text) ~= "string" then return end
    if match(text, "INSTANCE_RESET_SUCCESS") or match(text, "INSTANCE_RESET_FAILED") then return "reset" end
    return match(text, "TRANSFER_ABORT_TOO_MANY_INSTANCES") and "full" or nil
end

-- Of a creature in a dungeon: the instance id, and which copy of it. nil for anything else, or when the game hides it.
function Read.copy(guid)
    local kind, server, instance, copy = (plain(guid) or ""):match("^(%a+)%-%d+%-(%d+)%-(%d+)%-(%d+)%-")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(instance), server .. ":" .. copy end
end

-- "creature" and its id, or another kind of loot source: "gather", "bag", "other".
function Read.source(guid)
    guid = plain(guid)
    if type(guid) ~= "string" then return "other" end
    local kind = guid:match("^%a+")
    if kind == "Creature" or kind == "Vehicle" then
        local id = tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
        if id then return "creature", id end
    end
    return kind == "GameObject" and "gather" or kind == "Item" and "bag" or "other"
end

function Read.itemID(link) return tonumber(link:match("item:(%d+)")) end

-- The picture of an item; the game's question mark when it has none.
function Read.icon(link)
    local ok, file = pcall(C_Item.GetItemIconByID, Read.itemID(link))
    return ok and plain(file) or 134400
end

-- Name and picture of a spell. The name is never empty, and the picture is the game's question mark when it has none.
function Read.spell(id)
    local ok, name, icon = pcall(function()
        local info = C_Spell.GetSpellInfo(id)
        return plain(info.name), plain(info.iconID)
    end)
    return ok and type(name) == "string" and name ~= "" and name or ns.L("Spell #%1", id), ok and icon or 134400
end

-- The colour of its quality, "1eff00". A link names the quality, "|cnIQ2:", or holds the colour itself, "|cff1eff00".
function Read.tint(link)
    local quality = ITEM_QUALITY_COLORS[tonumber(link:match("^|cnIQ(%d+):"))]
    local hex = (quality and quality.hex or link):lower():match("^|cff(%x%x%x%x%x%x)") or "ffffff"
    return hex == "0070dd" and "4aa0ff" or hex -- the game's blue is hard to read on the grounds of the window
end

-- Gray or white. By the quality that a link names, as the player can change the colours of the game; else by the colour it holds.
function Read.common(link)
    if type(link) ~= "string" then return false end -- a damaged save
    local quality = tonumber(link:match("^|cnIQ(%d+):"))
    if quality then return quality < 2 end
    local hex = Read.tint(link)
    return hex == "ffffff" or hex == "9d9d9d"
end

-- Leather and hides: the trade goods (7) of that kind (6).
function Read.isHide(link)
    local ok, _, _, _, _, _, class, sub = pcall(C_Item.GetItemInfoInstant, link)
    return ok and class == 7 and sub == 6
end

Read.learned = 0 -- raised at every new name or rare: what is kept of finished farms may be without it
local AGAIN = 5 -- seconds: the first answer may be empty, while the client asks the server
local asked = {} -- [creature id] = when the game was last asked for its name

-- Name of a creature: learned before, then the game, DungeonJournal and Blackthornes. guid may be nil.
-- The game hides the name of a corpse in a dungeon, but tells it for a made-up creature of the same id.
function Read.npcName(id, guid)
    local name = MurgoldDB.npc[id]
    if name then return name end
    if guid and plain(UnitGUID("target")) == guid then name = plain(UnitName("target")) end
    if not name and C_TooltipInfo and GetTime() >= (asked[id] or 0) then
        asked[id] = GetTime() + AGAIN
        local ok, text = pcall(function() return plain(C_TooltipInfo.GetHyperlink(("unit:Creature-0-0-0-0-%d-0000000000"):format(id)).lines[1].leftText) end)
        name = ok and text
    end
    if type(name) == "string" and name ~= "" and name ~= UNKNOWNOBJECT and name ~= RETRIEVING_DATA then
        MurgoldDB.npc[id] = name
        Read.learned = Read.learned + 1
        return name
    end
    local journal, farmer = ForeverDungeonJournalDB, BlackthornesFarmer
    return type(journal) == "table" and type(journal.runLogNames) == "table" and journal.runLogNames[id]
        or type(farmer) == "table" and type(farmer.FOREVER_NPC_NAMES) == "table" and farmer.FOREVER_NPC_NAMES[id]
        or type(farmer) == "table" and type(farmer.NPC_NAMES) == "table" and farmer.NPC_NAMES[id]
        or ns.L("Creature #%1", id)
end

-- Is this creature a rare one? The game only tells it for a target, or what is under the mouse. Learned for good, as { [id] = true }.
function Read.learnRare(id, guid)
    for _, unit in ipairs({ "target", "mouseover" }) do
        local kind = plain(UnitGUID(unit)) == guid and plain(UnitClassification(unit))
        if (kind == "rare" or kind == "rareelite") and not MurgoldDB.rare[id] then MurgoldDB.rare[id], Read.learned = true, Read.learned + 1 end
    end
end

Read.UNNAMED = "Donjon" -- a dungeon whose name the game hides
-- In an instance, also a battleground? nil when the game refuses or hides the answer.
function Read.inside()
    local told, inside = pcall(IsInInstance)
    if told then return plain(inside) end
end
-- In a dungeon? The same.
function Read.dungeon()
    local inside = Read.inside()
    if inside == false then return false end
    local told, _, kind = pcall(GetInstanceInfo)
    kind = told and plain(kind)
    if not kind then return nil end
    if kind ~= "party" and kind ~= "raid" then return false end
    return inside
end

-- "dungeon" or "world", name, instance id. A place without a name is saved in French, in every language: Text.place shows it.
function Read.place()
    if Read.dungeon() then
        local name, _, _, _, _, _, _, id = GetInstanceInfo()
        return "dungeon", plain(name) or Read.UNNAMED, plain(id)
    end
    return "world", plain(GetRealZoneText()) or "Monde ouvert"
end

-- Does the character have Enchanting? By its spell Disenchant.
function Read.enchanter()
    local ok, known = pcall(function() return plain(C_SpellBook.IsSpellKnown(13262)) end)
    return ok and known == true
end

-- In no group. A number that the game hides is not "alone".
function Read.alone() return plain(GetNumGroupMembers()) == 0 end

-- Did the player turn on the colorblind mode of the game, or one of its filters?
function Read.colorblind()
    local ok, mode, filter = pcall(function() return plain(C_CVar.GetCVar("colorblindMode")), plain(C_CVar.GetCVar("colorblindSimulator")) end)
    return ok and ((tonumber(mode) or 0) > 0 or (tonumber(filter) or 0) > 0)
end

function Read.gamepad()
    local pad = Enum.InputDeviceInterfaceType and Enum.InputDeviceInterfaceType.Gamepad
    return pad and C_InputInterfaceStyle and plain(C_InputInterfaceStyle.GetCurrentStyle()) == pad
end

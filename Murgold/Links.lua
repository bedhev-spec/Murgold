-- The link of each item by its name, from the bags when the auction house opens: a sale only has a name.
local _, ns = ...
local Read = ns.Read
local Links = { changes = 0 } -- raised at each new link: what is kept of the sales may be without it
ns.Links = Links

local function learn(bag, slot)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info or Read.plain(info.isBound) ~= false then return end -- a bound item cannot be sold
    local link = Read.link(info.hyperlink)
    local name = link and link:match("|H.-|h%[(.-)%]|h")
    if not name or name == "" or MurgoldDB.links[name] == link then return end
    MurgoldDB.links[name], Links.changes = link, Links.changes + 1
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
events:SetScript("OnEvent", ns.guard(function(_, _, kind)
    local auctioneer = Enum.PlayerInteractionType.Auctioneer
    if not auctioneer or Read.plain(kind) ~= auctioneer then return end
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 4 do -- the reagent bag too
        local ok, slots = pcall(function() return C_Container.GetContainerNumSlots(bag) end)
        -- A slot that cannot be read is left out without a word: it only costs a picture.
        for slot = 1, ok and Read.plain(slots) or 0 do pcall(learn, bag, slot) end
    end
end))

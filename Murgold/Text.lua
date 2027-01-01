-- How Murgold writes things: chat lines, times, dates, names.
local _, ns = ...
local Read, L, P = ns.Read, ns.L, ns.P
local Text = {}
ns.Text = Text

-- An error of another addon in the chat must not stop what comes after the message. The game is told of it.
function Text.say(text) xpcall(DEFAULT_CHAT_FRAME.AddMessage, CallErrorHandler, DEFAULT_CHAT_FRAME, L("%1: %2", "|cffffd100Murgold|r", text)) end

-- narrow: where there is room for "1 h 05".
function Text.duration(seconds, narrow)
    local minutes = math.floor(seconds / 60 + 0.5)
    if seconds < 300 then minutes = math.min(minutes, 4) end -- from 5 minutes on a farm is compared: never "5 min" beside "under 5 minutes"
    if narrow then return minutes < 60 and L("%1m", minutes) or L("%1h %2", math.floor(minutes / 60), ("%02d"):format(minutes % 60)) end
    return minutes < 60 and L("%1 min", minutes) or L("%1h %2m", math.floor(minutes / 60), ("%02d"):format(minutes % 60))
end

-- 09:36, or 1:09:36.
function Text.clock(seconds)
    local hours, rest = math.floor(seconds / 3600), ("%02d:%02d"):format(math.floor(seconds / 60) % 60, math.floor(seconds) % 60)
    return hours > 0 and hours .. ":" .. rest or rest
end

local MONTHS = { L("Jan"), L("Feb"), L("Mar"), L("Apr"), L("May"), L("Jun"), L("Jul"), L("Aug"), L("Sep"), L("Oct"), L("Nov"), L("Dec") }
function Text.day(at)
    local day = tonumber(date("%d", at))
    return L("%1 %2", day == 1 and L("1") or day, MONTHS[tonumber(date("%m", at))]) -- "1er" in French
end
function Text.date(at) return Text.day(at) .. date(" %Y", at) end -- where another year may be shown
function Text.month(at) return MONTHS[tonumber(date("%m", at))] .. date(" %Y", at) end
local FULL = { L("January"), L("February"), L("March"), L("April"), L("May"), L("June"), L("July"), L("August"), L("September"), L("October"), L("November"), L("December") }
function Text.title(at) -- "December 2026"; "mai" is also a short name, so small in French
    local name = FULL[tonumber(date("%m", at))]
    return name:sub(1, 1):upper() .. name:sub(2) .. date(" %Y", at)
end
-- All the ways to type a date in a search: 28 Dec 2026, December, 28/12, 28.12.
function Text.dates(at) return Text.date(at) .. " " .. FULL[tonumber(date("%m", at))] .. date(" %d/%m/%Y %d.%m.%Y", at) end
function Text.hour(at) return date("%H:%M", at) end
function Text.when(at) return Text.day(at) .. ", " .. Text.hour(at) end

function Text.who(of) return type(of.who) == "string" and of.who or L("Your character") end

-- The name of a place. Without one it was saved with these words, whatever the language.
local NAMELESS = { ["Donjon"] = L("Dungeon"), ["Monde ouvert"] = L("Open world") }
function Text.place(name) return NAMELESS[name] or name end

function Text.farms(count) return P(count, "%1 farm", "%1 farms") end

-- How long a farm was, and the level it was made at.
function Text.length(run) return Text.duration(run.seconds) .. (run.level and " · " .. L("level %1", run.level) or "") end

-- For a search: small letters without accents.
local PLAIN = {}
for plain, letters in pairs({ a = "àâäáãåÀÂÄÁÃÅ", c = "çÇ", e = "éèêëÉÈÊË", i = "îïíìÎÏÍÌ", n = "ñÑ", o = "ôöóòõøÔÖÓÒÕØ", ss = "ß", u = "ùûüúÙÛÜÚ", y = "ÿýŸÝ", ae = "æÆ", oe = "œŒ", ["'"] = "’" }) do
    for letter in letters:gmatch("[\194-\244][\128-\191]+") do PLAIN[letter] = plain end
end
function Text.plain(text) return (text:gsub("[\194-\244][\128-\191]+", PLAIN):lower()) end

-- Name of an item in its quality colour, or bare. The link has both.
function Text.item(item, bare)
    local name = item.link:match("|H.-|h%[(.-)%]|h")
    if not name or name == "" then return L("Item #%1", Read.itemID(item.link) or "?") end
    return bare and name or "|cff" .. Read.tint(item.link) .. name .. "|r"
end

-- The tooltip of Stop farm, on the bar and in the window.
Text.STOP_FARM = L("Ends this farm, keeps it in the list\nand shows its result.\nA farm without loot is not kept.")

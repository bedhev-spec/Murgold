-- How Murgold writes things: chat lines, times, dates, names.
local _, ns = ...
local Read = ns.Read
local Text = {}
ns.Text = Text

-- An error of another addon in the chat must not stop what comes after the message. The game is told of it.
function Text.say(text) xpcall(DEFAULT_CHAT_FRAME.AddMessage, CallErrorHandler, DEFAULT_CHAT_FRAME, "|cffffd100Murgold|r : " .. text) end

function Text.duration(seconds)
    local minutes = math.floor(seconds / 60 + 0.5)
    return minutes < 60 and minutes .. " min" or ("%d h %02d"):format(math.floor(minutes / 60), minutes % 60)
end

-- 09:36, or 1:09:36.
function Text.clock(seconds)
    local hours, rest = math.floor(seconds / 3600), ("%02d:%02d"):format(math.floor(seconds / 60) % 60, math.floor(seconds) % 60)
    return hours > 0 and hours .. ":" .. rest or rest
end

local MONTHS = { "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc." }
function Text.day(at)
    local day = tonumber(date("%d", at))
    return (day == 1 and "1er" or day) .. " " .. MONTHS[tonumber(date("%m", at))]
end
function Text.date(at) return Text.day(at) .. date(" %Y", at) end -- where another year may be shown
function Text.month(at) return MONTHS[tonumber(date("%m", at))] .. date(" %Y", at) end
function Text.hour(at) return date("%H:%M", at) end
function Text.when(at) return Text.day(at) .. ", " .. Text.hour(at) end

function Text.who(of) return of.who or "Ton personnage" end

-- How long a farm was, and the level it was made at.
function Text.length(run) return Text.duration(run.seconds) .. (run.level and " · niv. " .. run.level or "") end

-- For a search: small letters without accents.
local PLAIN = {}
for plain, letters in pairs({ a = "àâäáãåÀÂÄÁÃÅ", c = "çÇ", e = "éèêëÉÈÊË", i = "îïíìÎÏÍÌ", n = "ñÑ", o = "ôöóòõøÔÖÓÒÕØ", u = "ùûüúÙÛÜÚ", y = "ÿýŸÝ", ae = "æÆ", oe = "œŒ", ["'"] = "’" }) do
    for letter in letters:gmatch("[\194-\244][\128-\191]+") do PLAIN[letter] = plain end
end
function Text.plain(text) return (text:gsub("[\194-\244][\128-\191]+", PLAIN):lower()) end

-- Name of an item in its quality colour, or bare. The link has both.
function Text.item(item, bare)
    local name = item.link:match("|H.-|h%[(.-)%]|h")
    if not name or name == "" then return "Objet #" .. (Read.itemID(item.link) or "?") end
    return bare and name or "|cff" .. Read.tint(item.link) .. name .. "|r"
end

-- The tooltip of Stop farm, on the bar and in the window.
Text.STOP_FARM = "Termine ce farm, le garde dans la liste\net affiche son résultat.\nUn farm sans butin n'est pas gardé."

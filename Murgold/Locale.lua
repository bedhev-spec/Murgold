-- The language of the texts. The code holds them in English; LocaleFr and LocaleDe have the others. What they miss, and every other language, is English.
local _, ns = ...
local Locale = {}
ns.Locale = Locale

local words, french

-- language: as the client names it.
function Locale.use(language)
    french = language == "frFR"
    words = french and ns.LocaleFr or language == "deDE" and ns.LocaleDe or nil
end

-- L("%1 of %2", a, b): %1 to %4 stand where the language wants them; string.format cannot move them in Lua 5.1. Any other % is only a sign.
-- A missing value is an error, as with "..": a question with a hole in it must not be asked.
local values = setmetatable({}, { __index = function(_, index) error("no value %" .. index .. " for a text") end })
function ns.L(text, ...)
    text = words and words[text] or text
    if select("#", ...) == 0 then return text end
    values["1"], values["2"], values["3"], values["4"] = ...
    return (text:gsub("%%(%d)", values))
end

-- The text for one or for several; %1 is the count. French has the singular for 0.
function ns.P(count, one, several, ...)
    return ns.L((count == 1 or french and count == 0) and one or several, count, ...)
end

-- What the player types over a list: the lines that have every word in them, in the name of the place, the date or the character. No frame here.
local _, ns = ...
local Run, Purse, Recorder, Sessions, Text = ns.Run, ns.Purse, ns.Recorder, ns.Sessions, ns.Text
local Finder = {}
ns.Finder = Finder

local function split(typed)
    local words = {}
    for word in Text.plain(typed or ""):gmatch("%S+") do words[#words + 1] = word end
    return words
end

-- Each word in one of these texts. more may be nil.
local function has(words, text, more)
    for _, word in ipairs(words) do if not text:find(word, 1, true) and not (more and more:find(word, 1, true)) then return false end end
    return true
end

-- The words of a farm or a session, made once: a list may have thousands, and is drawn again while a farm goes on.
local known = setmetatable({}, { __mode = "k" })
local function wordsOf(one, place)
    local of = known[one]
    if not of or of.place ~= place or of.who ~= one.who then -- the game may tell a name later
        of = { place = place, who = one.who, text = Text.plain(place .. " " .. Text.who(one) .. " " .. Text.dates(one.start)) }
        known[one] = of
    end
    return of.text
end

local function pick(list, typed, matches)
    local words, some = split(typed), {}
    if #words == 0 then return list end
    for _, one in ipairs(list) do if matches(words, one) then some[#some + 1] = one end end
    return some
end

local function farm(words, run, more) return has(words, wordsOf(run, Run.where(run)), more) end
function Finder.farms(list, typed) return pick(list, typed, farm) end

-- Lines of Dungeons: one of its farms has the words.
function Finder.dungeons(list, typed)
    return pick(list, typed, function(words, one)
        local name = Text.plain(one.place) -- its newest farm may not know the last boss
        for _, run in ipairs(one.farms) do if farm(words, run, name) then return true end end
        return false
    end)
end

-- By session, the places of its finished farms. The sessions are in order, so each farm looks only at those of its time.
local places, past, count, deleted, now
local function visited()
    if places and past == Run.past and count == #MurgoldDB.sessions and deleted == Sessions.deleted and now == Purse.current() then return places end
    places, past, count, deleted, now = {}, Run.past, #MurgoldDB.sessions, Sessions.deleted, Purse.current()
    local list = Sessions.list()
    for _, run in ipairs(MurgoldDB.runs) do
        local name, low, high = Text.plain(Text.place(run.place)), 1, #list + 1
        while low < high do -- the newest session that began before the end of the farm
            local middle = math.floor((low + high) / 2)
            if list[middle].start < run.stop then high = middle else low = middle + 1 end
        end
        for i = low, #list do
            local of = list[i]
            if of.guid == run.guid then
                if of.start + Purse.length(of) <= run.start then break end
                if not (places[of] or ""):find(name, 1, true) then places[of] = (places[of] or "") .. " " .. name end
            end
        end
    end
    return places
end
function Finder.sessions(list, typed)
    local run = Recorder.current()
    return pick(list, typed, function(words, one)
        local more = visited()[one]
        if run and (one == now or one.guid == run.guid and one.start + Purse.length(one) > run.start) then more = (more or "") .. " " .. Text.plain(Text.place(run.place)) end
        return has(words, wordsOf(one, ""), more)
    end)
end

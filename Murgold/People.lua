-- Who the page of all characters shows apart: the four with the most gold, each in a colour, and all the others as one.
local _, ns = ...
local Purse, Text, L = ns.Purse, ns.Text, ns.L
local People = {}
ns.People = People

local MOST = 4 -- five colours can no longer be told apart by everybody

local function net(of) return Purse.sum(of.earned) - Purse.sum(of.spent) end

-- Several as one: what they earned and spent together, their gold as far as it is known.
local function join(list)
    local one = { earned = {}, spent = {}, list = list, name = L("%1 others", #list) }
    for _, of in ipairs(list) do
        for _, side in ipairs({ "earned", "spent" }) do
            for reason, copper in pairs(of[side]) do one[side][reason] = (one[side][reason] or 0) + copper end
        end
        if of.close then one.open, one.close = (one.open or 0) + of.open, (one.close or 0) + of.close end
    end
    return one
end

local kept = setmetatable({}, { __mode = "k" }) -- by history, which is read again when something changed

-- of: a history of all characters, see History.read. Returns { shown, rows, where, idle }.
-- shown: in the order of the bars, the colours first: { name, tint, earned, spent, open, close (nil when not known), net, ses: its newest session, nil for several,
-- list: the ones in it when it is several, the most gold first }. rows: the same, the most gold first, those without a colour last. where: the place in shown, by character.
-- idle: the names of those without gold now that earned and spent nothing in this time. They are in no row, and in shown only to keep the colours of the others (one.idle).
-- The gold of now chooses the four, so another period changes no colour. Their first sessions give the order: a character that overtakes another keeps its colour.
function People.of(of)
    if kept[of] then return kept[of] end
    local all, shown, rows, rest, where, idle, busy = {}, {}, {}, {}, {}, {}, false
    for who, one in pairs(of.people) do
        all[#all + 1] = { who = who, name = Text.who(one.ses), ses = one.ses, first = one.first, earned = one.earned, spent = one.spent, open = one.open, close = one.close, net = net(one) }
    end
    local function older(a, b) return a.first < b.first or a.first == b.first and a.who < b.who end
    table.sort(all, function(a, b)
        local x, y, late, soon = a.close or -1, b.close or -1, a.ses.start, b.ses.start
        return x > y or x == y and (late > soon or late == soon and older(a, b)) -- many without gold, as with a bank: first the one that was played last
    end)
    for _, one in ipairs(all) do
        one.idle = (one.close or 0) == 0 and Purse.sum(one.earned) + Purse.sum(one.spent) == 0
        busy = busy or not one.idle
    end
    local others = {} -- of the rest, those that are not idle
    for index, one in ipairs(all) do
        one.idle = one.idle and busy -- when nobody has gold there would be no line at all
        if one.idle then idle[#idle + 1] = one.name end
        if index > MOST then
            rest[#rest + 1] = one
            if not one.idle then others[#others + 1] = one end
        else
            shown[index] = one
            if not one.idle then rows[#rows + 1] = one end
        end
    end
    table.sort(shown, older)
    for index, one in ipairs(shown) do one.tint, where[one.who] = "who" .. index, index end
    if #rest > 0 then
        local last = #others == 1 and others[1] or join(others)
        last.tint, last.net, last.idle = "others", net(last), #others == 0
        shown[#shown + 1] = last
        if not last.idle then rows[#rows + 1] = last end
        for _, one in ipairs(rest) do where[one.who] = #shown end
    end
    kept[of] = { shown = shown, rows = rows, where = where, idle = idle }
    return kept[of]
end

-- What each one shown did in a bar of that history: { [place in shown] = { earned, spent } }.
function People.inBar(of, bar)
    local found, where = {}, People.of(of).where
    for who, one in pairs(bar.by or {}) do
        local index = where[who]
        found[index] = found[index] and join({ found[index], one }) or one
    end
    return found
end

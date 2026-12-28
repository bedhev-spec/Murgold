-- A long list in sections that fold, by date or by place, and what fits on each page of it. No frame here.
local _, ns = ...
local Run, Dungeons, Text, L = ns.Run, ns.Dungeons, ns.Text, ns.L
local Sections = {}
ns.Sections = Sections

local HOUR, DAY = 3600, 86400
Sections.BAND, Sections.ROW = 32, 56 -- heights, with the space below
local HIGH = 452 -- of a page

-- Its key, its rank and its name. The month never changes for what is finished: a list may have thousands.
local months = setmetatable({}, { __mode = "k" })
local function byDate(one, stop, now)
    local ago = now - stop -- below zero after a clock that was ahead
    if ago < HOUR then return "hour", 1 elseif ago < DAY then return "recent", 2 elseif ago < 7 * DAY then return "week", 3 end
    local month = months[one]
    if not month then
        month = tonumber(date("%Y%m", one.start)) -- as in its line and in the search
        months[one] = month
    end
    return month, 1000000 - month
end
local NAMES = { hour = L("Last hour"), recent = L("Recent"), week = L("This week") }

-- A dungeon alone and in a group is two places, as on the page of the dungeons.
local spots, past = nil, nil
local function byPlace(run)
    if run.kind ~= "dungeon" then return "world|" .. run.place end
    if not run.stop then return Run.open(run) and "open|" .. run.place or Run.spot(run) end -- its wing may not be known yet
    if past ~= Run.past then spots, past = setmetatable({}, { __mode = "k" }), Run.past end
    local spot = spots[run] or Run.spot(run)
    spots[run] = spot
    return spot
end
local function placeName(run, key)
    if run.kind ~= "dungeon" then return Text.place(run.place) end
    local line, how = Dungeons.get(key), "·  " .. (Run.grouped(run) and L("in a group") or L("solo"))
    return line and line.place or Run.open(run) and Text.place(run.place) or Run.where(run), how
end

-- list: farms or sessions, that keep their order inside a section. way: "date", the newest section first, or "place", the last place first.
-- current: what is in progress. Returns { key, name, how: a dungeon was farmed, or "", list }, ...
function Sections.of(list, way, current)
    local by, all, now = {}, {}, time()
    for _, one in ipairs(list) do
        local stop, key, rank = one ~= current and one.stop or now, nil, nil
        if way == "place" then key, rank = byPlace(one), -one.start else key, rank = byDate(one, stop, now) end
        local of = by[key]
        if not of then
            of = { key = key, rank = rank, list = {}, name = NAMES[key] or Text.title(one.start), how = "" }
            if way == "place" then
                local name, how = placeName(one, key)
                of.name, of.how = name, how or ""
            end
            by[key], all[#all + 1] = of, of
        end
        of.rank = math.min(of.rank, rank)
        of.list[#of.list + 1] = one
    end
    table.sort(all, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        return a.name < b.name
    end)
    return all
end

-- folded: by key. Returns for each page its parts { of = section, y, from, to = which of its lines, more = it began on the page before }.
-- A section never starts at the foot of a page without a line.
function Sections.pages(all, folded)
    local BAND, ROW = Sections.BAND, Sections.ROW
    local pages, y = { {} }, 0
    local function turn() pages[#pages + 1], y = {}, 0 end
    for _, of in ipairs(all) do
        local count, from, more = folded[of.key] and 0 or #of.list, 1, false
        if y + BAND + (count > 0 and ROW or 0) > HIGH then turn() end
        repeat
            if more then turn() end
            local fit = math.min(count - from + 1, math.floor((HIGH - y - BAND) / ROW))
            pages[#pages][#pages[#pages] + 1] = { of = of, y = y, from = from, to = from + fit - 1, more = more }
            y, from, more = y + BAND + fit * ROW, from + fit, true
        until from > count
    end
    return pages
end

-- The page with this line of a section, or with its band when index is nil.
function Sections.find(pages, key, index)
    for at, parts in ipairs(pages) do
        for _, part in ipairs(parts) do if part.of.key == key and (not index or index >= part.from and index <= part.to) then return at end end
    end
end

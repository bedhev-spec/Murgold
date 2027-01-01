-- The gold sessions as the window asks for them: all of them, and their farms.
local _, ns = ...
local Purse, Recorder, Run, Sources = ns.Purse, ns.Recorder, ns.Run, ns.Sources
local Sessions = {}
ns.Sessions = Sessions

-- Does the last session of another character belong in the list? A short visit without any gold is no session, but it may be the only one that knows what that character owns now.
local function told(of)
    if not Purse.empty(of) then return true end
    if (of.to or 0) == 0 then return false end -- a 0 may only mean that the game was not ready
    for i = #MurgoldDB.sessions, 1, -1 do
        local one = MurgoldDB.sessions[i]
        if one.guid == of.guid then return one.to ~= of.to end
    end
    return true
end

-- Newest first. The last session of another character stays open in the save until its next login.
-- The save is nearly in order: putting each one in its place is far less work than sorting thousands.
function Sessions.list()
    local list, session = {}, Purse.current()
    local function put(of)
        local i = #list
        while i > 0 and list[i].start < of.start do
            list[i + 1] = list[i]
            i = i - 1
        end
        list[i + 1] = of
    end
    if session then put(session) end
    for _, other in pairs(MurgoldDB.open) do if other ~= session and told(other) then put(other) end end
    for i = #MurgoldDB.sessions, 1, -1 do put(MurgoldDB.sessions[i]) end
    return list
end

-- Sessions of two characters or more? The ones whose character the game hides do not count.
function Sessions.several()
    local session, first = Purse.current(), nil
    local function another(of)
        first = first or of.guid
        return of.guid ~= nil and of.guid ~= first
    end
    if session then another(session) end
    for _, of in pairs(MurgoldDB.open) do if of ~= session and told(of) and another(of) then return true end end
    for _, of in ipairs(MurgoldDB.sessions) do if another(of) then return true end end
    return false
end

Sessions.deleted = 0 -- how many, for what is kept from them
function Sessions.delete(of)
    Sessions.deleted = Sessions.deleted + 1
    for index, done in ipairs(MurgoldDB.sessions) do if done == of then return table.remove(MurgoldDB.sessions, index) end end
    if of ~= Purse.current() and of.guid and MurgoldDB.open[of.guid] == of then MurgoldDB.open[of.guid] = nil end
end

local function span(run, of, total)
    if run.guid ~= of.guid then return end
    local length, first, last = Purse.length(of), nil, nil
    for i = 1, #run.clock, 2 do
        local from = run.clock[i + 1] - of.start
        local to = from + (run.clock[i + 2] or total or run.seconds) - run.clock[i]
        if from < length and to > 0 then first, last = first or math.max(0, from), math.min(length, to) end
    end
    return first, last
end
-- When a farm was recorded in a session: from and to, in seconds since its start. nil when it was not, also when it only stayed paused, or is damaged.
-- It may go on in the next session. total: the seconds of the farm in progress.
function Sessions.span(run, of, total)
    local ok, from, to = pcall(span, run, of, total)
    if ok then return from, to end
end

-- All the farms since the login, active and its seconds included, both nil without one: how many, their gold as farms are compared now, their seconds, the latest one.
function Sessions.farming(active, seconds)
    local farms, kind, gold, all = Sessions.farmed(active), Sources.kind(), 0, 0
    for _, run in ipairs(farms) do gold, all = gold + Run.totals(run)[kind], all + (run == active and seconds or run.seconds) end
    return #farms, gold, all, farms[#farms]
end
-- One of a damaged save is left out: it must not take the others away.
local function sound(run) return type(run.seconds) == "number" and pcall(Run.totals, run) end
-- Those farms, the oldest first and the active one last. One that goes on from the session before counts as a whole; one that was paused before it and did not go on, or without that price, not at all.
-- The save is in order of time, so it stops at the first older farm.
function Sessions.farmed(active)
    local session, runs, kind = Purse.current(), MurgoldDB.runs, Sources.kind()
    local since, guid = (session or active).start, (active or session).guid
    local list = { active }
    for i = #runs, 1, -1 do
        local run = runs[i]
        if run.stop <= since then break end
        if run.guid == guid and Run.told(run, kind) and sound(run) and (not session or Sessions.span(run, session)) then table.insert(list, 1, run) end
    end
    return list
end

-- The farms of a session: { run, from, to }, as in Sessions.span.
function Sessions.farms(of)
    local found, length = {}, Purse.length(of)
    local active, seconds = Recorder.current()
    local function look(run, total)
        local from, to = Sessions.span(run, of, total)
        if from then found[#found + 1] = { run = run, from = from, to = to } end
    end
    local first, last = of.start, of.start + length
    for _, run in ipairs(MurgoldDB.runs) do -- all of them: a clock that was wrong leaves them out of order
        if run.stop > first and run.start < last then look(run) end
    end
    if active then look(active, seconds) end
    return found
end

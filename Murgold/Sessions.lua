-- The gold sessions as the window asks for them: all of them, their farms, the last 30 days.
local _, ns = ...
local Purse, Recorder = ns.Purse, ns.Recorder
local Sessions = {}
ns.Sessions = Sessions

-- Newest first. The last session of another character stays open in the save until its next login.
function Sessions.list()
    local list, session = {}, Purse.current()
    for _, done in ipairs(MurgoldDB.sessions) do list[#list + 1] = done end
    for _, other in pairs(MurgoldDB.open) do if other ~= session and not Purse.empty(other) then list[#list + 1] = other end end
    list[#list + 1] = session
    table.sort(list, function(a, b) return a.start > b.start end)
    return list
end

function Sessions.delete(of)
    for index, done in ipairs(MurgoldDB.sessions) do if done == of then return table.remove(MurgoldDB.sessions, index) end end
    if of ~= Purse.current() and of.guid and MurgoldDB.open[of.guid] == of then MurgoldDB.open[of.guid] = nil end
end

-- The farms of a session: { run, from, to }, in seconds since its start. A farm may go on in the next session.
function Sessions.farms(of)
    local found, length = {}, Purse.length(of)
    local active, seconds = Recorder.current()
    local function look(run, total)
        if run.guid ~= of.guid or run.start >= of.start + length or run.stop and run.stop <= of.start then return end
        local farm
        for i = 1, #run.clock, 2 do
            local from = run.clock[i + 1] - of.start
            local to = from + (run.clock[i + 2] or total) - run.clock[i]
            if from < length and to > 0 then
                farm = farm or { run = run, from = math.max(0, from) }
                farm.to = math.min(length, to)
            end
        end
        found[#found + 1] = farm
    end
    for _, run in ipairs(MurgoldDB.runs) do look(run, run.seconds) end
    if active then look(active, seconds) end
    return found
end

-- The last 30 days, oldest first: { at, up, down }, then earned and spent by reason. ses: only the character of this session, or nil for all.
function Sessions.days(ses)
    local list, by, now = {}, {}, date("*t")
    for back = 29, 0, -1 do
        local one = { at = time({ year = now.year, month = now.month, day = now.day - back, hour = 12 }), up = 0, down = 0 }
        list[#list + 1], by[tonumber(date("%Y%m%d", one.at))] = one, one
    end
    local earned, spent = {}, {}
    for _, of in ipairs(Sessions.list()) do
        for key, day in pairs((not ses or of == ses or ses.guid and of.guid == ses.guid) and of.days or {}) do
            local one = by[key]
            if one then
                one.up, one.down = one.up + Purse.sum(day.earned), one.down + Purse.sum(day.spent)
                for reason, copper in pairs(day.earned) do earned[reason] = (earned[reason] or 0) + copper end
                for reason, copper in pairs(day.spent) do spent[reason] = (spent[reason] or 0) + copper end
            end
        end
    end
    return list, earned, spent
end

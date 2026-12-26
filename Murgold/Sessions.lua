-- The gold sessions as the window asks for them: all of them, and their farms.
local _, ns = ...
local Purse, Recorder = ns.Purse, ns.Recorder
local Sessions = {}
ns.Sessions = Sessions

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
    for _, other in pairs(MurgoldDB.open) do if other ~= session and not Purse.empty(other) then put(other) end end
    for i = #MurgoldDB.sessions, 1, -1 do put(MurgoldDB.sessions[i]) end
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

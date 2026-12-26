-- What the window shows, and everything the player can choose in it. The other modules read it; the window draws again at each change.
local _, ns = ...
local Farms, Sessions, Recorder = ns.Farms, ns.Sessions, ns.Recorder

-- run, ses: the chosen farm and session. live: the farm in progress when the window was last drawn. big: the large graph. ask: the question before a delete.
local State = { page = "ses", sort = "date", at = 1, tab = "sum", sesTab = "one", all = true, big = false, ask = false }
ns.State = State

function State.changed() end -- the window puts its own here

-- Everything the player chooses goes through here.
function State.set(field, value)
    State[field] = value
    if field == "page" then
        State.at, State.big = 1, false
        if value ~= "ses" and not (State.run and (value == "all" or State.run.kind == value)) then State.run = Farms.newest(value) end
    elseif field == "sort" then State.at = 1
    elseif field == "ses" then State.sesTab = "one" end
    State.changed()
end
function State.grow() State.set("big", not State.big) end

function State.confirm() State.set("ask", true) end
function State.delete()
    if State.page == "ses" then
        Sessions.delete(State.ses)
        State.ses = nil
    else
        Farms.delete(State.run)
        State.run = Farms.newest(State.page)
    end
    State.set("ask", false)
end

-- The window opens again: a farm that went on without it changes no page, and one that was dropped without loot is not shown.
function State.resume()
    State.live = Recorder.current()
    if State.run and State.run ~= State.live and not State.run.id then State.run = Farms.newest(State.page) end
end

-- A farm that started, went into a dungeon or stopped since the last drawing, from here, the bar or the macro.
function State.follow()
    local run = Recorder.current()
    if State.ask then return end -- the question keeps its farm
    if run == State.live then
        if run and State.run == run and State.page ~= "ses" and State.page ~= run.kind then State.page = "all" end
        return
    end
    if run then
        State.big, State.run, State.tab, State.at, State.sort = false, run, "sum", 1, "date"
        if State.page ~= run.kind then State.page = "all" end
    elseif State.run == State.live then
        State.tab = "sum"
        if not State.live.id then -- no loot: it is gone
            State.run = Farms.newest(State.page)
            if State.page ~= "ses" then State.big = false end
        end
    end
    State.live = run
end

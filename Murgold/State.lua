-- What the window shows, and everything the player can choose in it. The other modules read it; the window draws again at each change.
local _, ns = ...
local Farms, Dungeons, Enemies, Sessions, History, Recorder, Purse, Text = ns.Farms, ns.Dungeons, ns.Enemies, ns.Sessions, ns.History, ns.Recorder, ns.Purse, ns.Text

-- run, ses, mob, place, zone: the chosen farm, session, enemy (creature id), dungeon (Run.spot) and map { run, map } of a route. live: the farm in progress when the window was last drawn. back: by the name of an order ("sort", "mobSort", "placeSort"), true when its list is back to front. all: the gold of all characters in place of the chosen session. span: over which time. big: the large graph, or "compare" for the page of ComparePage; graph: which one, "gold" or "bars", where a page has two. ask: the question before a delete. find: by page, what the player typed in its search field.
local State = { page = "gold", sort = "date", mobSort = "ah", placeSort = "rate", back = {}, at = 1, tab = "sum", sesTab = "one", all = false, span = "all", big = false, graph = "gold", ask = false, find = {} }
ns.State = State
function State.per() return State.page == "places" and not MurgoldDB.noGraph and 4 or 8 end -- rows of a page: under the dungeons there is a graph

local function ofFarms(page) return page == "all" or page == "world" end

-- Turns the list to the page of a line, if it is there.
local function turn(list, isIt)
    for index, one in ipairs(list) do
        if isIt(one) then
            State.at = math.ceil(index / State.per())
            return true
        end
    end
end

-- The lines whose name has the words of the search in it.
local NAMES = { ses = Text.who, places = function(one) return one.place end }
local plain = {} -- few names, asked thousands of times
local function found(page, list)
    local words = Text.plain(strtrim(State.find[page] or ""))
    if words == "" then return list end
    local some, name = {}, NAMES[page]
    for _, one in ipairs(list) do
        local of = name(one)
        plain[of] = plain[of] or Text.plain(of)
        if plain[of]:find(words, 1, true) then some[#some + 1] = one end
    end
    return some
end

function State.changed() end -- the window puts its own here

-- The lists, in the order the player chose, with what the search finds. The first of a page is the best to show when nothing is chosen.
function State.farms(page) return Farms.list(page, State.sort, State.back.sort) end
function State.mobs() return Enemies.list(State.mobSort, State.back.mobSort) end
local function places() return Dungeons.list(State.placeSort, State.back.placeSort) end
function State.places() return found("places", places()) end
-- Whose sessions the list shows: of the character being played ("mine") or of the others, with a switch between them. Nil when there is no switch: all of them.
-- It is the side of the chosen session, so the list always has what the detail shows.
local function mine(of)
    local now = Purse.current()
    return of == now or now ~= nil and of.guid ~= nil and of.guid == now.guid
end
function State.side()
    if Sessions.several() then return (not State.ses or mine(State.ses)) and "mine" or "others" end
end
local function ofSide(side)
    local list, some = Sessions.list(), {}
    if not side then return list end
    for _, of in ipairs(list) do if mine(of) == (side == "mine") then some[#some + 1] = of end end
    return some
end
function State.sessions() -- and their side
    local side = State.side()
    return side == "mine" and ofSide(side) or found("ses", ofSide(side)), side -- the search looks for another character
end
function State.firstPlace() return State.places()[1] or places()[1] end
function State.firstSession() return State.sessions()[1] or ofSide(State.side())[1] or Sessions.list()[1] end

function State.search(page, words)
    State.find[page] = words ~= "" and words or nil
    if State.page == page then State.at = 1 end
    State.changed()
end

local function toPlace() return turn(State.places(), function(one) return one.key == State.place end) end

local function toFarm()
    State.page, State.tab = "all", "sum"
    turn(State.farms("all"), function(one) return one == State.run end)
end
-- Shows a farm, whatever was open.
function State.farm(run)
    State.run, State.big, State.ask = run, false, false
    toFarm()
    State.changed()
end

-- Everything the player chooses goes through here.
function State.set(field, value)
    State[field] = value
    if field == "page" then
        State.at, State.big, State.ask = 1, false, false -- an open question would move to what the new page shows
        if ofFarms(value) and not (State.run and (value == "all" or State.run.kind == value)) then State.run = Farms.newest(value) end
        if value == "places" then toPlace() end -- back on the page of the chosen one
    elseif field == "mob" then -- from the list of enemies, or from a farm
        State.page, State.big = "mobs", false
        turn(State.mobs(), function(one) return one.npc == value end)
    elseif field == "place" then -- from the list of dungeons, or from a farm
        State.page, State.big = "places", false
        if not toPlace() then
            State.find.places = nil -- the search would hide it
            toPlace()
        end
    elseif field == "run" then -- the list always has what the detail shows
        if State.page == "places" then toFarm() else turn(State.farms(State.page), function(one) return one == value end) end
    elseif field == "sort" or field == "mobSort" or field == "placeSort" then State.at = 1
    elseif field == "ses" then State.sesTab, State.all = "one", false
        turn(State.sessions(), function(one) return one == value end)
    end
    State.changed()
end
-- The other side of the sessions, from its newest one.
function State.turn(side)
    local now = State.side()
    if not now or now == side then return end -- the second click of a double click
    State.find.ses = nil
    State.set("ses", ofSide(side)[1])
end
-- A click on the name of a column. back: the list had this order already and turns round, as with few lines two columns often give the same order.
function State.order(field, key, back)
    State.back[field] = back
    State.set(field, key)
end
-- The page over a longer time: of all characters, or of the one of the session.
function State.long() return State.all or State.sesTab == "days" end

-- Two buttons take turns at one place: the second click of a double click does nothing.
local turned = -1
function State.everyone(on)
    if GetTime() - turned < .5 then return end
    turned = GetTime()
    State.set("all", on)
end

-- The graph under the dungeons, or more of them in its place. The page stays the one of the chosen dungeon.
local hid = -1
function State.showGraph(on)
    MurgoldDB.noGraph, hid = not on or nil, GetTime()
    if not toPlace() then State.at = 1 end
    State.changed()
end
-- Lines come where the bar of the graph was: the second click of a double click chooses none.
function State.calm() return GetTime() - hid >= .5 end

local shrunk = -1
function State.grow(graph)
    if State.big then shrunk = GetTime() elseif graph then State.graph = graph end
    State.set("big", not State.big)
end

function State.compare() State.set("big", "compare") end

-- The buttons of a farm are under "Shrink" and "Back": the second click of a double click there does nothing.
local function settled() return GetTime() - shrunk >= .5 end
function State.confirm()
    if settled() then State.set("ask", true) end
end
function State.spot()
    if settled() then State.set("place", ns.Run.spot(State.run)) end
end
function State.delete()
    if State.page == "ses" then
        local side = State.side()
        Sessions.delete(State.ses)
        if side and not State.side() then State.find.ses = nil end -- nobody else is left to look for
        State.ses, State.at = State.firstSession(), 1 -- of the same side: that is still the one of the deleted session
    else
        Farms.delete(State.run)
        State.run, State.zone = Farms.newest(State.page), nil
        turn(State.farms(State.page), function(one) return one == State.run end)
    end
    State.set("ask", false)
end

-- The window opens again: a farm that went on without it changes no page, and one that was dropped without loot is not shown. The searches are over.
function State.resume()
    State.find = {}
    State.live = Recorder.current()
    if not State.run or State.run ~= State.live and not State.run.id then State.run = Farms.newest(State.page) end
end

-- A farm that started, went into a dungeon or stopped since the last drawing, from here, the bar or the macro.
function State.follow()
    local run = Recorder.current()
    if State.ask then return end -- the question keeps its farm
    -- A click held on the row of a farm that was dropped meanwhile.
    if State.run and State.run ~= run and State.run ~= State.live and not State.run.id then State.run = Farms.newest(State.page) end
    if run == State.live then
        if run and State.run == run and ofFarms(State.page) and State.page ~= run.kind then State.page = "all" end
        return
    end
    if run then
        State.big, State.run, State.tab, State.at, State.sort, State.back.sort = false, run, "sum", 1, "date", false
        if State.page ~= run.kind then State.page = "all" end
    elseif State.run == State.live then
        State.tab = "sum"
        if not State.live.id then -- no loot: it is gone
            State.run = Farms.newest(State.page)
            if ofFarms(State.page) then State.big = false end
        end
    end
    State.live = run
end

-- Before the list and the detail are drawn: what the page shows when nothing is chosen, or when the chosen one is gone.
function State.settle()
    if MurgoldDB.noCompare then
        if State.tab == "compare" then State.tab = "sum" end
        if State.big == "compare" then State.big = false end
    end
    State.ses = State.ses or State.firstSession()
    State.all = State.all and Sessions.several() -- the last session of the others was deleted
    if State.page == "ses" and State.long() and State.ses then State.history = History.of(not State.all and State.ses or nil, State.span) end
    if State.page == "mobs" and not (State.mob and Enemies.get(State.mob)) then
        local best = State.mobs()[1]
        State.mob = best and best.npc
    end
    if State.page == "places" and not Dungeons.get(State.place) then
        local best = State.firstPlace()
        State.place = best and best.key
    end
end

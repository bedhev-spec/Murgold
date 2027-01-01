-- What the window shows, and everything the player can choose in it. The other modules read it; the window draws again at each change.
local _, ns = ...
local Farms, Dungeons, Enemies, Sessions, History, Recorder, Purse, Finder, Sections = ns.Farms, ns.Dungeons, ns.Enemies, ns.Sessions, ns.History, ns.Recorder, ns.Purse, ns.Finder, ns.Sections

-- run, ses, mob, place, zone: the chosen farm, session, enemy (creature id), dungeon (Run.spot) and map { run, map } of a route. live: the farm in progress when the window was last drawn. back: by the name of an order ("sort", "mobSort", "placeSort"), true when its list is back to front. all: the gold of all characters in place of the chosen session. span: over which time. big: the large graph, or "compare" for the page of ComparePage; optTab: the tab of the settings, "cards", "farms" or "log". graph: which one, "gold" or "bars", where a page has two. ask: the question before a delete. find: by page, what the player typed in its search field. folded: by page, the keys of the sections that are closed. whole: the list that is open to its end: the buffs of this dungeon, or "people", the characters without a colour.
local State = { page = "gold", sort = "date", mobSort = "gold", placeSort = "rate", back = {}, at = 1, tab = "sum", sesTab = "one", optTab = "cards", all = false, span = "month", big = false, graph = "gold", ask = false, hello = false, menu = false, find = {}, folded = {} }
ns.State = State
function State.per() return State.page == "places" and not MurgoldDB.noGraph and 4 or 8 end -- rows of a page without sections: under the dungeons there is a graph

-- How a page of farms is arranged, "date" or "place", saved for each page. The one of the dungeons begins with a line for each dungeon.
local KINDS = { all = "all", world = "world", places = "dungeon" }
function State.way(page)
    local saved = type(MurgoldDB.group) == "table" and MurgoldDB.group[page]
    return (saved == "date" or saved == "place") and saved or page == "places" and "place" or "date"
end
-- Does this page, or the open one, list farms? Then their kind.
function State.farming(page)
    page = page or State.page
    return (page ~= "places" or State.way(page) == "date") and KINDS[page] or nil
end
function State.dungeons() return State.page == "places" and not State.farming() end -- the lines of Dungeons

-- Turns a list without sections to the page of a line, if it is there.
local function turn(list, isIt)
    for index, one in ipairs(list) do
        if isIt(one) then
            State.at = math.ceil(index / State.per())
            return true
        end
    end
end

function State.changed() end -- the window puts its own here

-- The lists, in the order the player chose, with what the search finds. The first of a page is the best to show when nothing is chosen.
function State.farms(page) return Finder.farms(Farms.list(State.farming(page) or "all", State.sort, State.back.sort), State.find[page]) end
function State.mobs() return Enemies.list(State.mobSort, State.back.mobSort) end
local function places() return Dungeons.list(State.placeSort, State.back.placeSort) end
function State.places() return Finder.dungeons(places(), State.find.places) end
-- Whose sessions the list shows: of the character being played ("mine") or of the others, with a switch between them. Nil when there is no switch: all of them.
-- It is the side of the chosen session, so the list always has what the detail shows.
function State.mine(of)
    local now = Purse.current()
    return of == now or now ~= nil and of.guid ~= nil and of.guid == now.guid
end
function State.side()
    if Sessions.several() then return (not State.ses or State.mine(State.ses)) and "mine" or "others" end
end
local function ofSide(side)
    local list, some = Sessions.list(), {}
    if not side then return list end
    for _, of in ipairs(list) do if State.mine(of) == (side == "mine") then some[#some + 1] = of end end
    return some
end
function State.sessions() -- and their side
    local side = State.side()
    return Finder.sessions(ofSide(side), State.find.ses), side
end
function State.firstPlace() return State.places()[1] or places()[1] end
function State.firstSession() return State.sessions()[1] or ofSide(State.side())[1] or Sessions.list()[1] end

-- The lists in sections: the farms and the sessions. Returns the pages of Sections, how many lines there are, the side of the sessions, and the sections.
local function closed()
    State.folded[State.page] = State.folded[State.page] or {}
    return State.folded[State.page]
end
function State.closed(key) return closed()[key] end
function State.sections()
    local list, side
    if State.page == "ses" then list, side = State.sessions() else list = State.farms(State.page) end
    local all = Sections.of(list, State.page == "ses" and "date" or State.way(State.page), State.page == "ses" and Purse.current() or Recorder.current())
    return Sections.pages(all, closed()), #list, side, all
end
-- Turns to a farm or a session and opens its section. Returns false when the search hides it.
local function reveal(one)
    local _, _, _, all = State.sections()
    for _, of in ipairs(all) do
        for index, other in ipairs(of.list) do
            if other == one then
                closed()[of.key] = nil
                State.at = Sections.find(Sections.pages(all, closed()), of.key, index)
                return true
            end
        end
    end
    return false
end
-- The same for what the player chose elsewhere: a search does not keep it away.
local function bring(one)
    if one == nil or reveal(one) or not State.find[State.page] then return end
    State.find[State.page] = nil
    reveal(one)
end
local hid = -1
local function moved() hid = GetTime() end
local answered = -1
-- Before a choice: a farm that started or stopped just now must not undo it at the next drawing. A page without farms stays.
-- Returns true when the page shows another farm than the one the player clicked on.
local function follow()
    local page, at, run = State.page, State.at, State.run
    State.follow()
    if State.farming(page) then return State.run ~= run end
    State.page, State.at = page, at
end
function State.search(page, words)
    follow()
    State.find[page] = words ~= "" and words or nil
    if State.page == page then State.at = 1 end
    State.changed()
end
function State.fold(key)
    if GetTime() - answered < .5 then return end -- the second click of a double click on a button of the question
    local page, shut = State.page, not closed()[key] or nil -- as the player saw it: a new farm opens its section
    follow()
    State.folded[page][key] = shut
    if State.page == page then State.at = Sections.find(State.sections(), key) or 1 end -- it may have been open over several pages
    moved()
    State.changed()
end
function State.arrange(way)
    if State.way(State.page) == way then -- it is lit: only the order of a column can go, but not by the second click of a double click
        if State.calm() and State.farming() and (State.sort ~= "date" or State.back.sort) then State.order("sort", "date", false) end
        return
    end
    if type(MurgoldDB.group) ~= "table" then MurgoldDB.group = {} end
    MurgoldDB.group[State.page] = way
    moved()
    State.set("page", State.page)
end

local function toPlace() return turn(State.places(), function(one) return one.key == State.place end) end

local function toFarm()
    State.page, State.tab = "all", "sum"
    bring(State.run)
end
-- Shows a farm, whatever was open.
function State.farm(run)
    follow()
    State.run, State.big, State.ask = run, false, false
    toFarm()
    State.changed()
end

-- Everything the player chooses goes through here.
function State.set(field, value)
    if field == "ask" or field == "hello" then
        if not value then -- a row or a section is under the buttons of the question
            answered = GetTime()
            moved()
        end
    elseif follow() and field == "big" then value = false end
    State[field], State.menu = value, false
    if field == "page" then
        State.at, State.big, State.ask, State.hello = 1, false, false, false -- an open question would move to what the new page shows
        local kind = State.farming()
        if kind and not (State.run and (kind == "all" or State.run.kind == kind)) then State.run = Farms.newest(kind) end
        if State.dungeons() then toPlace() end -- back on the page of the chosen one
    elseif field == "mob" then -- from the list of enemies, or from a farm
        State.page, State.big = "mobs", false
        turn(State.mobs(), function(one) return one.npc == value end)
    elseif field == "place" then -- from the list of dungeons, or from a farm
        State.page, State.big = "places", false
        if State.farming() then MurgoldDB.group.places = "place" end
        if not toPlace() then
            State.find.places = nil -- the search would hide it
            toPlace()
        end
    elseif field == "run" then -- the list always has what the detail shows
        if State.farming() then bring(value) else toFarm() end
    elseif field == "sort" or field == "mobSort" or field == "placeSort" then State.at = 1
    elseif field == "ses" then State.sesTab, State.all = "one", false
        bring(value)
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
    follow() -- first: it may turn to a new farm, in the order of time
    State.back[field] = back
    State.set(field, key)
end
-- A session of the character being played has no tabs: "My gold" already shows all of them.
function State.own() return not State.all and State.ses ~= nil and State.mine(State.ses) end
-- The page over a longer time: of all characters, or of the one of the session.
function State.long() return State.all or State.sesTab == "days" and not State.own() end

-- Two buttons take turns at one place: the second click of a double click does nothing.
local turned = -1
function State.everyone(on)
    if GetTime() - turned < .5 then return end
    turned = GetTime()
    State.set("all", on)
end

-- The graph under the dungeons, or more of them in its place. The page stays the one of the chosen dungeon.
function State.showGraph(on)
    follow()
    MurgoldDB.noGraph, hid = not on or nil, GetTime()
    if not toPlace() then State.at = 1 end
    State.changed()
end
-- Opens a list to its end, see State.whole; nil closes it.
function State.unfold(list)
    if not State.calm() then return end -- at the end of the page the two buttons take turns under the mouse
    follow()
    State.whole = list
    moved()
    State.changed()
end
local went = -1 -- a graph may have come under the mouse
-- The list of periods, open or not.
function State.drop(on)
    follow()
    State.menu = on
    if not on then went = GetTime() end
    moved()
    State.changed()
end
-- Lines come where the graph was, or a section, or buffs, or what a list of periods covered: the second click of a double click chooses none.
function State.calm() return GetTime() - hid >= .5 end

-- From the page of all characters to the one of a character, over the same time. The one being played has "My gold". ses: one of its sessions.
function State.person(ses)
    local there = false -- it may be deleted since the button of the mouse went down
    for _, of in ipairs(Sessions.list()) do there = there or of == ses end
    if not there or not State.calm() then return end
    if State.mine(ses) then State.set("page", "gold") else
        State.set("ses", ses)
        State.set("sesTab", "days")
    end
    went = GetTime()
    moved()
end

local shrunk = -1
function State.grow(graph)
    if not State.big and GetTime() - went < .5 then return end -- the second click of a double click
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
        reveal(State.ses)
    else
        Farms.delete(State.run)
        local kind = State.farming() or "all"
        State.run, State.zone = Finder.farms(Farms.list(kind, "date"), State.find[State.page])[1] or Farms.newest(kind), nil
        reveal(State.run)
    end
    State.set("ask", false)
end

-- The window opens again: a farm that went on without it changes no page, and one that was dropped without loot is not shown. The searches are over.
function State.resume()
    local searched = State.find[State.page]
    State.find = {}
    State.live = Recorder.current()
    if not State.run or State.run ~= State.live and not State.run.id then State.run = Farms.newest(State.farming() or "all") end
    if not searched then return end
    if State.dungeons() then toPlace() else reveal(State.page == "ses" and State.ses or State.run) end -- the page was the one of the search
end

-- A farm that started, went into a dungeon or stopped since the last drawing, from here, the bar or the macro.
function State.follow()
    local run = Recorder.current()
    if State.ask then return end -- the question keeps its farm
    -- A click held on the row of a farm that was dropped meanwhile.
    if State.run and State.run ~= run and State.run ~= State.live and not State.run.id then State.run = Farms.newest(State.farming() or "all") end
    if run == State.live then
        local kind = State.farming()
        if run and State.run == run and kind and kind ~= "all" and kind ~= run.kind then
            State.page = "all"
            bring(run)
        end
        return
    end
    local last = State.live
    State.live = run -- first: after an error below, the next click must not do this again
    if run then
        State.big, State.run, State.tab, State.at, State.sort, State.back.sort = false, run, "sum", 1, "date", false
        if State.farming() ~= run.kind then State.page = "all" end
        bring(run)
    elseif State.run == last then
        State.tab = "sum"
        if not last.id then -- no loot: it is gone
            State.run = Farms.newest(State.farming() or "all")
            if State.farming() then
                State.big = false
                reveal(State.run)
            end
        end
    end
end

-- Has the farm shown the tab "Disenchanting"? Without auction prices there is nothing to compare.
function State.compares() return not MurgoldDB.noCompare and State.run and Farms.priced(State.run) or false end

-- Before the list and the detail are drawn: what the page shows when nothing is chosen, or when the chosen one is gone.
function State.settle()
    if not State.compares() then
        if State.tab == "compare" then State.tab = "sum" end
        if State.big == "compare" then State.big = false end
    end
    State.ses = State.ses or State.firstSession()
    State.all = State.all and Sessions.several() -- the last session of the others was deleted
    State.menu = State.menu and (State.page == "gold" or State.page == "ses" and State.long()) -- a farm that starts leaves the page
    State.history = nil -- after an error below the page is empty, and not that of another character
    if State.page == "ses" and State.long() and State.ses then State.history = History.of(not State.all and State.ses or nil, State.span) end
    if State.page == "mobs" and not (State.mob and Enemies.get(State.mob)) then
        local best = State.mobs()[1]
        State.mob = best and best.npc
    end
    if State.dungeons() and not Dungeons.get(State.place) then
        local best = State.firstPlace()
        State.place = best and best.key
    end
end

-- The middle of the window: one page of sessions, farms, dungeons or enemies, its columns and its pager.
local _, ns = ...
local Skin, Controls, Canvas, State, Farms, Sessions, Purse, Read, Text = ns.Skin, ns.Controls, ns.Canvas, ns.State, ns.Farms, ns.Sessions, ns.Purse, ns.Read, ns.Text
local Search, Dungeons, DungeonGraph, Blocks, Sections, Run = ns.Search, ns.Dungeons, ns.DungeonGraph, ns.Blocks, ns.Sections, ns.Run
local Plot, Sources = ns.Plot, ns.Sources
local money, signed, L, P = ns.Prices.money, ns.Prices.signed, ns.L, ns.P
local List = {}
ns.List = List

local WIDTH = Skin.MIDDLE
local HEAD = 103 -- where the sections start
local TITLES = { ses = "Sessions", all = L("All farms"), places = L("Dungeons"), world = L("Open world"), mobs = L("Enemies") }
local canvas, pager, everyone
local rows = {}
local grown -- the dungeons had the whole page at the last drawing

local function row(index)
    local b = Controls.plate("row", canvas.frame, WIDTH - 28, 54, function() if State.calm() then rows[index].pressed() end end)
    b:SetPoint("TOPLEFT", 14, -HEAD) -- fill moves it; after an error before that it still has a place
    b:HookScript("OnMouseDown", ns.guard(function() b.pressed = b.click end)) -- a drawing before the button goes up may move the rows
    b.light = Skin.light(b, "LEFT", 12, 9)
    b.name, b.sub, b.cells = Skin.label(b, 16, "name"), Skin.label(b, 13, "muted"), {}
    for _, label in ipairs({ b.name, b.sub }) do label:SetJustifyH("LEFT") end
    b.sub:SetPoint("LEFT", 12, -11)
    b.sub:SetWidth(310)
    for i = 1, 3 do b.cells[i] = Skin.number(b, 15, "body") end
    rows[index] = b
    return b
end
-- y: its top. cells: up to three of { text, colour }.
local function fill(index, y, columns, on, live, name, sub, cells, click, paused)
    local b = rows[index] or row(index)
    b:SetPoint("TOPLEFT", 14, -y)
    b:Select(on)
    b.light.show(live, paused ~= nil)
    b.name:SetPoint("LEFT", live and 35 or 12, 9)
    b.name:SetWidth(live and 287 or 310)
    b.name:SetText(name)
    Skin.dress(b.name, 16, on and "nameOn" or "name")
    b.sub:SetText(sub)
    for i, label in ipairs(b.cells) do
        local cell = cells[i]
        label:SetShown(cell ~= nil)
        if cell then
            label:ClearAllPoints()
            label:SetPoint("RIGHT", b, "LEFT", columns[i + 1][3], 0)
            label:SetText(cell[1])
            label:SetTextColor(unpack(Skin.color[cell[2] or "body"]))
        end
    end
    b.click = click
    b:Show()
end

-- What the list shows: how many there are, in words, what to say when there is none or when the search finds none, the field of its order, its columns { key of the order, name,
-- right side }, the ones when farms are compared at vendor prices (vendor), its rows, and one row, given the side of the sessions: chosen, in progress, name, second line, cells, click.
-- sums: for a list in sections, what some lines give together, by number of the cell: { text, colour }.
local FARMS = { count = Text.farms, none = L("No farms. Press Start farm to begin."), lost = L("No farm found."), order = "sort",
    columns = { {}, { "gold", L("Gold (AH)"), 434 }, { nil, L("Vendor gold"), 546 }, { "rate", L("AH per hour"), 646 } },
    vendor = { {}, { "gold", L("Vendor gold"), 500 }, { "rate", L("Vendor per hour"), 646 } } }
function FARMS.sums(runs)
    local all, time = 0, 0
    for _, run in ipairs(runs) do
        local _, seconds, gold = Farms.numbers(run)
        if gold then all, time = all + gold, time + seconds end
    end
    local rate = Run.rate(all, time)
    return { [1] = { time > 0 and money(all) or "—" }, [Sources.kind() == "ah" and 3 or 2] = { rate and money(rate) or "—" } }
end
function FARMS.row(run)
    local live, sum, seconds, gold, rate = run == State.live, Farms.numbers(run)
    local cells = { { gold and money(gold) or "—" }, { rate and money(rate) or "—" } }
    if Sources.kind() == "ah" then table.insert(cells, 2, { money(sum.vendor) }) end
    return run == State.run, live, Text.place(run.place), (live and (run.paused and L("Paused") or L("In progress")) or Text.when(run.start)) .. " · " .. Text.duration(seconds) .. " · " .. Text.who(run),
        cells, function() State.set("run", run) end, run.paused
end

local SESSIONS = { count = function(count) return P(count, "%1 session", "%1 sessions") end, none = "", lost = L("No session found."),
    columns = { { nil, L("Character") }, { nil, L("Earned"), 430 }, { nil, L("Spent"), 534 }, { nil, L("Result"), 646 } } }
-- shortcut: no copper from 1000g on, as six digits leave no room for it in a column.
local function beside(copper, result) return money(copper, copper < 10000000 and result or nil) end
function SESSIONS.sums(list)
    local came, went = 0, 0
    for _, ses in ipairs(list) do
        local earned, spent = Purse.totals(ses)
        came, went = came + Purse.sum(earned), went + Purse.sum(spent)
    end
    return { { beside(came, came - went) }, { beside(went, came - went) }, { signed(came - went), Blocks.tint(came - went) } }
end
function SESSIONS.row(ses, side)
    local earned, spent = Purse.totals(ses)
    earned, spent = Purse.sum(earned), Purse.sum(spent)
    local live, with = ses == Purse.current(), #Sessions.farms(ses)
    local when, name = live and L("In progress") or Text.when(ses.start), Text.who(ses)
    if side == "mine" then when, name = live and when, live and L("Now") or when end
    return ses == State.ses and not State.all, live, name,
        (when and when .. " · " or "") .. Text.duration(Purse.length(ses)) .. (with > 0 and " · " .. Text.farms(with) or ""),
        { { beside(earned, earned - spent) }, { beside(spent, earned - spent) }, { signed(earned - spent), Blocks.tint(earned - spent) } }, function() State.set("ses", ses) end
end

local ENEMIES = { count = function(count) return P(count, "%1 enemy", "%1 enemies") end, none = L("No enemies. They come from the farms you record."), order = "mobSort",
    columns = { { nil, L("Enemy") }, { "gold", L("Gold (AH)"), 444 }, { "looted", L("Looted"), 534 }, { "each", L("Per corpse"), 646 } },
    vendor = { { nil, L("Enemy") }, { "gold", L("Vendor gold"), 444 }, { "looted", L("Looted"), 534 }, { "each", L("Per corpse"), 646 } } }
ENEMIES.all = State.mobs
function ENEMIES.row(enemy)
    local places = {}
    for index, place in ipairs(enemy.places) do places[index] = Text.place(place[1]) end
    return enemy.npc == State.mob, false, Read.npcName(enemy.npc), table.concat(places, ", "),
        { { enemy.priced and money(enemy.gold) or "—" }, { enemy.looted }, { enemy.priced and enemy.each and money(enemy.each) or "—" } }, function() State.set("mob", enemy.npc) end
end

local DUNGEONS = { lost = L("No dungeon found."), none = L("No dungeons. Finish a farm in a dungeon to see it here."), order = "placeSort",
    columns = { {}, { "count", "Farms", 414 }, { "gold", L("AH per farm"), 526 }, { "rate", L("AH per hour"), 646 } },
    vendor = { {}, { "count", "Farms", 374 }, { "gold", L("Vendor per farm"), 500 }, { "rate", L("Vendor per hour"), 646 } } }
DUNGEONS.all = State.places
function DUNGEONS.row(one)
    local usual, tint = one.usual, one.few and "muted" or "body"
    return one.key == State.place, false, one.place, (one.grouped and L("In a group") or L("Solo")) .. (usual and not one.few and " · " .. L("%1 usually", Text.duration(usual.seconds)) or "") .. (one.few and (usual or #one.farms < Dungeons.ENOUGH) and " · " .. L("too few farms") or ""),
        { { #one.farms, tint }, { usual and money(usual.gold) or "—", tint }, { usual and money(usual.rate) or "—", tint } }, function() State.set("place", one.key) end
end

local bands = {}
local function band(index)
    local b = CreateFrame("Button", nil, canvas.frame)
    bands[index] = b
    b:SetSize(WIDTH - 28, Sections.BAND - 5)
    b:SetPoint("TOPLEFT", 14, -HEAD)
    Skin.try(Skin.art.section, b)
    Skin.fill(b:CreateTexture(nil, "HIGHLIGHT"), "text", .06):SetAllPoints(b)
    b.canvas = Canvas.new(CreateFrame("Frame", nil, b))
    b.canvas.frame:SetAllPoints(b)
    b:SetScript("OnMouseDown", ns.guard(function() b.pressed = b.key end)) -- a drawing before the button goes up may move the bands
    Controls.click(b, function() if b.pressed then State.fold(b.pressed) end end)
    return b
end
-- The name of a section, how many lines it has and what they give together: that stays while it is closed.
local function drawBand(index, kind, columns, part)
    local b, of = bands[index] or band(index), part.of
    b.key = of.key
    b:SetPoint("TOPLEFT", 14, -HEAD - part.y)
    b.canvas:draw(function(c)
        if State.closed(of.key) then c:text("›", 11, 12, 17, "caption") else c:glyph("down", 9, 10, 8, "caption") end
        local left = WIDTH -- where the first total begins
        for i, sum in pairs(kind.sums(of.list)) do
            local right = columns[i + 1][3]
            left = math.min(left, right - math.ceil(c:number(sum[1], right, 14, 13, sum[2] or "caption", "RIGHT"):GetStringWidth()))
        end
        local count = kind.count(#of.list) .. (part.more and "  ·  " .. L("continued") or "")
        local how = of.how ~= "" and 8 + math.ceil(Plot.width(of.how, 14, "heading")) or 0
        local wide = math.min(math.ceil(Plot.width(of.name, 14, "heading")), left - 12 - math.ceil(Plot.width(count, 13, "muted")) - 12 - how - 26) -- a long name is cut, never what follows it
        c:text(of.name, 26, 14, 14, "heading", "LEFT", wide)
        c:text(of.how, 34 + wide, 14, 14, "heading")
        c:text(count, 38 + wide + how, 14, 13, "muted")
    end)
    b:Show()
end

-- Beside the title of the dungeons, from x: how many the game still gives this hour. false when there is nothing to tell.
local function drawLeft(c, x)
    local left, minutes, guess, why = ns.Lockout.left()
    if not left then return false end
    local dot, middle = unpack(Skin.art.beside)
    local words = minutes and L("next in ~%1 min", minutes) or P(left, "1 left this hour", "%1 left this hour")
    local tint = guess and "few" or minutes and "none" or left < 3 and "few" or "enough"
    c:text("·", x, dot, 17, "caption")
    if why then c:area(x + 10, middle - 12, 26 + c:unsure(words, x + 14, middle, 14, tint):GetStringWidth(), 24, nil, why).wash:Hide() else c:text(words, x + 14, middle, 14, tint) end
    return true
end

local OTHERS = { ses = SESSIONS, mobs = ENEMIES }
function List.draw()
    local kind = State.dungeons() and DUNGEONS or OTHERS[State.page] or FARMS
    local columns = Sources.kind() == "vendor" and kind.vendor or kind.columns
    local list, side, count, pages, parts
    if kind.sums then
        parts, count, side = State.sections()
        pages = #parts
    else
        list = kind.all()
        count, pages = #list, math.max(1, math.ceil(#list / State.per()))
    end
    State.at = math.max(1, math.min(State.at, pages))
    -- Before the lines: one that cannot be drawn must not leave the arrows of the page before
    pager.text:SetText(L("%1 of %2", State.at, pages))
    pager.back:SetEnabled(State.at > 1)
    pager.next:SetEnabled(State.at < pages)
    local order, switch = kind.order and State[kind.order], nil
    if side then
        switch = { { L("This character"), side == "mine", function() State.turn("mine") end }, { L("Other characters"), side == "others", function() State.turn("others") end } }
    elseif State.page ~= "ses" and State.page ~= "mobs" then
        local way = State.way(State.page)
        switch = { { L("By date"), way == "date", function() State.arrange("date") end }, { L("By place"), way == "place", function() State.arrange("place") end } }
    end
    canvas:draw(function(c)
        local x = 20 + c:text(TITLES[State.page], 20, 31, 25, "page"):GetStringWidth()
        -- Before the search field there is room for one of the two: how many farms a search found comes first. No number of dungeons: one that is farmed both ways has two lines
        local told = State.page == "places" and not (kind.count and State.find.places) and drawLeft(c, x + 10)
        if kind.count and not told then c:text(kind.count(count), x + 14, 33, 14, "caption") end
        if switch then Blocks.choices(c, 14, 81, switch) end -- in place of the name of the first column
        for index = switch and 2 or 1, #columns do
            local column = columns[index]
            local on, right = column[1] and column[1] == order, column[3] and column[3] + 14
            local mark = on and 13 or 0 -- room for the arrow
            local text = c:text(column[2], right and right - mark or 26, 82, 13, on and "columnOn" or "column", right and "RIGHT" or "LEFT")
            local width = text:GetStringWidth()
            if column[1] then
                if on then c:glyph("down", right and right - 8 or 30 + width, 79, 6, "title", State.back[kind.order]) end
                local back = on and not State.back[kind.order]
                c:area(right and right - mark - width - 4 or 22, 70, width + mark + 8, 24, function() -- no wider: the next column is close
                    State.order(kind.order, column[1], back) end).same = column -- pressed twice quickly: the other way round
            end
        end
        c:rect(14, 97, WIDTH - 28, 1, "columnLine", 0)
        if count == 0 then
            local none = State.find[State.page] and kind.lost or State.page == "places" and DUNGEONS.none or kind.none
            if none ~= FARMS.none or not State.live then c:text(none, WIDTH / 2, 190, 14, "muted", "CENTER") end -- a farm of the open world may have gone into a dungeon
        end
    end)
    Skin.try(DungeonGraph.show, State.dungeons() and count > 0 and Dungeons.get(State.place) or nil) -- before the lines: after an error in one it must not stay over them
    local used, titles = 0, 0
    local function line(one, y)
        used = used + 1
        fill(used, y, columns, kind.row(one, side))
    end
    if parts then
        for _, part in ipairs(parts[State.at]) do
            titles = titles + 1
            drawBand(titles, kind, columns, part)
            for i = part.from, part.to do line(part.of.list[i], HEAD + part.y + Sections.BAND + (i - part.from) * Sections.ROW) end
        end
    else
        local per = State.per()
        for i = (State.at - 1) * per + 1, math.min(count, State.at * per) do line(list[i], 101 + used * Sections.ROW) end -- 3 below the line under the names
    end
    for i = used + 1, #rows do rows[i]:Hide() end
    for i = titles + 1, #bands do bands[i]:Hide() end
    if grown == false and State.dungeons() and MurgoldDB.noGraph then
        for i = 5, #rows do if rows[i]:IsShown() then Skin.arrive(rows[i]) end end
    end
    grown = MurgoldDB.noGraph and true or false
    everyone:SetShown(side ~= nil and not State.all)
    everyone.back:SetShown(side ~= nil and State.all)
    Search.place(side and 186 or 0)
end

-- At the right of the title, over the sessions.
local function button(frame, make, caption, on, about)
    local b = make(frame, 176, 30, caption, function() State.everyone(on) end)
    b:SetPoint("TOPRIGHT", -20, -16)
    Controls.hint(b, caption, about)
    return b
end

function List.build(frame)
    Skin.fill(frame:CreateTexture(nil, "BACKGROUND"), "mid"):SetAllPoints(frame)
    canvas = Canvas.new(frame)
    Skin.try(DungeonGraph.build, frame)
    everyone = button(frame, Controls.main, L("All characters"), true, L("The gold earned and spent by all your characters,\ntogether in one place, and how it changed."))
    everyone.back = button(frame, Controls.second, L("Back to the session"), false, L("Shows the session chosen in the list again."))
    Search.build(frame)
    pager = { next = Controls.arrow(frame, "›", function() State.set("at", State.at + 1) end), back = Controls.arrow(frame, "‹", function() State.set("at", State.at - 1) end) }
    pager.next:SetPoint("BOTTOMRIGHT", -14, 9)
    pager.text = Skin.label(frame, 14, "body")
    pager.text:SetPoint("RIGHT", pager.next, "LEFT", -12, 0)
    pager.back:SetPoint("RIGHT", pager.text, "LEFT", -12, 0)
end

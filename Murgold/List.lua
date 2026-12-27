-- The middle of the window: one page of sessions, farms, dungeons or enemies, its columns and its pager.
local _, ns = ...
local Skin, Controls, Canvas, State, Farms, Enemies, Sessions, Purse, Read, Text = ns.Skin, ns.Controls, ns.Canvas, ns.State, ns.Farms, ns.Enemies, ns.Sessions, ns.Purse, ns.Read, ns.Text
local Search, Dungeons, DungeonGraph = ns.Search, ns.Dungeons, ns.DungeonGraph
local money, signed = ns.Prices.money, ns.Prices.signed
local List = {}
ns.List = List

local WIDTH = 686
local TITLES = { ses = "Sessions", all = "Tous les farms", places = "Donjons", world = "Monde ouvert", mobs = "Ennemis" }
local canvas, pager, everyone
local rows = {}

local function row(index)
    local b = Controls.plate("row", canvas.frame, WIDTH - 28, 54, function() rows[index].pressed() end)
    b:HookScript("OnMouseDown", function() b.pressed = b.click end) -- a drawing before the button goes up may move the rows
    b:SetPoint("TOPLEFT", 14, -98 - (index - 1) * 56)
    b.dot = b:CreateTexture(nil, "OVERLAY")
    b.dot:SetSize(9, 9)
    b.dot:SetPoint("LEFT", 12, 9)
    Skin.glyph(b.dot, "dot", "record")
    b.name, b.sub, b.cells = Skin.label(b, 16, "name"), Skin.label(b, 13, "muted"), {}
    for _, label in ipairs({ b.name, b.sub }) do label:SetJustifyH("LEFT") end
    b.sub:SetPoint("LEFT", 12, -11)
    b.sub:SetWidth(310)
    for i = 1, 3 do b.cells[i] = Skin.number(b, 15, "body") end
    rows[index] = b
    return b
end
-- cells: three of { text, colour }.
local function fill(index, columns, on, live, name, sub, cells, click)
    local b = rows[index] or row(index)
    b:Select(on)
    b.dot:SetShown(live)
    b.name:SetPoint("LEFT", live and 28 or 12, 9)
    b.name:SetWidth(live and 294 or 310)
    b.name:SetText(name)
    Skin.dress(b.name, 16, on and "nameOn" or "name")
    b.sub:SetText(sub)
    for i, cell in ipairs(cells) do
        b.cells[i]:ClearAllPoints()
        b.cells[i]:SetPoint("RIGHT", b, "LEFT", columns[i + 1][3], 0)
        b.cells[i]:SetText(cell[1])
        b.cells[i]:SetTextColor(unpack(Skin.color[cell[2] or "body"]))
    end
    b.click = click
    b:Show()
end

-- What the list shows: the word for one, what to say when there is none or when the search finds none, the field of its order, its columns { key of the order, name,
-- right side }, its rows, and one row: chosen, in progress, name, second line, cells, click.
local FARMS = { one = " farm", none = "Aucun farm. Appuie sur Start farm pour commencer.", order = "sort",
    columns = { { "date", "Date" }, { "ah", "Or (HV)", 434 }, { nil, "Or vendeur", 546 }, { "rate", "HV par heure", 646 } } }
function FARMS.all() return State.farms(State.page) end
function FARMS.row(run)
    local live, sum, seconds, ah, rate = run == State.live, Farms.numbers(run)
    return run == State.run, live, run.place, (live and "En cours" or Text.when(run.start)) .. " · " .. Text.duration(seconds) .. " · " .. Text.who(run),
        { { ah and money(ah) or "—" }, { money(sum.vendor) }, { rate and money(rate) or "—" } }, function() State.set("run", run) end
end

local SESSIONS = { one = " session", none = "", lost = "Aucun personnage trouvé.", columns = { { nil, "Personnage" }, { nil, "Gagné", 430 }, { nil, "Dépensé", 534 }, { nil, "Résultat", 646 } }, all = State.sessions }
function SESSIONS.row(ses)
    local earned, spent = Purse.totals(ses)
    earned, spent = Purse.sum(earned), Purse.sum(spent)
    local live, with = ses == Purse.current(), #Sessions.farms(ses)
    return ses == State.ses and not State.all, live, Text.who(ses),
        (live and "En cours" or Text.when(ses.start)) .. " · " .. Text.duration(Purse.length(ses)) .. (with > 0 and " · " .. with .. (with > 1 and " farms" or " farm") or ""),
        { { money(earned) }, { money(spent) }, { signed(earned - spent), earned < spent and "down" or "up" } }, function() State.set("ses", ses) end
end

local ENEMIES = { one = " ennemi", none = "Aucun ennemi. Ils viennent des farms que tu notes.", order = "mobSort",
    columns = { { nil, "Ennemi" }, { "ah", "Or (HV)", 444 }, { "looted", "Fouillés", 534 }, { "each", "Par cadavre", 646 } } }
ENEMIES.all = State.mobs
function ENEMIES.row(enemy)
    local places = {}
    for index, place in ipairs(enemy.places) do places[index] = place[1] end
    return enemy.npc == State.mob, false, Read.npcName(enemy.npc), table.concat(places, ", "),
        { { enemy.priced and money(enemy.ah) or "—" }, { enemy.looted }, { enemy.priced and enemy.each and money(enemy.each) or "—" } }, function() State.set("mob", enemy.npc) end
end

local DUNGEONS = { lost = "Aucun donjon trouvé.", none = "Aucun donjon. Termine un farm dans un donjon pour le voir ici.", order = "placeSort",
    columns = { { nil, "Donjon" }, { "count", "Farms", 414 }, { "ah", "HV par farm", 526 }, { "rate", "HV par heure", 646 } } }
DUNGEONS.all = State.places
function DUNGEONS.row(one)
    local usual, tint = one.usual, one.few and "muted" or "body"
    return one.key == State.place, false, one.place, (one.grouped and "En groupe" or "Seul") .. (usual and " · " .. Text.duration(usual.seconds) .. " d'habitude" or "") .. (one.few and " · trop peu de farms" or ""),
        { { #one.farms, tint }, { usual and money(usual.ah) or "—", tint }, { usual and money(usual.rate) or "—", tint } }, function() State.set("place", one.key) end
end

local KINDS = { ses = SESSIONS, mobs = ENEMIES, places = DUNGEONS } -- the other pages are farms
function List.draw()
    local kind = KINDS[State.page] or FARMS
    local list, order = kind.all(), kind.order and State[kind.order]
    local per = State.per()
    local pages = math.max(1, math.ceil(#list / per))
    State.at = math.min(State.at, pages)
    canvas:draw(function(c)
        local label = c:text(TITLES[State.page], 20, 31, 25, "page")
        if kind.one then c:text(#list .. kind.one .. (#list > 1 and "s" or ""), 34 + label:GetStringWidth(), 33, 14, "caption") end -- a dungeon farmed both ways has two lines
        for _, column in ipairs(kind.columns) do
            local on, right = column[1] and column[1] == order, column[3] and column[3] + 14
            local text = c:text(column[2], right and right - (on and 13 or 0) or 26, 82, 13, on and "columnOn" or "column", right and "RIGHT" or "LEFT")
            local width = text:GetStringWidth()
            if column[1] then
                if on then c:glyph("down", right and right - 8 or 30 + width, 79, 6, "title", State.back[kind.order]) end
                local back = on and not State.back[kind.order] -- now: a farm that starts before the button goes up changes the order
                c:area(right and right - width - 16 or 22, 70, width + 20, 24, function() State.order(kind.order, column[1], back) end)
            end
        end
        c:rect(14, 97, WIDTH - 28, 1, "columnLine", 0)
        if #list == 0 then c:text(State.find[State.page] and kind.lost or kind.none, WIDTH / 2, 190, 14, "muted", "CENTER") end
    end)
    Skin.try(DungeonGraph.show, State.page == "places" and Dungeons.get(State.place) or nil) -- before the lines: after an error in one it must not stay over them
    for i = 1, math.max(per, #rows) do
        local one = i <= per and list[(State.at - 1) * per + i]
        if one then fill(i, kind.columns, kind.row(one)) elseif rows[i] then rows[i]:Hide() end
    end
    local offered = State.page == "ses" and Sessions.several()
    everyone:SetShown(offered and not State.all)
    everyone.back:SetShown(offered and State.all)
    Search.place(offered and 186 or 0)
    pager.text:SetText(State.at .. " sur " .. pages)
    pager.back:SetEnabled(State.at > 1)
    pager.next:SetEnabled(State.at < pages)
end

-- At the right of the title, over the sessions.
local function button(frame, make, caption, on, about)
    local b = make(frame, 176, 30, caption, function() State.everyone(on) end)
    b:SetPoint("TOPRIGHT", -20, -16)
    Controls.tip(b, function(tip)
        tip:SetText(caption)
        tip:AddLine(about, unpack(Skin.color.tip))
    end)
    return b
end

function List.build(frame)
    Skin.fill(frame:CreateTexture(nil, "BACKGROUND"), "mid"):SetAllPoints(frame)
    canvas = Canvas.new(frame)
    Skin.try(DungeonGraph.build, frame)
    everyone = button(frame, Controls.main, "Tous les personnages", true, "L'or gagné et dépensé par tous tes personnages,\nréuni au même endroit, avec son évolution.")
    everyone.back = button(frame, Controls.second, "Revenir à la session", false, "Montre à nouveau la session choisie dans la liste.")
    Search.build(frame)
    pager = { next = Controls.second(frame, 22, 22, "›", function() State.set("at", State.at + 1) end), back = Controls.second(frame, 22, 22, "‹", function() State.set("at", State.at - 1) end) }
    pager.next:SetPoint("BOTTOMRIGHT", -22, 12)
    pager.text = Skin.label(frame, 14, "body")
    pager.text:SetPoint("RIGHT", pager.next, "LEFT", -12, 0)
    pager.back:SetPoint("RIGHT", pager.text, "LEFT", -12, 0)
end

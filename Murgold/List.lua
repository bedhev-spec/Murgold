-- The middle of the window: one page of farms or sessions, its columns and its pager.
local _, ns = ...
local Skin, Controls, Canvas, State, Farms, Sessions, Purse, Text = ns.Skin, ns.Controls, ns.Canvas, ns.State, ns.Farms, ns.Sessions, ns.Purse, ns.Text
local money, signed = ns.Prices.money, ns.Prices.signed
local List = {}
ns.List = List

local WIDTH = 686
local PER = 8 -- rows of a page
local TITLES = { ses = "Sessions", all = "Tous les farms", dungeon = "Donjons", world = "Monde ouvert" }
local canvas, pager
local rows = {}

local COLUMNS = {
    farms = { { "date", "Date" }, { "ah", "Or (HV)", 434 }, { nil, "Or vendeur", 546 }, { "rate", "HV par heure", 646 } },
    ses = { { nil, "Personnage" }, { nil, "Gagné", 430 }, { nil, "Dépensé", 534 }, { nil, "Résultat", 646 } },
}
local function row(index)
    local b = Controls.plate(canvas.frame, WIDTH - 28, 54, function() rows[index].pressed() end)
    b:HookScript("OnMouseDown", function() b.pressed = b.click end) -- a drawing before the button goes up may move the rows
    b:SetPoint("TOPLEFT", 14, -98 - (index - 1) * 56)
    b.dot = b:CreateTexture(nil, "OVERLAY")
    b.dot:SetSize(9, 9)
    b.dot:SetPoint("LEFT", 12, 9)
    Skin.glyph(b.dot, "dot", "record")
    b.name, b.sub, b.cells = Skin.label(b, 16), Skin.label(b, 13, "muted"), {}
    for _, label in ipairs({ b.name, b.sub }) do label:SetJustifyH("LEFT") end
    b.sub:SetPoint("LEFT", 12, -11)
    b.sub:SetWidth(310)
    for i = 1, 3 do b.cells[i] = Skin.number(b, 15, "body") end
    rows[index] = b
    return b
end
-- cells: three of { text, colour }.
local function fill(index, on, live, name, sub, cells, columns, click)
    local b = rows[index] or row(index)
    b:Select(on)
    b.dot:SetShown(live)
    b.name:SetPoint("LEFT", live and 28 or 12, 9)
    b.name:SetWidth(live and 294 or 310)
    b.name:SetText(name)
    b.name:SetTextColor(unpack(Skin.color[on and "text" or "title"]))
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

function List.draw()
    local onSessions = State.page == "ses"
    local list, columns = onSessions and Sessions.list() or Farms.list(State.page, State.sort), COLUMNS[onSessions and "ses" or "farms"]
    local pages = math.max(1, math.ceil(#list / PER))
    State.at = math.min(State.at, pages)
    canvas:draw(function(c)
        local label = c:text(TITLES[State.page], 20, 31, 25, "title")
        c:text(#list .. (onSessions and " session" or " farm") .. (#list > 1 and "s" or ""), 34 + label:GetStringWidth(), 33, 14, "caption")
        for _, column in ipairs(columns) do
            local on, right = column[1] == State.sort, column[3] and column[3] + 14
            local text = c:text(column[2], right and right - (on and 13 or 0) or 26, 82, 13, on and "title" or "caption", right and "RIGHT" or "LEFT")
            local width = text:GetStringWidth()
            if column[1] then
                if on then c:glyph("down", right and right - 8 or 30 + width, 79, 6, "title") end
                c:area(right and right - width - 16 or 22, 70, width + 20, 24, function() State.set("sort", column[1]) end)
            end
        end
        if #list == 0 then c:text("Aucun farm. Appuie sur Start farm pour commencer.", WIDTH / 2, 190, 14, "muted", "CENTER") end
    end)
    for i = 1, PER do
        local one = list[(State.at - 1) * PER + i]
        if not one then
            if rows[i] then rows[i]:Hide() end
        elseif onSessions then
            local earned, spent = Purse.totals(one)
            earned, spent = Purse.sum(earned), Purse.sum(spent)
            local live, with = one == Purse.current(), #Sessions.farms(one)
            fill(i, one == State.ses, live, Text.who(one),
                (live and "En cours" or Text.when(one.start)) .. " · " .. Text.duration(Purse.length(one)) .. (with > 0 and " · " .. with .. (with > 1 and " farms" or " farm") or ""),
                { { money(earned) }, { money(spent) }, { signed(earned - spent), earned < spent and "down" or "up" } }, columns,
                function() State.set("ses", one) end)
        else
            local run, live, sum, seconds, ah, rate = one, one == State.live, Farms.numbers(one)
            fill(i, run == State.run, live, run.place,
                (live and "En cours" or Text.when(run.start)) .. " · " .. Text.duration(seconds) .. " · " .. Text.who(run),
                { { ah and money(ah) or "—" }, { money(sum.vendor) }, { rate and money(rate) or "—" } }, columns,
                function() State.set("run", run) end)
        end
    end
    pager.text:SetText(State.at .. " sur " .. pages)
    pager.back:SetEnabled(State.at > 1)
    pager.next:SetEnabled(State.at < pages)
end

function List.build(frame)
    Skin.fill(frame:CreateTexture(nil, "BACKGROUND"), "list", .55):SetAllPoints(frame)
    canvas = Canvas.new(frame)
    pager = { next = Controls.dark(frame, 28, 28, "›", function() State.set("at", State.at + 1) end), back = Controls.dark(frame, 28, 28, "‹", function() State.set("at", State.at - 1) end) }
    pager.next:SetPoint("BOTTOMRIGHT", -22, 9)
    pager.text = Skin.label(frame, 14, "body")
    pager.text:SetPoint("RIGHT", pager.next, "LEFT", -12, 0)
    pager.back:SetPoint("RIGHT", pager.text, "LEFT", -12, 0)
end

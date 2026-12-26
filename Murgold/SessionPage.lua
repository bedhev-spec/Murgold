-- The detail of the gold: one session, or all the sessions of a character over time, with their graphs.
local _, ns = ...
local Blocks, State, Graph, Sessions, Purse, Run, Text = ns.Blocks, ns.State, ns.Graph, ns.Sessions, ns.Purse, ns.Run, ns.Text
local money, signed, paint = ns.Prices.money, ns.Prices.signed, ns.Skin.paint
local COLUMN = Blocks.COLUMN
local SessionPage = {}
ns.SessionPage = SessionPage

local function whose() return State.all and "Tous les personnages" or Text.who(State.ses) end
SessionPage.whose = whose

local BARS = { day = "Par jour", week = "Par semaine", month = "Par mois" }
local LONG = {}
function LONG.gold(of)
    return { id = "gold", title = State.all and "Or de tes personnages" or "Or du personnage", key = Blocks.key({}), draw = function(c, x, y, big) return Graph.gold(c, x, y, of, big) end }
end
function LONG.bars(of)
    return { id = "bars", title = BARS[of.unit], key = Blocks.key({ { "gain", "Gagné", true }, { "loss", "Dépensé", true }, { "text", "Résultat" } }),
        draw = function(c, x, y, big) return Graph.bars(c, x, y, of, big) end }
end

-- What is shown large: its title, its key and how to draw it.
function SessionPage.graph()
    if State.long() then
        local shown = LONG[State.history.open and State.graph or "bars"](State.history)
        shown.name, shown.about = whose(), "Depuis le " .. Text.date(State.history.from)
        return shown
    end
    local of, farms = State.ses, Sessions.farms(State.ses)
    return { title = "Depuis la connexion", key = Blocks.key(#farms > 0 and { { "bandKey", "Farm enregistré", true } } or {}), name = Text.who(of),
        about = Text.when(of.start) .. " · " .. Text.duration(Purse.length(of)),
        draw = function(c, x, y, big) return Graph.session(c, x, y, of, farms, big) end }
end

-- Earned and spent by reason, side by side.
local function reasons(c, y, earned, spent)
    c:text("D'où vient l'or", 0, y + 18, 14, "heading")
    y = y + 30
    local low = y
    for index, side in ipairs({ { "Gagné", earned }, { "Dépensé", spent } }) do
        local x, at = (index - 1) * COLUMN, y + 22
        c:text(side[1], x, y + 10, 13, "caption")
        c:number(money(Purse.sum(side[2])), x + 156, y + 10, 14, "total", "RIGHT")
        c:rect(x, y + 20, 156, 1, "line", 0)
        local rows = Purse.rows(side[2], index)
        if #rows == 0 then rows[1] = { name = "Rien" } end
        for _, one in ipairs(rows) do
            c:text(one.name, x, at + 11, 12, "muted")
            if one.copper then c:number(money(one.copper), x + 156, at + 11, 13, "part", "RIGHT") end
            at = at + 18
        end
        low = math.max(low, at)
    end
    return low
end

-- The result over some seconds, with what it makes per hour.
local function result(net, seconds)
    local rate = Run.rate(net, seconds)
    local perHour, why = Blocks.average(rate, rate and signed(rate))
    return { "Résultat", signed(net), net < 0 and "down" or "up", { perHour .. " " .. paint("par heure", "muted"), why } }
end
local function owned(live, now, before, when)
    return { live and "Or maintenant" or "Or à la déconnexion", now and money(now) or "—", "text", { (before and money(before) or "—") .. " " .. paint(when, "muted") } }
end

function SessionPage.one(c)
    local of = State.ses
    local earned, spent = Purse.totals(of)
    local y = Blocks.figures(c, { result(Purse.sum(earned) - Purse.sum(spent), Purse.length(of)), owned(of == Purse.current(), of.to, of.from, "à la connexion") })
    return reasons(c, Blocks.graph(c, y, SessionPage.graph()), earned, spent)
end

-- All the sessions of the character, or of all of them, as one.
function SessionPage.days(c)
    local of, now = State.history, Purse.current()
    local y = Blocks.figures(c, { result(Purse.sum(of.earned) - Purse.sum(of.spent), of.seconds), owned(State.all or now and now.guid == State.ses.guid, of.close, of.open, "au début") })
    c:text(of.count .. (of.count > 1 and " sessions" or " session") .. " · " .. Text.duration(of.seconds) .. " de jeu", 0, y + 9, 13, "muted")
    y = y + 20
    if of.open then y = Blocks.graph(c, y, LONG.gold(of)) end
    if State.all and #of.owners > 0 then
        c:text("Par personnage", 0, y + 18, 14, "heading")
        y = y + 30
        for _, one in ipairs(of.owners) do
            Blocks.row(c, y + 9, one.name, money(one.copper), 13)
            y = y + 20
        end
        y = y - 2
    end
    return reasons(c, Blocks.graph(c, y, LONG.bars(of)), of.earned, of.spent)
end

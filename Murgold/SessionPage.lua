-- The detail of the gold: one session, the last 30 days, their graphs.
local _, ns = ...
local Blocks, State, Graph, Sessions, Purse, Run, Text = ns.Blocks, ns.State, ns.Graph, ns.Sessions, ns.Purse, ns.Run, ns.Text
local money, signed, paint = ns.Prices.money, ns.Prices.signed, ns.Skin.paint
local COLUMN = Blocks.COLUMN
local SessionPage = {}
ns.SessionPage = SessionPage

-- Its title, its key and how to draw it, small or large.
function SessionPage.graph()
    if State.sesTab == "days" then
        return { title = "Par jour", key = Blocks.key({ { "gain", "Gagné", true }, { "loss", "Dépensé", true }, { "text", "Résultat" } }),
            name = "30 derniers jours", about = State.all and "Tous" or Text.who(State.ses),
            draw = function(c, x, y, big) return Graph.days(c, x, y, State.days, big) end }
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

function SessionPage.one(c)
    local of = State.ses
    local earned, spent = Purse.totals(of)
    local net = Purse.sum(earned) - Purse.sum(spent)
    local rate = Run.rate(net, Purse.length(of))
    local perHour, why = Blocks.average(rate, rate and signed(rate))
    local y = Blocks.figures(c, {
        { "Résultat", signed(net), net < 0 and "down" or "up", { perHour .. " " .. paint("par heure", "muted"), why } },
        { of == Purse.current() and "Or maintenant" or "Or à la déconnexion", of.to and money(of.to) or "—", "text",
            { (of.from and money(of.from) or "—") .. " " .. paint("à la connexion", "muted") } },
    })
    return reasons(c, Blocks.graph(c, y, SessionPage.graph()), earned, spent)
end

function SessionPage.days(c)
    local net = Purse.sum(State.earned) - Purse.sum(State.spent)
    local y = Blocks.figures(c, { { "Résultat", signed(net), net < 0 and "down" or "up" } })
    return reasons(c, Blocks.graph(c, y, SessionPage.graph()), State.earned, State.spent)
end

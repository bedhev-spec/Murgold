-- What Murgold says in chat: the result of a farm, the session in progress.
local _, ns = ...
local Read, Run, Purse, Reasons, money, signed = ns.Read, ns.Run, ns.Purse, ns.Reasons, ns.Prices.money, ns.Prices.signed
local say, duration = ns.Text.say, ns.Text.duration
local Report = {}
ns.Report = Report

-- The result of a farm that was stopped. unpriced: items whose price the game could not tell yet.
function Report.farm(done, unpriced)
    local sum = Run.totals(done)
    local rate = Run.rate(sum.ah, done.seconds)
    local perHour = rate and " (" .. money(rate) .. " par heure)" or ""
    say(done.place .. ", " .. duration(done.seconds) .. ".")
    say("Or estimé avec HV : " .. (Auctionator and money(sum.ah) .. perHour or "—, Auctionator n'est pas chargé") .. ".")
    local missing = 0
    for _, item in ipairs(done.items) do
        if item.vendor and not item.ah and not item.unsellable then missing = missing + 1 end
    end
    if Auctionator and missing > 0 then say(missing .. " objet(s) sans prix HV, comptés au vendeur.") end
    say("Or via vendeur : " .. money(sum.vendor) .. ", dont pièces " .. money(sum.coin) .. ".")
    if done.repair > 0 then say("Réparations causées par ce farm : " .. money(done.repair) .. ", non déduites.") end
    if unpriced > 0 then say(unpriced .. " objet(s) sans prix : le jeu ne les avait pas encore chargés.") end
    local best = {}
    for index, part in pairs(sum.from) do
        local from = done.from[index]
        if from.npc then best[#best + 1] = { name = Read.npcName(from.npc) .. " x" .. from.looted, ah = part.ah } end
    end
    table.sort(best, function(a, b) return a.ah > b.ah end)
    local names = {}
    for i = 1, math.min(3, #best) do names[i] = best[i].name .. " " .. money(best[i].ah) end
    if #names > 0 then say("Ennemis les plus rentables : " .. table.concat(names, ", ") .. ".") end
end

local function side(title, list, index)
    local rows = Purse.rows(list, index)
    for i, row in ipairs(rows) do rows[i] = row.name .. " " .. money(row.copper) end
    say(title .. " " .. money(Purse.sum(list)) .. (#rows > 0 and " : " .. table.concat(rows, ", ") or "") .. ".")
end

-- /murgold gold. A change that still waits for its reason is waited for.
function Report.session(waited)
    local session = Purse.current()
    if not session then return end
    if not waited and Reasons.waiting() then return C_Timer.After(2.5, function() Report.session(true) end) end
    local earned, spent = Purse.totals(session)
    say("Session en cours : " .. signed(Purse.sum(earned) - Purse.sum(spent)) .. " en " .. duration(time() - session.start) .. ".")
    side("Gagné", earned, 1)
    side("Dépensé", spent, 2)
end

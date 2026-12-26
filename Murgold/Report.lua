-- What Murgold says in chat of the session in progress.
local _, ns = ...
local Purse, Reasons, money, signed = ns.Purse, ns.Reasons, ns.Prices.money, ns.Prices.signed
local say, duration = ns.Text.say, ns.Text.duration
local Report = {}
ns.Report = Report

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

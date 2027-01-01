-- What Murgold says in chat of the session in progress.
local _, ns = ...
local Purse, Reasons, money, signed = ns.Purse, ns.Reasons, ns.Prices.money, ns.Prices.signed
local say, duration, L = ns.Text.say, ns.Text.duration, ns.L
local Report = {}
ns.Report = Report

local function side(title, list, index, net)
    local rows = Purse.rows(list, index)
    for i, row in ipairs(rows) do rows[i] = row.name .. " " .. money(row.copper) end
    local total = title .. " " .. money(Purse.sum(list), net)
    say((#rows > 0 and L("%1: %2", total, table.concat(rows, ", ")) or total) .. ".")
end

-- /murgold gold. A change that still waits for its reason is waited for.
function Report.session(waited)
    local session = Purse.current()
    if not session then return end
    if not waited and Reasons.waiting() then return C_Timer.After(2.5, ns.guard(function() Report.session(true) end)) end
    local earned, spent = Purse.totals(session)
    local net = Purse.sum(earned) - Purse.sum(spent)
    say(L("Current session: %1 in %2.", signed(net), duration(Purse.length(session))))
    side(L("Earned"), earned, 1, net)
    side(L("Spent"), spent, 2, net)
end

-- /murgold, /murgold rec, /murgold gold.
local _, ns = ...

-- What /murgold, the minimap button and the options page open. The window will take its place.
function ns.open()
    local run, seconds = ns.Recorder.current()
    if run then
        ns.Text.say("farm en cours : " .. run.place .. ", " .. ns.Text.duration(seconds) .. ". Or via vendeur : " .. ns.Prices.money(ns.Run.totals(run).vendor) .. ".")
    end
    ns.Text.say("/murgold rec commence ou arrête un farm. /murgold gold montre l'or de la session.")
end

SLASH_MURGOLD1 = "/murgold"
SlashCmdList.MURGOLD = function(text)
    local word = strtrim(text):lower()
    if word == "rec" then ns.Recorder.toggle() elseif word == "gold" then ns.Report.session() else ns.open() end
end

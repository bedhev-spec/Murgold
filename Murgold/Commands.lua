-- /murgold, /murgold rec, /murgold pause, /murgold gold.
local _, ns = ...

SLASH_MURGOLD1 = "/murgold"
SlashCmdList.MURGOLD = ns.guard(function(text)
    local word = strtrim(text):lower()
    if word == "rec" then ns.Recorder.toggle() elseif word == "pause" then ns.Recorder.flip() elseif word == "gold" then ns.Report.session() else ns.open() end
end)

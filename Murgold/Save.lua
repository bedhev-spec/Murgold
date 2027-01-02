-- MurgoldDB: made at the first login, completed when a version adds a part.
local _, ns = ...
local function number(value) return type(value) == "number" and value or nil end
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", ns.guard(function(_, _, name)
    if name ~= "Murgold" then return end
    if type(MurgoldDB) ~= "table" then MurgoldDB = { v = 1 } end
    for _, part in ipairs({ "npc", "rare", "active", "runs", "open", "sessions", "sales", "discount", "links", "welcomed", "entered" }) do
        if type(MurgoldDB[part]) ~= "table" then MurgoldDB[part] = {} end
    end
    -- In a damaged save: what is no farm, session or sale would stop everything that reads the list.
    for _, part in ipairs({ "runs", "sessions", "sales" }) do
        local list = MurgoldDB[part]
        for i = #list, 1, -1 do if type(list[i]) ~= "table" then table.remove(list, i) end end
    end
    for _, part in ipairs({ "active", "open" }) do
        for guid, one in pairs(MurgoldDB[part]) do if type(one) ~= "table" then MurgoldDB[part][guid] = nil end end
    end
    for _, part in ipairs({ "runs", "sessions", "open" }) do -- the pages sort by these times
        for key, one in pairs(MurgoldDB[part]) do
            if type(one) ~= "table" then
                MurgoldDB[part][key] = nil
            else
                one.start = number(one.start) or number(one.stop) or 0
                one.stop = number(one.stop) or one.start
                if type(one.days) == "table" and next(one.days) then one.quiet = nil end -- 1.3.0 went on with a quiet one
                -- Stopped by 1.0 after a start by a later version: its buffs and consumables were not looked at to the end.
                if part == "runs" and one.looked ~= nil then one.buffs, one.looked, one.used = nil, nil, nil end
                if part ~= "runs" and type(one.gold) ~= "table" then one.gold = {} end
            end
        end
    end
    -- A kill without its id or its time stops the page of its farm. It takes the id of the other kills of that name, else one below 0.
    for _, part in ipairs({ "runs", "active" }) do
        for _, run in pairs(MurgoldDB[part]) do
            if type(run.boss) ~= "table" then run.boss = {} end
            local ids = {}
            for i = #run.boss, 1, -1 do
                local boss = run.boss[i]
                if type(boss) ~= "table" then
                    table.remove(run.boss, i)
                else
                    boss.id, boss.t = number(boss.id), number(boss.t) or 0
                    if boss.id and boss.name then ids[boss.name] = boss.id end
                end
            end
            for i, boss in ipairs(run.boss) do
                local key = boss.name or i
                ids[key] = ids[key] or -i
                boss.id = boss.id or ids[key]
            end
        end
    end
    -- The client refuses a save with more than 262143 different values, and starts an empty one. The line of a long session has hundreds,
    -- so that of a finished one becomes a single text: read by Purse.line. An older version finds an empty line and leaves the text alone.
    for _, one in ipairs(MurgoldDB.sessions) do
        if #one.gold > 0 then
            local ok, text = pcall(table.concat, one.gold, ",")
            one.gold, one.line = {}, ok and text or nil
        end
    end
end))

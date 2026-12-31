-- Alone at the entrance of a dungeon with no farm in progress: starts one, or asks if one should start when the player turned that off (MurgoldDB.noAutoStart).
-- The question can be turned off too: MurgoldDB.quiet.
local _, ns = ...
local Read, Recorder, Prompt, Controls, Skin, L = ns.Read, ns.Recorder, ns.Prompt, ns.Controls, ns.Skin, ns.L
local plain = Read.plain
local Entry = {}
ns.Entry = Entry

local WAIT = 2 -- after a loading screen, until the game knows the group and if the player is a ghost
local WIDTH, EDGE = 340, 18
local WIDE, HEAD = WIDTH - 2 * EDGE, Prompt.top(WIDTH, EDGE, 56)
local strip = ns.PlaceArt.strip(HEAD.width, HEAD.height)
local panel
local inside -- the dungeon the player is in, or ran out of as a ghost: { place, instance }. Asked once for each visit
local screens = 0
local pending -- where the last loading screen led, until its look

local function alone() return not Recorder.current() and (Read.place()) == "dungeon" and Read.alone() end
-- Not with a gamepad: a click on this panel was never tried with one.
local function wanted() return MurgoldDB.noAutoStart and not MurgoldDB.quiet and not Read.gamepad() and alone() end

function Entry.asking() return panel and panel:IsShown() end

local function answer(start)
    return function()
        panel:Hide()
        if start then Recorder.start() end
    end
end

local function ask(place, instance)
    if not panel then
        panel = Prompt.new(UIParent, { "Start farm", answer(true) }, { L("No thanks"), answer(false) }, EDGE)
        for _, b in ipairs({ panel.yes, panel.no }) do b:SetWidth((WIDE - 8) / 2) end
        panel:Hide() -- an error in its first drawing must not leave it half empty
        panel:SetFrameStrata("MEDIUM")
        Controls.movable(panel, "ask", MurgoldDB.bar or { "TOP", "TOP", 0, -14 }) -- until it is moved, where the farm bar will be
        Controls.tip(panel.no, function(tip) tip:SetText(L("To stop seeing this question:\nMurgold > Settings > Farms."), unpack(Skin.color.tip)) end)
    elseif MurgoldDB.bar and not MurgoldDB.ask and not panel:IsShown() then -- never moved: the farm bar may have been, since
        local at = MurgoldDB.bar
        panel:ClearAllPoints()
        panel:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    end
    ns.Result.hide() -- the same place, and this question is about now
    panel.canvas:draw(function(c)
        local y = Prompt.head(c, HEAD, strip, { instance = instance })
        c:text(ns.Text.place(place), 0, HEAD.y + HEAD.height / 2, 20, "page", "LEFT", WIDE)
        c:text(L("Start a solo farm?"), 0, y + 22, 14, "ask", "LEFT", WIDE)
        panel:SetSize(WIDTH, EDGE + y + 89)
    end)
    panel:Show()
end

-- silent: a login or a /reload in the dungeon is not an entrance. had: a farm was in progress at the loading screen.
local function look(silent, had)
    local kind, place, instance = Read.place()
    if kind ~= "dungeon" then
        if Read.dungeon() == false and plain(UnitIsDeadOrGhost("player")) == false then inside = nil end
        return
    end
    local ids = inside and instance and inside.instance -- the game may hide the id for a moment, then the name tells, or both
    if ids and instance == ids or inside and not ids and (place == inside.place or place == Read.UNNAMED or inside.place == Read.UNNAMED) then return end
    inside = { place = place, instance = instance }
    if silent then return end
    if wanted() then ask(place, instance) elseif not MurgoldDB.noAutoStart and not had and alone() then Recorder.auto() end -- had: the player just stopped it
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_UNGHOST")
local quiet = false
events:SetScript("OnEvent", function(_, _, login, reload)
    quiet = quiet or login or reload or false
    local kind = Read.place()
    if pending == "world" and kind == "dungeon" then inside = nil end -- out and in again before the look: too quick for a ghost
    pending, screens = kind, screens + 1
    local mine, had = screens, Recorder.current() ~= nil
    C_Timer.After(WAIT, function()
        if mine ~= screens then return end -- another loading screen came: its own look decides
        look(quiet, had)
        quiet, pending = false, nil
    end)
end)

-- A farm started another way, a group, the way out: the question has no sense any more.
C_Timer.NewTicker(.5, function() if panel and panel:IsShown() and not wanted() then panel:Hide() end end)

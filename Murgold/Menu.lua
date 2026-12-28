-- The left side of the window: Start farm, and the pages.
local _, ns = ...
local Skin, Controls, State, Recorder, Text, L = ns.Skin, ns.Controls, ns.State, ns.Recorder, ns.Text, ns.L
local Menu = {}
ns.Menu = Menu

local WIDTH = 184
local MENUS = { { "gold", L("My gold") }, { "ses", "Sessions" }, { "all", L("All farms") }, { "places", L("Dungeons") }, { "world", L("Open world") }, { "mobs", L("Enemies") }, { "opts", L("Settings") } }
local TIP_START = L("Records your farm until Stop farm:\nloot, coin, enemies, bosses, time, place and route.\nAt the end: gold at vendor,\nand at AH prices with a price addon.\n\nYour session's gold is tracked even without this button.")

local start
local entries = {}

local function tipOf(b, title, text)
    Controls.tip(b, function(tip)
        tip:SetText(title)
        tip:AddLine(text, unpack(Skin.color.tip))
    end)
end

function Menu.build(frame)
    Skin.fill(frame:CreateTexture(nil, "BACKGROUND"), "rail"):SetAllPoints(frame)
    local function toggle()
        if (Recorder.current() ~= nil) == start.stop:IsShown() then Recorder.toggle() end -- else the button shows what was true before the macro or the bar
        State.changed()
    end
    start = Controls.main(frame, WIDTH - 28, 39, "Start farm", toggle)
    start.stop = Controls.main(frame, WIDTH - 28, 39, "Stop farm", toggle)
    for _, one in ipairs({ { start, "dot" }, { start.stop, "square" } }) do
        one[1]:SetPoint("TOPLEFT", 14, -Skin.art.menu)
        one[1].text:SetPoint("CENTER", 7, 0)
        local mark = one[1]:CreateTexture(nil, "ARTWORK")
        mark:SetSize(7, 7)
        mark:SetPoint("RIGHT", one[1].text, "LEFT", -7, 0)
        if one[2] == "dot" then Skin.glyph(mark, "dot", "onMain") else Skin.fill(mark, "onMain") end
    end
    tipOf(start, "Start farm", TIP_START)
    tipOf(start.stop, "Stop farm", Text.STOP_FARM)
    for index, one in ipairs(MENUS) do
        local b = Controls.plate("plate", frame, WIDTH - 28, 39, function() State.set("page", one[1]) end)
        b:SetPoint("TOPLEFT", 14, -Skin.art.menu - 61 - (index - 1) * 47)
        local drawn, paint = Skin.try(Skin.art.entry, b, one[1])
        b.paint = drawn and paint or nil
        b.text = Skin.label(b, 14, "nav")
        b.text:SetPoint("LEFT", 46, 0)
        b.text:SetText(one[2])
        b.page = one[1]
        entries[index] = b
    end
end

function Menu.draw()
    local run = Recorder.current() -- not State.live: it waits while the delete question is open. First: an error in an entry must not keep Stop farm away
    start:SetShown(not run)
    start.stop:SetShown(run ~= nil)
    for _, one in ipairs(entries) do
        one:Select(one.page == State.page)
        Skin.dress(one.text, 14, one.on and "navOn" or "nav")
        if one.paint then Skin.try(one.paint, one.on) end
    end
end

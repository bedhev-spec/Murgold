-- The page of the player's choices, over the list and the detail: the look, the question at a dungeon, and the version.
local _, ns = ...
local Read, Skin, Controls, Canvas, State = ns.Read, ns.Skin, ns.Controls, ns.Canvas, ns.State
local SettingsPage = {}
ns.SettingsPage = SettingsPage

-- field: where MurgoldDB keeps the choice. choices: { value, name, more words }. The first one is not saved: a new player has it.
local GROUPS = {
    { title = "Thème", field = "theme", choices = { { nil, "Forever", "Comme les fenêtres du jeu" }, { "modern", "Modern", "Plat et sombre" } } },
    { title = "À l'entrée d'un donjon, en solo", field = "quiet", choices = { { nil, "Proposer un farm", "Un petit panneau, une fois par visite" }, { true, "Ne rien demander", "" } } },
}
local canvas, reload, refused

-- frame: as large as the list and the detail.
function SettingsPage.build(frame)
    canvas = Canvas.new(frame)
    reload = Controls.second(frame, 110, 30, "Recharger", function()
        refused = InCombatLockdown()
        if refused then return State.changed() end
        ReloadUI()
    end)
end

function SettingsPage.draw()
    local on = State.page == "opts"
    canvas.frame:SetShown(on)
    if not on then return end
    canvas:draw(function(c)
        local title = c:text("Réglages", 20, 31, 25, "page")
        c:text("Version " .. (C_AddOns.GetAddOnMetadata("Murgold", "Version") or "?"), 34 + title:GetStringWidth(), 33, 14, "caption")
        local y = 100
        for index = 1, Read.gamepad() and 1 or #GROUPS do -- the question is never asked with a gamepad
            local group = GROUPS[index]
            c:text(group.title, 20, y, 14, "heading")
            for _, one in ipairs(group.choices) do
                y = y + 32
                local chosen = MurgoldDB[group.field] == one[1]
                c:glyph("ring", 22, y - 8, 16, chosen and "mark" or "muted")
                if chosen then c:glyph("dot", 26, y - 4, 8, "mark") end
                c:text(one[2], 48, y, 14, chosen and "navOn" or "nav")
                c:text(one[3], 200, y, 13, "muted")
                c:area(16, y - 15, 460, 30, function()
                    MurgoldDB[group.field], refused = one[1], false
                    State.changed()
                end)
            end
            y = y + 32
            if group.field == "theme" then
                local other = MurgoldDB.theme ~= Skin.theme
                refused = refused and InCombatLockdown()
                if other then reload:SetPoint("LEFT", c:text(refused and "Impossible en combat. Réessaie après." or "Recharge l'interface pour changer de thème.", 48, y, 14, "mark"), "RIGHT", 14, 0) end
                reload:SetShown(other)
            end
            y = y + 40
        end
    end)
end

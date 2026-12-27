-- The page of the player's choices, over the list and the detail: the look, the minimap button, the question at a dungeon, the picture over a plant or an ore, and the version.
local _, ns = ...
local Read, Skin, Controls, Canvas, State, Nodes = ns.Read, ns.Skin, ns.Controls, ns.Canvas, ns.State, ns.Nodes
local SettingsPage = {}
ns.SettingsPage = SettingsPage

local function aboutNodes()
    if Nodes.rival() then return { "Blackthornes_Farmer change déjà ces réglages du jeu : Murgold ne montre rien, pour ne pas le gêner." } end
    return { "Tant que c'est choisi, Murgold allume la touche d'interaction du jeu et ses icônes,", "et la fait chercher plus loin, tout autour de toi. Tes réglages reviennent ensuite." }
end
-- field: where MurgoldDB keeps the choice. choices: { value, name, more words }. The first one is not saved: a new player has it.
-- about: lines below them. done: what to do after a choice.
local GROUPS = {
    { title = "Thème", field = "theme", choices = { { nil, "Forever", "Comme les fenêtres du jeu" }, { "modern", "Modern", "Plat et sombre" } } },
    { title = "Bouton de la minicarte", field = "noMinimap", choices = { { nil, "Afficher", "" }, { true, "Masquer", "La fenêtre s'ouvre toujours avec /murgold" } }, done = function() ns.Launcher.show() end },
    { title = "À l'entrée d'un donjon, en solo", field = "quiet", choices = { { nil, "Proposer un farm", "Un petit panneau, une fois par visite" }, { true, "Ne rien demander", "" } } },
    { title = "Plantes et minerais", field = "nodes", choices = { { nil, "Rien de plus", "" }, { true, "Montrer une image", "Au-dessus du plus proche, à quelques mètres" } }, about = aboutNodes, done = Nodes.sync },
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
    if MurgoldDB.nodes then Nodes.sync() end -- what Blackthornes_Farmer does may have changed: the page says what is true now
    canvas:draw(function(c)
        local title = c:text("Réglages", 20, 31, 25, "page")
        c:text("Version " .. (C_AddOns.GetAddOnMetadata("Murgold", "Version") or "?"), 34 + title:GetStringWidth(), 33, 14, "caption")
        local y = 100
        for index = 1, Read.gamepad() and 2 or #GROUPS do -- with a gamepad the question is never asked and the picture never shown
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
                    if group.done then group.done() end
                end)
            end
            y = y + 32
            for _, line in ipairs(group.about and group.about() or {}) do
                c:text(line, 48, y, 13, "muted")
                y = y + 19
            end
            if group.field == "theme" then
                local other = MurgoldDB.theme ~= Skin.theme
                refused = refused and InCombatLockdown()
                if other then reload:SetPoint("LEFT", c:text(refused and "Impossible en combat. Réessaie après." or "Recharge l'interface pour changer de thème.", 48, y, 14, "mark"), "RIGHT", 14, 0) end
                reload:SetShown(other)
            end
            y = y + 26
        end
    end)
end

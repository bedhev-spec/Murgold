-- The condition of the most worn item: a small breastplate and its percent, from green to red, with a tooltip. On the farm bar and on the small bar.
local _, ns = ...
local Skin, Controls, Wear, Text, L = ns.Skin, ns.Controls, ns.Wear, ns.Text, ns.L
local Armor = {}
ns.Armor = Armor

-- The colour of what is left, in percent. Also for the bags.
function Armor.tint(left) return left >= 70 and "fit" or left >= 40 and "worn" or left >= 20 and "tired" or "broken" end

-- size, icon: of the percent and of the breastplate. Hidden while nothing worn can break.
function Armor.new(parent, size, icon)
    local armor = CreateFrame("Frame", nil, parent)
    armor:SetSize(icon + 4, 18)
    armor:EnableMouse(true) -- so the bar is not dragged from here, unless it makes this a handle too
    armor.icon = armor:CreateTexture(nil, "ARTWORK")
    armor.icon:SetSize(icon, icon)
    armor.icon:SetPoint("LEFT")
    armor.left = Skin.number(armor, size, "muted")
    armor.left:SetPoint("LEFT", icon + 4, 0)
    local low, item, off
    armor.about = Controls.tip(armor, function(tip)
        tip:SetText(L("Equipment durability"))
        tip:AddLine(" ")
        tip:AddLine(item and L("Lowest: %1, %2%", Text.item({ link = item }), low) or L("Lowest: %1%", low), unpack(Skin.color.tip))
    end)
    armor:Hide()

    -- hidden: the player does not want it here. Returns true when it changed.
    function armor.look(hidden)
        if Wear.low == low and Wear.item == item and off == hidden then return false end
        low, item, off = Wear.low, Wear.item, hidden
        armor:SetShown(low ~= nil and not hidden)
        if low then
            local tint = Armor.tint(low)
            Skin.glyph(armor.icon, "armor", tint)
            armor.left:SetText(L("%1%", low))
            armor.left:SetTextColor(unpack(Skin.color[tint]))
            armor:SetWidth(icon + 4 + math.ceil(armor.left:GetStringWidth()))
        end
        Controls.retell(armor)
        return true
    end
    return armor
end

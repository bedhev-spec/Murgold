-- The first time the window opens: thanks, and who tells the auction prices. Once for each save: MurgoldDB.welcomed.
local _, ns = ...
local Sources, Skin, Prompt, State, L = ns.Sources, ns.Skin, ns.Prompt, ns.State, ns.L
local Welcome = {}
ns.Welcome = Welcome

local WIDTH, EDGE = 390, 18 -- wide enough for the German title
local WIDE, HEAD = WIDTH - 2 * EDGE, Prompt.top(WIDTH, EDGE, 52)
local TOP = 70 -- of the words, under the band
local panel

local function words()
    local now, chosen = Sources.now(), Sources.chosen()
    if now then return L("%1 has been selected for AH prices. You can change it in the settings.", now.name) end
    return chosen and L("%1 not found: no AH prices. Choose Automatic or install it.", chosen.name)
        or L("You don't have a supported AH addon. Please install one to get AH prices: we recommend Auctionator.")
end

function Welcome.build(win)
    local over = CreateFrame("Frame", nil, win) -- over the frame's art, under the question before a delete
    over:SetFrameLevel(win:GetFrameLevel() + 52)
    over:SetPoint("CENTER")
    over:SetSize(1, 1)
    local function close() State.set("hello", false) end
    local made = Prompt.new(over, { "OK", close }, { L("Settings"), function()
        close()
        State.set("page", "opts")
    end }, EDGE)
    made:Hide()
    made:SetPoint("CENTER")
    for _, b in ipairs({ made.yes, made.no }) do b:SetWidth((WIDE - 8) / 2) end
    made.words = Skin.label(made, 14, "ask")
    made.words:SetPoint("TOPLEFT", EDGE, -TOP)
    made.words:SetWidth(WIDE)
    made.words:SetJustifyH("LEFT")
    made.words:SetWordWrap(true)
    made.canvas:draw(function(c)
        c:rect(HEAD.x, HEAD.y, HEAD.width, HEAD.height, "head", -8)
        c:rect(HEAD.x, HEAD.y + HEAD.height, HEAD.width, 1, "rich", 3, .75)
        c:icon("Interface\\Icons\\INV_Misc_Coin_01", 0, HEAD.y + 10, 32, Skin.color.rich)
        c:text(L("Thanks for using Murgold"), 44, HEAD.y + HEAD.height / 2, 20, "page", "LEFT", WIDE - 44)
    end)
    panel = made
end

function Welcome.draw()
    if State.hello then
        State.hello = false -- after an error in it, Escape has nothing to close
        panel.words:SetText(words())
        panel:SetSize(WIDTH, TOP + panel.words:GetStringHeight() + 66)
        State.hello = true
    end
    if panel then panel:SetShown(State.hello) end
end

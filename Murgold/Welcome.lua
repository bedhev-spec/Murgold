-- The first time the window opens: thanks, and who tells the auction prices. Once for each character: MurgoldDB.welcomed. It never stops the player: the window works around it, and it goes with a button, Escape, the cross or another page.
local _, ns = ...
local Read, Sources, Skin, Prompt, State, L = ns.Read, ns.Sources, ns.Skin, ns.Prompt, ns.State, ns.L
local Welcome = {}
ns.Welcome = Welcome

local WIDTH, EDGE = 390, 18 -- wide enough for the German title
local WIDE, HEAD = WIDTH - 2 * EDGE, Prompt.top(WIDTH, EDGE, 52)
local TOP, LINE = 70, 20 -- of the words, under the band; and of the line with the name of the addon
local panel

-- The words, and the addon that tells the prices: its name comes apart, bold and gold.
local function words()
    local now, chosen = Sources.now(), Sources.chosen()
    if now then return L("You can change it in the settings."), now.name end
    return chosen and L("%1 not found: no AH prices. Choose Automatic or install it.", chosen.name)
        or L("You don't have a supported AH addon. Please install one to get AH prices: we recommend Auctionator.")
end

function Welcome.build(win)
    local over = CreateFrame("Frame", nil, win) -- over the frame's art, under the question before a delete
    over:SetFrameLevel(win:GetFrameLevel() + 52)
    over:SetPoint("CENTER")
    over:SetSize(1, 1)
    local made
    local function close()
        State.hello = false -- first: whatever fails next, it is gone and stays away
        made:Hide()
        State.set("hello", false)
    end
    made = Prompt.new(over, { "OK", close }, { L("Settings"), function()
        close()
        State.set("page", "opts")
    end }, EDGE)
    made:Hide()
    made:SetPoint("CENTER")
    for _, b in ipairs({ made.yes, made.no }) do b:SetWidth((WIDE - 8) / 2) end
    made.name = Skin.label(made, 14, "coin")
    made.name:SetPoint("TOPLEFT", EDGE, -TOP)
    made.told = Skin.label(made, 14, "ask")
    made.told:SetPoint("LEFT", made.name, "RIGHT", 4, 0)
    made.told:SetText(L("has been selected for AH prices."))
    made.words = Skin.label(made, 14, "ask")
    made.words:SetWidth(WIDE)
    made.words:SetJustifyH("LEFT")
    made.words:SetWordWrap(true)
    made.canvas:draw(function(c)
        c:rect(HEAD.x, HEAD.y, HEAD.width, HEAD.height, "head", -8)
        c:rect(HEAD.x, HEAD.y + HEAD.height, HEAD.width, 1, "rich", 3, .75)
        c:text(L("Thanks for using Murgold"), 44, HEAD.y + HEAD.height / 2, 20, "page", "LEFT", WIDE - 44)
    end)
    local logo = made.canvas.frame:CreateTexture(nil, "OVERLAY")
    logo:SetTexture("Interface\\AddOns\\Murgold\\Media\\Icon")
    logo:SetSize(44, 44)
    logo:SetPoint("CENTER", made, "TOPLEFT", EDGE + 16, -(2 + HEAD.height / 2))
    panel = made
end

local function fill()
    local text, name = words()
    local top = TOP + (name and LINE or 0)
    panel.name:SetText(name or "")
    panel.told:SetShown(name ~= nil)
    panel.words:SetPoint("TOPLEFT", EDGE, -top)
    panel.words:SetText(text)
    panel:SetSize(WIDTH, top + panel.words:GetStringHeight() + 66)
end

function Welcome.draw()
    State.hello = State.hello and Skin.try(fill) -- after an error it goes, and Escape has nothing to close
    if panel then panel:SetShown(State.hello) end
end

-- At each opening of the window.
function Welcome.open()
    local me = Read.plain(UnitGUID("player")) -- while the game hides it, another opening will do
    if not me or MurgoldDB.welcomed[me] then return end
    MurgoldDB.welcomed[me], State.hello = true, true
    Welcome.draw()
end

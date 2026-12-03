-- Trainer Advisor: page in Options -> AddOns.
-- Built from our own frame and registered through the Settings API, the way
-- Blizzard's own guide describes. No Blizzard table or frame is modified.

local addonName, ns = ...

-- Written into the code too, because the game only re-reads the .toc
-- (where the version also lives) on a full restart, not on /reload.
-- This way /ta version always shows the code that is actually running.
ns.CODE_VERSION = "0.9.0"
function ns.Version()
    return ns.CODE_VERSION
end

local page = CreateFrame("Frame", "TrainerAdvisorOptions")
page:Hide()
ns.optionsPage = page

local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("Trainer Advisor")

local version = page:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 2)

local intro = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
intro:SetWidth(560)
intro:SetJustifyH("LEFT")
intro:SetText("Marks each class trainer spell as Train or Skip for your spec, using Method.gg's leveling picks. These settings are also in the minimap button's menu.")

local y = -90
local function Header(text)
    local h = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    h:SetPoint("TOPLEFT", 16, y)
    h:SetText(text)
    y = y - 28
    return h
end

local function Check(label, get, set)
    local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", 20, y)
    cb.label = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 4, 1)
    cb.label:SetText(label)
    cb.get = get
    cb:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        ns.RefreshOptions()
        if ns.Refresh then ns.Refresh() end
    end)
    y = y - 30
    return cb
end

local function Button(label, onClick, x)
    local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    b:SetSize(260, 24)
    b:SetPoint("TOPLEFT", x or 20, y)
    b:SetText(label)
    b:SetScript("OnClick", function()
        onClick()
        ns.RefreshOptions()
        if ns.Refresh then ns.Refresh() end
    end)
    return b
end

local checks = {}

Header("Panel")
checks[#checks + 1] = Check("Show the panel at class trainers",
    function() return TrainerAdvisorCharDB.enabled end,
    function(on)
        TrainerAdvisorCharDB.enabled = on
        if not on and ns.Hide then ns.Hide() end
    end)
checks[#checks + 1] = Check("Lock the panel (no moving or resizing)",
    function() return TrainerAdvisorCharDB.locked end,
    function(on) ns.SetLocked(on) end)
checks[#checks + 1] = Check("Show the minimap button",
    function() return not (TrainerAdvisorDB.minimap and TrainerAdvisorDB.minimap.hide) end,
    function(on) if ns.SetMinimapButtonShown then ns.SetMinimapButtonShown(on) end end)

y = y - 8
Header("Which list to use")
local specNote = page:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
specNote:SetPoint("TOPLEFT", 22, y + 6)
specNote:SetJustifyH("LEFT")

-- Spec choices are built once we know the player's class (PLAYER_LOGIN).
local specChecks = {}
local specTop = y - 14
local function BuildSpecChoices()
    if #specChecks > 0 then return end
    local _, token = UnitClass("player")
    local specs = ns.Data.specs[token]
    y = specTop
    if not specs then
        specNote:SetText("Trainer Advisor has no spell list for your class yet.")
        return
    end
    local choices = { { key = nil, name = "Follow my talents" } }
    for _, s in ipairs(specs) do choices[#choices + 1] = s end
    for _, s in ipairs(choices) do
        local key = s.key
        local cb = Check(s.name,
            function() return TrainerAdvisorCharDB.specOverride == key end,
            function() TrainerAdvisorCharDB.specOverride = key end)
        specChecks[#specChecks + 1] = cb
    end
end

local resetY = specTop - 5 * 30 - 16
local function PlaceButtons()
    y = resetY
    Header("Reset")
    local undo = Button("Undo every tag I flipped", function()
        wipe(TrainerAdvisorCharDB.overrides)
        ns.Print("Every tag you flipped is back to the recommendation.")
    end)
    Button("Move the panel back next to the trainer", function()
        TrainerAdvisorCharDB.position = nil
        ns.Print("The panel will open next to the trainer again.")
    end, 290)
    y = y - 30
    Button("Reset the panel size", function()
        ns.ResetSize()
        ns.Print("The panel is back to its normal size.")
    end)
    y = y - 40
    local help = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 16, y)
    help:SetWidth(560)
    help:SetJustifyH("LEFT")
    help:SetText("At a trainer, click a Train or Skip tag to flip it. Drag the panel's title to move it. Type /ta to see the chat commands.")
end

function ns.RefreshOptions()
    if not TrainerAdvisorCharDB then return end
    version:SetText("Version " .. ns.Version())
    for _, cb in ipairs(checks) do cb:SetChecked(cb.get() and true or false) end
    for _, cb in ipairs(specChecks) do cb:SetChecked(cb.get() and true or false) end
    local _, specName, isAuto = ns.GetSpec()
    if specName then
        specNote:SetText("Using: " .. specName .. (isAuto and " (from your talents)" or " (chosen by you)"))
    end
end

-- Called by the Settings window each time the page is shown.
page.OnRefresh = ns.RefreshOptions
page:SetScript("OnShow", ns.RefreshOptions)

local category
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    if category then return end
    BuildSpecChoices()
    PlaceButtons()
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        category = Settings.RegisterCanvasLayoutCategory(page, "Trainer Advisor")
        Settings.RegisterAddOnCategory(category)
    end
end)

-- Open this page (used by /ta options and the minimap menu).
function ns.OpenOptions()
    if InCombatLockdown() then
        ns.Print("You can open the settings after combat.")
        return
    end
    if ns.menu then ns.menu:Hide() end
    if category and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(category:GetID())
    else
        ns.Print("The Options window isn't available. Use the minimap button or /ta instead.")
    end
end

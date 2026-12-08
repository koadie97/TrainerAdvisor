-- Trainer Advisor: page in Options -> AddOns.
-- Built from our own frame and registered through the Settings API, the way
-- Blizzard's own guide describes. No Blizzard table or frame is modified.

local addonName, ns = ...
local L = ns.L

-- Written into the code too, because the game only re-reads the .toc
-- (where the version also lives) on a full restart, not on /reload.
-- This way /ta version always shows the code that is actually running.
ns.CODE_VERSION = "0.17.0"
function ns.Version()
    return ns.CODE_VERSION
end

-- The page has two tabs, Settings and Credits, each its own child frame.
local outer = CreateFrame("Frame", "TrainerAdvisorOptions")
outer:Hide()
ns.optionsPage = outer

local title = outer:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("Trainer Advisor")

local version = outer:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 2)

local page = CreateFrame("Frame", nil, outer)
page:SetAllPoints()

local creditsPage = CreateFrame("Frame", nil, outer)
creditsPage:SetAllPoints()
creditsPage:Hide()

-- Tab buttons (our own flat buttons, top right of the page).
local tabs = {}
local function SelectTab(which)
    page:SetShown(which == "settings")
    creditsPage:SetShown(which == "credits")
    for _, t in ipairs(tabs) do
        local on = t.key == which
        t.text:SetTextColor(on and 1 or 0.6, on and 0.82 or 0.6, on and 0 or 0.6)
        t.line:SetShown(on)
    end
end
local function Tab(key, label, anchor)
    local b = CreateFrame("Button", nil, outer)
    b:SetSize(90, 24)
    if anchor then
        b:SetPoint("RIGHT", anchor, "LEFT", -6, 0)
    else
        b:SetPoint("TOPRIGHT", -16, -18)
    end
    b.key = key
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    b.line = b:CreateTexture(nil, "ARTWORK")
    b.line:SetColorTexture(1, 0.82, 0, 0.9)
    b.line:SetPoint("BOTTOMLEFT", 6, 0)
    b.line:SetPoint("BOTTOMRIGHT", -6, 0)
    b.line:SetHeight(2)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(1, 1, 1, 0.06)
    b:SetScript("OnClick", function() SelectTab(key) end)
    tabs[#tabs + 1] = b
    return b
end
local creditsTab = Tab("credits", L["Credits"])
Tab("settings", L["Settings"], creditsTab)
SelectTab("settings")
outer:SetScript("OnHide", function() SelectTab("settings") end)

local intro = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
intro:SetWidth(560)
intro:SetJustifyH("LEFT")
intro:SetText(L["Marks each class trainer spell as Train or Skip for your spec, using Method.gg's leveling picks. These settings are also in the minimap button's menu."])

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
    y = y - 26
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

Header(L["Panel"])
checks[#checks + 1] = Check(L["Show the panel at class trainers"],
    function() return TrainerAdvisorCharDB.enabled end,
    function(on)
        TrainerAdvisorCharDB.enabled = on
        if not on and ns.Hide then ns.Hide() end
    end)
checks[#checks + 1] = Check(L["Lock the panel (no moving or resizing)"],
    function() return TrainerAdvisorCharDB.locked end,
    function(on) ns.SetLocked(on) end)
checks[#checks + 1] = Check(L["Show what riding costs and how much to save"],
    function() return TrainerAdvisorCharDB.showRiding ~= false end,
    function(on) TrainerAdvisorCharDB.showRiding = on end)
checks[#checks + 1] = Check(L["Show the minimap button"],
    function() return not (TrainerAdvisorDB.minimap and TrainerAdvisorDB.minimap.hide) end,
    function(on) if ns.SetMinimapButtonShown then ns.SetMinimapButtonShown(on) end end)

y = y - 8
Header(L["Panel size"])
local sizeNote = page:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
sizeNote:SetPoint("TOPLEFT", 22, y + 6)
local presetButtons = {}
y = y - 14
do
    local x = 20
    for _, p in ipairs(ns.SIZE_PRESETS or {}) do
        local b = Button(L[p.name], function() ns.SetSize(p.width, p.rows) end, x)
        b:SetSize(100, 24)
        b.preset = p
        presetButtons[#presetButtons + 1] = b
        x = x + 108
    end
end
y = y - 34

-- A value with - and + buttons beside it.
local function Stepper(label, get, step, set)
    local text = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("TOPLEFT", 22, y - 4)
    text:SetWidth(160)
    text:SetJustifyH("LEFT")
    local minus = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    minus:SetSize(28, 22)
    minus:SetPoint("TOPLEFT", 190, y)
    minus:SetText("-")
    local plus = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    plus:SetSize(28, 22)
    plus:SetPoint("LEFT", minus, "RIGHT", 4, 0)
    plus:SetText("+")
    minus:SetScript("OnClick", function() set(get() - step) end)
    plus:SetScript("OnClick", function() set(get() + step) end)
    y = y - 28
    return { text = text, label = label, get = get, minus = minus, plus = plus }
end

local steppers = {
    Stepper(L["Width"],
        function() return (ns.GetSize()) end, 20,
        function(v) ns.SetSize(v, nil) end),
    Stepper(L["Spells shown"],
        function() return select(2, ns.GetSize()) end, 1,
        function(v) ns.SetSize(nil, v) end),
}
ns.optionSteppers = steppers

y = y - 8
Header(L["Which list to use"])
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
        specNote:SetText(L["Trainer Advisor has no spell list for your class yet."])
        return
    end
    local choices = { { key = nil, name = "Follow my talents" } }
    for _, s in ipairs(specs) do choices[#choices + 1] = s end
    for _, s in ipairs(choices) do
        local key = s.key
        local cb = Check(L[s.name],
            function() return TrainerAdvisorCharDB.specOverride == key end,
            function() TrainerAdvisorCharDB.specOverride = key end)
        specChecks[#specChecks + 1] = cb
    end
end

local resetY = specTop - 4 * 26 - 20
local function PlaceButtons()
    y = resetY
    Header(L["Reset"])
    local undo = Button(L["Undo every tag I flipped"], function()
        wipe(TrainerAdvisorCharDB.overrides)
        ns.Print(L["Every tag you flipped is back to the recommendation."])
    end)
    Button(L["Move the panel back next to the trainer"], function()
        TrainerAdvisorCharDB.position = nil
        ns.Print(L["The panel will open next to the trainer again."])
    end, 290)
    y = y - 40
    local help = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 16, y)
    help:SetWidth(560)
    help:SetJustifyH("LEFT")
    help:SetText(L["At a trainer, click a Train or Skip tag to flip it. Drag the panel's title to move it. Type /ta to open the spell window, or /ta help for the chat commands."])
end

function ns.RefreshOptions()
    if not TrainerAdvisorCharDB then return end
    version:SetText(L["Version %s"]:format(ns.Version()))
    for _, cb in ipairs(checks) do cb:SetChecked(cb.get() and true or false) end
    for _, cb in ipairs(specChecks) do cb:SetChecked(cb.get() and true or false) end
    if ns.GetSize then
        local w, r = ns.GetSize()
        local lim = ns.SIZE_LIMITS
        local vals = { w, r }
        for i, st in ipairs(steppers) do
            st.text:SetText(st.label .. ": " .. vals[i])
        end
        steppers[1].minus:SetEnabled(w > lim.minWidth); steppers[1].plus:SetEnabled(w < lim.maxWidth)
        steppers[2].minus:SetEnabled(r > lim.minRows); steppers[2].plus:SetEnabled(r < lim.maxRows)
        local current = ns.CurrentPreset()
        sizeNote:SetText(current and L["Using: %s"]:format(L[current]) or L["Using: Custom (you can also drag the panel's bottom-right corner)"])
    end
    local _, specName, isAuto = ns.GetSpec()
    if specName then
        specNote:SetText(L["Using: %s"]:format(L[specName]) .. (isAuto and L[" (from your talents)"] or L[" (chosen by you)"]))
    end
end

-- Credits tab -----------------------------------------------------------
-- Everyone who helps gets listed here, and on GitHub and CurseForge.
-- Add a name to the matching list (names are shown as written).
ns.CREDITS = {
    { heading = L["Made by"], names = { "koadie97" } },
    { heading = L["Testing"], names = { "Bringde Pally" },
      empty = L["Your name could be here: tell us how the addon works for your class."] },
    { heading = L["Translations"], names = {},
      empty = L["None yet. Send a translation and your name goes here."] },
}

do
    local cy = -70
    local head = creditsPage:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    head:SetPoint("TOPLEFT", 16, cy)
    head:SetWidth(560)
    head:SetJustifyH("LEFT")
    head:SetText(L["Thank you to everyone who has helped make Trainer Advisor better."])
    cy = cy - 34
    for _, section in ipairs(ns.CREDITS) do
        local h = creditsPage:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
        h:SetPoint("TOPLEFT", 16, cy)
        h:SetText(section.heading)
        cy = cy - 24
        local lines = #section.names > 0 and section.names or { section.empty }
        for _, name in ipairs(lines) do
            local fs = creditsPage:CreateFontString(nil, "ARTWORK",
                #section.names > 0 and "GameFontHighlight" or "GameFontDisableSmall")
            fs:SetPoint("TOPLEFT", 28, cy)
            fs:SetWidth(540)
            fs:SetJustifyH("LEFT")
            fs:SetText(name)
            cy = cy - 20
        end
        cy = cy - 10
    end
    local how = creditsPage:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    how:SetPoint("TOPLEFT", 16, cy - 6)
    how:SetWidth(560)
    how:SetJustifyH("LEFT")
    how:SetText(L["Want to be listed? Report a wrong Train or Skip tag, suggest a feature or send a translation at github.com/koadie97/TrainerAdvisor, or leave a comment on CurseForge."])
end

-- Called by the Settings window each time the page is shown.
outer.OnRefresh = ns.RefreshOptions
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
        category = Settings.RegisterCanvasLayoutCategory(outer, "Trainer Advisor")
        Settings.RegisterAddOnCategory(category)
    end
end)

-- Open this page (used by /ta options and the minimap menu).
function ns.OpenOptions()
    if InCombatLockdown() then
        ns.Print(L["You can open the settings after combat."])
        return
    end
    if ns.menu then ns.menu:Hide() end
    if category and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(category:GetID())
    else
        ns.Print(L["The Options window isn't available. Use the minimap button or /ta instead."])
    end
end

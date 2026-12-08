-- Trainer Advisor: minimap button and settings menu.
-- Our own frames only. Nothing of Blizzard's (menus, popups, the minimap
-- itself) is modified, so this cannot taint the Blizzard UI.

local _, ns = ...
local L = ns.L

local RADIUS_PAD = 10
local DEFAULT_ANGLE = 200

-- Saved settings ---------------------------------------------------------

local function Settings()
    TrainerAdvisorDB = TrainerAdvisorDB or {}
    TrainerAdvisorDB.minimap = TrainerAdvisorDB.minimap or {}
    local m = TrainerAdvisorDB.minimap
    if m.angle == nil then m.angle = DEFAULT_ANGLE end
    return m
end

-- Button -------------------------------------------------------------------

local button = CreateFrame("Button", "TrainerAdvisorMinimapButton", Minimap)
button:SetSize(31, 31)
button:SetFrameStrata("MEDIUM")
button:SetFrameLevel(8)
button:SetClampedToScreen(true)
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:RegisterForDrag("LeftButton")
button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local bg = button:CreateTexture(nil, "BACKGROUND")
bg:SetSize(20, 20)
bg:SetPoint("CENTER")
bg:SetColorTexture(0, 0, 0, 0.6)

local icon = button:CreateTexture(nil, "ARTWORK")
icon:SetSize(20, 20)
icon:SetPoint("CENTER", 0, 1)
icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

local border = button:CreateTexture(nil, "OVERLAY")
border:SetSize(53, 53)
border:SetPoint("TOPLEFT")
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

-- Place the button on the edge of the minimap. Works for round minimaps and
-- for square ones from UI addons that define GetMinimapShape (ElvUI and others).
local function Place()
    local angle = math.rad(Settings().angle)
    local x, y = math.cos(angle), math.sin(angle)
    local w = (Minimap:GetWidth() / 2) + RADIUS_PAD
    local h = (Minimap:GetHeight() / 2) + RADIUS_PAD
    local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
    if shape == "SQUARE" then
        local diag = math.sqrt(2)
        x = math.max(-1, math.min(x * diag, 1))
        y = math.max(-1, math.min(y * diag, 1))
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x * w, y * h)
end

local function DragUpdate()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    cx, cy = cx / scale, cy / scale
    Settings().angle = math.deg(math.atan2(cy - my, cx - mx)) % 360
    Place()
end

button:SetScript("OnDragStart", function(self)
    if ns.menu then ns.menu:Hide() end
    self:SetScript("OnUpdate", DragUpdate)
end)
button:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
end)

-- Tooltip ------------------------------------------------------------------

local function SpecLine()
    local _, specName, isAuto = ns.GetSpec()
    if not specName then return L["No list for your class yet"] end
    return L[specName] .. (isAuto and L[" (from your talents)"] or L[" (chosen by you)"])
end

button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Trainer Advisor" .. (ns.Version and ("  |cff999999v" .. ns.Version() .. "|r") or ""))
    local on = TrainerAdvisorCharDB and TrainerAdvisorCharDB.enabled
    GameTooltip:AddLine(L["Panel: %s"]:format(on and ("|cff5ad95a" .. L["On"] .. "|r") or ("|cffff5555" .. L["Off"] .. "|r")), 1, 1, 1)
    GameTooltip:AddLine(L["Spec: %s"]:format(SpecLine()), 1, 1, 1)
    if ns.Data.specs[select(2, UnitClass("player"))] then
        if not ns.HasSnapshot() then
            GameTooltip:AddLine(L["Visit your class trainer to see what's waiting."], 0.7, 0.7, 0.7, true)
        else
            local waiting, cost, nextLevel, nextCount = ns.Waiting()
            if #waiting == 0 then
                GameTooltip:AddLine(L["Waiting at trainer: nothing"], 1, 1, 1)
            else
                local text, canAfford = ns.AffordText(waiting, cost)
                GameTooltip:AddLine((L["Waiting at trainer: %s, %s"]):format(ns.Plural(#waiting, "%d spell", "%d spells"),
                    ns.FormatMoney(cost)), 1, 1, 1)
                if canAfford then
                    GameTooltip:AddLine(text, 0.35, 0.85, 0.35, true)
                else
                    GameTooltip:AddLine(text, 1, 0.33, 0.33, true)
                end
            end
            if nextLevel then
                GameTooltip:AddLine((L["Next: %s at level %d"]):format(ns.Plural(nextCount, "%d spell", "%d spells"), nextLevel),
                    0.7, 0.7, 0.7)
            end
        end
    end
    local r = ns.RidingStatus and ns.RidingStatus()
    if r then
        local text, enough = ns.RidingText(r)
        if enough then
            GameTooltip:AddLine(text, 0.35, 0.85, 0.35, true)
        else
            GameTooltip:AddLine(text, 1, 0.75, 0.3, true)
        end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Click to open the spell window."], 0.7, 0.7, 0.7)
    GameTooltip:AddLine(L["Right-click for settings. Drag to move this button."], 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
button:SetScript("OnLeave", GameTooltip_Hide)

-- Settings menu ------------------------------------------------------------

local menu = CreateFrame("Frame", "TrainerAdvisorMenu", UIParent,
    BackdropTemplateMixin and "BackdropTemplate" or nil)
ns.menu = menu
menu:SetFrameStrata("DIALOG")
menu:SetClampedToScreen(true)
menu:EnableMouse(true)
menu:Hide()
if menu.SetBackdrop then
    menu:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    menu:SetBackdropColor(0.06, 0.06, 0.07, 0.96)
    menu:SetBackdropBorderColor(0, 0, 0, 1)
end

local MENU_W, ROW = 230, 22
local items = {}

local function GetItem(i)
    if items[i] then return items[i] end
    local b = CreateFrame("Button", nil, menu)
    b:SetHeight(ROW)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(1, 1, 1, 0.08)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", 10, 0)
    b.text:SetPoint("RIGHT", -10, 0)
    b.text:SetJustifyH("LEFT")
    b:SetScript("OnClick", function(self)
        if self.action then self.action() end
        if self.closes then menu:Hide() else ns.BuildMenu() end
        if ns.Refresh then ns.Refresh() end
    end)
    items[i] = b
    return b
end

local function Check(on) return on and "|cff5ad95a[x]|r  " or "|cff777777[ ]|r  " end

function ns.BuildMenu()
    local c = TrainerAdvisorCharDB
    local _, token = UnitClass("player")
    local specs = ns.Data.specs[token]
    local list = {}

    list[#list + 1] = { header = "Trainer Advisor" .. (ns.Version and ("  |cff999999v" .. ns.Version() .. "|r") or "") }
    list[#list + 1] = {
        text = Check(c.enabled) .. L["Show the panel at class trainers"],
        action = function()
            c.enabled = not c.enabled
            if c.enabled and ns.TA.trainerOpen and ns.IsClassTrainer() and ns.Show then ns.Show() end
            if not c.enabled and ns.Hide then ns.Hide() end
        end,
    }
    list[#list + 1] = {
        text = Check(c.locked) .. L["Lock the panel (no moving or resizing)"],
        action = function() ns.SetLocked(not c.locked) end,
    }
    list[#list + 1] = {
        text = Check(c.levelUpSummary ~= false) .. L["Say what's waiting when I level up"],
        action = function() c.levelUpSummary = not (c.levelUpSummary ~= false) end,
    }
    list[#list + 1] = {
        text = Check(c.showRiding ~= false) .. L["Show what riding costs and how much to save"],
        action = function() c.showRiding = not (c.showRiding ~= false) end,
    }
    list[#list + 1] = { header = L["Style"] }
    for _, key in ipairs(ns.STYLE_ORDER or {}) do
        list[#list + 1] = {
            text = Check(ns.GetStyle() == key) .. L[ns.STYLES[key].name],
            action = function() ns.SetStyle(key) end,
        }
    end
    list[#list + 1] = { header = L["Panel size"] }
    local current = ns.CurrentPreset and ns.CurrentPreset()
    for _, p in ipairs(ns.SIZE_PRESETS or {}) do
        list[#list + 1] = {
            text = Check(current == p.name) .. (L["%s (%d spells shown)"]):format(L[p.name], p.rows),
            action = function() ns.SetSize(p.width, p.rows) end,
        }
    end
    if not current then
        list[#list + 1] = {
            text = Check(true) .. L["Custom (set by dragging the corner)"],
            action = function() end,
        }
    end
    if specs then
        list[#list + 1] = { header = L["Spec"] }
        list[#list + 1] = {
            text = Check(not c.specOverride) .. L["Follow my talents"],
            action = function() c.specOverride = nil end,
        }
        for _, s in ipairs(specs) do
            list[#list + 1] = {
                text = Check(c.specOverride == s.key) .. L[s.name],
                action = function() c.specOverride = s.key end,
            }
        end
    end
    list[#list + 1] = { header = " " }
    list[#list + 1] = {
        text = L["Undo every tag I flipped"],
        closes = true,
        action = function()
            wipe(c.overrides)
            ns.Print(L["Every tag you flipped is back to the recommendation."])
        end,
    }
    list[#list + 1] = {
        text = L["Move the panel back next to the trainer"],
        closes = true,
        action = function()
            c.position = nil
            ns.Print(L["The panel will open next to the trainer again."])
        end,
    }
    list[#list + 1] = {
        text = L["Open the full settings page"],
        closes = true,
        action = function() if ns.OpenOptions then ns.OpenOptions() end end,
    }
    list[#list + 1] = {
        text = L["Hide this minimap button"],
        closes = true,
        action = function()
            Settings().hide = true
            button:Hide()
            ns.Print(L["Minimap button hidden. Type /ta minimap to show it again."])
        end,
    }

    local y = -6
    for i, entry in ipairs(list) do
        local b = GetItem(i)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 1, y)
        b:SetPoint("TOPRIGHT", -1, y)
        b.action = entry.action
        b.closes = entry.closes
        if entry.header then
            b.text:SetText(entry.header ~= " " and ("|cffffd100" .. entry.header .. "|r") or "")
            b:EnableMouse(false)
            b:SetHeight(entry.header == " " and 6 or ROW)
            y = y - (entry.header == " " and 6 or ROW)
        else
            b.text:SetText(entry.text)
            b:EnableMouse(true)
            b:SetHeight(ROW)
            y = y - ROW
        end
        b:Show()
    end
    for i = #list + 1, #items do items[i]:Hide() end
    menu:SetSize(MENU_W, -y + 6)
end

local function ToggleMenu()
    if menu:IsShown() then return menu:Hide() end
    GameTooltip:Hide()
    ns.BuildMenu()
    menu:ClearAllPoints()
    menu:SetPoint("TOPRIGHT", button, "BOTTOMLEFT", 8, 4)
    menu:Show()
end

-- Left-click opens the spell window, right-click the settings menu.
button:SetScript("OnClick", function(_, mouseButton)
    if mouseButton == "RightButton" then return ToggleMenu() end
    menu:Hide()
    GameTooltip:Hide()
    if ns.ToggleWindow then ns.ToggleWindow() end
end)

-- Close the menu when clicking anywhere else.
menu:RegisterEvent("GLOBAL_MOUSE_DOWN")
menu:SetScript("OnEvent", function(self)
    if self:IsShown() and not self:IsMouseOver() and not button:IsMouseOver() then
        self:Hide()
    end
end)

-- Show or hide -------------------------------------------------------------

function ns.SetMinimapButtonShown(show)
    Settings().hide = not show
    if show then Place(); button:Show() else button:Hide(); menu:Hide() end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    if Settings().hide then button:Hide() else Place(); button:Show() end
end)

-- Trainer Advisor: the panel.
-- Plain flat styling and the game's own font objects, so UI suites that
-- replace fonts (EllesmereUI, ElvUI and others) restyle it automatically.

local _, ns = ...

local WIDTH = 300
local ROW_H = 34

local COLOR_TRAIN = { 0.35, 0.85, 0.35 }
local COLOR_SKIP  = { 0.95, 0.75, 0.25 }

local panel = CreateFrame("Frame", "TrainerAdvisorPanel", UIParent,
    BackdropTemplateMixin and "BackdropTemplate" or nil)
panel:SetWidth(WIDTH)
panel:SetFrameStrata("HIGH")
panel:SetClampedToScreen(true)
panel:SetMovable(true)
panel:EnableMouse(true)
panel:Hide()

if panel.SetBackdrop then
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    panel:SetBackdropColor(0.06, 0.06, 0.07, 0.94)
    panel:SetBackdropBorderColor(0, 0, 0, 1)
end

-- Header (drag to move) -------------------------------------------------

local header = CreateFrame("Frame", nil, panel)
header:SetPoint("TOPLEFT", 1, -1)
header:SetPoint("TOPRIGHT", -1, -1)
header:SetHeight(28)
header:EnableMouse(true)
header:RegisterForDrag("LeftButton")
header:SetScript("OnDragStart", function() panel:StartMoving() end)
header:SetScript("OnDragStop", function()
    panel:StopMovingOrSizing()
    local point, _, relPoint, x, y = panel:GetPoint(1)
    TrainerAdvisorCharDB.position = { point, relPoint, x, y }
end)

local headerBg = header:CreateTexture(nil, "BACKGROUND")
headerBg:SetAllPoints()
headerBg:SetColorTexture(1, 1, 1, 0.05)

local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("LEFT", 10, 0)

local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
close:SetSize(24, 24)
close:SetPoint("RIGHT", -2, 0)
close:SetScript("OnClick", function() panel:Hide() end)

-- Spec button -------------------------------------------------------------

local specBtn = CreateFrame("Button", nil, panel)
specBtn:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 9, -6)
specBtn:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -9, -6)
specBtn:SetHeight(18)
local specText = specBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
specText:SetPoint("LEFT")
specText:SetJustifyH("LEFT")
specBtn:SetScript("OnClick", function()
    local _, token = UnitClass("player")
    local specs = ns.Data.specs[token]
    if not specs then return end
    local c = TrainerAdvisorCharDB
    -- Cycle: auto -> spec 1 -> spec 2 -> spec 3 -> auto
    if not c.specOverride then
        c.specOverride = specs[1].key
    else
        local nextKey
        for i, s in ipairs(specs) do
            if s.key == c.specOverride then
                nextKey = specs[i + 1] and specs[i + 1].key or nil
            end
        end
        c.specOverride = nextKey
    end
    ns.Refresh()
end)
specBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Click to choose which spec's list to use")
    GameTooltip:Show()
end)
specBtn:SetScript("OnLeave", GameTooltip_Hide)

-- Rows ------------------------------------------------------------------

-- Row area. Every spell gets a row; this area only scrolls (mouse wheel)
-- when the list is taller than the screen.
local rowArea = CreateFrame("ScrollFrame", nil, panel)
local rowContent = CreateFrame("Frame", nil, rowArea)
rowContent:SetSize(WIDTH - 20, 1)
rowArea:SetScrollChild(rowContent)
rowArea:EnableMouseWheel(true)
rowArea:SetScript("OnMouseWheel", function(self, delta)
    local maxScroll = math.max(0, (rowContent:GetHeight() or 0) - (self:GetHeight() or 0))
    local v = (self:GetVerticalScroll() or 0) - delta * ROW_H * 2
    self:SetVerticalScroll(math.max(0, math.min(v, maxScroll)))
end)

local rows = {}
local order -- display order, kept while the panel is open

local function RowTagOnClick(self)
    ns.ToggleSpell(self.spellName, self.rank)
    ns.Refresh()
end

local function RowOnEnter(self)
    if not self.serviceIndex then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if GameTooltip.SetTrainerService then
        GameTooltip:SetTrainerService(self.serviceIndex)
    else
        GameTooltip:SetText(self.spellName or "")
    end
    GameTooltip:Show()
end

local function GetRow(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Frame", nil, rowContent)
    r:SetHeight(ROW_H)
    r:EnableMouse(true)
    r:SetScript("OnEnter", RowOnEnter)
    r:SetScript("OnLeave", GameTooltip_Hide)
    r:SetScript("OnMouseUp", function(self, mouseButton)
        if mouseButton == "LeftButton" and self.tag and self.tag.spellName then
            RowTagOnClick(self.tag)
        end
    end)
    r.hl = r:CreateTexture(nil, "HIGHLIGHT")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(1, 1, 1, 0.05)

    r.line = r:CreateTexture(nil, "BACKGROUND")
    r.line:SetPoint("TOPLEFT")
    r.line:SetPoint("TOPRIGHT")
    r.line:SetHeight(1)
    r.line:SetColorTexture(1, 1, 1, 0.06)

    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(24, 24)
    r.icon:SetPoint("LEFT", 0, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    r.tag = CreateFrame("Button", nil, r, BackdropTemplateMixin and "BackdropTemplate" or nil)
    r.tag:SetSize(52, 20)
    r.tag:SetPoint("RIGHT", 0, 0)
    if r.tag.SetBackdrop then
        r.tag:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
    end
    r.tag.text = r.tag:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.tag.text:SetPoint("CENTER")
    r.tag:RegisterForClicks("LeftButtonUp")
    r.tag:SetScript("OnClick", RowTagOnClick)
    r.tag:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Click the row or this tag to switch between Train and Skip")
        if self.reason then GameTooltip:AddLine(self.reason, 1, 1, 1) end
        GameTooltip:Show()
    end)
    r.tag:SetScript("OnLeave", GameTooltip_Hide)

    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, 1)
    r.name:SetPoint("RIGHT", r.tag, "LEFT", -6, 0)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)

    r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.sub:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 8, -1)
    r.sub:SetPoint("RIGHT", r.tag, "LEFT", -6, 0)
    r.sub:SetJustifyH("LEFT")
    r.sub:SetWordWrap(false)

    rows[i] = r
    return r
end

-- Footer ----------------------------------------------------------------

local emptyText = panel:CreateFontString(nil, "OVERLAY", "GameFontDisable")
emptyText:SetText("Nothing new to learn right now.")

local moreText = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")

local costLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
costLabel:SetText("Recommended cost")
local costValue = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

local saveLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
saveLabel:SetText("Saved by skipping")
local saveValue = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

local goldLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
goldLabel:SetText("Your gold")
local goldValue = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

local learnBtn = CreateFrame("Button", "TrainerAdvisorLearnButton", panel, "UIPanelButtonTemplate")
learnBtn:SetHeight(24)
learnBtn:SetScript("OnClick", function() ns.ConfirmLearn() end)

-- Confirmation area, shown in place of the Learn button.
local confirmText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
confirmText:SetJustifyH("LEFT")
confirmText:SetWordWrap(true)

local yesBtn = CreateFrame("Button", "TrainerAdvisorConfirmLearn", panel, "UIPanelButtonTemplate")
yesBtn:SetHeight(24)
yesBtn:SetText("Learn")
yesBtn:SetScript("OnClick", function() ns.AcceptConfirm() end)

local noBtn = CreateFrame("Button", "TrainerAdvisorConfirmCancel", panel, "UIPanelButtonTemplate")
noBtn:SetHeight(24)
noBtn:SetText(CANCEL or "Cancel")
noBtn:SetScript("OnClick", function() ns.CancelConfirm() end)

-- Placement --------------------------------------------------------------

local function Place()
    panel:ClearAllPoints()
    local pos = TrainerAdvisorCharDB.position
    if pos then
        panel:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        return
    end
    -- Attach to whichever trainer frame is showing, if any.
    local trainer = _G.ClassTrainerFrame
    if trainer and trainer:IsShown() then
        panel:SetPoint("TOPLEFT", trainer, "TOPRIGHT", 4, 0)
    else
        panel:SetPoint("CENTER", UIParent, "CENTER", 260, 60)
    end
end

-- Refresh ----------------------------------------------------------------

function ns.Refresh()
    if not panel:IsShown() then return end

    local specKey, specName, isAuto = ns.GetSpec()
    title:SetText("Trainer Advisor")
    if specName then
        specText:SetText(("Spec: |cffffffff%s|r%s"):format(specName, isAuto and " (from your talents)" or " (chosen by you)"))
    else
        specText:SetText("No list for your class yet, so every spell shows Train.")
    end

    local list = ns.Scan()

    -- Train spells first, so the ones you'll buy are easy to see. The order is
    -- kept while you flip tags (rows never jump), and is worked out again only
    -- when the trainer's list itself changes, such as after buying.
    local keys, byKey = {}, {}
    for _, sp in ipairs(list) do
        local k = sp.name .. "#" .. sp.rank
        keys[#keys + 1] = k
        byKey[k] = sp
    end
    local sameSet = order and #order == #keys
    if sameSet then
        for _, k in ipairs(order) do if not byKey[k] then sameSet = false break end end
    end
    if not sameSet then
        order = {}
        for _, sp in ipairs(list) do if sp.decision == "train" then order[#order + 1] = sp.name .. "#" .. sp.rank end end
        for _, sp in ipairs(list) do if sp.decision ~= "train" then order[#order + 1] = sp.name .. "#" .. sp.rank end end
    end
    local display = {}
    for _, k in ipairs(order) do display[#display + 1] = byKey[k] end

    -- Every spell gets a row.
    local contentH = #display * ROW_H
    local screenH = (UIParent.GetHeight and UIParent:GetHeight()) or 0
    local areaH = contentH
    if screenH > 0 then
        areaH = math.min(contentH, math.max(ROW_H * 6, screenH - 260))
    end
    rowArea:ClearAllPoints()
    rowArea:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -58)
    rowArea:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -10, -58)
    rowArea:SetHeight(math.max(areaH, 1))
    rowContent:SetHeight(math.max(contentH, 1))
    local maxScroll = math.max(0, contentH - areaH)
    if (rowArea:GetVerticalScroll() or 0) > maxScroll then rowArea:SetVerticalScroll(maxScroll) end

    local ry = 0
    for i = 1, #display do
        local s = display[i]
        local r = GetRow(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", rowContent, "TOPLEFT", 0, ry)
        r:SetPoint("TOPRIGHT", rowContent, "TOPRIGHT", 0, ry)
        r.serviceIndex = s.index
        r.icon:SetTexture(s.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.name:SetText(s.name)
        r.sub:SetText(s.hasRank and ("Rank %d - %s"):format(s.rank, ns.FormatMoney(s.cost)) or ns.FormatMoney(s.cost))

        local col = (s.decision == "train") and COLOR_TRAIN or COLOR_SKIP
        r.tag.spellName = s.name
        r.tag.rank = s.rank
        r.tag.reason = s.reason
        r.tag.text:SetText(s.decision == "train" and "Train" or "Skip")
        r.tag.text:SetTextColor(col[1], col[2], col[3])
        if r.tag.SetBackdrop then
            r.tag:SetBackdropColor(col[1], col[2], col[3], 0.15)
            r.tag:SetBackdropBorderColor(col[1], col[2], col[3], 0.6)
        end
        r:Show()
        ry = ry - ROW_H
    end
    for i = #display + 1, #rows do rows[i]:Hide() end
    local y = -58 - (#display > 0 and areaH or 0)

    emptyText:ClearAllPoints()
    moreText:ClearAllPoints()
    if #list == 0 then
        emptyText:SetPoint("TOPLEFT", 12, y - 6)
        emptyText:Show()
        y = y - 26
    else
        emptyText:Hide()
    end
    if contentH > areaH then
        moreText:SetText(("Scroll to see all %d spells."):format(#display))
        moreText:SetPoint("TOPLEFT", 12, y - 4)
        moreText:Show()
        y = y - 20
    else
        moreText:Hide()
    end

    local trainCost, skipCost, trainCount = ns.Totals(list)
    y = y - 8
    costLabel:ClearAllPoints(); costLabel:SetPoint("TOPLEFT", 12, y)
    costValue:ClearAllPoints(); costValue:SetPoint("TOPRIGHT", -12, y)
    costValue:SetText(ns.FormatMoney(trainCost))
    local money = GetMoney()
    if trainCost > money then
        costValue:SetTextColor(1, 0.3, 0.3)
    else
        costValue:SetTextColor(1, 1, 1)
    end
    y = y - 16
    saveLabel:ClearAllPoints(); saveLabel:SetPoint("TOPLEFT", 12, y)
    saveValue:ClearAllPoints(); saveValue:SetPoint("TOPRIGHT", -12, y)
    saveValue:SetText(skipCost > 0 and ns.FormatMoney(skipCost) or "Nothing to skip")
    y = y - 16
    goldLabel:ClearAllPoints(); goldLabel:SetPoint("TOPLEFT", 12, y)
    goldValue:ClearAllPoints(); goldValue:SetPoint("TOPRIGHT", -12, y)
    goldValue:SetText(ns.FormatMoney(money))
    y = y - 24

    local text = ns.TA.confirming and ns.ConfirmText(list, money)
    if ns.TA.confirming and not text then ns.TA.confirming = nil end

    if text then
        learnBtn:Hide()
        confirmText:ClearAllPoints()
        confirmText:SetPoint("TOPLEFT", 12, y)
        confirmText:SetWidth(WIDTH - 24)
        confirmText:SetText(text)
        confirmText:Show()
        y = y - math.ceil(confirmText:GetStringHeight() or 28) - 10
        yesBtn:ClearAllPoints()
        yesBtn:SetPoint("TOPLEFT", 10, y)
        yesBtn:SetPoint("TOPRIGHT", panel, "TOP", -3, y)
        noBtn:ClearAllPoints()
        noBtn:SetPoint("TOPLEFT", panel, "TOP", 3, y)
        noBtn:SetPoint("TOPRIGHT", -10, y)
        yesBtn:Show(); noBtn:Show()
        y = y - 34
    else
        confirmText:Hide(); yesBtn:Hide(); noBtn:Hide()
        learnBtn:ClearAllPoints()
        learnBtn:SetPoint("TOPLEFT", 10, y)
        learnBtn:SetPoint("TOPRIGHT", -10, y)
        if ns.TA.learning then
            learnBtn:SetText("Learning...")
        elseif trainCount > 0 then
            learnBtn:SetText(("Learn recommended (%d)"):format(trainCount))
        else
            learnBtn:SetText("Learn recommended")
        end
        learnBtn:SetEnabled(trainCount > 0 and not ns.TA.learning)
        learnBtn:Show()
        y = y - 34
    end

    panel:SetHeight(-y)
end

function ns.Show()
    order = nil
    Place()
    panel:Show()
    ns.Refresh()
end

function ns.Hide()
    panel:Hide()
end

function ns.IsShown()
    return panel:IsShown()
end

-- Trainer Advisor: the panel.
-- Plain flat styling and the game's own font objects, so UI suites that
-- replace fonts (EllesmereUI, ElvUI and others) restyle it automatically.

local _, ns = ...
local L = ns.L

local ROW_H = 34
-- Default size, and the limits for resizing with the corner grip.
local DEFAULT_WIDTH, MIN_WIDTH, MAX_WIDTH = 300, 260, 520
local DEFAULT_ROWS, MIN_ROWS, MAX_ROWS = 14, 5, 30

local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local function Width()
    local w = TrainerAdvisorCharDB and TrainerAdvisorCharDB.width
    return Clamp(tonumber(w) or DEFAULT_WIDTH, MIN_WIDTH, MAX_WIDTH)
end
local function VisibleRows()
    local r = TrainerAdvisorCharDB and TrainerAdvisorCharDB.rows
    return Clamp(tonumber(r) or DEFAULT_ROWS, MIN_ROWS, MAX_ROWS)
end
local function Locked() return TrainerAdvisorCharDB and TrainerAdvisorCharDB.locked end

local COLOR_TRAIN = { 0.35, 0.85, 0.35 }
local COLOR_SKIP  = { 0.95, 0.75, 0.25 }
local COLOR_KNOWN = { 0.6, 0.6, 0.6 }

-- Styles ----------------------------------------------------------------
-- Four looks for the panel, chosen in the settings window (Look). Saved for
-- the whole account. Everything here only changes our own frames.
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GOLD_LINE = { 0.79, 0.65, 0.35 }
local STYLES = {
    classic = {
        name = "Classic", bg = { 0.06, 0.06, 0.07 }, alpha = 0.94, edge = { 0, 0, 0, 1 },
        inset = 1, headerH = 28, header = { 1, 1, 1, 0.05 }, titleFont = "GameFontNormal",
        rowLine = { 1, 1, 1, 0.06 }, tags = "tint", buttons = "template",
        train = COLOR_TRAIN, skip = COLOR_SKIP,
    },
    modern = {
        name = "Modern", bg = { 0.086, 0.086, 0.10 }, alpha = 0.92, edge = { 1, 1, 1, 0.10 },
        inset = 1, headerH = 32, headerLine = { 1, 1, 1, 0.08 }, titleFont = "GameFontHighlight",
        upper = true, accentBar = true, rowBg = { 1, 1, 1, 0.03 }, tags = "solid", buttons = "flat",
        accent = { 0.31, 0.64, 1 }, train = { 0.12, 0.48, 0.24 }, skip = { 0.35, 0.15, 0.15 },
        trainText = { 0.87, 1, 0.91 }, skipText = { 1, 0.82, 0.82 },
    },
    ellesmere = {
        name = "Ellesmere", bg = { 0.04, 0.04, 0.04 }, alpha = 0.92, edge = { 0, 0, 0, 1 },
        inset = 1, headerH = 24, header = { 0, 0, 0, 1 }, titleFont = "GameFontHighlight",
        rowStripe = { 1, 1, 1, 0.025 }, tags = "stripe", buttons = "flat", accentSpec = true,
        accent = { 0.66, 0.82, 0.44 }, train = { 0.25, 0.82, 0.44 }, skip = { 0.88, 0.31, 0.31 },
    },
    blizzard = {
        name = "Blizzard", alpha = 1, inset = 7, headerH = 28, blizzard = true,
        header = { 0.35, 0.08, 0.06, 0.9 }, headerLine = { GOLD_LINE[1], GOLD_LINE[2], GOLD_LINE[3], 1 },
        titleFont = "GameFontNormal", center = true,
        rowLine = { GOLD_LINE[1], GOLD_LINE[2], GOLD_LINE[3], 0.18 }, tags = "gold", buttons = "template",
        train = { 0.17, 0.48, 0.12 }, skip = { 0.48, 0.12, 0.12 },
        trainText = { 0.88, 1, 0.82 }, skipText = { 1, 0.85, 0.85 },
    },
}
ns.STYLE_ORDER = { "classic", "modern", "ellesmere", "blizzard" }
ns.STYLES = STYLES

local function DB() return TrainerAdvisorDB or {} end
function ns.GetStyle()
    local k = DB().style
    return STYLES[k] and k or "classic"
end
local function Style() return STYLES[ns.GetStyle()] end

-- The accent colour for Modern and Ellesmere: your class colour, unless
-- that's turned off in Look.
local function Accent(st)
    st = st or Style()
    if DB().classAccent ~= false then
        local _, token = UnitClass("player")
        local c = token and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
        if c then return { c.r, c.g, c.b } end
    end
    return st.accent or { 1, 0.82, 0 }
end
ns.StyleAccent = Accent

-- Background opacity (Look slider), 0.3 to 1. nil = the style's own.
function ns.GetBgAlpha()
    local a = tonumber(DB().bgAlpha)
    if a then return math.max(0.3, math.min(1, a)) end
    return Style().alpha
end
function ns.ShowBorder() return DB().border ~= false end

-- A 1-pixel border made of four textures (for frames without a backdrop).
local function AddEdges(f, layer)
    local e = {}
    for i = 1, 4 do e[i] = f:CreateTexture(nil, layer or "BORDER") end
    e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(1)
    e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(1)
    e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(1)
    e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(1)
    function e.SetColor(r, g, b, a) for i = 1, 4 do e[i]:SetColorTexture(r, g, b, a) end end
    function e.SetShown(on) for i = 1, 4 do e[i]:SetShown(on) end end
    return e
end
ns.AddEdges = AddEdges

-- Our Learn / Clear buttons use Blizzard's red button template. The flat
-- styles hide the template's own textures (on our buttons only) and show a
-- flat background and border instead.
local skinned = {}
local StyleRow, StyleTag
local function Skinnable(b, primary)
    b.tplRegions = {}
    for _, r in ipairs({ b:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "Texture" then b.tplRegions[#b.tplRegions + 1] = r end
    end
    b.flatBg = b:CreateTexture(nil, "BACKGROUND")
    b.flatBg:SetAllPoints()
    b.flatEdge = AddEdges(b)
    b.flatHl = b:CreateTexture(nil, "HIGHLIGHT")
    b.flatHl:SetAllPoints()
    b.flatLine = b:CreateTexture(nil, "ARTWORK")
    b.flatLine:SetPoint("BOTTOMLEFT"); b.flatLine:SetPoint("BOTTOMRIGHT"); b.flatLine:SetHeight(2)
    b.primary = primary
    skinned[#skinned + 1] = b
    return b
end

local function SkinButton(b, st, accent)
    local flat = st.buttons == "flat"
    for _, r in ipairs(b.tplRegions) do r:SetAlpha(flat and 0 or 1) end
    b.flatBg:SetShown(flat); b.flatEdge.SetShown(flat); b.flatLine:SetShown(false)
    b.flatHl:SetColorTexture(1, 1, 1, flat and 0.08 or 0)
    if flat then
        local modern = ns.GetStyle() == "modern"
        if b.primary and modern then
            b.flatBg:SetColorTexture(accent[1] * 0.75, accent[2] * 0.75, accent[3] * 0.75, 1)
            b.flatEdge.SetColor(accent[1], accent[2], accent[3], 1)
        elseif modern then
            b.flatBg:SetColorTexture(1, 1, 1, 0.08)
            b.flatEdge.SetColor(1, 1, 1, 0.14)
        else
            b.flatBg:SetColorTexture(0.07, 0.07, 0.07, 1)
            b.flatEdge.SetColor(0.2, 0.2, 0.2, 1)
            if b.primary then
                b.flatLine:SetColorTexture(accent[1], accent[2], accent[3], 1)
                b.flatLine:Show()
            end
        end
        b:SetNormalFontObject(GameFontHighlight)
    else
        b:SetNormalFontObject(GameFontNormal)
    end
    b:SetHighlightFontObject(GameFontHighlight)
    b:SetDisabledFontObject(GameFontDisable)
end

local panel = CreateFrame("Frame", "TrainerAdvisorPanel", UIParent,
    BackdropTemplateMixin and "BackdropTemplate" or nil)
panel:SetWidth(DEFAULT_WIDTH)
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
header:SetScript("OnDragStart", function()
    if Locked() then return end
    panel.moving = true
    panel:StartMoving()
end)
header:SetScript("OnDragStop", function()
    if not panel.moving then return end
    panel.moving = nil
    panel:StopMovingOrSizing()
    local point, _, relPoint, x, y = panel:GetPoint(1)
    TrainerAdvisorCharDB.position = { point, relPoint, x, y }
end)

local headerBg = header:CreateTexture(nil, "BACKGROUND")
headerBg:SetAllPoints()
headerBg:SetColorTexture(1, 1, 1, 0.05)

local headerLine = header:CreateTexture(nil, "BORDER")
headerLine:SetPoint("BOTTOMLEFT"); headerLine:SetPoint("BOTTOMRIGHT"); headerLine:SetHeight(1)

local accentBar = header:CreateTexture(nil, "ARTWORK")
accentBar:SetSize(3, 12)
accentBar:SetPoint("LEFT", 9, 0)

local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("LEFT", 10, 0)

local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
close:SetSize(24, 24)
close:SetPoint("RIGHT", -2, 0)
close:SetScript("OnClick", function() panel:Hide() end)

-- A plain "x" close button for the flat styles.
local closeFlat = CreateFrame("Button", nil, header)
closeFlat:SetSize(22, 22)
closeFlat:SetPoint("RIGHT", -4, 0)
closeFlat.text = closeFlat:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
closeFlat.text:SetPoint("CENTER")
closeFlat.text:SetText("x")
closeFlat.hl = closeFlat:CreateTexture(nil, "HIGHLIGHT")
closeFlat.hl:SetAllPoints()
closeFlat.hl:SetColorTexture(1, 1, 1, 0.1)
closeFlat:SetScript("OnClick", function() panel:Hide() end)

-- Lock button: when locked, the panel can't be moved or resized.
local lockBtn = CreateFrame("Button", nil, header)
lockBtn:SetSize(48, 18)
lockBtn:SetPoint("RIGHT", header, "RIGHT", -28, 0)
lockBtn.text = lockBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
lockBtn.text:SetPoint("RIGHT")
lockBtn:SetScript("OnClick", function()
    ns.SetLocked(not Locked())
end)
lockBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    if Locked() then
        GameTooltip:SetText(L["Locked"])
        GameTooltip:AddLine(L["Click to unlock, so you can drag the title to move the panel and the corner to resize it."], 1, 1, 1, true)
    else
        GameTooltip:SetText(L["Unlocked"])
        GameTooltip:AddLine(L["Drag the title to move the panel and the bottom-right corner to resize it. Click to lock it in place."], 1, 1, 1, true)
    end
    GameTooltip:Show()
end)
lockBtn:SetScript("OnLeave", GameTooltip_Hide)
ns.lockBtn = lockBtn

-- Spec button -------------------------------------------------------------

-- Filter button, at the right end of the spec line. Opens our own small
-- menu (not Blizzard's dropdown) to choose which spells are listed.
local filterBtn = CreateFrame("Button", nil, panel, BackdropTemplateMixin and "BackdropTemplate" or nil)
filterBtn:SetSize(58, 18)
filterBtn:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -9, -6)
if filterBtn.SetBackdrop then
    filterBtn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    filterBtn:SetBackdropColor(1, 1, 1, 0.06)
    filterBtn:SetBackdropBorderColor(1, 1, 1, 0.25)
end
filterBtn.text = filterBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
filterBtn.text:SetPoint("CENTER")
filterBtn.text:SetText(L["Filter"] .. " v")
filterBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L["Choose which spells to list"])
    GameTooltip:Show()
end)
filterBtn:SetScript("OnLeave", GameTooltip_Hide)

local filterMenu = CreateFrame("Frame", nil, panel, BackdropTemplateMixin and "BackdropTemplate" or nil)
filterMenu:SetFrameStrata("DIALOG")
filterMenu:SetClampedToScreen(true)
filterMenu:EnableMouse(true)
filterMenu:Hide()
if filterMenu.SetBackdrop then
    filterMenu:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    filterMenu:SetBackdropColor(0.06, 0.06, 0.07, 0.97)
    filterMenu:SetBackdropBorderColor(0, 0, 0, 1)
end

local FILTERS = {
    { key = "available", label = L["Available now"] },
    { key = "later", label = L["Needs a higher level"] },
    { key = "known", label = L["Already known"] },
}
local filterItems = {}
local function RefreshFilterMenu()
    local f = ns.Filters()
    for _, item in ipairs(filterItems) do
        local on = f[item.key]
        item.text:SetText((on and "|cff5ad95a[x]|r  " or "|cff777777[ ]|r  ") .. item.label)
    end
end
for i, def in ipairs(FILTERS) do
    local b = CreateFrame("Button", nil, filterMenu)
    b:SetHeight(22)
    b:SetPoint("TOPLEFT", 1, -4 - (i - 1) * 22)
    b:SetPoint("TOPRIGHT", -1, -4 - (i - 1) * 22)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(1, 1, 1, 0.08)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", 10, 0)
    b.text:SetJustifyH("LEFT")
    b.key = def.key
    b.label = def.label
    b:SetScript("OnClick", function(self)
        local f = ns.Filters()
        f[self.key] = not f[self.key]
        RefreshFilterMenu()
        ns.Refresh()
    end)
    filterItems[i] = b
end
filterMenu:SetSize(190, 8 + #FILTERS * 22)

filterBtn:SetScript("OnClick", function(self)
    if filterMenu:IsShown() then return filterMenu:Hide() end
    GameTooltip:Hide()
    RefreshFilterMenu()
    filterMenu:ClearAllPoints()
    -- Opens beside the panel, on the right, so it doesn't cover the spells.
    filterMenu:SetPoint("TOP", self, "TOP", 0, 0)
    filterMenu:SetPoint("LEFT", panel, "RIGHT", 4, 0)
    filterMenu:Show()
end)

-- Close the filter menu when clicking anywhere else.
filterMenu:RegisterEvent("GLOBAL_MOUSE_DOWN")
filterMenu:SetScript("OnEvent", function(self)
    if self:IsShown() and not self:IsMouseOver() and not filterBtn:IsMouseOver() then
        self:Hide()
    end
end)

local specBtn = CreateFrame("Button", nil, panel)
specBtn:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 9, -6)
specBtn:SetPoint("TOPRIGHT", filterBtn, "TOPLEFT", -6, 0)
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
    GameTooltip:SetText(L["Click to choose which spec's list to use"])
    GameTooltip:Show()
end)
specBtn:SetScript("OnLeave", GameTooltip_Hide)

-- Rows ------------------------------------------------------------------

-- Row area. Every spell gets a row; 14 are visible and the rest scroll
-- into view with the mouse wheel.
local rowArea = CreateFrame("ScrollFrame", nil, panel)
local rowContent = CreateFrame("Frame", nil, rowArea)
rowContent:SetSize(DEFAULT_WIDTH - 20, 1)
rowArea:SetScrollChild(rowContent)
rowArea:EnableMouseWheel(true)

-- Scroll bar, shown only when there are more spells than fit. Our own
-- frames, so it looks the same under any UI addon.
local SCROLLBAR_W = 8
local track = CreateFrame("Button", nil, panel)
track:SetWidth(SCROLLBAR_W)
track:Hide()
track.bg = track:CreateTexture(nil, "BACKGROUND")
track.bg:SetAllPoints()
track.bg:SetColorTexture(1, 1, 1, 0.08)
local thumb = CreateFrame("Button", nil, track)
thumb:SetWidth(SCROLLBAR_W)
thumb.tex = thumb:CreateTexture(nil, "ARTWORK")
thumb.tex:SetAllPoints()
thumb.col = { 1, 0.82, 0 }
thumb.tex:SetColorTexture(1, 0.82, 0, 0.7)
thumb:SetScript("OnEnter", function(self) local c = self.col; self.tex:SetColorTexture(c[1], c[2], c[3], 1) end)
thumb:SetScript("OnLeave", function(self) local c = self.col; self.tex:SetColorTexture(c[1], c[2], c[3], 0.7) end)
ns.scrollTrack, ns.scrollThumb = track, thumb

local function MaxScroll()
    return math.max(0, (rowContent:GetHeight() or 0) - (rowArea:GetHeight() or 0))
end

-- Size and place the thumb to match the list's scroll position.
local function UpdateThumb()
    local maxScroll = MaxScroll()
    local trackH = track:GetHeight() or 0
    if maxScroll <= 0 or trackH <= 0 then return end
    local viewH = rowArea:GetHeight() or 0
    local thumbH = math.max(20, trackH * viewH / (viewH + maxScroll))
    thumb:SetHeight(thumbH)
    local frac = (rowArea:GetVerticalScroll() or 0) / maxScroll
    thumb:ClearAllPoints()
    thumb:SetPoint("TOP", track, "TOP", 0, -frac * (trackH - thumbH))
end
ns.UpdateScrollThumb = UpdateThumb

local function SetScroll(v)
    rowArea:SetVerticalScroll(math.max(0, math.min(v, MaxScroll())))
    UpdateThumb()
end
ns.SetListScroll = SetScroll

rowArea:SetScript("OnMouseWheel", function(self, delta)
    SetScroll((self:GetVerticalScroll() or 0) - delta * ROW_H * 2)
end)
track:EnableMouseWheel(true)
track:SetScript("OnMouseWheel", function(_, delta)
    SetScroll((rowArea:GetVerticalScroll() or 0) - delta * ROW_H * 2)
end)

-- Scroll position for a cursor height on the track.
local function ScrollAtCursor(grabOffset)
    local _, cy = GetCursorPosition()
    cy = cy / (track:GetEffectiveScale() or 1)
    local top = track:GetTop() or 0
    local trackH = track:GetHeight() or 1
    local thumbH = thumb:GetHeight() or 0
    local room = math.max(1, trackH - thumbH)
    local frac = (top - cy - grabOffset) / room
    return math.max(0, math.min(frac, 1)) * MaxScroll()
end

-- Drag the thumb.
thumb:RegisterForDrag("LeftButton")
thumb:SetScript("OnMouseDown", function(self)
    local _, cy = GetCursorPosition()
    cy = cy / (track:GetEffectiveScale() or 1)
    self.grab = (self:GetTop() or cy) - cy
    self:SetScript("OnUpdate", function(me) SetScroll(ScrollAtCursor(me.grab or 0)) end)
end)
thumb:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
thumb:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)

-- Click the track to jump there.
track:SetScript("OnClick", function()
    SetScroll(ScrollAtCursor((thumb:GetHeight() or 0) / 2))
end)

local rows = {}

local function RowTagOnClick(self)
    ns.ToggleSpell(self.spellName, self.rank)
    ns.Refresh()
end

local function PickOnClick(self)
    if not self.spell or ns.TA.learning then return end
    ns.TogglePicked(self.spell)
    ns.Refresh()
end

local function RowOnEnter(self)
    local s = self.spell
    if not s then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not self.serviceIndex then
        -- Away from the trainer: what we saved at the last visit.
        GameTooltip:SetText(s.hasRank and (L["%s (Rank %d)"]):format(s.name, s.rank) or s.name)
        if s.known then
            GameTooltip:AddLine(L["You already know this."], 0.7, 0.7, 0.7, true)
        elseif s.ready then
            GameTooltip:AddLine(L["You can learn this at your trainer now."], 0.35, 0.85, 0.35, true)
        else
            GameTooltip:AddLine((L["Needs level %d."]):format(s.level), 1, 0.33, 0.33, true)
        end
        if not s.known then GameTooltip:AddLine((L["Cost: %s"]):format(ns.FormatMoney(s.cost)), 1, 1, 1) end
        if s.reason and not s.known then GameTooltip:AddLine(s.reason, 0.8, 0.8, 0.8, true) end
    elseif GameTooltip.SetTrainerService then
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

    r.bg = r:CreateTexture(nil, "BACKGROUND", nil, -1)
    r.bg:SetPoint("TOPLEFT", 0, -1)
    r.bg:SetPoint("BOTTOMRIGHT", 0, 1)

    -- Tick box: pick this spell to buy with "Learn picked".
    r.pick = CreateFrame("Button", nil, r, BackdropTemplateMixin and "BackdropTemplate" or nil)
    r.pick:SetSize(16, 16)
    r.pick:SetPoint("LEFT", 0, 0)
    if r.pick.SetBackdrop then
        r.pick:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        r.pick:SetBackdropColor(0, 0, 0, 0.5)
        r.pick:SetBackdropBorderColor(1, 1, 1, 0.35)
    end
    r.pick.check = r.pick:CreateTexture(nil, "OVERLAY")
    r.pick.check:SetPoint("CENTER", 1, 0)
    r.pick.check:SetSize(20, 20)
    r.pick.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    r.pick.check:Hide()
    r.pick:RegisterForClicks("LeftButtonUp")
    r.pick:SetScript("OnClick", PickOnClick)
    r.pick:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["Pick this spell"])
        GameTooltip:AddLine(L["Tick the spells you want, then press Learn picked to buy only those. Train or Skip doesn't matter here."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    r.pick:SetScript("OnLeave", GameTooltip_Hide)

    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(24, 24)
    r.icon:SetPoint("LEFT", r.pick, "RIGHT", 6, 0)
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
    r.tag.stripe = r.tag:CreateTexture(nil, "ARTWORK")
    r.tag.stripe:SetPoint("TOPLEFT"); r.tag.stripe:SetPoint("BOTTOMLEFT"); r.tag.stripe:SetWidth(3)
    r.tag.text = r.tag:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.tag.text:SetPoint("CENTER")
    r.tag:RegisterForClicks("LeftButtonUp")
    r.tag:SetScript("OnClick", RowTagOnClick)
    r.tag:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["Click the row or this tag to switch between Train and Skip"])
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
emptyText:SetText(L["Nothing new to learn right now."])

local moreText = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")

local costLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
costLabel:SetText(L["Recommended cost"])
local costValue = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

local saveLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
saveLabel:SetText(L["Saved by skipping"])
local saveValue = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

local goldLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
goldLabel:SetText(L["Your gold"])
local goldValue = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

local pickLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pickLabel:SetText(L["Picked cost"])
local pickValue = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

-- Riding savings line (both at the trainer and away). A button so it can
-- have a tooltip.
local ridingLine = CreateFrame("Button", nil, panel)
ridingLine.text = ridingLine:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
ridingLine.text:SetPoint("TOPLEFT")
ridingLine.text:SetJustifyH("LEFT")
ridingLine.text:SetWordWrap(true)
ridingLine:SetScript("OnEnter", function(self)
    local r = self.status
    if not r then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText((L["%s (level %d)"]):format(r.name, r.level))
    if r.fromInstructor then
        GameTooltip:AddLine(L["Price from your last riding instructor visit."], 1, 1, 1, true)
    else
        GameTooltip:AddLine(L["Usual price. Honored with your home faction takes 10% off; visit your riding instructor and I'll use their price."], 1, 1, 1, true)
    end
    if r.short > 0 then
        if ns.IncomeRates() then
            local earned, spent, played = ns.IncomeTotals()
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["Last two weeks (trainer costs not counted):"], 1, 0.82, 0)
            GameTooltip:AddDoubleLine(L["Earned (loot, selling, quests)"], ns.FormatMoney(earned), 1, 1, 1, 0.35, 0.85, 0.35)
            GameTooltip:AddDoubleLine(L["Spent (buying, repairs)"], ns.FormatMoney(spent), 1, 1, 1, 1, 0.33, 0.33)
            GameTooltip:AddDoubleLine(L["Time played"], (L["%dh %dm"]):format(math.floor(played / 3600), math.floor(played % 3600 / 60)), 1, 1, 1, 1, 1, 1)
        else
            GameTooltip:AddLine(L["Play for about half an hour and I'll guess how long it will take to save up."], 0.8, 0.8, 0.8, true)
        end
    end
    GameTooltip:AddLine(L["Type /ta riding off to hide this line."], 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end)
ridingLine:SetScript("OnLeave", GameTooltip_Hide)

-- Away from the trainer: says where the list comes from, in place of the
-- Learn buttons.
local awayNote = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
awayNote:SetJustifyH("LEFT")
awayNote:SetWordWrap(true)

local learnBtn = CreateFrame("Button", "TrainerAdvisorLearnButton", panel, "UIPanelButtonTemplate")
learnBtn:SetHeight(24)
learnBtn:SetScript("OnClick", function() ns.ConfirmLearn("recommended") end)
Skinnable(learnBtn, true)

-- Shown once at least one spell is ticked.
local pickBtn = CreateFrame("Button", "TrainerAdvisorLearnPickedButton", panel, "UIPanelButtonTemplate")
pickBtn:SetHeight(24)
pickBtn:SetScript("OnClick", function() ns.ConfirmLearn("picked") end)
Skinnable(pickBtn, true)

local clearBtn = CreateFrame("Button", "TrainerAdvisorClearPickedButton", panel, "UIPanelButtonTemplate")
clearBtn:SetHeight(24)
clearBtn:SetWidth(64)
clearBtn:SetText(L["Clear"])
clearBtn:SetScript("OnClick", function() ns.ClearPicked(); ns.Refresh() end)
clearBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L["Untick every picked spell"])
    GameTooltip:Show()
end)
clearBtn:SetScript("OnLeave", GameTooltip_Hide)
Skinnable(clearBtn)

-- Confirmation area, shown in place of the Learn button.
local confirmText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
confirmText:SetJustifyH("LEFT")
confirmText:SetWordWrap(true)

local yesBtn = CreateFrame("Button", "TrainerAdvisorConfirmLearn", panel, "UIPanelButtonTemplate")
yesBtn:SetHeight(24)
yesBtn:SetText(L["Learn"])
yesBtn:SetScript("OnClick", function() ns.AcceptConfirm() end)

local noBtn = CreateFrame("Button", "TrainerAdvisorConfirmCancel", panel, "UIPanelButtonTemplate")
noBtn:SetHeight(24)
noBtn:SetText(CANCEL or L["Cancel"])
noBtn:SetScript("OnClick", function() ns.CancelConfirm() end)
Skinnable(yesBtn, true)
Skinnable(noBtn)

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

-- Style ------------------------------------------------------------------

local FLAT_BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 }
local BLIZZ_BACKDROP = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 24,
    insets = { left = 6, right = 6, top = 6, bottom = 6 },
}

local function SetFrameLook(f, bg, edge)
    if not f.SetBackdrop then return end
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    f:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4])
end

function StyleRow(r, i, st)
    if st.rowLine then
        r.line:SetColorTexture(st.rowLine[1], st.rowLine[2], st.rowLine[3], st.rowLine[4])
        r.line:Show()
    else
        r.line:Hide()
    end
    local bg = st.rowBg or (st.rowStripe and i % 2 == 1 and st.rowStripe)
    if bg then
        r.bg:SetColorTexture(bg[1], bg[2], bg[3], bg[4])
        r.bg:Show()
    else
        r.bg:Hide()
    end
    local key = ns.GetStyle()
    if st.blizzard then
        SetFrameLook(r.pick, { 0, 0, 0, 0.8 }, { GOLD_LINE[1], GOLD_LINE[2], GOLD_LINE[3], 1 })
    elseif key == "ellesmere" then
        SetFrameLook(r.pick, { 0, 0, 0, 1 }, { 0.27, 0.27, 0.27, 1 })
    elseif key == "modern" then
        SetFrameLook(r.pick, { 0, 0, 0, 0.2 }, { 1, 1, 1, 0.5 })
    else
        SetFrameLook(r.pick, { 0, 0, 0, 0.5 }, { 1, 1, 1, 0.35 })
    end
end

function StyleTag(tag, kind, st)
    local col, text
    if kind == "known" then
        col, text = COLOR_KNOWN, COLOR_KNOWN
    elseif kind == "train" then
        col, text = st.train, st.trainText or st.train
    else
        col, text = st.skip, st.skipText or st.skip
    end
    tag.stripe:Hide()
    local mode = st.tags
    if mode == "solid" then
        if kind == "known" then col, text = { 0.25, 0.25, 0.25 }, { 0.8, 0.8, 0.8 } end
        SetFrameLook(tag, { col[1], col[2], col[3], 1 }, { col[1], col[2], col[3], 1 })
    elseif mode == "stripe" then
        SetFrameLook(tag, { 0, 0, 0, 1 }, { 0.2, 0.2, 0.2, 1 })
        tag.stripe:SetColorTexture(col[1], col[2], col[3], 1)
        tag.stripe:Show()
    elseif mode == "gold" then
        if kind == "known" then col, text = { 0.25, 0.22, 0.18 }, { 0.8, 0.8, 0.8 } end
        SetFrameLook(tag, { col[1], col[2], col[3], 1 }, { GOLD_LINE[1], GOLD_LINE[2], GOLD_LINE[3], 1 })
    else
        SetFrameLook(tag, { col[1], col[2], col[3], 0.15 }, { col[1], col[2], col[3], 0.6 })
    end
    tag.text:SetTextColor(text[1], text[2], text[3])
end

local appliedBackdrop
function ns.ApplyStyle()
    local key, st = ns.GetStyle(), Style()
    local accent = Accent(st)
    local alpha = ns.GetBgAlpha()
    local border = ns.ShowBorder()
    local IN = st.inset

    if panel.SetBackdrop then
        local want = st.blizzard and "blizzard" or "flat"
        if appliedBackdrop ~= want then
            panel:SetBackdrop(st.blizzard and BLIZZ_BACKDROP or FLAT_BACKDROP)
            appliedBackdrop = want
        end
        if st.blizzard then
            SetFrameLook(panel, { 1, 1, 1, alpha }, { 1, 1, 1, border and 1 or 0 })
        else
            local e = st.edge
            SetFrameLook(panel, { st.bg[1], st.bg[2], st.bg[3], alpha }, { e[1], e[2], e[3], border and e[4] or 0 })
        end
    end

    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", IN, -IN)
    header:SetPoint("TOPRIGHT", -IN, -IN)
    header:SetHeight(st.headerH)
    if st.header then
        headerBg:SetColorTexture(st.header[1], st.header[2], st.header[3], st.header[4])
        headerBg:Show()
    else
        headerBg:Hide()
    end
    if st.headerLine then
        headerLine:SetColorTexture(st.headerLine[1], st.headerLine[2], st.headerLine[3], st.headerLine[4])
        headerLine:Show()
    else
        headerLine:Hide()
    end
    accentBar:SetColorTexture(accent[1], accent[2], accent[3], 1)
    accentBar:SetShown(st.accentBar and true or false)

    title:SetFontObject(_G[st.titleFont] or GameFontNormal)
    title:ClearAllPoints()
    if st.center then
        title:SetPoint("CENTER")
    else
        title:SetPoint("LEFT", st.accentBar and 18 or 10, 0)
    end
    title:SetText(st.upper and string.upper("Trainer Advisor") or "Trainer Advisor")
    if key == "classic" or st.blizzard then
        title:SetTextColor(1, 0.82, 0)
    else
        title:SetTextColor(1, 1, 1)
    end
    close:SetShown(st.buttons == "template")
    closeFlat:SetShown(st.buttons == "flat")

    if st.blizzard then
        SetFrameLook(filterBtn, { 0.4, 0.05, 0.05, 1 }, { GOLD_LINE[1], GOLD_LINE[2], GOLD_LINE[3], 1 })
        SetFrameLook(filterMenu, { 0.1, 0.08, 0.06, 0.97 }, { GOLD_LINE[1], GOLD_LINE[2], GOLD_LINE[3], 1 })
    elseif key == "ellesmere" then
        SetFrameLook(filterBtn, { 0, 0, 0, 1 }, { 0.2, 0.2, 0.2, 1 })
        SetFrameLook(filterMenu, { 0.04, 0.04, 0.04, 0.97 }, { 0.2, 0.2, 0.2, 1 })
    elseif key == "modern" then
        SetFrameLook(filterBtn, { 1, 1, 1, 0.08 }, { 1, 1, 1, 0.12 })
        SetFrameLook(filterMenu, { 0.1, 0.1, 0.12, 0.97 }, { 1, 1, 1, 0.12 })
    else
        SetFrameLook(filterBtn, { 1, 1, 1, 0.06 }, { 1, 1, 1, 0.25 })
        SetFrameLook(filterMenu, { 0.06, 0.06, 0.07, 0.97 }, { 0, 0, 0, 1 })
    end

    local tc = (key == "classic" or st.blizzard) and { 1, 0.82, 0 } or accent
    thumb.col = tc
    thumb.tex:SetColorTexture(tc[1], tc[2], tc[3], 0.7)

    for _, b in ipairs(skinned) do SkinButton(b, st, accent) end

    if ns.grip then
        ns.grip:ClearAllPoints()
        ns.grip:SetPoint("BOTTOMRIGHT", -IN, IN)
    end
    return st, accent
end

-- Choose a style ("classic", "modern", "ellesmere" or "blizzard").
function ns.SetStyle(key)
    if not STYLES[key] then return end
    TrainerAdvisorDB.style = key
    if ns.Refresh then ns.Refresh() end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

-- Look settings changed (opacity, border, class colour).
function ns.SetLook(field, value)
    TrainerAdvisorDB[field] = value
    if ns.Refresh then ns.Refresh() end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

-- Refresh ----------------------------------------------------------------

function ns.Refresh()
    if not panel:IsShown() then return end

    local st, accent = ns.ApplyStyle()
    local IN = st.inset
    local TOP = -(IN + st.headerH + 29)
    local PX = 9 + IN
    local specKey, specName, isAuto = ns.GetSpec()
    if st.accentSpec then
        specText:SetTextColor(accent[1], accent[2], accent[3])
    else
        specText:SetTextColor(1, 1, 1)
    end
    if specName then
        specText:SetText((L["Spec: |cffffffff%s|r%s"]):format(L[specName], isAuto and L[" (from your talents)"] or L[" (chosen by you)"]))
    else
        specText:SetText(L["No list for your class yet, so every spell shows Train."])
    end

    local away = not (ns.TA.trainerOpen and ns.IsClassTrainer())
    panel.away = away
    -- "list" (and "now") are the spells you can learn right now: from the
    -- open trainer, or from the saved list when away. Only these count
    -- towards the totals. Spells for higher levels and spells you know come
    -- from the list saved at your last visit, and only show if the filter
    -- says so.
    local readyTrain, readySkip, later, known = ns.AwayGroups()
    local list = {}
    if away then
        for _, sp in ipairs(readyTrain) do list[#list + 1] = sp end
        for _, sp in ipairs(readySkip) do list[#list + 1] = sp end
    else
        list = ns.Scan()
    end
    local now = list

    -- Train spells first, then Skip, each in the trainer's own order. This is
    -- worked out on every refresh, so a flipped tag moves to its group straight
    -- away (you can scroll to it).
    local f = ns.Filters()
    local display = {}
    if f.available then
        for _, sp in ipairs(list) do if sp.decision == "train" then display[#display + 1] = sp end end
        for _, sp in ipairs(list) do if sp.decision ~= "train" then display[#display + 1] = sp end end
    end
    if f.later then for _, sp in ipairs(later) do display[#display + 1] = sp end end
    if f.known then for _, sp in ipairs(known) do display[#display + 1] = sp end end
    if filterMenu:IsShown() then RefreshFilterMenu() end

    -- Every spell gets a row. Up to 14 are visible; scroll for the rest.
    local contentH = #display * ROW_H
    local areaH = math.min(contentH, VisibleRows() * ROW_H)
    local scrolls = contentH > areaH
    local barRoom = scrolls and (SCROLLBAR_W + 4) or 0
    rowArea:ClearAllPoints()
    rowArea:SetPoint("TOPLEFT", panel, "TOPLEFT", PX, TOP)
    rowArea:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PX - barRoom, TOP)
    rowArea:SetHeight(math.max(areaH, 1))
    rowContent:SetWidth(Width() - 2 * PX - barRoom)
    rowContent:SetHeight(math.max(contentH, 1))
    local maxScroll = math.max(0, contentH - areaH)
    if (rowArea:GetVerticalScroll() or 0) > maxScroll then rowArea:SetVerticalScroll(maxScroll) end
    if scrolls then
        track:ClearAllPoints()
        track:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PX + 2, TOP)
        track:SetHeight(areaH)
        track:Show()
        UpdateThumb()
    else
        track:Hide()
    end

    local ry = 0
    for i = 1, #display do
        local s = display[i]
        local r = GetRow(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", rowContent, "TOPLEFT", 0, ry)
        r:SetPoint("TOPRIGHT", rowContent, "TOPRIGHT", 0, ry)
        -- Only rows from the open trainer have a service index (and can be bought).
        r.serviceIndex = s.index
        r.spell = s
        r.icon:SetTexture(s.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.name:SetText(s.name)
        local sub = s.hasRank and (L["Rank %d - %s"]):format(s.rank, ns.FormatMoney(s.cost)) or ns.FormatMoney(s.cost)
        local isLater = s.ready == false
        if isLater then sub = (L["Level %d"]):format(s.level) .. " - " .. sub end
        if s.known then sub = s.hasRank and (L["Rank %d"]):format(s.rank) or "" end
        r.sub:SetText(sub)
        r.icon:SetDesaturated(isLater and true or false)
        if isLater then
            r.name:SetTextColor(0.6, 0.6, 0.6)
        elseif s.known then
            r.name:SetTextColor(0.75, 0.75, 0.75)
        else
            r.name:SetTextColor(1, 1, 1)
        end

        -- Tick boxes only for spells you can buy here and now.
        r.icon:ClearAllPoints()
        if away then
            r.pick:Hide()
            r.icon:SetPoint("LEFT", 0, 0)
        else
            r.pick:SetShown(s.index ~= nil)
            r.icon:SetPoint("LEFT", r.pick, "RIGHT", 6, 0)
        end
        r.pick.spell = s
        r.pick.check:SetShown(s.index ~= nil and ns.IsPicked(s))

        StyleRow(r, i, st)
        r.tag.spellName = (not s.known) and s.name or nil
        r.tag.rank = s.rank
        r.tag.reason = s.reason
        r.tag:SetEnabled(not s.known)
        r.tag.text:SetText(s.known and L["Known"] or (s.decision == "train" and L["Train"] or L["Skip"]))
        StyleTag(r.tag, s.known and "known" or s.decision, st)
        r:Show()
        ry = ry - ROW_H
    end
    for i = #display + 1, #rows do rows[i]:Hide() end
    local y = TOP - (#display > 0 and areaH or 0)

    emptyText:ClearAllPoints()
    moreText:ClearAllPoints()
    if #display == 0 then
        if away and not ns.HasSnapshot() then
            emptyText:SetText(L["Visit your class trainer once so I know which spells it teaches."])
        elseif #list > 0 or (not f.later and #later > 0) or (not f.known and #known > 0) then
            emptyText:SetText(L["Your filter hides every spell. Click Filter to show more."])
        elseif away then
            emptyText:SetText(L["Nothing waiting at your trainer."])
        else
            emptyText:SetText(L["Nothing new to learn right now."])
        end
        emptyText:SetWidth(Width() - 2 * PX - 4)
        emptyText:SetJustifyH("LEFT")
        emptyText:SetPoint("TOPLEFT", PX + 2, y - 6)
        emptyText:Show()
        y = y - math.max(26, math.ceil(emptyText:GetStringHeight() or 14) + 12)
    else
        emptyText:Hide()
    end
    if contentH > areaH then -- (count below is what the filter shows)
        moreText:SetText((L["Scroll or drag the bar to see all %d spells."]):format(#display))
        moreText:SetPoint("TOPLEFT", PX + 2, y - 4)
        moreText:Show()
        y = y - 20
    else
        moreText:Hide()
    end

    local trainCost, skipCost, trainCount = ns.Totals(now)
    y = y - 8
    costLabel:ClearAllPoints(); costLabel:SetPoint("TOPLEFT", PX + 2, y)
    costValue:ClearAllPoints(); costValue:SetPoint("TOPRIGHT", -PX - 2, y)
    costValue:SetText(ns.FormatMoney(trainCost))
    local money = GetMoney()
    if trainCost > money then
        costValue:SetTextColor(1, 0.3, 0.3)
    else
        costValue:SetTextColor(1, 1, 1)
    end
    y = y - 16
    saveLabel:ClearAllPoints(); saveLabel:SetPoint("TOPLEFT", PX + 2, y)
    saveValue:ClearAllPoints(); saveValue:SetPoint("TOPRIGHT", -PX - 2, y)
    saveValue:SetText(skipCost > 0 and ns.FormatMoney(skipCost) or L["Nothing to skip"])
    y = y - 16
    goldLabel:ClearAllPoints(); goldLabel:SetPoint("TOPLEFT", PX + 2, y)
    goldValue:ClearAllPoints(); goldValue:SetPoint("TOPRIGHT", -PX - 2, y)
    goldValue:SetText(ns.FormatMoney(money))
    y = y - 16

    local picked = away and {} or ns.PickedList(list)
    local pickCost = 0
    for _, s in ipairs(picked) do pickCost = pickCost + s.cost end
    pickLabel:ClearAllPoints(); pickValue:ClearAllPoints()
    if #picked > 0 then
        pickLabel:SetPoint("TOPLEFT", PX + 2, y)
        pickValue:SetPoint("TOPRIGHT", -PX - 2, y)
        pickValue:SetText(ns.FormatMoney(pickCost))
        if pickCost > money then pickValue:SetTextColor(1, 0.3, 0.3) else pickValue:SetTextColor(1, 1, 1) end
        pickLabel:Show(); pickValue:Show()
        y = y - 16
    else
        pickLabel:Hide(); pickValue:Hide()
    end

    local riding = ns.RidingStatus and ns.RidingStatus()
    if riding then
        local rtext, enough = ns.RidingText(riding)
        ridingLine.status = riding
        ridingLine.text:SetWidth(Width() - 2 * PX - 4)
        ridingLine.text:SetText(rtext)
        if enough then
            ridingLine.text:SetTextColor(0.35, 0.85, 0.35)
        else
            ridingLine.text:SetTextColor(1, 0.75, 0.3)
        end
        local h = math.ceil(ridingLine.text:GetStringHeight() or 12)
        y = y - 4
        ridingLine:ClearAllPoints()
        ridingLine:SetPoint("TOPLEFT", PX + 2, y)
        ridingLine:SetSize(Width() - 2 * PX - 4, h)
        ridingLine:Show()
        y = y - h - 2
    else
        ridingLine.status = nil
        ridingLine:Hide()
    end
    y = y - 8

    local text = (not away) and ns.TA.confirming and ns.ConfirmText(list, money, ns.TA.confirming)
    if ns.TA.confirming and not text then ns.TA.confirming = nil end

    if away then
        confirmText:Hide(); yesBtn:Hide(); noBtn:Hide()
        learnBtn:Hide(); pickBtn:Hide(); clearBtn:Hide()
        local snap = TrainerAdvisorCharDB.snapshot
        if snap and snap.level then
            awayNote:SetText((L["From your last trainer visit (level %d). Grey spells need a higher level. Use Filter to choose what's listed. Go to your class trainer to learn them."]):format(snap.level))
        else
            awayNote:SetText(L["Talk to your class trainer and this window fills in."])
        end
        awayNote:ClearAllPoints()
        awayNote:SetPoint("TOPLEFT", PX + 2, y)
        awayNote:SetWidth(Width() - 2 * PX - 4)
        awayNote:Show()
        y = y - math.ceil(awayNote:GetStringHeight() or 24) - 12
    elseif text then
        awayNote:Hide()
        learnBtn:Hide(); pickBtn:Hide(); clearBtn:Hide()
        confirmText:ClearAllPoints()
        confirmText:SetPoint("TOPLEFT", PX + 2, y)
        confirmText:SetWidth(Width() - 2 * PX - 4)
        confirmText:SetText(text)
        confirmText:Show()
        y = y - math.ceil(confirmText:GetStringHeight() or 28) - 10
        yesBtn:ClearAllPoints()
        yesBtn:SetPoint("TOPLEFT", PX, y)
        yesBtn:SetPoint("TOPRIGHT", panel, "TOP", -3, y)
        noBtn:ClearAllPoints()
        noBtn:SetPoint("TOPLEFT", panel, "TOP", 3, y)
        noBtn:SetPoint("TOPRIGHT", -PX, y)
        yesBtn:Show(); noBtn:Show()
        y = y - 34
    else
        awayNote:Hide()
        confirmText:Hide(); yesBtn:Hide(); noBtn:Hide()
        if #picked > 0 then
            clearBtn:ClearAllPoints()
            clearBtn:SetPoint("TOPRIGHT", -PX, y)
            pickBtn:ClearAllPoints()
            pickBtn:SetPoint("TOPLEFT", PX, y)
            pickBtn:SetPoint("TOPRIGHT", clearBtn, "TOPLEFT", -6, 0)
            pickBtn:SetText(ns.TA.learning and L["Learning..."] or (L["Learn picked (%d)"]):format(#picked))
            pickBtn:SetEnabled(not ns.TA.learning)
            clearBtn:SetEnabled(not ns.TA.learning)
            pickBtn:Show(); clearBtn:Show()
            y = y - 30
        else
            pickBtn:Hide(); clearBtn:Hide()
        end
        learnBtn:ClearAllPoints()
        learnBtn:SetPoint("TOPLEFT", PX, y)
        learnBtn:SetPoint("TOPRIGHT", -PX, y)
        if ns.TA.learning then
            learnBtn:SetText(L["Learning..."])
        elseif trainCount > 0 then
            learnBtn:SetText((L["Learn recommended (%d)"]):format(trainCount))
        else
            learnBtn:SetText(L["Learn recommended"])
        end
        learnBtn:SetEnabled(trainCount > 0 and not ns.TA.learning)
        learnBtn:Show()
        y = y - 34
    end

    panel:SetWidth(Width())
    panel:SetHeight(-y + 3 + IN)
    lockBtn.text:SetText(Locked() and "|cffff7f7fLocked|r" or "|cff9d9d9dUnlocked|r")
    if Locked() then ns.grip:Hide() else ns.grip:Show() end
end

-- Resize grip (bottom-right corner). Dragging sideways changes the width;
-- dragging up or down changes how many rows show before scrolling.
local grip = CreateFrame("Button", nil, panel)
grip:SetSize(14, 14)
grip:SetPoint("BOTTOMRIGHT", -1, 1)
grip:SetFrameLevel((panel:GetFrameLevel() or 1) + 10)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
ns.grip = grip

local function GripUpdate(self)
    local cx, cy = GetCursorPosition()
    local scale = panel:GetEffectiveScale() or 1
    local dx = (cx - self.startX) / scale
    local dy = (self.startY - cy) / scale
    local c = TrainerAdvisorCharDB
    local w = Clamp(math.floor(self.startW + dx + 0.5), MIN_WIDTH, MAX_WIDTH)
    local r = Clamp(self.startRows + math.floor(dy / ROW_H + 0.5), MIN_ROWS, MAX_ROWS)
    if w ~= c.width or r ~= c.rows then
        c.width, c.rows = w, r
        ns.Refresh()
        if ns.RefreshOptions then ns.RefreshOptions() end
    end
end

grip:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" or Locked() then return end
    -- Keep the top-left corner still while resizing.
    local left, top = panel:GetLeft(), panel:GetTop()
    if left and top then
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
    self.startX, self.startY = GetCursorPosition()
    self.startW, self.startRows = Width(), VisibleRows()
    self:SetScript("OnUpdate", GripUpdate)
end)
local function GripStop(self)
    if not self:GetScript("OnUpdate") then return end
    self:SetScript("OnUpdate", nil)
    local left, top = panel:GetLeft(), panel:GetTop()
    if left and top then
        TrainerAdvisorCharDB.position = { "TOPLEFT", "BOTTOMLEFT", left, top }
    end
end
grip:SetScript("OnMouseUp", GripStop)
grip:SetScript("OnHide", GripStop)
grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L["Drag to resize"])
    GameTooltip:AddLine(L["Sideways for width, up or down for how many spells show."], 1, 1, 1, true)
    GameTooltip:Show()
end)
grip:SetScript("OnLeave", GameTooltip_Hide)

function ns.SetLocked(on)
    TrainerAdvisorCharDB.locked = on and true or nil
    if on and panel.moving then
        panel.moving = nil
        panel:StopMovingOrSizing()
    end
    if ns.Refresh then ns.Refresh() end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

-- Size presets, used by the minimap menu and the settings page.
ns.SIZE_PRESETS = {
    { name = "Small", width = 260, rows = 10 },
    { name = "Normal", width = DEFAULT_WIDTH, rows = DEFAULT_ROWS },
    { name = "Large", width = 380, rows = 20 },
}
ns.SIZE_LIMITS = { minWidth = MIN_WIDTH, maxWidth = MAX_WIDTH, minRows = MIN_ROWS, maxRows = MAX_ROWS }

function ns.GetSize() return Width(), VisibleRows() end

function ns.SetSize(w, rows)
    TrainerAdvisorCharDB.width = Clamp(w or Width(), MIN_WIDTH, MAX_WIDTH)
    TrainerAdvisorCharDB.rows = Clamp(rows or VisibleRows(), MIN_ROWS, MAX_ROWS)
    if ns.Refresh then ns.Refresh() end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

-- The preset matching the current size, if any.
function ns.CurrentPreset()
    local w, r = Width(), VisibleRows()
    for _, p in ipairs(ns.SIZE_PRESETS) do
        if p.width == w and p.rows == r then return p.name end
    end
    return nil
end

function ns.ResetSize()
    TrainerAdvisorCharDB.width, TrainerAdvisorCharDB.rows = nil, nil
    if ns.Refresh then ns.Refresh() end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

function ns.Show()
    rowArea:SetVerticalScroll(0)
    UpdateThumb()
    Place()
    panel:Show()
    ns.Refresh()
end

function ns.Hide()
    panel:Hide()
end

-- The window away from the trainer (/ta, /ta next, minimap click). At the
-- class trainer it is the normal panel.
function ns.OpenWindow()
    if ns.menu then ns.menu:Hide() end
    if panel:IsShown() then return ns.Refresh() end
    ns.Show()
end

function ns.ToggleWindow()
    if panel:IsShown() then panel:Hide() else ns.OpenWindow() end
end

-- The trainer closed: close the panel, unless it's the away window that
-- you opened yourself (for example while visiting a riding instructor).
function ns.TrainerClosed()
    if panel:IsShown() and panel.away then
        ns.Refresh()
    else
        panel:Hide()
    end
end

function ns.IsShown()
    return panel:IsShown()
end

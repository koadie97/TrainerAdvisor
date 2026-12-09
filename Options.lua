-- Trainer Advisor: the settings window.
-- Our own window (opened with /ta options, the minimap menu, or the button
-- on our page in Options -> AddOns), laid out with a menu down the left
-- side. Built only from our own frames. No Blizzard table or frame is
-- modified.

local addonName, ns = ...
local L = ns.L

-- Written into the code too, because the game only re-reads the .toc
-- (where the version also lives) on a full restart, not on /reload.
-- This way /ta version always shows the code that is actually running.
ns.CODE_VERSION = "0.18.4"
function ns.Version()
    return ns.CODE_VERSION
end

local WHITE = "Interface\\Buttons\\WHITE8X8"
local GOLD = { 1, 0.84, 0.42 }
local TEXT = { 0.91, 0.89, 0.86 }
local SOFT = { 0.81, 0.79, 0.75 }
local DIM = { 0.54, 0.52, 0.49 }
local BG = { 0.094, 0.086, 0.078 }
local WIN_W, WIN_H, NAV_W = 760, 500, 200
local CONTENT_W = WIN_W - NAV_W - 64
local TRACK_X, TRACK_W = 210, 250

local refreshers = {}
local function OnRefresh(fn) refreshers[#refreshers + 1] = fn end

local function AfterChange()
    if ns.Refresh then ns.Refresh() end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

-- A 1-pixel border from four textures.
local function Edges(f, layer)
    local e = {}
    for i = 1, 4 do e[i] = f:CreateTexture(nil, layer or "BORDER") end
    e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(1)
    e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(1)
    e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(1)
    e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(1)
    function e.SetColor(r, g, b, a) for i = 1, 4 do e[i]:SetColorTexture(r, g, b, a) end end
    return e
end

-- Window -------------------------------------------------------------------

local win = CreateFrame("Frame", "TrainerAdvisorSettingsWindow", UIParent,
    BackdropTemplateMixin and "BackdropTemplate" or nil)
win:SetSize(WIN_W, WIN_H)
win:SetPoint("CENTER", 0, 40)
win:SetFrameStrata("FULLSCREEN_DIALOG")
win:SetToplevel(true)
win:SetClampedToScreen(true)
win:SetMovable(true)
win:EnableMouse(true)
win:RegisterForDrag("LeftButton")
win:SetScript("OnDragStart", function(self) self:StartMoving() end)
win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
win:Hide()
if win.SetBackdrop then
    win:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    win:SetBackdropColor(BG[1], BG[2], BG[3], 0.97)
    win:SetBackdropBorderColor(1, 1, 1, 0.08)
end
ns.settingsWindow = win

-- Escape closes the window. Only while out of combat (the window closes
-- itself when combat starts).
win:EnableKeyboard(true)
win:SetScript("OnKeyDown", function(self, key)
    if InCombatLockdown() then return end
    if key == "ESCAPE" then
        self:SetPropagateKeyboardInput(false)
        self:Hide()
    else
        self:SetPropagateKeyboardInput(true)
    end
end)
win:RegisterEvent("PLAYER_REGEN_DISABLED")
win:SetScript("OnEvent", function(self) self:Hide() end)

local closeX = CreateFrame("Button", nil, win)
closeX:SetSize(24, 24)
closeX:SetPoint("TOPRIGHT", -10, -10)
closeX.text = closeX:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
closeX.text:SetPoint("CENTER")
closeX.text:SetText("x")
closeX.hl = closeX:CreateTexture(nil, "HIGHLIGHT")
closeX.hl:SetAllPoints()
closeX.hl:SetColorTexture(1, 1, 1, 0.08)
closeX:SetScript("OnClick", function() win:Hide() end)

-- Left menu ------------------------------------------------------------------

local navTitle = win:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
navTitle:SetPoint("TOPLEFT", 26, -28)
navTitle:SetText("Trainer Advisor")
navTitle:SetTextColor(1, 1, 1)

local navVersion = win:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
navVersion:SetPoint("TOPLEFT", navTitle, "BOTTOMLEFT", 0, -5)
navVersion:SetTextColor(DIM[1], DIM[2], DIM[3])

local divider = win:CreateTexture(nil, "ARTWORK")
divider:SetColorTexture(1, 1, 1, 0.18)
divider:SetWidth(1)
divider:SetPoint("TOPLEFT", NAV_W, -26)
divider:SetPoint("BOTTOMLEFT", NAV_W, 26)

local pages, navButtons = {}, {}
local current

local function SelectPage(key)
    if not pages[key] then key = "panel" end
    current = key
    for k, p in pairs(pages) do p:SetShown(k == key) end
    for _, b in ipairs(navButtons) do
        local on = b.key == key
        b.bar:SetShown(on)
        if on then
            b.text:SetTextColor(1, 1, 1)
        elseif b.small then
            b.text:SetTextColor(DIM[1], DIM[2], DIM[3])
        else
            b.text:SetTextColor(SOFT[1], SOFT[2], SOFT[3])
        end
    end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

local function NavButton(key, label, y, small, fromBottom)
    local b = CreateFrame("Button", nil, win)
    b:SetSize(NAV_W - 40, small and 22 or 28)
    if fromBottom then
        b:SetPoint("BOTTOMLEFT", 26, y)
    else
        b:SetPoint("TOPLEFT", 26, y)
    end
    b.key, b.small = key, small
    b.text = b:CreateFontString(nil, "OVERLAY", small and "GameFontHighlightSmall" or "GameFontHighlight")
    b.text:SetPoint("LEFT", 12, 0)
    b.text:SetText(label)
    b.bar = b:CreateTexture(nil, "ARTWORK")
    b.bar:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    b.bar:SetPoint("TOPLEFT"); b.bar:SetPoint("BOTTOMLEFT"); b.bar:SetWidth(2)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(1, 1, 1, 0.04)
    b:SetScript("OnClick", function() SelectPage(key) end)
    navButtons[#navButtons + 1] = b
    return b
end

local NAV = {
    { "panel", L["Panel"] },
    { "look", L["Look"] },
    { "size", L["Panel size"] },
    { "spec", L["Spec"] },
    { "riding", L["Mounts"] },
    { "reset", L["Reset"] },
}
for i, n in ipairs(NAV) do NavButton(n[1], n[2], -82 - (i - 1) * 32) end
NavButton("credits", L["Credits"], 52, true, true)
NavButton("about", L["About"], 28, true, true)

local closeBtn = CreateFrame("Button", nil, win)
closeBtn:SetSize(110, 26)
closeBtn:SetPoint("BOTTOMRIGHT", -22, 18)
closeBtn.edges = Edges(closeBtn)
closeBtn.edges.SetColor(1, 1, 1, 0.3)
closeBtn.text = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
closeBtn.text:SetPoint("CENTER")
closeBtn.text:SetText(CLOSE or L["Close"])
closeBtn.hl = closeBtn:CreateTexture(nil, "HIGHLIGHT")
closeBtn.hl:SetAllPoints()
closeBtn.hl:SetColorTexture(1, 1, 1, 0.06)
closeBtn:SetScript("OnClick", function() win:Hide() end)

-- Building blocks --------------------------------------------------------------

local function Page(key)
    local p = CreateFrame("Frame", nil, win)
    p:SetPoint("TOPLEFT", NAV_W + 32, -30)
    p:SetPoint("BOTTOMRIGHT", -32, 56)
    p:Hide()
    p.y = 0
    pages[key] = p
    return p
end

local function Heading(p, text)
    if p.y < 0 then p.y = p.y - 14 end
    local h = p:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    h:SetPoint("TOPLEFT", 0, p.y)
    h:SetText(string.upper(text))
    h:SetTextColor(SOFT[1], SOFT[2], SOFT[3])
    p.y = p.y - 30
    return h
end

local function Note(p, text, indent)
    local fs = p:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", indent or 0, p.y)
    fs:SetWidth(CONTENT_W - (indent or 0))
    fs:SetJustifyH("LEFT")
    fs:SetTextColor(DIM[1], DIM[2], DIM[3])
    fs:SetText(text or "")
    p.y = p.y - math.max(16, math.ceil(fs:GetStringHeight() or 14) + 8)
    return fs
end

-- A tick box with a label. get() returns true or false; set(on).
local function Check(p, label, get, set)
    local b = CreateFrame("Button", nil, p)
    b:SetPoint("TOPLEFT", 0, p.y)
    b:SetSize(CONTENT_W, 24)
    b.box = CreateFrame("Frame", nil, b)
    b.box:SetSize(15, 15)
    b.box:SetPoint("LEFT", 1, 0)
    b.box.edges = Edges(b.box)
    b.box.fill = b.box:CreateTexture(nil, "BACKGROUND")
    b.box.fill:SetAllPoints()
    b.box.fill:SetColorTexture(0, 0, 0, 0.3)
    b.check = b.box:CreateTexture(nil, "OVERLAY")
    b.check:SetSize(20, 20)
    b.check:SetPoint("CENTER", 1, 0)
    b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.label:SetPoint("LEFT", b.box, "RIGHT", 12, 0)
    b.label:SetText(label)
    b.label:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetPoint("TOPLEFT", -6, 0)
    b.hl:SetPoint("BOTTOMRIGHT", b.label, "BOTTOMRIGHT", 8, -4)
    b.hl:SetColorTexture(1, 1, 1, 0.04)
    b:SetScript("OnClick", function()
        set(not get())
        AfterChange()
    end)
    OnRefresh(function()
        local on = get() and true or false
        b.check:SetShown(on)
        if on then
            b.box.edges.SetColor(GOLD[1], GOLD[2], GOLD[3], 1)
        else
            b.box.edges.SetColor(0.75, 0.75, 0.75, 0.55)
        end
    end)
    p.y = p.y - 30
    return b
end

local function Label(p, text, y)
    local fs = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", 0, y - 6)
    fs:SetText(text)
    fs:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
    return fs
end

-- A row of buttons where one is chosen. options = { { key, text }, ... }
local function Segmented(p, label, options, get, set)
    local x = 0
    if label then
        Label(p, label, p.y)
        x = 120
    end
    local buttons = {}
    for _, o in ipairs(options) do
        local b = CreateFrame("Button", nil, p)
        b.key = o[1]
        b.fill = b:CreateTexture(nil, "BACKGROUND")
        b.fill:SetAllPoints()
        b.edges = Edges(b)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        b.text:SetPoint("CENTER")
        b.text:SetText(o[2])
        b:SetSize(math.max(70, math.ceil(b.text:GetStringWidth() or 50) + 26), 26)
        b:SetPoint("TOPLEFT", x, p.y)
        x = x + b:GetWidth() + 6
        b.hl = b:CreateTexture(nil, "HIGHLIGHT")
        b.hl:SetAllPoints()
        b.hl:SetColorTexture(1, 1, 1, 0.06)
        b:SetScript("OnClick", function(self)
            set(self.key)
            AfterChange()
        end)
        buttons[#buttons + 1] = b
    end
    OnRefresh(function()
        local cur = get()
        for _, b in ipairs(buttons) do
            if b.key == cur then
                b.fill:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
                b.edges.SetColor(GOLD[1], GOLD[2], GOLD[3], 1)
                b.text:SetTextColor(0.1, 0.09, 0.08)
            else
                b.fill:SetColorTexture(0, 0, 0, 0)
                b.edges.SetColor(1, 1, 1, 0.18)
                b.text:SetTextColor(SOFT[1], SOFT[2], SOFT[3])
            end
        end
    end)
    p.y = p.y - 38
    return buttons
end

-- Diamond shapes for the sliders (a square turned 45 degrees).
local function Diamond(parent, size, r, g, b, inner)
    local outer = parent:CreateTexture(nil, "ARTWORK")
    outer:SetSize(size, size)
    outer:SetColorTexture(r, g, b, 1)
    local fill = parent:CreateTexture(nil, "OVERLAY")
    fill:SetSize(size - 3, size - 3)
    fill:SetPoint("CENTER", outer)
    fill:SetColorTexture(inner[1], inner[2], inner[3], 1)
    if outer.SetRotation then
        outer:SetRotation(math.pi / 4)
        fill:SetRotation(math.pi / 4)
    end
    return outer
end

-- A dotted slider with a diamond knob. Drag, click or use the mouse wheel.
local function Slider(p, label, minV, maxV, step, get, set, fmt)
    local y = p.y
    Label(p, label, y)
    local value = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    value:SetPoint("TOPRIGHT", p, "TOPLEFT", TRACK_X - 16, y - 6)
    value:SetJustifyH("RIGHT")
    value:SetTextColor(1, 1, 1)

    local track = CreateFrame("Frame", nil, p)
    track:SetSize(TRACK_W, 22)
    track:SetPoint("TOPLEFT", TRACK_X, y - 2)
    track:EnableMouse(true)
    track:EnableMouseWheel(true)
    for x = 0, TRACK_W, 5 do
        local d = track:CreateTexture(nil, "BACKGROUND")
        d:SetSize(2, 2)
        d:SetPoint("LEFT", x - 1, 0)
        d:SetColorTexture(DIM[1], DIM[2], DIM[3], 1)
    end
    for _, f in ipairs({ 0, 0.5, 1 }) do
        local d = Diamond(track, 8, 0.8, 0.8, 0.8, BG)
        d:SetPoint("CENTER", track, "LEFT", f * TRACK_W, 0)
    end
    local knob = Diamond(track, 13, 1, 1, 1, { 0.23, 0.21, 0.19 })

    local function Steps() return math.floor((maxV - minV) / step + 0.5) end
    local function Apply(v)
        v = math.max(minV, math.min(maxV, minV + math.floor((v - minV) / step + 0.5) * step))
        if v ~= get() then
            set(v)
            AfterChange()
        end
    end
    local function AtCursor()
        local cx = GetCursorPosition()
        cx = cx / (track:GetEffectiveScale() or 1)
        local frac = (cx - (track:GetLeft() or 0)) / TRACK_W
        frac = math.max(0, math.min(1, frac))
        Apply(minV + math.floor(frac * Steps() + 0.5) * step)
    end
    track:SetScript("OnMouseDown", function(self)
        AtCursor()
        self:SetScript("OnUpdate", AtCursor)
    end)
    track:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    track:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    track:SetScript("OnMouseWheel", function(_, delta) Apply(get() + delta * step) end)

    OnRefresh(function()
        local v = get()
        value:SetText(fmt and fmt(v) or tostring(v))
        local frac = (maxV > minV) and (v - minV) / (maxV - minV) or 0
        knob:ClearAllPoints()
        knob:SetPoint("CENTER", track, "LEFT", math.max(0, math.min(1, frac)) * TRACK_W, 0)
    end)
    p.y = p.y - 34
    return track
end

local function ActionButton(p, label, onClick, x, width)
    local b = CreateFrame("Button", nil, p)
    b:SetSize(width or 240, 26)
    b:SetPoint("TOPLEFT", x or 0, p.y)
    b.edges = Edges(b)
    b.edges.SetColor(1, 1, 1, 0.3)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    b.text:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(1, 1, 1, 0.06)
    b:SetScript("OnClick", function()
        onClick()
        AfterChange()
    end)
    return b
end

-- Pages ----------------------------------------------------------------------

local function BuildPages()
    local c = TrainerAdvisorCharDB
    local db = TrainerAdvisorDB

    -- Panel
    local p = Page("panel")
    Heading(p, L["Panel"])
    Check(p, L["Show the panel at class trainers"],
        function() return c.enabled end,
        function(on)
            c.enabled = on
            if on and ns.TA.trainerOpen and ns.IsClassTrainer() and ns.Show then ns.Show() end
            if not on and ns.Hide then ns.Hide() end
        end)
    Check(p, L["Lock the panel (no moving or resizing)"],
        function() return c.locked end,
        function(on) ns.SetLocked(on) end)
    Check(p, L["Show the minimap button"],
        function() return not (db.minimap and db.minimap.hide) end,
        function(on) if ns.SetMinimapButtonShown then ns.SetMinimapButtonShown(on) end end)
    Check(p, L["Say what's waiting when I level up"],
        function() return c.levelUpSummary ~= false end,
        function(on) c.levelUpSummary = on end)
    Heading(p, L["Spell window"])
    Note(p, L["Type /ta or left-click the minimap button to see your spells anywhere."])
    ActionButton(p, L["Show the spell window"], function() if ns.OpenWindow then ns.OpenWindow() end end)

    -- Look
    p = Page("look")
    Heading(p, L["Look"])
    local styles = {}
    for _, key in ipairs(ns.STYLE_ORDER or {}) do
        styles[#styles + 1] = { key, L[ns.STYLES[key].name] }
    end
    Segmented(p, L["Style"], styles,
        function() return ns.GetStyle() end,
        function(key) ns.SetStyle(key) end)
    Slider(p, L["Background"], 30, 100, 5,
        function() return math.floor(ns.GetBgAlpha() * 100 + 0.5) end,
        function(v) ns.SetLook("bgAlpha", v / 100) end,
        function(v) return v .. "%" end)
    Check(p, L["Show a border"],
        function() return ns.ShowBorder() end,
        function(on) ns.SetLook("border", on) end)
    Check(p, L["Use my class colour"],
        function() return db.classAccent ~= false end,
        function(on) ns.SetLook("classAccent", on) end)
    Note(p, L["Only used by the Modern and Ellesmere styles."], 28)
    p.y = p.y - 6
    ActionButton(p, L["Reset look"], function()
        db.bgAlpha, db.border, db.classAccent = nil, nil, nil
    end, 0, 140)
    ActionButton(p, L["Show the spell window"], function() if ns.OpenWindow then ns.OpenWindow() end end, 150, 200)
    p.y = p.y - 36
    Note(p, L["Open the spell window next to this one to see each change as you make it."])

    -- Panel size
    p = Page("size")
    Heading(p, L["Panel size"])
    local sizeNote = Note(p, " ")
    OnRefresh(function()
        local cur = ns.CurrentPreset and ns.CurrentPreset()
        sizeNote:SetText(cur and L["Using: %s"]:format(L[cur]) or L["Using: Custom (you can also drag the panel's bottom-right corner)"])
    end)
    local presets = {}
    for _, pr in ipairs(ns.SIZE_PRESETS or {}) do presets[#presets + 1] = { pr.name, L[pr.name] } end
    Segmented(p, L["Size"], presets,
        function() return ns.CurrentPreset and ns.CurrentPreset() end,
        function(name)
            for _, pr in ipairs(ns.SIZE_PRESETS) do
                if pr.name == name then ns.SetSize(pr.width, pr.rows) end
            end
        end)
    local lim = ns.SIZE_LIMITS
    Slider(p, L["Width"], lim.minWidth, lim.maxWidth, 20,
        function() return (ns.GetSize()) end,
        function(v) ns.SetSize(v, nil) end)
    Slider(p, L["Spells shown"], lim.minRows, lim.maxRows, 1,
        function() return select(2, ns.GetSize()) end,
        function(v) ns.SetSize(nil, v) end)
    Note(p, L["You can also drag the panel's bottom-right corner."])

    -- Spec
    p = Page("spec")
    Heading(p, L["Spec"])
    local specNote = Note(p, " ")
    OnRefresh(function()
        local _, specName, isAuto = ns.GetSpec()
        if specName then
            specNote:SetText(L["Using: %s"]:format(L[specName]) .. (isAuto and L[" (from your talents)"] or L[" (chosen by you)"]))
        end
    end)
    local _, token = UnitClass("player")
    local specs = ns.Data.specs[token]
    if specs then
        local choices = { { key = nil, name = "Follow my talents" } }
        for _, s in ipairs(specs) do choices[#choices + 1] = s end
        for _, s in ipairs(choices) do
            local key = s.key
            Check(p, L[s.name],
                function() return c.specOverride == key end,
                function() c.specOverride = key end)
        end
        Note(p, L["You can also click the spec line on the panel to switch."])
    else
        specNote:SetText(L["Trainer Advisor has no spell list for your class yet."])
    end

    -- Riding
    p = Page("riding")
    Heading(p, L["Mounts"])
    Check(p, L["Show what your mount riding skill costs and how much to save"],
        function() return c.showRiding ~= false end,
        function(on) c.showRiding = on end)
    Note(p, L["Shows your next riding skill on the panel: what it costs, how much more gold you need, and a guess of how long saving up will take. The guess shows after about half an hour of play."], 28)

    -- Reset
    p = Page("reset")
    Heading(p, L["Reset"])
    ActionButton(p, L["Undo every tag I flipped"], function()
        wipe(c.overrides)
        ns.Print(L["Every tag you flipped is back to the recommendation."])
    end, 0, 300)
    p.y = p.y - 36
    ActionButton(p, L["Move the panel back next to the trainer"], function()
        c.position = nil
        ns.Print(L["The panel will open next to the trainer again."])
    end, 0, 300)
    p.y = p.y - 44
    Note(p, L["At a trainer, click a Train or Skip tag to flip it. Drag the panel's title to move it. Type /ta to open the spell window, or /ta help for the chat commands."])

    -- Credits
    p = Page("credits")
    Heading(p, L["Credits"])
    Note(p, L["Thank you to everyone who has helped make Trainer Advisor better."])
    for _, section in ipairs(ns.CREDITS) do
        p.y = p.y - 4
        local h = p:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        h:SetPoint("TOPLEFT", 0, p.y)
        h:SetText(section.heading)
        h:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        p.y = p.y - 22
        if #section.names > 0 then
            for _, name in ipairs(section.names) do
                local fs = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
                fs:SetPoint("TOPLEFT", 12, p.y)
                fs:SetText(name)
                fs:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
                p.y = p.y - 20
            end
        else
            Note(p, section.empty, 12)
        end
    end
    p.y = p.y - 8
    Note(p, L["Want to be listed? Report a wrong Train or Skip tag, suggest a feature or send a translation at github.com/koadie97/TrainerAdvisor, or leave a comment on CurseForge."])

    -- About
    p = Page("about")
    Heading(p, L["About"])
    local about = Note(p, " ")
    OnRefresh(function() about:SetText(L["Version %s"]:format(ns.Version())) end)
    Note(p, L["Marks each class trainer spell as Train or Skip for your spec, using Method.gg's leveling picks."])
    Heading(p, L["Chat commands"])
    -- Same list as the README on GitHub.
    local cmds = {
        { "/ta", L["Open or close the spell window, anywhere"] },
        { "/ta help", L["Show the list of commands"] },
        { "/ta spec <name>", L["Use one spec's list (/ta shows your class's spec names)"] },
        { "/ta spec auto", L["Follow your talents again"] },
        { "/ta next", L["Show the spells waiting at your trainer"] },
        { "/ta next off, /ta next on", L["Stop or bring back the level-up chat line"] },
        { "/ta riding off, /ta riding on", L["Hide or show the mount riding savings line"] },
        { "/ta reset", L["Undo every tag you flipped"] },
        { "/ta attach", L["Move the panel back next to the trainer"] },
        { "/ta off, /ta on", L["Hide or show the panel"] },
        { "/ta minimap", L["Show or hide the minimap button"] },
        { "/ta lock, /ta unlock", L["Stop or allow moving and resizing the panel"] },
        { "/ta size", L["Put the panel back to its normal size"] },
        { "/ta options", L["Open this settings window"] },
        { "/ta version", L["Show which version you have"] },
    }
    for _, c in ipairs(cmds) do
        local cmd = p:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        cmd:SetPoint("TOPLEFT", 0, p.y)
        cmd:SetWidth(180)
        cmd:SetJustifyH("LEFT")
        cmd:SetText(c[1])
        local desc = p:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        desc:SetPoint("TOPLEFT", 190, p.y)
        desc:SetWidth(CONTENT_W - 190)
        desc:SetJustifyH("LEFT")
        desc:SetTextColor(DIM[1], DIM[2], DIM[3])
        desc:SetText(c[2])
        p.y = p.y - math.max(16, math.ceil(math.max(cmd:GetStringHeight() or 12, desc:GetStringHeight() or 12)) + 4)
    end
end

-- Credits list -------------------------------------------------------------
-- Everyone who helps gets listed here, and on GitHub and CurseForge.
-- Add a name to the matching list (names are shown as written).
ns.CREDITS = {
    { heading = L["Made by"], names = { "koadie97" } },
    { heading = L["Testing"], names = { "Bringde Pally" },
      empty = L["Your name could be here: tell us how the addon works for your class."] },
    { heading = L["Translations"], names = {},
      empty = L["None yet. Send a translation and your name goes here."] },
}

-- Refresh ------------------------------------------------------------------

local canvasNote
function ns.RefreshOptions()
    if not TrainerAdvisorCharDB then return end
    navVersion:SetText(L["Version %s"]:format(ns.Version()))
    if canvasNote then canvasNote:SetText(L["Version %s"]:format(ns.Version())) end
    if not win:IsShown() then return end
    for _, fn in ipairs(refreshers) do fn() end
end

win:SetScript("OnShow", function(self)
    if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
    ns.RefreshOptions()
end)

-- Page in Options -> AddOns ----------------------------------------------------
-- A short page with a button that opens our own window.

local outer = CreateFrame("Frame", "TrainerAdvisorOptions")
outer:Hide()
ns.optionsPage = outer

do
    local t = outer:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    t:SetPoint("TOPLEFT", 16, -16)
    t:SetText("Trainer Advisor")
    canvasNote = outer:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    canvasNote:SetPoint("BOTTOMLEFT", t, "BOTTOMRIGHT", 8, 2)
    local intro = outer:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    intro:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -12)
    intro:SetWidth(560)
    intro:SetJustifyH("LEFT")
    intro:SetText(L["Trainer Advisor's settings have their own window. You can also open it with /ta options or the minimap button's menu."])
    local open = CreateFrame("Button", nil, outer, "UIPanelButtonTemplate")
    open:SetSize(240, 26)
    open:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -16)
    open:SetText(L["Open Trainer Advisor settings"])
    open:SetScript("OnClick", function() ns.OpenOptions() end)
end
outer.OnRefresh = ns.RefreshOptions
outer:SetScript("OnShow", ns.RefreshOptions)

local built, category
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    if built then return end
    built = true
    BuildPages()
    SelectPage("panel")
    ns.RefreshOptions()
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        category = Settings.RegisterCanvasLayoutCategory(outer, "Trainer Advisor")
        Settings.RegisterAddOnCategory(category)
    end
end)

-- Open the settings window (used by /ta options and the minimap menu).
-- page: optional, e.g. "look".
function ns.OpenOptions(page)
    if InCombatLockdown() then
        ns.Print(L["You can open the settings after combat."])
        return
    end
    if ns.menu then ns.menu:Hide() end
    if not built then return end
    win:Show()
    win:Raise()
    SelectPage(page or current or "panel")
end

function ns.ToggleOptions()
    if win:IsShown() then win:Hide() else ns.OpenOptions() end
end

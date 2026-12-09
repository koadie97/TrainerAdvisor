-- Trainer Advisor: logic, events and the learn queue.
-- Compatibility: this addon never hooks, moves, hides or reskins Blizzard's
-- trainer frame. It reads the trainer through the game API, so it keeps
-- working with EllesmereUI, ElvUI or any addon that restyles the trainer.

local addonName, ns = ...
local L = ns.L

local TA = CreateFrame("Frame", "TrainerAdvisorCore")
ns.TA = TA

TA.trainerOpen = false
TA.learning = false

local PREFIX = "|cff66ccffTrainer Advisor|r: "
local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg)
end
ns.Print = Print

-- Picks the singular or plural text and fills in the number.
-- Both texts must contain %d, e.g. "%d spell" and "%d spells".
local function Plural(n, one, many)
    return (n == 1 and L[one] or L[many]):format(n)
end
ns.Plural = Plural

-- Saved settings ---------------------------------------------------------

local function InitDB()
    TrainerAdvisorDB = TrainerAdvisorDB or {}
    TrainerAdvisorCharDB = TrainerAdvisorCharDB or {}
    local c = TrainerAdvisorCharDB
    c.overrides = c.overrides or {}   -- [spellName] = "train" | "skip"
    c.specOverride = c.specOverride   -- nil = auto
    c.position = c.position           -- nil = attach to trainer window
    if c.enabled == nil then c.enabled = true end
    if c.levelUpSummary == nil then c.levelUpSummary = true end
    if c.showRiding == nil then c.showRiding = true end
    -- Which spells the panel lists, like the filter on Blizzard's trainer.
    c.filters = c.filters or {}
    if c.filters.available == nil then c.filters.available = true end
    if c.filters.later == nil then c.filters.later = true end
    if c.filters.known == nil then c.filters.known = false end
    c.riding = c.riding or {}         -- [tier key] = { known = true, cost = copper } from riding instructors
    -- c.snapshot: the class trainer's list from your last visit (see ns.SaveTrainerSnapshot)
end

-- Spec detection ---------------------------------------------------------

local function ClassToken()
    local _, token = UnitClass("player")
    return token
end

-- Points spent in each talent tree, the way Forever's own talent window
-- reads them (C_Traits group currency). Returns { [treeName] = points, [orderIndex] = points }.
local function TreePoints()
    local result = {}
    if not (C_SpecializationInfo and C_Traits and C_Traits.GetConfigInfo) then return result end
    local ok = pcall(function()
        local group = C_SpecializationInfo.GetActiveSpecGroup()
        local configID = group and C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group)
        if not configID and C_ClassTalents then configID = C_ClassTalents.GetActiveConfigID() end
        if not configID then return end
        local info = C_Traits.GetConfigInfo(configID)
        local treeID = info and info.treeIDs and info.treeIDs[1]
        if not treeID then return end

        local displayInfos = C_Traits.GetGroupDisplayInfoByTreeID(treeID) or {}
        local groupIDs = {}
        for _, d in ipairs(displayInfos) do groupIDs[#groupIDs + 1] = d.groupID end
        local groupInfos = C_Traits.GetGroupCurrencyInfo(configID, groupIDs) or {}

        for i, d in ipairs(displayInfos) do
            local spent = 0
            for _, g in ipairs(groupInfos) do
                if g.traitNodeGroupID == d.groupID and g.currencyInfos and g.currencyInfos[1] then
                    local v = g.currencyInfos[1].spent
                    if (not canaccessvalue or canaccessvalue(v)) and type(v) == "number" then
                        spent = v
                    end
                end
            end
            result[d.displayName or i] = spent
            result[(d.orderIndex or (i - 1)) + 1] = spent
        end
    end)
    if not ok then return {} end
    return result
end
ns.TreePoints = TreePoints

function ns.GetSpec()
    local class = ClassToken()
    local specs = ns.Data.specs[class]
    if not specs then return nil, nil, false end

    local forced = TrainerAdvisorCharDB.specOverride
    if forced then
        for _, s in ipairs(specs) do
            if s.key == forced then return s.key, s.name, false end
        end
    end

    local points = TreePoints()
    local bestIndex, bestPoints = nil, 0
    for i, s in ipairs(specs) do
        local p = points[s.name] or points[i] or 0
        if p > bestPoints then bestIndex, bestPoints = i, p end
    end
    if bestIndex then
        return specs[bestIndex].key, specs[bestIndex].name, true
    end

    local def = ns.Data.defaultSpec[class]
    for _, s in ipairs(specs) do
        if s.key == def then return s.key, s.name, true end
    end
    return specs[1].key, specs[1].name, true
end

-- Other languages --------------------------------------------------------
-- The rules in Data.lua use English spell names. On a client in another
-- language, the trainer shows translated names, so we look up each rule's
-- spell IDs (SpellIDs.lua) and ask the game what the spell is called here.

local SpellName = (C_Spell and C_Spell.GetSpellName)
    or (GetSpellInfo and function(id) return (GetSpellInfo(id)) end)

-- Every name the game gives for a list of IDs. Returns the name if all IDs
-- that answer agree, nil if none answer, false if they disagree.
local function NameFromIDs(list)
    if not SpellName then return nil end
    local found
    for _, id in ipairs(list) do
        local ok, n = pcall(SpellName, id)
        if ok and type(n) == "string" and n ~= "" then
            if found and found ~= n then return false end
            found = n
        end
    end
    return found
end

local englishNames  -- [name in your language] = English name (false if unclear)

local function BuildEnglishNames()
    englishNames = {}
    local ids = ns.Data.spellIDs
    if not ids then return end
    for en, list in pairs(ids) do
        local here = NameFromIDs(list)
        if here and here ~= en then
            if englishNames[here] == nil then
                englishNames[here] = en
            elseif englishNames[here] ~= en then
                englishNames[here] = false  -- two English spells share this name
            end
        end
    end
end

-- The English name the rules use for a spell name from the trainer.
-- Roman numeral endings (rogue poisons, e.g. "Instant Poison IV") are kept.
function ns.EnglishName(name)
    if ns.locale == "enUS" or type(name) ~= "string" then return name end
    if not englishNames then BuildEnglishNames() end
    local en = englishNames[name]
    if en then return en end
    local base, numeral = name:match("^(.-)%s+([IVX]+)$")
    if base and englishNames[base] then return englishNames[base] .. " " .. numeral end
    return name
end

-- /ta checkids: on an English client, checks that every ID in SpellIDs.lua
-- really is the spell it's listed under.
function ns.CheckSpellIDs()
    local ids = ns.Data.spellIDs or {}
    local total, bad, missing = 0, {}, 0
    for en, list in pairs(ids) do
        total = total + 1
        for _, id in ipairs(list) do
            local ok, n = pcall(SpellName or function() end, id)
            n = ok and n or nil
            if not n then
                missing = missing + 1
            elseif n ~= en then
                bad[#bad + 1] = ("%s: %d is %s"):format(en, id, n)
            end
        end
    end
    table.sort(bad)
    Print(L["Checked %d spells: %d wrong IDs, %d unknown to the game."]:format(total, #bad, missing))
    for _, line in ipairs(bad) do Print("  " .. line) end
end

-- Recommendation ---------------------------------------------------------

-- Returns "train" or "skip", plus the reason shown in the panel.
function ns.Decide(spellName, rank)
    local override = TrainerAdvisorCharDB.overrides[spellName]
    if override then return override, L["You changed this one"] end

    local classRules = ns.Data.rules[ClassToken()]
    if not classRules then return "train", nil end

    local specKey = ns.GetSpec()
    local key = ns.EnglishName(spellName)
    local rule = (specKey and classRules[specKey] and classRules[specKey][key])
        or (classRules.common and classRules.common[key])

    if rule == "skip" then
        return "skip", L["Method.gg doesn't recommend this spell for leveling"]
    elseif rule == "first" then
        if rank <= 1 then return "train", nil end
        return "skip", L["Method.gg only recommends rank 1"]
    elseif type(rule) == "number" then
        if rank <= rule then return "train", nil end
        return "skip", (L["Method.gg only recommends ranks 1 to %d"]):format(rule)
    elseif type(rule) == "table" then
        if rule[rank] then return "train", nil end
        return "skip", L["Method.gg doesn't recommend this rank"]
    end
    return "train", nil
end

function ns.ToggleSpell(spellName, rank)
    local o = TrainerAdvisorCharDB.overrides
    local saved = o[spellName]
    o[spellName] = nil
    local current = ns.Decide(spellName, rank or 1)
    o[spellName] = saved
    -- Clicking cycles: suggested -> opposite -> back to suggested.
    if o[spellName] then
        o[spellName] = nil
    else
        o[spellName] = (current == "train") and "skip" or "train"
    end
end

-- Trainer scan -----------------------------------------------------------

-- The trainer NPC's tooltip lines under its name, e.g. "Hunter Trainer",
-- "Pet Trainer" or "Wolf Riding Instructor". Brackets are stripped, since
-- nameplates show "<Pet Trainer>" but the tooltip shows "Pet Trainer".
-- Returns nil if the tooltip can't be read.
local function TrainerTitleLines()
    if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then return nil end
    local ok, data = pcall(C_TooltipInfo.GetUnit, "npc")
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
    local out = {}
    for i = 2, math.min(#data.lines, 5) do
        local text = data.lines[i] and data.lines[i].leftText
        if type(text) == "string" and (not canaccessvalue or canaccessvalue(text)) then
            out[#out + 1] = (text:gsub("^<(.*)>$", "%1"))
        end
    end
    return out
end
ns.TrainerTitleLines = TrainerTitleLines

-- The player's class name in every form the game might use.
local function ClassNames()
    local names = {}
    local localized, token = UnitClass("player")
    if localized then names[#names + 1] = localized:lower() end
    for _, list in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
        if type(list) == "table" and token and list[token] then names[#names + 1] = list[token]:lower() end
    end
    return names
end

local TITLE_WORDS = { "trainer", "instructor", "master", "teacher" }

-- "class" if a title line names your class, "other" if a title line looks
-- like some other trainer, nil if we can't tell from the tooltip.
local function TitleVerdict()
    local lines = TrainerTitleLines()
    if not lines then return nil end
    local names = ClassNames()
    local sawTitle = false
    for _, line in ipairs(lines) do
        local l = line:lower()
        for _, n in ipairs(names) do
            if l:find(n, 1, true) then return "class" end
        end
        for _, w in ipairs(TITLE_WORDS) do
            if l:find(w, 1, true) then sawTitle = true end
        end
    end
    return sawTitle and "other" or nil
end

-- Backup check from the spells themselves: pet skills, riding and weapon
-- skills are never class spells.
local function OnlyNonClassSpells()
    if not (GetNumTrainerServices and GetTrainerServiceInfo) then return false end
    local ok, n = pcall(GetNumTrainerServices)
    if not ok or not n or n == 0 then return false end
    local non = ns.Data.notClassSpells or {}
    local shared = (ns.Data.sharedNames or {})[ClassToken()] or {}
    for i = 1, n do
        local name = GetTrainerServiceInfo(i)
        if type(name) == "string" and (not canaccessvalue or canaccessvalue(name)) then
            name = ns.EnglishName(name)
            if not non[name] or shared[name] then return false end
        end
    end
    return true
end

-- True only at your own class trainer. Pet trainers, riding instructors,
-- weapon masters and profession trainers all use the same window, so they
-- are ruled out by trainer type, by having no spells, by their title, or by
-- teaching only pet, riding or weapon skills.
local function IsClassTrainer()
    if C_Trainer and C_Trainer.GetTrainerType and Enum and Enum.TrainerType then
        local ok, t = pcall(C_Trainer.GetTrainerType)
        if ok and t ~= nil and t ~= Enum.TrainerType.General then return false end
    end
    if IsTradeskillTrainer then
        local ok, result = pcall(IsTradeskillTrainer)
        if ok and result then return false end
    end
    if GetNumTrainerServices then
        local ok, n = pcall(GetNumTrainerServices)
        if ok and n == 0 then return false end
    end
    local verdict = TitleVerdict()
    if verdict == "class" then return true end
    if verdict == "other" then return false end
    if OnlyNonClassSpells() then return false end
    return true
end
ns.IsClassTrainer = IsClassTrainer

local function EnsureAvailableShown()
    if GetTrainerServiceTypeFilter and SetTrainerServiceTypeFilter then
        local ok, shown = pcall(GetTrainerServiceTypeFilter, "available")
        if ok and shown ~= true and shown ~= 1 then
            pcall(SetTrainerServiceTypeFilter, "available", true)
        end
    end
end

-- Rank text looks like "Rank 4" or "(Rank 4)". Text such as
-- "(Requires: Level 60)" is not a rank, so it counts as rank 1.
function ns.ParseRank(subText)
    if type(subText) ~= "string" or subText == "" then return 1 end
    local r = subText:match("[Rr]ank%s*(%d+)")
    if not r and not subText:find(":") then r = subText:match("(%d+)") end
    return tonumber(r) or 1
end

-- Returns a list of { index, name, rank, cost, icon, decision, reason }.
function ns.Scan()
    local list = {}
    if not TA.trainerOpen or not IsClassTrainer() then return list end
    if not GetNumTrainerServices then return list end

    for i = 1, GetNumTrainerServices() do
        -- Forever order: name, type, icon, required level, rank text, category
        local name, serviceType, icon, _, subText = GetTrainerServiceInfo(i)
        if name and serviceType == "available" then
            local cost = 0
            if GetTrainerServiceCost then
                cost = GetTrainerServiceCost(i) or 0
            end
            local rank = ns.ParseRank(subText)
            local hasRank = type(subText) == "string" and subText:find("%d") ~= nil and not subText:find(":")
            local decision, reason = ns.Decide(name, rank)
            list[#list + 1] = {
                index = i, name = name, rank = rank, hasRank = hasRank, cost = cost,
                icon = icon, decision = decision, reason = reason,
            }
        end
    end
    return list
end

function ns.Totals(list)
    local trainCost, skipCost, trainCount = 0, 0, 0
    for _, s in ipairs(list) do
        if s.decision == "train" then
            trainCost = trainCost + s.cost
            trainCount = trainCount + 1
        else
            skipCost = skipCost + s.cost
        end
    end
    return trainCost, skipCost, trainCount
end

-- Picked spells ---------------------------------------------------------
-- Spells you tick in the panel, to buy just those instead of the whole
-- Train list. Kept only while the trainer is open.

TA.picked = {}

local function SpellKey(s) return s.name .. "#" .. (s.rank or 1) end
ns.SpellKey = SpellKey

function ns.IsPicked(s) return TA.picked[SpellKey(s)] == true end

function ns.TogglePicked(s)
    local key = SpellKey(s)
    TA.picked[key] = (not TA.picked[key]) or nil
    TA.confirming = nil
end

function ns.ClearPicked()
    wipe(TA.picked)
    TA.confirming = nil
end

-- The ticked spells that are still on the trainer's list.
function ns.PickedList(list)
    local out = {}
    for _, s in ipairs(list) do
        if TA.picked[SpellKey(s)] then out[#out + 1] = s end
    end
    return out
end

-- Learn queue ------------------------------------------------------------
-- Buys one spell at a time and waits for the trainer list to refresh,
-- because indices shift after every purchase.
-- mode "recommended" buys every Train spell; mode "picked" buys the
-- spells that were ticked when you confirmed.

local attempted, learned, spent, steps, tooExpensive, learnMode, learnSet

local function Wanted(s)
    if learnMode == "picked" then return learnSet[SpellKey(s)] end
    return s.decision == "train"
end

local function FinishLearning(msg)
    TA.learning = false
    if TA.timeoutTimer then TA.timeoutTimer:Cancel() TA.timeoutTimer = nil end
    if learned > 0 then
        Print(L["Learned %s for %s."]:format(Plural(learned, "%d spell", "%d spells"), ns.FormatMoney(spent)))
    end
    if #tooExpensive > 0 then
        Print(L["Not enough money for: "] .. table.concat(tooExpensive, ", ") .. ".")
    elseif msg then
        Print(msg)
    end
    if learnMode == "picked" then
        -- Bought spells drop off the list; untick whatever was attempted.
        for key in pairs(attempted) do TA.picked[key] = nil end
    end
    if ns.Refresh then ns.Refresh() end
    if ns.QueueSnapshot then ns.QueueSnapshot(0.5) end
end

function ns.LearnNext()
    if not TA.learning then return end
    if not TA.trainerOpen then return FinishLearning(L["Stopped because the trainer window closed."]) end
    if InCombatLockdown and InCombatLockdown() then
        return FinishLearning(L["Stopped because you entered combat."])
    end

    steps = steps + 1
    if steps > 60 then return FinishLearning() end

    local money = GetMoney()
    for _, s in ipairs(ns.Scan()) do
        local key = SpellKey(s)
        if Wanted(s) and not attempted[key] then
            attempted[key] = true
            if s.cost > money then
                tooExpensive[#tooExpensive + 1] = s.name
            else
                learned = learned + 1
                spent = spent + s.cost
                BuyTrainerService(s.index)
                -- If the list never refreshes, continue anyway after a moment.
                if TA.timeoutTimer then TA.timeoutTimer:Cancel() end
                TA.timeoutTimer = C_Timer.NewTimer(1.5, ns.LearnNext)
                return
            end
        end
    end
    FinishLearning(learned == 0 and L["Nothing left to learn here."] or nil)
end

-- mode is "recommended" (default) or "picked".
function ns.StartLearning(mode)
    if TA.learning then return end
    if InCombatLockdown and InCombatLockdown() then
        return Print(L["You can't train during combat."])
    end
    attempted, learned, spent, steps, tooExpensive = {}, 0, 0, 0, {}
    learnMode = mode or "recommended"
    learnSet = {}
    if learnMode == "picked" then
        for key in pairs(TA.picked) do learnSet[key] = true end
    end
    TA.learning = true
    ns.LearnNext()
end

function ns.LearnRecommended() ns.StartLearning("recommended") end

-- Confirmation -----------------------------------------------------------
-- Shown inside our own panel. Blizzard's StaticPopup is not used: adding a
-- dialog to it from an addon taints Blizzard's popup system on Forever, and
-- pressing Escape then gets blocked.

-- The spells a learn mode would buy, from a scan.
local function Targets(list, mode)
    if mode == "picked" then return ns.PickedList(list) end
    local out = {}
    for _, s in ipairs(list) do
        if s.decision == "train" then out[#out + 1] = s end
    end
    return out
end
ns.Targets = Targets

-- How many of these spells your gold covers, buying in the same order and
-- skipping the same way as the learn queue.
function ns.Affordable(targets, money)
    local n, spent = 0, 0
    for _, s in ipairs(targets) do
        if spent + s.cost <= money then
            n = n + 1
            spent = spent + s.cost
        end
    end
    return n, spent
end


function ns.ConfirmText(list, money, mode)
    local targets = Targets(list, mode)
    local count, cost = #targets, 0
    for _, s in ipairs(targets) do cost = cost + s.cost end
    if count == 0 then return nil end
    local what = (mode == "picked") and Plural(count, "%d picked spell", "%d picked spells")
        or Plural(count, "%d spell", "%d spells")
    local text = (L["Learn %s for %s?"]):format(what, ns.FormatMoney(cost))
    if cost > money then
        local n, spent = ns.Affordable(targets, money)
        if n == 0 then
            return nil, (L["You can't afford any of these yet. They cost %s and you have %s."])
                :format(ns.FormatMoney(cost), ns.FormatMoney(money))
        end
        text = text .. (L["\n\nYou have %s, so only %s can be bought (%s)."])
            :format(ns.FormatMoney(money), Plural(n, "%d of them", "%d of them"), ns.FormatMoney(spent))
    end
    return text
end

-- TA.confirming holds the mode being confirmed ("recommended" or "picked").
function ns.ConfirmLearn(mode)
    if TA.learning then return end
    mode = mode or "recommended"
    local text, problem = ns.ConfirmText(ns.Scan(), GetMoney(), mode)
    if problem then return Print(problem) end
    if not text then return end
    TA.confirming = mode
    if ns.Refresh then ns.Refresh() end
end

function ns.CancelConfirm()
    TA.confirming = nil
    if ns.Refresh then ns.Refresh() end
end

function ns.AcceptConfirm()
    local mode = TA.confirming
    TA.confirming = nil
    ns.StartLearning(mode)
    if ns.Refresh then ns.Refresh() end
end

-- Money ------------------------------------------------------------------

function ns.FormatMoney(copper)
    copper = copper or 0
    if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
        return C_CurrencyInfo.GetCoinTextureString(copper)
    end
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 then parts[#parts + 1] = s .. "s" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
    return table.concat(parts, " ")
end

-- Away from the trainer -------------------------------------------------
-- At every class trainer visit we save the trainer's whole list, including
-- spells you're too low for (with the level they need). Away from the
-- trainer, that list tells you what is waiting once you level up.
-- Train or Skip is worked out again when asked, so spec changes and flipped
-- tags are always respected.

local function FilterShown(kind)
    local okF, shown = pcall(GetTrainerServiceTypeFilter, kind)
    if not okF then return true end  -- can't tell: leave it alone
    return shown == true or shown == 1
end

-- One trainer row. Each call is protected, so one odd row (for example a
-- spell you already know) can't stop the whole list from being saved.
local function ReadOne(i, list)
    local okI, name, serviceType, icon, reqLevel, subText = pcall(GetTrainerServiceInfo, i)
    if not okI or type(name) ~= "string" then return end
    if canaccessvalue and not canaccessvalue(name) then return end
    if serviceType ~= "available" and serviceType ~= "unavailable" and serviceType ~= "used" then return end
    local rank = ns.ParseRank(subText)
    local key = name .. "#" .. rank
    local e = list[key]
    if not e then
        e = {
            name = name, rank = rank,
            hasRank = type(subText) == "string" and subText:find("%d") ~= nil and not subText:find(":"),
            level = tonumber(reqLevel) or 0, cost = 0,
        }
        list[key] = e
    end
    if serviceType == "used" then e.known = true end
    if GetTrainerServiceCost then
        local okC, cost = pcall(GetTrainerServiceCost, i)
        if okC and type(cost) == "number" and cost > 0 then e.cost = cost end
    end
    if not icon and GetTrainerServiceIcon then
        local okT, tex = pcall(GetTrainerServiceIcon, i)
        if okT then icon = tex end
    end
    if icon then e.icon = icon end
end

local function ReadServices(list)
    local okN, n = pcall(GetNumTrainerServices)
    if not okN or type(n) ~= "number" then return 0 end
    for i = 1, n do ReadOne(i, list) end
    return n
end

local function CountKnown(list)
    local k = 0
    for _, e in pairs(list) do if e.known then k = k + 1 end end
    return k
end

-- If the trainer only gave us what you can learn now, keep the higher-level
-- and known spells from the last saved list rather than losing them.
local function KeepOldExtras(found)
    local old = TrainerAdvisorCharDB.snapshot
    if not (old and old.spells) then return end
    local level = UnitLevel("player") or 0
    for _, e in pairs(found) do
        if e.known or e.level > level then return end  -- the trainer gave us extras
    end
    for _, e in ipairs(old.spells) do
        local key = e.name .. "#" .. (e.rank or 1)
        if not found[key] and (e.known or (e.level or 0) > level) then found[key] = e end
    end
end

local function StoreSnapshot(found)
    KeepOldExtras(found)
    local spells = {}
    for _, s in pairs(found) do spells[#spells + 1] = s end
    table.sort(spells, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        if a.name ~= b.name then return a.name < b.name end
        return a.rank < b.rank
    end)
    TrainerAdvisorCharDB.snapshot = {
        time = time(), level = UnitLevel("player"), spells = spells,
        version = ns.Version and ns.Version() or nil,
    }
    ns.lastSnapshotError = nil
    if ns.Refresh then ns.Refresh() end
end

-- Turns the trainer's filters for higher-level ("unavailable") and known
-- ("used") spells on, reads, and puts them back. Returns what it turned on.
local function WithAllShown(read)
    local flipped = {}
    if GetTrainerServiceTypeFilter and SetTrainerServiceTypeFilter then
        for _, kind in ipairs({ "unavailable", "used" }) do
            if not FilterShown(kind) then
                TA.ignoreUpdatesUntil = GetTime() + 0.6
                -- Forever wants true/false here; a number is refused.
                local okS = pcall(SetTrainerServiceTypeFilter, kind, true)
                if not okS then okS = pcall(SetTrainerServiceTypeFilter, kind, 1) end
                if okS then flipped[#flipped + 1] = kind end
            end
        end
    end
    return flipped
end

local function Restore(flipped)
    for _, kind in ipairs(flipped) do
        TA.ignoreUpdatesUntil = GetTime() + 0.6
        if not pcall(SetTrainerServiceTypeFilter, kind, false) then
            pcall(SetTrainerServiceTypeFilter, kind, 0)
        end
    end
end

-- Spells you're too low for only show with the "unavailable" filter on, and
-- spells you know only with "used" on. If either is off, turn it on just
-- long enough to read the list, then put it back. If the game hasn't
-- updated the list straight away, try once more a moment later.
function ns.SaveTrainerSnapshot(retry)
    if not TA.trainerOpen or TA.learning or not IsClassTrainer() then return end
    if not (GetNumTrainerServices and GetTrainerServiceInfo) then return end
    local found = {}
    local flipped = WithAllShown()
    local ok, err = pcall(ReadServices, found)
    if not ok then ns.lastSnapshotError = tostring(err) end
    local needRetry = #flipped > 0 and CountKnown(found) == 0 and not retry
    if not needRetry then
        Restore(flipped)
        if next(found) then StoreSnapshot(found) end
        return
    end
    -- Keep the filters on a moment so the game can refresh the list.
    if next(found) then StoreSnapshot(found) end
    C_Timer.After(0.4, function()
        if TA.trainerOpen and not TA.learning then
            local again = {}
            for k, v in pairs(found) do again[k] = v end
            local ok2, err2 = pcall(ReadServices, again)
            if not ok2 then ns.lastSnapshotError = tostring(err2) end
            if next(again) then StoreSnapshot(again) end
        end
        Restore(flipped)
    end)
end

local snapshotPending = false
local function QueueSnapshot(delay)
    if snapshotPending then return end
    snapshotPending = true
    C_Timer.After(delay or 0.5, function()
        snapshotPending = false
        ns.SaveTrainerSnapshot()
    end)
end
ns.QueueSnapshot = QueueSnapshot

function ns.HasSnapshot()
    local snap = TrainerAdvisorCharDB and TrainerAdvisorCharDB.snapshot
    return snap and snap.spells and true or false
end

-- What your spellbook knows right now: [spell name] = highest rank known
-- (0 for spells without ranks). Used so spells you learned since your last
-- trainer visit stop showing as waiting.
local function ReadSpellbook()
    local book = {}
    local function add(name, sub)
        if type(name) ~= "string" then return end
        local rank = tonumber(type(sub) == "string" and sub:match("(%d+)") or nil) or 0
        if not book[name] or rank > book[name] then book[name] = rank end
    end
    local SB = C_SpellBook
    if SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo and SB.GetSpellBookItemName then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        local okN, lines = pcall(SB.GetNumSpellBookSkillLines)
        for i = 1, (okN and lines or 0) do
            local okI, info = pcall(SB.GetSpellBookSkillLineInfo, i)
            if okI and type(info) == "table" then
                local first = (info.itemIndexOffset or 0) + 1
                for idx = first, first + (info.numSpellBookItems or 0) - 1 do
                    local ok, name, sub = pcall(SB.GetSpellBookItemName, idx, bank)
                    if ok then add(name, sub) end
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        local okN, tabs = pcall(GetNumSpellTabs)
        for i = 1, (okN and tabs or 0) do
            local okI, _, _, offset, num = pcall(GetSpellTabInfo, i)
            if okI and offset and num then
                for idx = offset + 1, offset + num do
                    local ok, name, sub = pcall(GetSpellBookItemName, idx, BOOKTYPE_SPELL or "spell")
                    if ok then add(name, sub) end
                end
            end
        end
    end
    return book
end

-- True if the spellbook already has this spell at this rank (or higher).
local function KnownNow(book, s)
    local have = book[s.name]
    if have == nil then return false end
    if not s.hasRank then return true end
    return have >= (s.rank or 1)
end

-- The saved Train spells you're high enough for, plus their total cost.
-- Also returns the next level that unlocks more Train spells, and how many.
function ns.Waiting(level)
    level = level or UnitLevel("player")
    local snap = TrainerAdvisorCharDB.snapshot
    local waiting, cost = {}, 0
    local nextLevel, nextCount = nil, 0
    if not (snap and snap.spells) then return waiting, cost end
    local book = ReadSpellbook()
    for _, s in ipairs(snap.spells) do
        if not s.known and not KnownNow(book, s) and ns.Decide(s.name, s.rank) == "train" then
            if s.level <= level then
                waiting[#waiting + 1] = s
                cost = cost + s.cost
            elseif not nextLevel or s.level < nextLevel then
                nextLevel, nextCount = s.level, 1
            elseif s.level == nextLevel then
                nextCount = nextCount + 1
            end
        end
    end
    return waiting, cost, nextLevel, nextCount
end

local function SpellLabel(s)
    if s.hasRank then return (L["%s (Rank %d)"]):format(s.name, s.rank) end
    return s.name
end

-- L["You can afford them."] or "You have 50s, enough for 2 of them."
function ns.AffordText(waiting, cost, money)
    money = money or GetMoney()
    if cost <= money then return L["You can afford them."], true end
    local n = ns.Affordable(waiting, money)
    if n == 0 then
        return (L["You have %s, not enough for any yet."]):format(ns.FormatMoney(money)), false
    end
    return (L["You have %s, enough for %d of them."]):format(ns.FormatMoney(money), n), false
end

-- One chat line after a level-up. Silent if nothing is waiting.
function ns.LevelUpSummary(newLevel)
    if not TrainerAdvisorCharDB or TrainerAdvisorCharDB.levelUpSummary == false then return end
    if not ns.Data.specs[ClassToken()] then return end
    if not ns.HasSnapshot() then
        if not TA.toldNoSnapshot then
            TA.toldNoSnapshot = true
            Print(L["Visit your class trainer once and I'll tell you what's waiting each time you level up."])
        end
        return
    end
    local waiting, cost = ns.Waiting(newLevel)
    if #waiting == 0 then return end
    local newCount = 0
    for _, s in ipairs(waiting) do
        if s.level == newLevel then newCount = newCount + 1 end
    end
    local fresh = newCount > 0 and (L[" (%d new)"]):format(newCount) or ""
    Print((L["Level %d: %s waiting at your trainer%s, %s. %s Type /ta next for the list."])
        :format(newLevel, Plural(#waiting, "%d recommended spell", "%d recommended spells"), fresh,
            ns.FormatMoney(cost), (ns.AffordText(waiting, cost))))
end

function ns.PrintNext()
    if not ns.Data.specs[ClassToken()] then return Print(L["No spell lists for your class yet."]) end
    if not ns.HasSnapshot() then
        return Print(L["Visit your class trainer once so I know which spells it teaches."])
    end
    local waiting, cost, nextLevel, nextCount = ns.Waiting()
    if #waiting == 0 then
        Print(L["No recommended spells are waiting at your trainer right now."])
    else
        Print((L["%s waiting at your trainer:"]):format(Plural(#waiting, "%d recommended spell", "%d recommended spells")))
        for _, s in ipairs(waiting) do
            Print(("  %s - %s"):format(SpellLabel(s), ns.FormatMoney(s.cost)))
        end
        Print((L["Total %s. %s"]):format(ns.FormatMoney(cost), (ns.AffordText(waiting, cost))))
    end
    if nextLevel then
        Print((L["Next: %s at level %d."]):format(Plural(nextCount, "%d more spell", "%d more spells"), nextLevel))
    end
end

-- The away-from-trainer window's list, from the saved snapshot. Spells you
-- can learn now come first (Train, then Skip), then the ones that need a
-- higher level, in level order. Same fields as ns.Scan, plus level and ready.
local SpellTexture = (C_Spell and C_Spell.GetSpellTexture)
    or (GetSpellTexture and function(id) return (GetSpellTexture(id)) end)

-- Saved icon, else the icon from the spell's game ID (works for spells you
-- don't know yet), else the spellbook by name.
local function IconFor(s)
    if s.icon then return s.icon end
    if not SpellTexture then return nil end
    local ids = ns.Data.spellIDs and ns.Data.spellIDs[ns.EnglishName(s.name)]
    if not ids then
        local base = s.name:match("^(.-)%s+[IVX]+$")
        ids = base and ns.Data.spellIDs and ns.Data.spellIDs[ns.EnglishName(base)]
    end
    for _, id in ipairs(ids or {}) do
        local ok, tex = pcall(SpellTexture, id)
        if ok and tex then return tex end
    end
    local ok, tex = pcall(SpellTexture, s.name)
    if ok and tex then return tex end
    return nil
end

-- Returns four lists: learnable now (Train), learnable now (Skip), needs a
-- higher level, and already known.
function ns.AwayGroups(level)
    level = level or UnitLevel("player")
    local snap = TrainerAdvisorCharDB and TrainerAdvisorCharDB.snapshot
    local readyTrain, readySkip, later, known = {}, {}, {}, {}
    if not (snap and snap.spells) then return readyTrain, readySkip, later, known end
    local book = ReadSpellbook()
    for _, s in ipairs(snap.spells) do
        local decision, reason = ns.Decide(s.name, s.rank)
        local e = {
            name = s.name, rank = s.rank, hasRank = s.hasRank, cost = s.cost or 0,
            level = s.level or 0, icon = IconFor(s), decision = decision, reason = reason,
        }
        e.ready = e.level <= level
        if s.known or KnownNow(book, s) then
            e.known, e.ready = true, nil
            known[#known + 1] = e
        elseif not e.ready then
            later[#later + 1] = e
        elseif decision == "train" then
            readyTrain[#readyTrain + 1] = e
        else
            readySkip[#readySkip + 1] = e
        end
    end
    -- Newest ranks first among known spells, like a spellbook.
    table.sort(known, function(a, b)
        if a.level ~= b.level then return a.level > b.level end
        return a.name < b.name
    end)
    return readyTrain, readySkip, later, known
end

function ns.Filters()
    return TrainerAdvisorCharDB.filters
end

-- Riding ---------------------------------------------------------------
-- Forever's riding: Apprentice Riding at level 40 (100g) and Journeyman
-- Riding at level 60 (1000g), from your race's riding instructor. Honored
-- with your home faction takes 10% off. When you visit a riding instructor
-- we save the real price (discount included) and whether you know it.

local RIDING = {
    { key = "apprentice", name = "Apprentice Riding", level = 40, cost = 100 * 10000, id = 33388 },
    { key = "journeyman", name = "Journeyman Riding", level = 60, cost = 1000 * 10000, id = 33391 },
}

-- Asks the game whether you know a riding spell. On English clients the
-- spell ID is only trusted if the game agrees it is that spell.
local function KnowsRidingSpell(tier)
    if SpellName and ns.locale == "enUS" then
        local ok, n = pcall(SpellName, tier.id)
        if not ok or n ~= tier.name then return false end
    end
    for _, f in ipairs({ IsPlayerSpell, IsSpellKnown, C_SpellBook and C_SpellBook.IsSpellKnown }) do
        if type(f) == "function" then
            local ok, known = pcall(f, tier.id)
            if ok and known then return true end
        end
    end
    return false
end

local function RidingKnown(i)
    local saved = TrainerAdvisorCharDB.riding
    for j = i, #RIDING do
        local tier = RIDING[j]
        if (saved[tier.key] and saved[tier.key].known) or KnowsRidingSpell(tier) then return true end
    end
    -- Riding a mount means you have at least Apprentice Riding.
    if i == 1 and IsMounted and UnitLevel("player") >= RIDING[1].level then
        local ok, mounted = pcall(IsMounted)
        if ok and mounted and not (UnitOnTaxi and UnitOnTaxi("player")) then
            saved.apprentice = saved.apprentice or {}
            saved.apprentice.known = true
            return true
        end
    end
    return false
end

-- Reads riding lessons off whichever trainer is open (riding instructors
-- use the same window as class trainers).
function ns.RecordRiding()
    if not (TA.trainerOpen and GetNumTrainerServices and GetTrainerServiceInfo) then return end
    local saved = TrainerAdvisorCharDB and TrainerAdvisorCharDB.riding
    if not saved then return end
    pcall(function()
        for i = 1, GetNumTrainerServices() do
            local name, serviceType = GetTrainerServiceInfo(i)
            if type(name) == "string" and (not canaccessvalue or canaccessvalue(name)) then
                for _, tier in ipairs(RIDING) do
                    if name == tier.name or ns.EnglishName(name) == tier.name then
                        local rec = saved[tier.key] or {}
                        if serviceType == "used" then
                            rec.known = true
                        elseif serviceType == "available" or serviceType == "unavailable" then
                            rec.known = nil
                            local cost = GetTrainerServiceCost and GetTrainerServiceCost(i)
                            if type(cost) == "number" and cost > 0 then rec.cost = cost end
                        end
                        saved[tier.key] = rec
                    end
                end
            end
        end
    end)
end

-- The next riding lesson to save up for, or nil if there is nothing to show.
-- Returns { name, level, cost, fromInstructor, ready, money, short }.
function ns.RidingStatus()
    local c = TrainerAdvisorCharDB
    if not c or c.showRiding == false then return nil end
    local level = UnitLevel("player") or 1
    for i, tier in ipairs(RIDING) do
        if not RidingKnown(i) then
            local rec = c.riding[tier.key]
            local cost = (rec and rec.cost) or tier.cost
            local money = GetMoney()
            return {
                name = tier.name, level = tier.level, cost = cost,
                fromInstructor = rec and rec.cost and true or false,
                ready = level >= tier.level, money = money,
                short = math.max(0, cost - money),
            }
        end
    end
    return nil
end

-- One line for the panel, e.g. "Riding at level 40: 100g. You have 62g, save 38g more."
function ns.RidingText(r)
    local head
    if r.ready then
        head = (L["Riding is ready at your riding instructor: %s."]):format(ns.FormatMoney(r.cost))
    else
        head = (L["Riding at level %d: %s."]):format(r.level, ns.FormatMoney(r.cost))
    end
    if r.short > 0 then
        local text = head .. " " .. (L["You have %s, save %s more."]):format(ns.FormatMoney(r.money), ns.FormatMoney(r.short))
        local eta, losing = ns.EstimateText(r.short)
        if eta then
            text = text .. " " .. (L["That's %s."]):format(eta)
        elseif losing then
            text = text .. " " .. L["Lately you've spent more than you earned, so I can't guess when."]
        end
        return text, false
    end
    return head .. " " .. L["You have enough."], true
end

-- Gold income --------------------------------------------------------------
-- Counts the gold you earn (looting, selling, quests) and spend (vendors,
-- repairs, auction house), and how long you play, per day, for the last
-- two weeks. Money spent at trainers isn't counted, since that's what
-- you're saving for. Used to guess how long it will take to afford riding.

local INCOME_DAYS = 14
local lastMoney

local function Today() return date("%Y-%m-%d") end

local function IncomeDay()
    local inc = TrainerAdvisorCharDB.income
    local key = Today()
    inc.days[key] = inc.days[key] or { earned = 0, spent = 0, played = 0 }
    return inc.days[key]
end

local function PruneIncome()
    local cutoff = date("%Y-%m-%d", time() - INCOME_DAYS * 86400)
    for key in pairs(TrainerAdvisorCharDB.income.days) do
        if key <= cutoff then TrainerAdvisorCharDB.income.days[key] = nil end
    end
end

function ns.StartIncomeTracking()
    local c = TrainerAdvisorCharDB
    c.income = c.income or {}
    c.income.days = c.income.days or {}
    PruneIncome()
    lastMoney = GetMoney()
    if TA.incomeTicker then return end
    TA.incomeTicker = C_Timer.NewTicker(60, function()
        local d = IncomeDay()
        d.played = d.played + 60
    end)
end

function ns.NoteMoney()
    if not (TrainerAdvisorCharDB and TrainerAdvisorCharDB.income) then return end
    local now = GetMoney()
    if lastMoney and now > lastMoney then
        local d = IncomeDay()
        d.earned = d.earned + (now - lastMoney)
    elseif lastMoney and now < lastMoney and not TA.trainerOpen then
        local d = IncomeDay()
        d.spent = (d.spent or 0) + (lastMoney - now)
    end
    lastMoney = now
end

-- Totals for the last two weeks: earned, spent, seconds played.
function ns.IncomeTotals()
    local inc = TrainerAdvisorCharDB and TrainerAdvisorCharDB.income
    if not (inc and inc.days) then return 0, 0, 0, nil end
    local earned, spent, played, first = 0, 0, 0, nil
    for key, d in pairs(inc.days) do
        earned = earned + (d.earned or 0)
        spent = spent + (d.spent or 0)
        played = played + (d.played or 0)
        if not first or key < first then first = key end
    end
    return earned, spent, played, first
end

-- Gold saved (earned minus spent) per hour played and per day, from the
-- last two weeks. Returns nil until there's half an hour of play to go
-- on, or "losing" if you've spent more than you earned.
function ns.IncomeRates()
    local earned, spent, played, first = ns.IncomeTotals()
    if played < 1800 or not first then return nil end
    earned = earned - spent
    if earned <= 0 then return "losing" end
    local y, m, dd = first:match("(%d+)-(%d+)-(%d+)")
    local start = time({ year = tonumber(y), month = tonumber(m), day = tonumber(dd), hour = 0 })
    local days = math.max(1, math.floor((time() - start) / 86400) + 1)
    return earned / (played / 3600), earned / days
end

-- "about 6h of play, around Dec 15", or nil if there's no estimate yet.
function ns.EstimateText(short)
    if not short or short <= 0 then return nil end
    local perHour, perDay = ns.IncomeRates()
    if not perHour then return nil end
    if perHour == "losing" then return nil, true end
    local hours = short / perHour
    local h
    if hours < 1 then
        h = L["under 1h of play"]
    elseif hours >= 200 then
        h = L["200+ hours of play"]
    else
        h = (L["about %dh of play"]):format(math.floor(hours + 0.5))
    end
    local days = short / perDay
    if days > 365 then return h end
    local when = date("%b %d", time() + math.ceil(days) * 86400)
    return (L["%s, around %s"]):format(h, when)
end

-- Events -----------------------------------------------------------------

TA:RegisterEvent("ADDON_LOADED")
TA:RegisterEvent("TRAINER_SHOW")
TA:RegisterEvent("TRAINER_CLOSED")
TA:RegisterEvent("TRAINER_UPDATE")
TA:RegisterEvent("PLAYER_MONEY")
TA:RegisterEvent("PLAYER_REGEN_DISABLED")
TA:RegisterEvent("PLAYER_LEVEL_UP")
-- Spell-learned events differ between game versions; an unknown name is an
-- error, so each is tried safely.
for _, ev in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "LEARNED_SPELL_IN_TAB" }) do
    pcall(TA.RegisterEvent, TA, ev)
end
TA:RegisterEvent("PLAYER_ENTERING_WORLD")
TA:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
TA:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")

local function IsTrainerInteraction(kind)
    return Enum and Enum.PlayerInteractionType and kind == Enum.PlayerInteractionType.Trainer
end

TA:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == addonName then InitDB() end
    elseif event == "TRAINER_SHOW"
        or (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and IsTrainerInteraction(arg1)) then
        if self.trainerOpen then return end
        self.trainerOpen = true
        -- Wait a moment so Blizzard's trainer window (or a UI addon's) is shown first.
        C_Timer.After(0.1, function()
            if self.trainerOpen and TrainerAdvisorCharDB.enabled and IsClassTrainer() then
                EnsureAvailableShown()
                if ns.Show then ns.Show() end
            end
            if self.trainerOpen then
                ns.RecordRiding()
                ns.QueueSnapshot(0.3)
            end
        end)
    elseif event == "TRAINER_CLOSED"
        or (event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" and IsTrainerInteraction(arg1)) then
        self.trainerOpen = false
        self.learning = false
        self.confirming = nil
        wipe(self.picked)
        if ns.TrainerClosed then ns.TrainerClosed() end
    elseif event == "TRAINER_UPDATE" then
        -- Our own filter flip while saving the list fires this too; ignore it.
        if self.ignoreUpdatesUntil and GetTime() < self.ignoreUpdatesUntil then return end
        if not self.learning then
            ns.RecordRiding()
            ns.QueueSnapshot(0.5)
        end
        if self.learning then
            if self.timeoutTimer then self.timeoutTimer:Cancel() self.timeoutTimer = nil end
            C_Timer.After(0.2, ns.LearnNext)
        elseif ns.IsShown and not ns.IsShown() then
            -- The spell list can arrive after the window opens.
            if TrainerAdvisorCharDB.enabled and IsClassTrainer() and ns.Show then ns.Show() end
        elseif ns.Refresh then
            ns.Refresh()
        end
    elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_SKILL_LINE" or event == "LEARNED_SPELL_IN_TAB" then
        -- Away from the trainer, drop spells you've just learned from the list.
        if not self.trainerOpen and ns.Refresh and ns.IsShown and ns.IsShown() then ns.Refresh() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.StartIncomeTracking()
    elseif event == "PLAYER_MONEY" then
        ns.NoteMoney()
        if not self.learning and ns.Refresh then ns.Refresh() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if self.learning then FinishLearning(L["Stopped because you entered combat."]) end
    elseif event == "PLAYER_LEVEL_UP" then
        -- arg1 is the new level; UnitLevel can still show the old one here.
        local newLevel = tonumber(arg1) or UnitLevel("player")
        C_Timer.After(1, function()
            ns.LevelUpSummary(newLevel)
            if ns.Refresh then ns.Refresh() end
        end)
    end
end)

-- Slash commands ---------------------------------------------------------

SLASH_TRAINERADVISOR1 = "/ta"
SLASH_TRAINERADVISOR2 = "/traineradvisor"
SlashCmdList.TRAINERADVISOR = function(msg)
    local cmd, arg = (msg or ""):lower():match("^(%S*)%s*(.-)$")
    local c = TrainerAdvisorCharDB

    if cmd == "spec" then
        local specs = ns.Data.specs[ClassToken()]
        if not specs then return Print(L["No spec lists for your class yet."]) end
        if arg == "auto" or arg == "" then
            c.specOverride = nil
            Print(L["Spec now follows your talents."])
        else
            for _, s in ipairs(specs) do
                if s.key:lower() == arg then
                    c.specOverride = s.key
                    Print(L["Spec set to %s."]:format(L[s.name]))
                    if ns.Refresh then ns.Refresh() end
                    return
                end
            end
            local keys = {}
            for _, s in ipairs(specs) do keys[#keys + 1] = s.key:lower() end
            Print(L["Type /ta spec followed by %s or auto."]:format(table.concat(keys, ", ")))
        end
    elseif cmd == "reset" then
        wipe(c.overrides)
        Print(L["Every tag you flipped is back to the recommendation."])
    elseif cmd == "unpin" or cmd == "attach" then
        c.position = nil
        Print(L["Panel attached to the trainer window again."])
    elseif cmd == "minimap" then
        local m = TrainerAdvisorDB.minimap
        local hidden = m and m.hide
        if ns.SetMinimapButtonShown then ns.SetMinimapButtonShown(hidden and true or false) end
        Print(hidden and L["Minimap button shown."] or L["Minimap button hidden. Type /ta minimap to show it again."])
    elseif cmd == "options" or cmd == "settings" or cmd == "config" then
        if ns.OpenOptions then ns.OpenOptions() end
        return
    elseif cmd == "" or cmd == "show" then
        if ns.ToggleWindow then ns.ToggleWindow() end
        return
    elseif cmd == "riding" then
        if arg == "off" then
            c.showRiding = false
            Print(L["Riding line hidden. Type /ta riding on to bring it back."])
        else
            c.showRiding = true
            Print(L["The panel shows what riding costs and how much more to save."])
        end
    elseif cmd == "next" then
        if arg == "off" then
            c.levelUpSummary = false
            Print(L["No more level-up summaries. Type /ta next on to bring them back."])
        elseif arg == "on" then
            c.levelUpSummary = true
            Print(L["You'll get a summary of waiting spells each time you level up."])
        else
            if ns.OpenWindow then ns.OpenWindow() else ns.PrintNext() end
        end
        return
    elseif cmd == "debug" then
        local snap = c.snapshot
        if not (snap and snap.spells) then
            Print(L["No saved trainer list yet."])
        else
            local known, noIcon = 0, 0
            for _, e in ipairs(snap.spells) do
                if e.known then known = known + 1 end
                if not e.icon then noIcon = noIcon + 1 end
            end
            Print(("Saved list: %d spells, %d known, %d without icon, saved at level %d by v%s, %s."):format(
                #snap.spells, known, noIcon, snap.level or 0, snap.version or "old",
                snap.time and date("%b %d %H:%M", snap.time) or "?"))
        end
        if TA.trainerOpen and GetTrainerServiceTypeFilter then
            local parts = {}
            for _, kind in ipairs({ "available", "unavailable", "used" }) do
                local ok, v = pcall(GetTrainerServiceTypeFilter, kind)
                parts[#parts + 1] = kind .. "=" .. tostring(ok and v)
            end
            Print("Trainer filters: " .. table.concat(parts, ", "))
        end
        if ns.lastSnapshotError then Print("Last save error: " .. ns.lastSnapshotError) end
        return
    elseif cmd == "checkids" then
        ns.CheckSpellIDs()
        return
    elseif cmd == "version" then
        Print(L["Version %s"]:format(ns.Version and ns.Version() or "?"))
        return
    elseif cmd == "lock" then
        if ns.SetLocked then ns.SetLocked(true) end
        Print(L["Panel locked. Type /ta unlock to move or resize it again."])
    elseif cmd == "unlock" then
        if ns.SetLocked then ns.SetLocked(false) end
        Print(L["Panel unlocked. Drag the title to move it, and the bottom-right corner to resize it."])
    elseif cmd == "size" then
        if ns.ResetSize then ns.ResetSize() end
        Print(L["The panel is back to its normal size."])
    elseif cmd == "off" then
        c.enabled = false
        if ns.Hide then ns.Hide() end
        Print(L["Panel turned off. Type /ta on to turn it back on."])
    elseif cmd == "on" then
        c.enabled = true
        Print(L["Panel turned on."])
        if TA.trainerOpen and IsClassTrainer() and ns.Show then ns.Show() end
    else
        Print(L["Version %s. Commands:"]:format(ns.Version and ns.Version() or "?"))
        Print(L["/ta - open or close the Trainer Advisor window (also: click the minimap button)"])
        Print(L["/ta options - open the settings page (also in Options > AddOns)"])
        local specs = ns.Data.specs[ClassToken()]
        local keys = {}
        for _, sp in ipairs(specs or {}) do keys[#keys + 1] = sp.key:lower() end
        Print(L["/ta spec %s or auto - choose which list to use"]:format(#keys > 0 and table.concat(keys, ", ") or "<spec>"))
        Print(L["/ta next - open the window with the spells waiting at your trainer (/ta next off stops the level-up line)"])
        Print(L["/ta riding off or /ta riding on - hide or show the riding savings line"])
        Print(L["/ta reset - undo every tag you flipped"])
        Print(L["/ta attach - move the panel back next to the trainer"])
        Print(L["/ta on or /ta off - show or hide the panel"])
        Print(L["/ta minimap - show or hide the minimap button"])
        Print(L["/ta lock or /ta unlock - stop or allow moving and resizing the panel"])
        Print(L["/ta size - put the panel back to its normal size"])
        Print(L["Click a Train or Skip tag to flip it. Tick the box beside a spell to pick it, then press Learn picked to buy only those."])
        Print(L["Drag the panel's title to move it."])
    end
    if ns.Refresh then ns.Refresh() end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

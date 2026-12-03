-- Trainer Advisor: recommendation data
-- Source: Method.gg "All Class Spells" for WoW Forever, with its
-- "Recommended Leveling Spells" filter (checked December 2026).
--
-- Rule values per spell name (English client):
--   "skip"          = skip every rank
--   "train"         = train every rank (used to override the common list)
--   "first"         = learn rank 1 only
--   a number N      = learn ranks 1 to N, skip higher ranks
--   { [r] = true }  = learn only the ranks listed
-- Anything not listed defaults to "train".
-- Players can flip any spell in-game by clicking its Train/Skip tag.

local _, ns = ...

ns.Data = {}

-- Spec order matches the talent tree order (1, 2, 3).
ns.Data.specs = {
    HUNTER = {
        { key = "BM", name = "Beast Mastery" },
        { key = "MM", name = "Marksmanship" },
        { key = "SV", name = "Survival" },
    },
    PALADIN = {
        { key = "HOLY", name = "Holy" },
        { key = "PROT", name = "Protection" },
        { key = "RET", name = "Retribution" },
    },
}

-- Spec used before the character has spent talent points.
ns.Data.defaultSpec = {
    HUNTER = "MM",
    PALADIN = "RET",
}

ns.Data.rules = {
    HUNTER = {
        -- Method's leveling picks. Spells Method recommends at every rank
        -- (Serpent Sting, Arcane Shot, Aimed Shot, Hunter's Mark, Aspect of
        -- the Hawk, Mend Pet, Multi-Shot, Freezing Trap, Frost Trap, Rapid
        -- Fire, Feign Death, Track Hidden, Aspect of the Cheetah and the pet
        -- basics) are not listed, because Train is the default.
        common = {
            ["Raptor Strike"]        = 2,
            ["Track Beasts"]         = "skip",
            ["Aspect of the Monkey"] = "skip",
            ["Concussive Shot"]      = "skip",
            ["Track Humanoids"]      = "skip",
            ["Distracting Shot"]     = "skip",
            ["Wing Clip"]            = "skip",
            ["Eagle Eye"]            = "skip",
            ["Eyes of the Beast"]    = "skip",
            ["Scare Beast"]          = "skip",
            ["Immolation Trap"]      = "skip",
            ["Mongoose Bite"]        = "skip",
            ["Track Undead"]         = "skip",
            ["Deterrence"]           = "skip",
            ["Disengage"]            = "skip",
            ["Scorpid Sting"]        = "skip",
            ["Beast Lore"]           = "skip",
            ["Counterattack"]        = "skip",
            ["Track Elementals"]     = "skip",
            ["Aspect of the Beast"]  = "skip",
            ["Scatter Shot"]         = "skip",
            ["Flare"]                = "skip",
            ["Track Demons"]         = "skip",
            ["Explosive Trap"]       = "skip",
            ["Viper Sting"]          = "skip",
            ["Sniper Shot"]          = "skip",
            ["Track Giants"]         = "skip",
            ["Volley"]               = "skip",
            ["Aspect of the Pack"]   = "skip",
            ["Aspect of the Wild"]   = "skip",
            ["Black Arrow"]          = "skip",
            ["Track Dragonkin"]      = "skip",
            ["Tranquilizing Shot"]   = "skip",
            ["Enchanted Flare"]      = "skip",
            ["Trueshot Aura"]        = { [4] = true, [5] = true },
        },
        BM = {},
        MM = {
            -- Your own talent's higher ranks.
            ["Sniper Shot"]   = "train",
            ["Trueshot Aura"] = "train",
        },
        SV = {
            -- Survival fights in melee in Forever, so its melee attacks stay on.
            ["Raptor Strike"] = "train",
            ["Mongoose Bite"] = "train",
            ["Counterattack"] = "train",
        },
    },
    PALADIN = {
        -- Method's leveling picks. Everything else Method lists is
        -- recommended at every rank, so it is not listed here.
        common = {
            ["Seal of the Crusader"]        = "skip",
            ["Concentration Aura"]          = "skip",
            ["Seal of Justice"]             = "skip",
            ["Turn Undead"]                 = "skip",
            ["Shadow Resistance Aura"]      = "skip",
            ["Frost Resistance Aura"]       = "skip",
            ["Fire Resistance Aura"]        = "skip",
            ["Divine Intervention"]         = "skip",
            ["Seal of Light"]               = "skip",
            ["Holy Shield"]                 = "skip",
            ["Holy Shock"]                  = "skip",
            ["Light's Vigil"]               = "skip",
            ["Blessing of Sacrifice"]       = "skip",
            ["Greater Blessing of Might"]   = "skip",
            ["Greater Blessing of Wisdom"]  = "skip",
            ["Greater Blessing of Kings"]   = "skip",
            ["Exorcism"]                    = { [1] = true, [2] = true, [3] = true, [4] = true, [6] = true },
            ["Seal of Command"]             = { [1] = true, [2] = true, [3] = true, [5] = true },
        },
        HOLY = {
            -- Your own talent's higher ranks.
            ["Holy Shock"]  = "train",
        },
        PROT = {
            ["Holy Shield"] = "train",
        },
        RET = {},
    },
}

-- Things other trainers teach that are never class spells: hunter pet skills
-- (Beast Training), riding, and weapon skills. Used as a backup check so the
-- panel stays closed at those trainers if their title can't be read.
local notClass = {}
for _, n in ipairs({
    -- pet skills
    "Great Stamina", "Natural Armor", "Growl", "Cower", "Bite", "Claw", "Dash",
    "Dive", "Prowl", "Charge", "Furious Howl", "Lightning Breath", "Scorpid Poison",
    "Shell Shield", "Thunderstomp", "Avoidance", "Screech",
    "Arcane Resistance", "Fire Resistance", "Frost Resistance",
    "Nature Resistance", "Shadow Resistance",
    -- riding
    "Apprentice Riding", "Journeyman Riding", "Expert Riding", "Artisan Riding",
    -- weapon skills
    "Swords", "Two-Handed Swords", "Axes", "Two-Handed Axes", "Maces",
    "Two-Handed Maces", "Daggers", "Fist Weapons", "Polearms", "Staves",
    "Bows", "Guns", "Crossbows", "Thrown", "Wands",
}) do notClass[n] = true end
ns.Data.notClassSpells = notClass

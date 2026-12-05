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

-- Classes added December 2026, read straight from each Method.gg page's
-- "Recommended spell" marks. Spells Method recommends at every rank are
-- left out (they default to Train). Talent spells follow Method too.
ns.Data.specs.DRUID = {
    { key = "BAL", name = "Balance" },
    { key = "FERAL", name = "Feral Combat" },
    { key = "RESTO", name = "Restoration" },
}
ns.Data.defaultSpec.DRUID = "FERAL"
ns.Data.rules.DRUID = {
    common = {
        ["Healing Touch"] = 8,
        ["Wrath"] = 3,
        ["Moonfire"] = 3,
        ["Rejuvenation"] = 8,
        ["Entangling Roots"] = 4,
        ["Nature's Grasp"] = 5,
        ["Regrowth"] = { [1] = true, [2] = true, [3] = true, [5] = true, [6] = true, [9] = true },
        ["Revive"] = 1,
        ["Swipe"] = 4,
        ["Hibernate"] = "skip",
        ["Prowl"] = 2,
        ["Rebirth"] = 1,
        ["Shred"] = "skip",
        ["Starfire"] = "skip",
        ["Soothe Animal"] = "skip",
        ["Insect Swarm"] = "skip",
        ["Lacerate"] = "skip",
        ["Swiftmend"] = "skip",
        ["Abolish Poison"] = "skip",
        ["Cower"] = "skip",
        ["Nature's Swiftness"] = "skip",
        ["Tranquility"] = "skip",
        ["Track Humanoids"] = "skip",
        ["Pounce"] = "skip",
        ["Hurricane"] = "skip",
        ["Moonkin Form"] = "skip",
        ["Primal Bite"] = "skip",
        ["Wild Growth"] = "skip",
    },
}
ns.Data.specs.MAGE = {
    { key = "ARCANE", name = "Arcane" },
    { key = "FIRE", name = "Fire" },
    { key = "FROST", name = "Frost" },
}
ns.Data.defaultSpec.MAGE = "FROST"
ns.Data.rules.MAGE = {
    common = {
        ["Fireball"] = 3,
        ["Frost Armor"] = { [2] = true, [3] = true },
        ["Fire Blast"] = 1,
        ["Arcane Missiles"] = { [1] = true, [3] = true, [7] = true },
        ["Dampen Magic"] = "skip",
        ["Slow Fall"] = "skip",
        ["Flamestrike"] = { [2] = true, [3] = true, [5] = true, [6] = true },
        ["Amplify Magic"] = "skip",
        ["Arcane Blast"] = { [5] = true },
        ["Fire Ward"] = "skip",
        ["Mana Shield"] = "skip",
        ["Pyroblast"] = "skip",
        ["Frost Ward"] = "skip",
        ["Scorch"] = "skip",
        ["Arcane Wrath"] = "skip",
        ["Ice Armor"] = 1,
        ["Blast Wave"] = "skip",
        ["Presence of Mind"] = "skip",
        ["Arcane Power"] = "skip",
        ["Combustion"] = "skip",
        ["Frostfire Bolt"] = "skip",
    },
}
ns.Data.specs.PRIEST = {
    { key = "DISC", name = "Discipline" },
    { key = "HOLY", name = "Holy" },
    { key = "SHADOW", name = "Shadow" },
}
ns.Data.defaultSpec.PRIEST = "SHADOW"
ns.Data.rules.PRIEST = {
    common = {
        ["Lesser Heal"] = 2,
        ["Power Word: Fortitude"] = { [1] = true, [2] = true, [3] = true, [4] = true, [6] = true },
        ["Smite"] = 2,
        ["Renew"] = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [8] = true, [9] = true },
        ["Fade"] = "skip",
        ["Resurrection"] = 1,
        ["Psychic Scream"] = 1,
        ["Cure Disease"] = "skip",
        ["Heal"] = "skip",
        ["Divine Grace"] = { [2] = true },
        ["Dispel Magic"] = { [2] = true },
        ["Desperate Prayer"] = { [4] = true },
        ["Starshards"] = "skip",
        ["Shackle Undead"] = 1,
        ["Touch of Weakness"] = { [2] = true, [3] = true, [4] = true, [5] = true },
        ["Flash Heal"] = "skip",
        ["Holy Fire"] = "skip",
        ["Holy Nova"] = "skip",
        ["Inner Focus"] = "skip",
        ["Mind Flay"] = { [4] = true, [5] = true, [6] = true },
        ["Mind Soothe"] = "skip",
        ["Hex of Weakness"] = "skip",
        ["Mind Vision"] = "skip",
        ["Mana Burn"] = "skip",
        ["Vampiric Embrace"] = "skip",
        ["Dark Sacrifice"] = { [2] = true, [3] = true, [4] = true },
        ["Mind Control"] = "skip",
        ["Penance"] = "skip",
        ["Prayer of Healing"] = "skip",
        ["Shadow Protection"] = "skip",
        ["Silence"] = "skip",
        ["Chastise"] = "skip",
        ["Contingency Plan"] = "skip",
        ["Feedback"] = "skip",
        ["Levitate"] = "skip",
        ["Greater Heal"] = "skip",
        ["Lightwell"] = "skip",
        ["Power Infusion"] = "skip",
        ["Prayer of Mending"] = "skip",
        ["Prayer of Spirit"] = "skip",
    },
}
ns.Data.specs.ROGUE = {
    { key = "ASSA", name = "Assassination" },
    { key = "COMBAT", name = "Combat" },
    { key = "SUB", name = "Subtlety" },
}
ns.Data.defaultSpec.ROGUE = "COMBAT"
ns.Data.rules.ROGUE = {
    common = {
        ["Eviscerate"] = { [2] = true, [3] = true, [4] = true, [6] = true, [7] = true, [8] = true },
        ["Pick Lock"] = "skip",
        ["Sinister Strike"] = { [2] = true, [3] = true, [4] = true, [6] = true, [7] = true, [8] = true },
        ["Backstab"] = 3,
        ["Gouge"] = 1,
        ["Sap"] = 1,
        ["Kick"] = { [1] = true, [4] = true },
        ["Garrote"] = 1,
        ["Expose Armor"] = "skip",
        ["Feint"] = "skip",
        ["Poised"] = "skip",
        ["Crippling Poison"] = "skip",
        ["Premeditation"] = "skip",
        ["Riposte"] = "skip",
        ["Rupture"] = "skip",
        ["Vanish"] = 1,
        ["Detect Traps"] = "skip",
        ["Mind-numbing Poison"] = "skip",
        ["Cold Blood"] = "skip",
        ["Ghostly Strike"] = "skip",
        ["Cheap Shot"] = "skip",
        ["Blade Flurry"] = "skip",
        ["Disarm Trap"] = "skip",
        ["Hemorrhage"] = "skip",
        ["Kidney Shot"] = "skip",
        ["Preparation"] = "skip",
        ["Wound Poison"] = "skip",
        ["Mind-numbing Poison II"] = "skip",
        ["Adrenaline Rush"] = "skip",
        ["Death Mark"] = "skip",
        ["Mutilate"] = "skip",
        ["Safe Fall"] = "skip",
        ["Wound Poison II"] = "skip",
        ["Instant Poison IV"] = "skip",
        ["Wound Poison III"] = "skip",
        ["Crippling Poison II"] = "skip",
        ["Instant Poison V"] = "skip",
        ["Mind-numbing Poison III"] = "skip",
        ["Deadly Poison IV"] = "skip",
        ["Wound Poison IV"] = "skip",
    },
}
ns.Data.specs.SHAMAN = {
    { key = "ELE", name = "Elemental" },
    { key = "ENH", name = "Enhancement" },
    { key = "RESTO", name = "Restoration" },
}
ns.Data.defaultSpec.SHAMAN = "ENH"
ns.Data.rules.SHAMAN = {
    common = {
        ["Rockbiter Weapon"] = 4,
        ["Flametongue Weapon"] = { [2] = true, [3] = true },
        ["Ancestral Spirit"] = { [1] = true, [2] = true, [4] = true },
        ["Stoneskin Totem"] = "skip",
        ["Frostbrand Weapon"] = "skip",
        ["Water Shield"] = "skip",
        ["Water Breathing"] = "skip",
        ["Frost Resistance Totem"] = "skip",
        ["Mana Tide Totem"] = "skip",
        ["Far Sight"] = "skip",
        ["Fire Resistance Totem"] = "skip",
        ["Flametongue Totem"] = "skip",
        ["Water Walking"] = "skip",
        ["Nature Resistance Totem"] = "skip",
        ["Nature's Swiftness"] = "skip",
        ["Sentry Totem"] = "skip",
        ["Windwall Totem"] = "skip",
        ["Chain Heal"] = "skip",
        ["Lightning Mastery"] = "skip",
        ["Riptide"] = "skip",
        ["Grace of Air Totem"] = "skip",
    },
}
ns.Data.specs.WARLOCK = {
    { key = "AFF", name = "Affliction" },
    { key = "DEMO", name = "Demonology" },
    { key = "DESTRO", name = "Destruction" },
}
ns.Data.defaultSpec.WARLOCK = "AFF"
ns.Data.rules.WARLOCK = {
    common = {
        ["Curse of Weakness"] = "skip",
        ["Fear"] = 2,
        ["Create Healthstone"] = 1,
        ["Health Funnel"] = "skip",
        ["Curse of Recklessness"] = 1,
        ["Create Soulstone"] = { [1] = true, [2] = true, [4] = true, [5] = true },
        ["Searing Pain"] = "skip",
        ["Curse of the Elements"] = { [1] = true, [3] = true, [4] = true },
        ["Rain of Fire"] = { [1] = true, [4] = true },
        ["Demonic Sacrifice"] = "skip",
        ["Ritual of Summoning"] = "skip",
        ["Shadowburn"] = "skip",
        ["Eye of Kilrogg"] = "skip",
        ["Drain Mana"] = "skip",
        ["Sense Demons"] = "skip",
        ["Conflagrate"] = "skip",
        ["Curse of Exhaustion"] = "skip",
        ["Fel Domination"] = "skip",
        ["Curse of Tongues"] = "skip",
        ["Detect Invisibility"] = "skip",
        ["Create Firestone"] = 1,
        ["Banish"] = "skip",
        ["Bane of Havoc"] = "skip",
        ["Soul Link"] = "skip",
        ["Subjugate Demon"] = "skip",
        ["Howl of Terror"] = "skip",
        ["Incinerate"] = "skip",
        ["Soul Fire"] = "skip",
    },
}
ns.Data.specs.WARRIOR = {
    { key = "ARMS", name = "Arms" },
    { key = "FURY", name = "Fury" },
    { key = "PROT", name = "Protection" },
}
ns.Data.defaultSpec.WARRIOR = "ARMS"
ns.Data.rules.WARRIOR = {
    common = {
        ["Heroic Strike"] = 4,
        ["Charge"] = 1,
        ["Hamstring"] = 1,
        ["Shield Bash"] = 1,
        ["Mocking Blow"] = "skip",
        ["Cleave"] = { [1] = true, [4] = true, [5] = true },
        ["Slam"] = "skip",
        ["Challenging Shout"] = "skip",
        ["Intercept"] = 1,
        ["Pummel"] = 1,
    },
}

-- Each spec's own talent spells. Method skips them for everyone, but once
-- you've taken the talent, the trainer's higher ranks are worth buying.
-- Talent trees from warcraft.wiki.gg "<Class> abilities (Forever)".
local function TrainAll(...)
    local t = {}
    for i = 1, select("#", ...) do t[select(i, ...)] = "train" end
    return t
end

ns.Data.rules.DRUID.BAL    = TrainAll("Insect Swarm", "Moonkin Form")
ns.Data.rules.DRUID.FERAL  = TrainAll("Lacerate", "Primal Bite")
ns.Data.rules.DRUID.RESTO  = TrainAll("Swiftmend", "Nature's Swiftness", "Wild Growth")

ns.Data.rules.MAGE.ARCANE  = TrainAll("Arcane Blast", "Arcane Wrath", "Presence of Mind", "Arcane Power")
ns.Data.rules.MAGE.FIRE    = TrainAll("Pyroblast", "Blast Wave", "Combustion")
ns.Data.rules.MAGE.FROST   = {}

ns.Data.rules.PRIEST.DISC   = TrainAll("Inner Focus", "Penance", "Power Infusion")
ns.Data.rules.PRIEST.HOLY   = TrainAll("Holy Nova", "Prayer of Mending")
ns.Data.rules.PRIEST.SHADOW = TrainAll("Mind Flay", "Vampiric Embrace", "Silence")

ns.Data.rules.ROGUE.ASSA   = TrainAll("Cold Blood", "Mutilate")
ns.Data.rules.ROGUE.COMBAT = TrainAll("Riposte", "Blade Flurry", "Adrenaline Rush")
ns.Data.rules.ROGUE.SUB    = TrainAll("Premeditation", "Ghostly Strike", "Preparation", "Hemorrhage", "Death Mark")

ns.Data.rules.SHAMAN.ELE   = TrainAll("Lightning Mastery")
ns.Data.rules.SHAMAN.ENH   = {}
ns.Data.rules.SHAMAN.RESTO = TrainAll("Water Shield", "Mana Tide Totem", "Nature's Swiftness", "Riptide")

ns.Data.rules.WARLOCK.AFF    = TrainAll("Curse of Exhaustion")
ns.Data.rules.WARLOCK.DEMO   = TrainAll("Demonic Sacrifice", "Fel Domination", "Soul Link")
ns.Data.rules.WARLOCK.DESTRO = TrainAll("Shadowburn", "Conflagrate", "Bane of Havoc", "Incinerate")

-- Warrior talent spells (Mortal Strike, Bloodthirst, Shield Slam...) are
-- already Train for everyone, so no spec changes are needed.
ns.Data.rules.WARRIOR.ARMS = {}
ns.Data.rules.WARRIOR.FURY = {}
ns.Data.rules.WARRIOR.PROT = {}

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

-- Pet skill names that some classes also learn from their own trainer.
ns.Data.sharedNames = {
    DRUID = { Growl = true, Cower = true, Claw = true, Dash = true, Prowl = true },
    WARRIOR = { Charge = true },
}

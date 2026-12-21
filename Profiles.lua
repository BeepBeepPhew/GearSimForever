-- GearSimForever: Data-driven ST / AoE / Leveling profiles for WoW Forever
-- Pilot classes (Priest, Hunter, Warrior, Rogue) have full tuned profiles;
-- all other 5 classes have complete baseline profiles so every character works cleanly.
local _, GSF = ...

GSF.MODES = {
    { key = "ST",       label = "Single Target" },
    { key = "AOE",      label = "AoE / Cleave" },
    { key = "LEVELING", label = "Leveling" },
    { key = "PVP",      label = "PvP / Twink" },
}

-- Weapon roles control how 1H+OH / Dual-Wield vs. 2H pairing is evaluated:
--   CASTER           : Staff vs MH+OH; melee weapon DPS ignored (only stats/SP count)
--   RANGED_STATSTICK : Ranged DPS+speed valued; melee weapons compared purely as stat-sticks (2H vs 1H+1H)
--   MELEE_2H         : Prefers slow 2H; weapon DPS + slow swing speed valued; can still compare vs DW
--   MELEE_DW         : Dual-wield; MH DPS full, OH DPS 0.55x; compares best DW pair vs 2H
--   MELEE_SLOW_MH    : Rogue-style; slow MH bonus + fast OH bonus; compares DW pairs
--   TANK_1H_SHIELD   : Prefers 1H + Shield; values Armor/Def/Block/Stam + threat stats

GSF.Profiles = {
    -- =========================================================================
    -- PRIEST (Pilot)
    -- =========================================================================
    PRIEST = {
        defaultSpec = "SHADOW",
        tabToSpec = { [1] = "DISCIPLINE", [2] = "HOLY", [3] = "SHADOW" },
        specs = {
            SHADOW = {
                label = "Shadow",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Shadow Priest)
                    ST = {
                        SP = 1.00, HIT = 12.0, CRIT = 14.0, HASTE = 2.1,
                        INT = 0.30, SPI = 0.12, MP5 = 0.12, STA = 0.05,
                    },
                    AOE = {
                        SP = 1.00, HIT = 11.0, CRIT = 12.5, HASTE = 1.5,
                        INT = 0.45, SPI = 0.10, MP5 = 0.15, STA = 0.05,
                    },
                    LEVELING = {
                        SP = 1.00, SPI = 1.05, INT = 0.65, STA = 0.35,
                        MP5 = 0.75, HIT = 7.0, CRIT = 6.0, HASTE = 5.5,
                        RANGED_DPS = 0.80, -- Wands matter hugely while leveling!
                    },
                },
            },
            HOLY = {
                label = "Holy",
                weaponRole = "CASTER",
                hitCap = 0,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated from official wowsims/forever HolySingleTargetEpWeights / HolyRaidHealingEpWeights
                    ST = {
                        HEAL = 1.00, SP = 0.05, HASTE = 5.0, CRIT = 4.2,
                        MP5 = 0.65, INT = 0.35, SPI = 0.30, STA = 0.10,
                    },
                    AOE = {
                        HEAL = 1.00, SP = 0.05, HASTE = 4.8, CRIT = 3.2,
                        MP5 = 0.65, INT = 0.30, SPI = 0.25, STA = 0.10,
                    },
                    LEVELING = {
                        SPI = 1.10, HEAL = 0.95, MP5 = 0.90, INT = 0.75,
                        SP = 0.30, STA = 0.35, CRIT = 6.0, RANGED_DPS = 0.80,
                    },
                },
            },
            DISCIPLINE = {
                label = "Discipline",
                weaponRole = "CASTER",
                hitCap = 0,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated from official wowsims/forever DiscSingleTargetEpWeights / DiscRaidHealingEpWeights
                    ST = {
                        HEAL = 1.00, SP = 0.15, CRIT = 9.8, HASTE = 1.5,
                        MP5 = 0.45, INT = 0.25, SPI = 0.20, STA = 0.10,
                    },
                    AOE = {
                        HEAL = 1.00, SP = 0.15, CRIT = 6.7, HASTE = 1.0,
                        MP5 = 0.35, INT = 0.25, SPI = 0.15, STA = 0.10,
                    },
                    LEVELING = {
                        SPI = 1.10, HEAL = 0.95, MP5 = 0.90, INT = 0.80,
                        SP = 0.30, STA = 0.30, CRIT = 6.5, RANGED_DPS = 0.80,
                    },
                },
            },
        },
    },

    -- =========================================================================
    -- HUNTER (Pilot)
    -- =========================================================================
    HUNTER = {
        defaultSpec = "MARKSMANSHIP",
        tabToSpec = { [1] = "BEAST_MASTERY", [2] = "MARKSMANSHIP", [3] = "SURVIVAL" },
        specs = {
            MARKSMANSHIP = {
                label = "Marksmanship",
                weaponRole = "RANGED_STATSTICK",
                hitCap = 8,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Marksmanship Hunter — 180s ST + 45s AoE)
                    ST = {
                        RANGED_DPS = 14.0, RANGED_SPEED = 11.0,
                        AGI = 3.10, AP = 1.00, RAP = 1.00,
                        HIT = 26.0, CRIT = 42.0, HASTE = 24.0,
                        INT = 1.45, MP5 = 0.30, STA = 0.05,
                    },
                    AOE = {
                        RANGED_DPS = 14.5, RANGED_SPEED = 12.5,
                        AGI = 3.01, AP = 1.00, RAP = 1.00,
                        HIT = 22.0, CRIT = 43.0, HASTE = 18.5,
                        INT = 1.20, MP5 = 0.40, STA = 0.05,
                    },
                    LEVELING = {
                        RANGED_DPS = 13.0, RANGED_SPEED = 7.5,
                        AGI = 2.35, AP = 1.00, RAP = 1.00,
                        INT = 0.65, SPI = 0.50, STA = 0.35,
                        HIT = 16.0, CRIT = 18.0, HASTE = 10.0,
                    },
                },
            },
            BEAST_MASTERY = {
                label = "Beast Mastery",
                weaponRole = "RANGED_STATSTICK",
                hitCap = 8,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Beast Mastery Hunter — 180s ST + 45s AoE)
                    ST = {
                        RANGED_DPS = 12.5, RANGED_SPEED = 6.5,
                        AGI = 2.90, AP = 1.00, RAP = 1.00,
                        HIT = 26.0, CRIT = 39.0, HASTE = 18.8,
                        INT = 1.05, STA = 0.10,
                    },
                    AOE = {
                        RANGED_DPS = 13.0, RANGED_SPEED = 7.5,
                        AGI = 3.15, AP = 1.00, RAP = 1.00,
                        HIT = 22.0, CRIT = 42.0, HASTE = 17.5,
                        INT = 1.25, STA = 0.10,
                    },
                    LEVELING = {
                        RANGED_DPS = 12.0, RANGED_SPEED = 5.0,
                        AGI = 2.25, AP = 1.00, RAP = 1.00,
                        INT = 0.65, SPI = 0.50, STA = 0.35,
                        HIT = 15.0, CRIT = 16.0, HASTE = 13.0,
                    },
                },
            },
            SURVIVAL = {
                label = "Survival (Melee)",
                weaponRole = "MELEE_DW",
                hitCap = 8,
                hitOverflowFactor = 0.30,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Survival Melee Hunter — 180s ST + 45s AoE)
                    ST = {
                        WEAPON_DPS = 11.0, WEAPON_SPEED = 5.5,
                        AGI = 3.20, STR = 1.27, AP = 1.00, SP = 0.36,
                        HIT = 26.0, CRIT = 46.5, HASTE = 30.0,
                        INT = 0.85, STA = 0.10,
                    },
                    AOE = {
                        WEAPON_DPS = 11.5, WEAPON_SPEED = 6.0,
                        AGI = 2.75, STR = 1.00, AP = 1.00, SP = 0.90,
                        HIT = 23.5, CRIT = 46.0, HASTE = 20.0,
                        INT = 0.65, STA = 0.10,
                    },
                    LEVELING = {
                        WEAPON_DPS = 10.5, WEAPON_SPEED = 4.5,
                        AGI = 2.35, STR = 1.15, AP = 1.00,
                        STA = 0.65, INT = 0.50, SPI = 0.35,
                        HIT = 15.0, CRIT = 17.0,
                    },
                },
            },
        },
    },

    -- =========================================================================
    -- WARRIOR (Pilot)
    -- =========================================================================
    WARRIOR = {
        defaultSpec = "ARMS",
        tabToSpec = { [1] = "ARMS", [2] = "FURY", [3] = "PROTECTION" },
        specs = {
            FURY = {
                label = "Fury",
                weaponRole = "MELEE_DW",
                hitCap = 8,
                hitOverflowFactor = 0.38, -- DW white hits still scale past 8% cap up to 27%
                modes = {
                    -- Calibrated via wowsimcli v1.0.82 (post Dec 15 Warrior patch)
                    ST = {
                        WEAPON_DPS = 7.40, WEAPON_SPEED = 3.00,
                        STR = 2.20, AP = 1.00, AGI = 1.70,
                        HIT = 28.0, CRIT = 28.5, HASTE = 16.0,
                        STA = 0.08, ARMOR = 0.005,
                    },
                    AOE = {
                        WEAPON_DPS = 8.00, WEAPON_SPEED = 4.20,
                        STR = 2.15, AP = 1.00, AGI = 1.55,
                        HIT = 24.0, CRIT = 35.0, HASTE = 18.0,
                        STA = 0.08,
                    },
                    LEVELING = {
                        WEAPON_DPS = 6.50, WEAPON_SPEED = 2.50,
                        STR = 2.10, AP = 1.00, AGI = 1.35,
                        STA = 1.10, SPI = 0.35, ARMOR = 0.04,
                        HIT = 18.0, CRIT = 18.0, HASTE = 10.0,
                    },
                },
            },
            ARMS = {
                label = "Arms",
                weaponRole = "MELEE_2H",
                hitCap = 8,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.82 (150% Mortal Strike + Spearing Strike patch)
                    ST = {
                        WEAPON_DPS = 8.80, WEAPON_SPEED = 6.80,
                        STR = 2.20, AP = 1.00, AGI = 1.76,
                        HIT = 28.0, CRIT = 34.0, HASTE = 15.5,
                        STA = 0.08,
                    },
                    AOE = {
                        WEAPON_DPS = 9.20, WEAPON_SPEED = 8.20,
                        STR = 2.15, AP = 1.00, AGI = 1.65,
                        HIT = 24.0, CRIT = 33.0, HASTE = 18.0,
                        STA = 0.08,
                    },
                    LEVELING = {
                        WEAPON_DPS = 7.50, WEAPON_SPEED = 5.00,
                        STR = 2.10, AP = 1.00, AGI = 1.30,
                        STA = 1.15, SPI = 0.40, ARMOR = 0.04,
                        HIT = 18.0, CRIT = 19.0,
                    },
                },
            },
            PROTECTION = {
                label = "Protection",
                weaponRole = "TANK_1H_SHIELD",
                hitCap = 8,
                hitOverflowFactor = 0.0,
                defenseCap = 440,
                modes = {
                    -- Threat & mitigation calibrated via wowsimcli v1.0.110 (Protection Warrior — TPS + DTPS tank sim)
                    ST = {
                        STA = 2.40, DEFENSE = 2.60, ARMOR = 0.12,
                        DODGE = 18.0, PARRY = 19.0, BLOCK_CHANCE = 14.0, BLOCK_VALUE = 1.15,
                        STR = 1.60, AGI = 1.50, AP = 0.55,
                        HIT = 22.0, CRIT = 15.0, HASTE = 8.0, WEAPON_DPS = 4.00,
                    },
                    AOE = {
                        STA = 2.50, DEFENSE = 2.40, ARMOR = 0.14,
                        DODGE = 17.0, PARRY = 18.0, BLOCK_CHANCE = 15.0, BLOCK_VALUE = 1.50,
                        STR = 1.75, AGI = 1.40, AP = 0.65,
                        HIT = 18.0, CRIT = 15.5, HASTE = 11.0, WEAPON_DPS = 4.00,
                    },
                    LEVELING = {
                        STA = 1.80, STR = 1.80, AP = 0.70, ARMOR = 0.07,
                        AGI = 1.30, DEFENSE = 1.70, DODGE = 12.0, PARRY = 12.0,
                        BLOCK_CHANCE = 10.0, BLOCK_VALUE = 0.90,
                        WEAPON_DPS = 5.50, HIT = 14.0, CRIT = 13.0,
                    },
                },
            },
        },
    },

    -- =========================================================================
    -- ROGUE (Pilot)
    -- =========================================================================
    ROGUE = {
        defaultSpec = "COMBAT",
        tabToSpec = { [1] = "ASSASSINATION", [2] = "COMBAT", [3] = "SUBTLETY" },
        specs = {
            COMBAT = {
                label = "Combat",
                weaponRole = "MELEE_SLOW_MH",
                hitCap = 8,
                hitOverflowFactor = 0.42, -- Rogue white hits & poison procs scale strongly past 8%
                modes = {
                    ST = {
                        WEAPON_DPS = 7.50, WEAPON_SPEED = 5.00,
                        AGI = 2.25, STR = 1.05, AP = 1.00,
                        HIT = 28.0, CRIT = 22.0, HASTE = 18.0,
                        STA = 0.06,
                    },
                    AOE = {
                        WEAPON_DPS = 8.00, WEAPON_SPEED = 5.50,
                        AGI = 2.25, STR = 1.05, AP = 1.00,
                        HIT = 24.0, CRIT = 24.0, HASTE = 17.0,
                        STA = 0.06,
                    },
                    LEVELING = {
                        WEAPON_DPS = 7.00, WEAPON_SPEED = 4.00,
                        AGI = 2.20, STR = 1.05, AP = 1.00,
                        STA = 0.90, SPI = 0.25, ARMOR = 0.02,
                        HIT = 18.0, CRIT = 17.0, HASTE = 11.0,
                    },
                },
            },
            ASSASSINATION = {
                label = "Assassination",
                weaponRole = "MELEE_DW",
                hitCap = 8,
                hitOverflowFactor = 0.40,
                modes = {
                    -- Calibrated via wowsimcli v1.0.92 (Assassination Rogue)
                    ST = {
                        WEAPON_DPS = 7.00, WEAPON_SPEED = 2.00,
                        AGI = 1.54, STR = 0.97, AP = 1.00,
                        HIT = 26.0, CRIT = 19.5, HASTE = 9.2,
                        STA = 0.06,
                    },
                    AOE = {
                        WEAPON_DPS = 7.20, WEAPON_SPEED = 2.00,
                        AGI = 1.68, STR = 1.14, AP = 1.00,
                        HIT = 24.0, CRIT = 18.8, HASTE = 11.6,
                        STA = 0.06,
                    },
                    LEVELING = {
                        WEAPON_DPS = 6.50, WEAPON_SPEED = 1.50,
                        AGI = 2.15, STR = 1.00, AP = 1.00,
                        STA = 0.90, SPI = 0.25, ARMOR = 0.02,
                        HIT = 18.0, CRIT = 18.0,
                    },
                },
            },
            SUBTLETY = {
                label = "Subtlety",
                weaponRole = "MELEE_SLOW_MH",
                hitCap = 8,
                hitOverflowFactor = 0.35,
                modes = {
                    -- Calibrated via wowsimcli v1.0.92 (Subtlety Rogue)
                    ST = {
                        WEAPON_DPS = 7.60, WEAPON_SPEED = 5.50,
                        AGI = 1.89, STR = 1.17, AP = 1.00,
                        HIT = 25.0, CRIT = 20.8, HASTE = 11.1,
                        STA = 0.06,
                    },
                    AOE = {
                        WEAPON_DPS = 7.80, WEAPON_SPEED = 5.50,
                        AGI = 1.66, STR = 0.95, AP = 1.00,
                        HIT = 23.0, CRIT = 21.1, HASTE = 10.4,
                        STA = 0.06,
                    },
                    LEVELING = {
                        WEAPON_DPS = 7.00, WEAPON_SPEED = 4.50,
                        AGI = 2.25, STR = 1.05, AP = 1.00,
                        STA = 0.90, SPI = 0.25, ARMOR = 0.02,
                        HIT = 17.0, CRIT = 18.0,
                    },
                },
            },
        },
    },

    -- =========================================================================
    -- REMAINING 5 CLASSES (Complete baselines so every alt works out of the box)
    -- =========================================================================
    MAGE = {
        defaultSpec = "ARCANE",
        tabToSpec = { [1] = "ARCANE", [2] = "FIRE", [3] = "FROST" },
        specs = {
            ARCANE = {
                label = "Arcane",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Arcane Mage — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 13.1, CRIT = 10.5, HASTE = 5.5, INT = 1.02, SPI = 0.62, MP5 = 0.45 },
                    AOE      = { SP = 1.00, HIT = 11.5, CRIT = 8.5, HASTE = 5.5, INT = 0.45, SPI = 0.20, MP5 = 0.25 },
                    LEVELING = { SP = 1.00, INT = 0.90, SPI = 0.70, MP5 = 0.65, STA = 0.40, CRIT = 7.0, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            FIRE = {
                label = "Fire",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Fire Mage — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 14.0, CRIT = 15.0, HASTE = 5.0, INT = 0.65, SPI = 0.22, MP5 = 0.60 },
                    AOE      = { SP = 1.00, HIT = 14.5, CRIT = 14.5, HASTE = 4.5, INT = 0.28, SPI = 0.15, MP5 = 0.30 },
                    LEVELING = { SP = 1.00, INT = 0.85, SPI = 0.65, MP5 = 0.60, STA = 0.40, CRIT = 8.5, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            FROST = {
                label = "Frost",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Frost Mage — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 12.4, CRIT = 9.6, HASTE = 10.5, INT = 0.18, SPI = 0.11, MP5 = 0.22 },
                    AOE      = { SP = 1.00, HIT = 11.5, CRIT = 18.0, HASTE = 4.5, INT = 0.15, SPI = 0.10, MP5 = 0.15, STA = 0.15 },
                    LEVELING = { SP = 1.00, INT = 0.90, SPI = 0.70, MP5 = 0.60, STA = 0.45, CRIT = 7.5, HIT = 6.5, RANGED_DPS = 0.60 },
                },
            },
        },
    },

    WARLOCK = {
        defaultSpec = "AFFLICTION",
        tabToSpec = { [1] = "AFFLICTION", [2] = "DEMONOLOGY", [3] = "DESTRUCTION" },
        specs = {
            AFFLICTION = {
                label = "Affliction",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Affliction Warlock — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 10.5, CRIT = 11.2, HASTE = 2.0, INT = 0.35, SPI = 0.13, MP5 = 0.28, STA = 0.15 },
                    AOE      = { SP = 1.00, HIT = 10.8, CRIT = 10.7, HASTE = 4.8, INT = 0.42, SPI = 0.12, MP5 = 0.40, STA = 0.15 },
                    LEVELING = { SP = 1.00, STA = 0.70, INT = 0.65, SPI = 0.55, CRIT = 6.5, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            DEMONOLOGY = {
                label = "Demonology",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Demonology Warlock — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 11.8, CRIT = 9.5, HASTE = 7.2, INT = 0.35, SPI = 0.15, MP5 = 0.45, STA = 0.25 },
                    AOE      = { SP = 1.00, HIT = 18.0, CRIT = 20.0, HASTE = 6.5, INT = 0.60, SPI = 0.25, MP5 = 0.50, STA = 0.25 },
                    LEVELING = { SP = 1.00, STA = 0.80, INT = 0.65, SPI = 0.50, CRIT = 7.0, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            DESTRUCTION = {
                label = "Destruction",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Destruction Warlock — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 11.8, CRIT = 9.3, HASTE = 5.6, INT = 0.30, SPI = 0.19, MP5 = 0.20, STA = 0.10 },
                    AOE      = { SP = 1.00, HIT = 18.0, CRIT = 22.0, HASTE = 9.5, INT = 0.55, SPI = 0.25, MP5 = 0.25, STA = 0.10 },
                    LEVELING = { SP = 1.00, STA = 0.65, INT = 0.65, SPI = 0.45, CRIT = 8.0, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
        },
    },

    PALADIN = {
        defaultSpec = "RETRIBUTION",
        tabToSpec = { [1] = "HOLY", [2] = "PROTECTION", [3] = "RETRIBUTION" },
        specs = {
            RETRIBUTION = {
                label = "Retribution",
                weaponRole = "MELEE_2H",
                hitCap = 8,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Unsealed Wrath Retribution Paladin — Forever SP-hybrid)
                    ST       = { WEAPON_DPS = 7.80, WEAPON_SPEED = 6.00, STR = 1.90, AP = 1.00, AGI = 2.00, SP = 2.95, INT = 1.50, HIT = 26.0, CRIT = 34.8, HASTE = 26.2 },
                    AOE      = { WEAPON_DPS = 7.50, WEAPON_SPEED = 6.50, STR = 2.00, AP = 1.00, AGI = 1.75, SP = 3.50, INT = 1.60, HIT = 24.0, CRIT = 36.0, HASTE = 18.0 },
                    LEVELING = { WEAPON_DPS = 7.20, WEAPON_SPEED = 4.50, STR = 2.10, AGI = 1.20, SP = 0.45, STA = 0.90, INT = 0.50, SPI = 0.35, MP5 = 0.45, AP = 1.00, HIT = 16.0, CRIT = 17.0 },
                },
            },
            HOLY = {
                label = "Holy",
                weaponRole = "CASTER",
                hitCap = 0,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 Holy Paladin HPS + Illumination Crit/MP5 balance
                    ST       = { HEAL = 1.00, SP = 0.05, CRIT = 9.5, HASTE = 4.5, MP5 = 0.90, INT = 0.65, SPI = 0.20 },
                    AOE      = { HEAL = 1.00, SP = 0.05, CRIT = 8.5, HASTE = 5.5, MP5 = 0.95, INT = 0.65, SPI = 0.20 },
                    LEVELING = { HEAL = 0.95, SP = 0.30, INT = 0.90, MP5 = 0.90, SPI = 0.55, STA = 0.40, CRIT = 8.0 },
                },
            },
            PROTECTION = {
                label = "Protection",
                weaponRole = "TANK_1H_SHIELD",
                hitCap = 8,
                hitOverflowFactor = 0.0,
                defenseCap = 440,
                modes = {
                    -- Threat ratios calibrated via wowsimcli v1.0.100, scaled to Classic tank mitigation baseline
                    ST       = { STA = 2.40, DEFENSE = 2.50, ARMOR = 0.12, DODGE = 17.0, PARRY = 18.0, BLOCK_CHANCE = 15.0, BLOCK_VALUE = 1.25, STR = 1.45, SP = 1.35, AGI = 1.20, AP = 0.60, HIT = 18.0, CRIT = 18.0, HASTE = 12.0, WEAPON_DPS = 3.50, INT = 0.35, MP5 = 0.50 },
                    AOE      = { STA = 2.40, DEFENSE = 2.30, ARMOR = 0.14, DODGE = 16.0, PARRY = 17.0, BLOCK_CHANCE = 16.0, BLOCK_VALUE = 1.55, SP = 1.90, STR = 1.35, AGI = 1.20, AP = 0.65, HIT = 20.0, CRIT = 19.0, HASTE = 12.0, WEAPON_DPS = 3.50, INT = 0.45, MP5 = 0.60 },
                    LEVELING = { STA = 1.80, STR = 1.55, SP = 1.10, AP = 0.65, AGI = 1.15, ARMOR = 0.07, INT = 0.55, MP5 = 0.50, DEFENSE = 1.70, DODGE = 11.0, PARRY = 12.0, BLOCK_CHANCE = 11.0, BLOCK_VALUE = 0.90, HIT = 13.0, CRIT = 13.0, WEAPON_DPS = 4.50 },
                },
            },
        },
    },

    SHAMAN = {
        defaultSpec = "ENHANCEMENT",
        tabToSpec = { [1] = "ELEMENTAL", [2] = "ENHANCEMENT", [3] = "RESTORATION" },
        specs = {
            ELEMENTAL = {
                label = "Elemental",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Elemental Shaman — 180s ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 14.0, CRIT = 8.4, HASTE = 10.1, INT = 0.20, SPI = 0.06, MP5 = 0.15 },
                    AOE      = { SP = 1.00, HIT = 14.0, CRIT = 21.0, HASTE = 20.0, INT = 0.35, SPI = 0.16, MP5 = 0.30 },
                    LEVELING = { SP = 1.00, INT = 0.90, MP5 = 0.70, SPI = 0.60, STA = 0.45, CRIT = 8.0, HIT = 7.0 },
                },
            },
            ENHANCEMENT = {
                label = "Enhancement",
                weaponRole = "MELEE_DW",
                hitCap = 8,
                hitOverflowFactor = 0.35,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Enhancement Shaman — 180s ST + 45s AoE)
                    ST       = { WEAPON_DPS = 7.00, WEAPON_SPEED = 4.50, STR = 2.65, AGI = 1.45, AP = 1.00, SP = 2.25, INT = 1.00, HIT = 26.0, CRIT = 44.0, HASTE = 26.5 },
                    AOE      = { WEAPON_DPS = 7.20, WEAPON_SPEED = 4.50, STR = 2.40, AGI = 1.75, AP = 1.00, SP = 2.85, INT = 1.20, HIT = 24.0, CRIT = 56.0, HASTE = 42.0 },
                    LEVELING = { WEAPON_DPS = 6.50, WEAPON_SPEED = 4.00, STR = 1.95, AGI = 1.50, SP = 1.25, AP = 1.00, STA = 0.85, INT = 0.60, SPI = 0.40, MP5 = 0.45, HIT = 16.0, CRIT = 17.0 },
                },
            },
            RESTORATION = {
                label = "Restoration",
                weaponRole = "CASTER",
                hitCap = 0,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Aligned to WoW Forever healing scale (Chain Heal Haste + MP5 focus)
                    ST       = { HEAL = 1.00, SP = 0.05, HASTE = 5.5, CRIT = 5.5, MP5 = 0.95, INT = 0.45, SPI = 0.20 },
                    AOE      = { HEAL = 1.00, SP = 0.05, HASTE = 6.5, CRIT = 5.0, MP5 = 1.00, INT = 0.45, SPI = 0.20 },
                    LEVELING = { HEAL = 0.95, SP = 0.30, MP5 = 0.90, INT = 0.85, SPI = 0.60, STA = 0.45, CRIT = 7.0 },
                },
            },
        },
    },

    DRUID = {
        defaultSpec = "FERAL",
        tabToSpec = { [1] = "BALANCE", [2] = "FERAL", [3] = "RESTORATION", [4] = "FERAL_TANK" },
        specs = {
            BALANCE = {
                label = "Balance",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.110 (Balance Druid — 180s ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 11.8, CRIT = 10.4, HASTE = 8.6, INT = 0.15, SPI = 0.10, MP5 = 0.20 },
                    AOE      = { SP = 1.00, HIT = 10.0, CRIT = 9.0, HASTE = 7.5, INT = 0.30, SPI = 0.10, MP5 = 0.15 },
                    LEVELING = { SP = 1.00, INT = 0.85, SPI = 0.70, MP5 = 0.65, STA = 0.45, CRIT = 7.5, HIT = 7.0 },
                },
            },
            FERAL = {
                label = "Feral (Cat)",
                weaponRole = "FERAL_CAT", -- WoW Forever Feral scales with Main-Hand Weapon DPS + Feral AP
                hitCap = 8,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated from official wowsims/forever feral_ep.ts (CatEp, normalized to AP = 1.00)
                    ST       = { WEAPON_DPS = 8.85, AGI = 2.77, STR = 2.44, AP = 1.00, HIT = 23.5, CRIT = 30.3, HASTE = 8.5, INT = 0.21, MP5 = 0.29, STA = 0.15 },
                    AOE      = { WEAPON_DPS = 8.85, AGI = 2.70, STR = 2.40, AP = 1.00, HIT = 22.0, CRIT = 31.0, HASTE = 8.5, INT = 0.25, MP5 = 0.30, STA = 0.15 },
                    LEVELING = { WEAPON_DPS = 7.50, STR = 2.25, AGI = 2.35, AP = 1.00, STA = 1.00, SPI = 0.45, INT = 0.35, HIT = 16.0, CRIT = 18.0 },
                },
            },
            FERAL_TANK = {
                label = "Feral (Bear)",
                weaponRole = "FERAL_BEAR", -- WoW Forever Bear scales with Main-Hand Weapon DPS + 4.6x Armor
                hitCap = 8,
                hitOverflowFactor = 0.0,
                defenseCap = 440,
                modes = {
                    -- Calibrated from official wowsims/forever feralbear/ep.ts (BearEp, scaled to STA = 2.80 baseline)
                    ST       = { STA = 2.80, ARMOR = 0.51, DEFENSE = 2.80, WEAPON_DPS = 7.35, STR = 1.16, AGI = 1.11, AP = 0.53, DODGE = 10.0, HIT = 18.5, CRIT = 12.2, HASTE = 3.8 },
                    AOE      = { STA = 2.80, ARMOR = 0.51, DEFENSE = 2.60, WEAPON_DPS = 7.35, STR = 1.25, AGI = 1.15, AP = 0.60, DODGE = 10.0, HIT = 17.0, CRIT = 13.5, HASTE = 4.2 },
                    LEVELING = { STA = 2.20, ARMOR = 0.35, WEAPON_DPS = 6.00, AGI = 1.90, STR = 1.65, AP = 0.70, DEFENSE = 1.70, DODGE = 11.0, HIT = 15.0, CRIT = 13.0 },
                },
            },
            RESTORATION = {
                label = "Restoration",
                weaponRole = "CASTER",
                hitCap = 0,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Aligned to WoW Forever healing scale (HoTs + Spirit/MP5 sustain)
                    ST       = { HEAL = 1.00, SP = 0.05, HASTE = 5.0, CRIT = 4.5, MP5 = 0.75, SPI = 0.55, INT = 0.40 },
                    AOE      = { HEAL = 1.00, SP = 0.05, HASTE = 5.5, CRIT = 4.5, MP5 = 0.80, SPI = 0.60, INT = 0.40 },
                    LEVELING = { HEAL = 0.95, SPI = 0.90, MP5 = 0.85, INT = 0.80, SP = 0.30, STA = 0.45, CRIT = 6.5 },
                },
            },
        },
    },
}

-- =============================================================================
-- BUILT-IN ADDITIONAL BUILD PRESETS (Applied via Stat Weights -> Presets)
-- Kept separate from Blizzard talent specs so Readiness curves stay accurate.
-- =============================================================================
GSF.BUILD_PRESETS = {
    WARRIOR = {
        {
            key = "FURY_PROT", label = "Fury-Prot (DW Tank)",
            desc = "High-threat dual-wield tank build balancing AP/Crit/Hit with Stamina & Defense.",
            weights = {
                AP = 1.00, STR = 2.00, AGI = 1.65, CRIT = 26.0, HIT = 22.0, HASTE = 16.0,
                STA = 1.45, ARMOR = 0.05, DEFENSE = 1.10, DODGE = 10.0, PARRY = 10.0,
                WEAPON_DPS = 7.50, WEAPON_SPEED = 3.00,
            },
        },
        {
            key = "GLASS_2H", label = "2H Glass Cannon",
            desc = "All-in 2H Crit, Strength, and Weapon DPS with minimal defensive weight.",
            weights = {
                AP = 1.00, STR = 2.05, AGI = 1.85, CRIT = 36.0, HIT = 24.0, HASTE = 14.0,
                WEAPON_DPS = 9.50, WEAPON_SPEED = 6.50, STA = 0.05,
            },
        },
        {
            key = "FURY_2H", label = "2H Fury (Slam / WW)",
            desc = "WoW Forever 2-Handed Fury build calibrated via WoWSims (high Crit, Hit, Haste & slow 2H DPS).",
            weights = {
                AP = 1.00, STR = 2.00, AGI = 1.95, HIT = 24.0, CRIT = 35.5, HASTE = 16.2,
                WEAPON_DPS = 8.50, WEAPON_SPEED = 5.50, STA = 0.08,
            },
        },
    },
    PALADIN = {
        {
            key = "SHOCKADIN", label = "Shockadin (Holy Shock)",
            desc = "WoW Forever Holy Shock hybrid build prioritizing Spellpower, Crit, Haste, Strength & Int.",
            weights = {
                SP = 1.00, CRIT = 20.3, HIT = 12.0, HASTE = 8.9,
                STR = 1.15, AP = 0.40, INT = 0.83, HEAL = 0.20, MP5 = 0.40, STA = 0.20,
            },
        },
        {
            key = "PROT_AOE_FARM", label = "AoE Prot Farm", targetMode = "AOE",
            desc = "Consecration & Shield Spike farming build: Spellpower, Block Value, Armor, and Int.",
            weights = {
                SP = 1.80, STA = 1.80, INT = 1.20, ARMOR = 0.09,
                BLOCK_VALUE = 1.25, BLOCK_CHANCE = 14.0, DEFENSE = 1.45, MP5 = 0.90, WEAPON_DPS = 3.00,
            },
        },
    },
    SHAMAN = {
        {
            key = "SHAMAN_TANK", label = "Shaman Tank",
            desc = "1H + Shield mitigation and Rockbiter/Shock threat build.",
            weights = {
                STA = 2.00, ARMOR = 0.09, DEFENSE = 1.65, DODGE = 14.0, PARRY = 14.0,
                BLOCK_CHANCE = 12.0, BLOCK_VALUE = 0.95, STR = 1.30, AGI = 1.40,
                SP = 0.85, HIT = 15.0, INT = 0.55, WEAPON_DPS = 4.50,
            },
        },
        {
            key = "SPELLHANCE", label = "Spellhance",
            desc = "Hybrid Spellpower + Melee Crit/Hit Enhancement build.",
            weights = {
                SP = 1.45, AP = 0.85, STR = 1.70, AGI = 1.35, CRIT = 22.0,
                HIT = 18.0, HASTE = 14.0, INT = 0.75, MP5 = 0.55, WEAPON_DPS = 6.50, WEAPON_SPEED = 3.50,
            },
        },
    },
    PRIEST = {
        {
            key = "SMITE_DPS", label = "Smite DPS",
            desc = "Holy Spellpower & Spell Crit DPS build.",
            weights = {
                SP = 1.00, CRIT = 15.5, HIT = 14.5, HASTE = 7.0,
                INT = 0.45, SPI = 0.35, MP5 = 0.45, STA = 0.08,
            },
        },
    },
    MAGE = {
        {
            key = "AOE_LEVELING", label = "AoE Leveling (Blizzard)", targetMode = "LEVELING",
            desc = "Frost Blizzard AoE leveling: max Intellect & Stamina for huge pulls, plus Spirit, Armor & Wand sustain.",
            weights = {
                INT = 1.55, STA = 1.25, SPI = 0.85, SP = 0.35,
                MP5 = 0.65, ARMOR = 0.05, RANGED_DPS = 0.40,
            },
        },
        {
            key = "AOE_BLIZZARD", label = "AoE Blizzard Farm", targetMode = "AOE",
            desc = "Max mana pool & survivability (Int/Stam/Spirit/Armor) for large AoE pulls.",
            weights = {
                INT = 1.55, STA = 1.35, SPI = 0.80, SP = 0.30, ARMOR = 0.06, MP5 = 0.65,
            },
        },
        {
            key = "POM_PYRO", label = "PoM Pyro Burst", targetMode = "PVP",
            desc = "Maximum Spell Crit & Spellpower glass-cannon burst build.",
            weights = {
                SP = 1.00, CRIT = 22.0, HIT = 8.0, INT = 0.45, STA = 0.55, HASTE = 4.0,
            },
        },
        {
            key = "FROSTFIRE_BOLT", label = "Frostfire Bolt",
            desc = "WoW Forever Frostfire Bolt hybrid build calibrated via WoWSims (SP, Crit, Hit & Haste).",
            weights = {
                SP = 1.00, HIT = 12.0, CRIT = 12.4, HASTE = 4.3,
                INT = 0.35, SPI = 0.25, MP5 = 0.15,
            },
        },
    },
    WARLOCK = {
        {
            key = "DRAIN_TANK", label = "Drain Tank (SL)",
            desc = "High-Stamina Soul Link / Drain Life sustain build.",
            weights = {
                SP = 1.00, STA = 1.20, INT = 0.50, SPI = 0.45,
                HIT = 9.0, CRIT = 6.5, MP5 = 0.40, ARMOR = 0.03,
            },
        },
        {
            key = "SM_RUIN", label = "SM / Ruin",
            desc = "WoW Forever Shadow Mastery / Ruin raid build calibrated via WoWSims (SP, Crit, Hit & Haste).",
            weights = {
                SP = 1.00, HIT = 10.5, CRIT = 11.6, HASTE = 6.4,
                INT = 0.20, SPI = 0.33, MP5 = 0.24, STA = 0.15,
            },
        },
    },
    HUNTER = {
        {
            key = "MELEE_SURV", label = "Melee Survival",
            desc = "2H Raptor Strike / Mongoose Bite melee Hunter build.",
            weights = {
                AP = 1.00, AGI = 2.65, STR = 1.10, CRIT = 28.0, HIT = 22.0,
                STA = 0.85, INT = 0.35, WEAPON_DPS = 9.00, WEAPON_SPEED = 5.00,
            },
        },
        {
            key = "SURV_WEAVE", label = "Survival Weave (Hybrid)",
            desc = "WoW Forever melee-ranged weave Survival build (Raptor Strike + Multi/Auto Shot).",
            weights = {
                RANGED_DPS = 11.0, RANGED_SPEED = 8.0, WEAPON_DPS = 6.5,
                AGI = 2.45, AP = 1.00, RAP = 1.00, STR = 0.50, SP = 0.30,
                HIT = 22.0, CRIT = 25.5, HASTE = 12.5, INT = 1.00, STA = 0.10,
            },
        },
    },
    ROGUE = {
        {
            key = "HEMO_BURST", label = "Hemo / Burst PvP", targetMode = "PVP",
            desc = "Slow Main-Hand Hemorrhage & burst PvP build with high Stamina and Crit.",
            weights = {
                AP = 1.00, AGI = 2.15, STR = 1.05, CRIT = 28.0, HIT = 16.0,
                STA = 1.45, WEAPON_DPS = 8.00, WEAPON_SPEED = 6.00,
            },
        },
    },
    DRUID = {
        {
            key = "HOTW_HYBRID", label = "HotW Hybrid",
            desc = "Heart of the Wild Bear + Healer hybrid balancing Int, Stam, Healing, and Armor.",
            weights = {
                INT = 1.20, STA = 1.15, HEAL = 0.90, SP = 0.65,
                SPI = 0.70, MP5 = 1.10, ARMOR = 0.05, CRIT = 7.5,
            },
        },
    },
}

function GSF.ApplyBuildPreset(presetKey)
    local list = GSF.BUILD_PRESETS and GSF.BUILD_PRESETS[GSF.GetPlayerClass()]
    if not list then return false end
    local found = nil
    for _, p in ipairs(list) do
        if p.key == presetKey then found = p break end
    end
    if not found or not found.weights then return false end

    -- Auto-switch mode if this preset is tied to a specific mode (e.g. PvP or AoE)
    local mode = found.targetMode or GSF.GetActiveMode()
    if found.targetMode and GSF.GetActiveMode() ~= found.targetMode then
        GearSimForeverCharDB.mode = found.targetMode
    end

    -- Override weights for that mode (zeroing out unmentioned base stats)
    local cur = GSF.GetWeights(GSF.GetPlayerClass(), GSF.GetActiveSpec(), mode)
    local updates = {}
    for stat in pairs(cur) do
        updates[stat] = 0
    end
    for stat, w in pairs(found.weights) do
        updates[stat] = w
    end
    GSF.SetCustomWeightsBatch(updates, nil, nil, nil, mode)
    local modeName = (mode == "ST" and "Single Target") or (mode == "AOE" and "AoE") or (mode == "PVP" and "PvP / Twink") or "Leveling"
    GSF.Print(string.format("Applied preset %s to %s mode (Reset to Defaults anytime).",
        GSF.ColorText(found.label, GSF.COLORS.ACCENT_HEX), GSF.ColorText(modeName, GSF.COLORS.WHITE_HEX)))
    return true
end

-- Helper to fetch active spec config & effective weights (merging user custom overrides)
function GSF.GetSpecConfig(classFile, specKey)
    classFile = classFile or GSF.GetPlayerClass()
    specKey = specKey or GSF.GetActiveSpec()
    local classData = GSF.Profiles[classFile]
    if not classData then return nil end
    return classData.specs[specKey] or classData.specs[classData.defaultSpec]
end

function GSF.GetProfileKey(classFile, specKey, mode)
    classFile = classFile or GSF.GetPlayerClass()
    specKey = specKey or GSF.GetActiveSpec()
    mode = mode or GSF.GetActiveMode()
    return classFile .. ":" .. specKey .. ":" .. mode
end

-- Build scale-aware PvP / Twink weights from a spec's ST profile (cached once per spec)
local function BuildPvPWeights(specCfg)
    local st = (specCfg and specCfg.modes and specCfg.modes.ST) or {}
    local out = {}
    for k, v in pairs(st) do out[k] = v end

    local role = (specCfg and specCfg.weaponRole) or "CASTER"
    local isCaster = (role == "CASTER")
    local isHealer = (st.HEAL or 0) > (st.SP or 0) * 1.15 and (st.HEAL or 0) > 0.3
    local isTank = (role == "TANK_1H_SHIELD" or role == "FERAL_BEAR")

    -- Stamina is king in PvP & Twink brackets (scale-matched to caster SP=1.0 vs physical AP=1.0)
    if isTank then
        out.STA = math.max(out.STA or 0, 2.4)
        out.ARMOR = math.max(out.ARMOR or 0, 0.08)
    elseif isHealer then
        out.STA = math.max(out.STA or 0, 1.10)
        out.INT = math.max(out.INT or 0, 0.85)
        out.ARMOR = math.max(out.ARMOR or 0, 0.03)
    elseif isCaster then
        out.STA = math.max(out.STA or 0, 0.95)
        out.INT = math.max(out.INT or 0, 0.55)
        if out.CRIT then out.CRIT = out.CRIT * 1.20 end
        if out.SPI then out.SPI = out.SPI * 0.70 end
        if out.MP5 then out.MP5 = out.MP5 * 0.70 end
        out.ARMOR = math.max(out.ARMOR or 0, 0.02)
    else
        -- Physical DPS (Hunter / Warrior / Rogue / Feral Cat / Ret / Enh)
        out.STA = math.max(out.STA or 0, 1.85)
        if out.CRIT then out.CRIT = out.CRIT * 1.15 end
        if out.WEAPON_SPEED then out.WEAPON_SPEED = out.WEAPON_SPEED * 1.25 end
        if out.RANGED_SPEED then out.RANGED_SPEED = out.RANGED_SPEED * 1.25 end
        out.ARMOR = math.max(out.ARMOR or 0, 0.05)
    end

    return out
end

function GSF.GetWeights(classFile, specKey, mode, overrideWeights, ignoreCharDB)
    classFile = classFile or GSF.GetPlayerClass()
    specKey = specKey or GSF.GetActiveSpec()
    mode = mode or GSF.GetActiveMode()

    local specCfg = GSF.GetSpecConfig(classFile, specKey)
    if not specCfg then return {} end
    if mode == "PVP" and not specCfg.modes.PVP then
        specCfg.modes.PVP = BuildPvPWeights(specCfg)
    end
    local base = specCfg.modes[mode] or specCfg.modes.ST or {}

    local overrides = overrideWeights
    if not overrides and not ignoreCharDB then
        local key = GSF.GetProfileKey(classFile, specKey, mode)
        overrides = GearSimForeverCharDB and GearSimForeverCharDB.customWeights and GearSimForeverCharDB.customWeights[key]
    end
    if not overrides then
        return base
    end

    local merged = {}
    for stat, w in pairs(base) do merged[stat] = w end
    for stat, w in pairs(overrides) do merged[stat] = w end
    return merged
end

function GSF.SetCustomWeight(stat, value, classFile, specKey, mode)
    local key = GSF.GetProfileKey(classFile, specKey, mode)
    GearSimForeverCharDB.customWeights = GearSimForeverCharDB.customWeights or {}
    GearSimForeverCharDB.customWeights[key] = GearSimForeverCharDB.customWeights[key] or {}
    GearSimForeverCharDB.customWeights[key][stat] = value
    GSF.FireCallback("PROFILE_CHANGED")
end

-- Batch update multiple weights with a single PROFILE_CHANGED event (prevents event storms!)
function GSF.SetCustomWeightsBatch(updates, clearKeys, classFile, specKey, mode)
    local key = GSF.GetProfileKey(classFile, specKey, mode)
    GearSimForeverCharDB.customWeights = GearSimForeverCharDB.customWeights or {}
    GearSimForeverCharDB.customWeights[key] = GearSimForeverCharDB.customWeights[key] or {}
    if clearKeys then
        for _, stat in ipairs(clearKeys) do
            GearSimForeverCharDB.customWeights[key][stat] = nil
        end
    end
    if updates then
        for stat, value in pairs(updates) do
            GearSimForeverCharDB.customWeights[key][stat] = value
        end
    end
    GSF.FireCallback("PROFILE_CHANGED")
end

function GSF.ResetCustomWeights(classFile, specKey, mode)
    local key = GSF.GetProfileKey(classFile, specKey, mode)
    if GearSimForeverCharDB and GearSimForeverCharDB.customWeights then
        GearSimForeverCharDB.customWeights[key] = nil
        -- Also clean up any legacy underscore key from earlier preset tests
        local legacyKey = (classFile or GSF.GetPlayerClass()) .. "_" .. (specKey or GSF.GetActiveSpec()) .. "_" .. (mode or GSF.GetActiveMode())
        GearSimForeverCharDB.customWeights[legacyKey] = nil
    end
    GSF.FireCallback("PROFILE_CHANGED")
end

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
                    -- Calibrated via wowsimcli v1.0.45 (Shadow Priest)
                    ST = {
                        SP = 1.00, HIT = 14.0, CRIT = 13.9, HASTE = 2.0,
                        INT = 0.26, SPI = 0.16, MP5 = 0.20, STA = 0.05,
                    },
                    AOE = {
                        SP = 1.00, HIT = 12.0, CRIT = 13.6, HASTE = 2.0,
                        INT = 0.29, SPI = 0.18, MP5 = 0.25, STA = 0.05,
                    },
                    LEVELING = {
                        SP = 1.00, SPI = 0.85, INT = 0.65, STA = 0.45,
                        MP5 = 0.70, HIT = 7.0, CRIT = 6.0, HASTE = 5.5,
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
                    ST = {
                        HEAL = 1.00, SP = 0.05, MP5 = 1.60, SPI = 0.85,
                        INT = 0.70, CRIT = 8.0, HASTE = 9.0, STA = 0.10,
                    },
                    AOE = {
                        HEAL = 1.00, SP = 0.05, MP5 = 1.75, SPI = 0.90,
                        INT = 0.75, CRIT = 7.5, HASTE = 10.0, STA = 0.10,
                    },
                    LEVELING = {
                        HEAL = 0.95, SP = 0.25, SPI = 0.90, INT = 0.75,
                        STA = 0.45, MP5 = 0.85, CRIT = 6.0, RANGED_DPS = 0.80,
                    },
                },
            },
            DISCIPLINE = {
                label = "Discipline",
                weaponRole = "CASTER",
                hitCap = 0,
                hitOverflowFactor = 0.0,
                modes = {
                    ST = {
                        HEAL = 1.00, SP = 0.15, INT = 0.85, MP5 = 1.45,
                        SPI = 0.75, CRIT = 9.5, HASTE = 9.5, STA = 0.10,
                    },
                    AOE = {
                        HEAL = 1.00, SP = 0.15, INT = 0.90, MP5 = 1.60,
                        SPI = 0.80, CRIT = 9.0, HASTE = 10.5, STA = 0.10,
                    },
                    LEVELING = {
                        HEAL = 0.95, SP = 0.25, SPI = 0.90, INT = 0.75,
                        STA = 0.50, MP5 = 0.85, CRIT = 6.5, RANGED_DPS = 0.80,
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
                    -- Calibrated via wowsimcli v1.0.45 (Marksmanship Hunter)
                    ST = {
                        RANGED_DPS = 14.0, RANGED_SPEED = 11.0,
                        AGI = 3.20, AP = 1.00, RAP = 1.00,
                        HIT = 28.0, CRIT = 42.5, HASTE = 24.0,
                        INT = 1.50, MP5 = 0.30, STA = 0.05,
                    },
                    AOE = {
                        RANGED_DPS = 14.5, RANGED_SPEED = 12.5,
                        AGI = 3.15, AP = 1.00, RAP = 1.00,
                        HIT = 24.0, CRIT = 39.4, HASTE = 14.5,
                        INT = 2.60, MP5 = 0.40, STA = 0.05,
                    },
                    LEVELING = {
                        RANGED_DPS = 13.0, RANGED_SPEED = 7.5,
                        AGI = 2.35, AP = 1.00, RAP = 1.00,
                        STA = 0.60, INT = 0.50, SPI = 0.30,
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
                    -- Calibrated via wowsimcli v1.0.45 (Beast Mastery Hunter)
                    ST = {
                        RANGED_DPS = 12.5, RANGED_SPEED = 6.5,
                        AGI = 2.65, AP = 1.00, RAP = 1.00,
                        HIT = 26.0, CRIT = 38.2, HASTE = 18.0,
                        INT = 1.22, STA = 0.10,
                    },
                    AOE = {
                        RANGED_DPS = 13.0, RANGED_SPEED = 7.5,
                        AGI = 3.10, AP = 1.00, RAP = 1.00,
                        HIT = 22.0, CRIT = 38.7, HASTE = 11.0,
                        INT = 3.70, STA = 0.10,
                    },
                    LEVELING = {
                        RANGED_DPS = 12.0, RANGED_SPEED = 5.0,
                        AGI = 2.25, AP = 1.00, RAP = 1.00,
                        STA = 0.65, INT = 0.50, SPI = 0.30,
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
                    -- Calibrated via wowsimcli v1.0.45 (Survival Melee Hunter)
                    ST = {
                        WEAPON_DPS = 11.0, WEAPON_SPEED = 5.5,
                        AGI = 2.35, STR = 1.03, AP = 1.00,
                        HIT = 25.0, CRIT = 47.0, HASTE = 20.8,
                        INT = 0.25, STA = 0.10,
                    },
                    AOE = {
                        WEAPON_DPS = 11.5, WEAPON_SPEED = 6.0,
                        AGI = 3.25, STR = 1.34, AP = 1.00, SP = 0.64,
                        HIT = 37.5, CRIT = 52.5, HASTE = 28.4,
                        INT = 0.30, STA = 0.10,
                    },
                    LEVELING = {
                        WEAPON_DPS = 10.5, WEAPON_SPEED = 4.5,
                        AGI = 2.35, STR = 1.15, AP = 1.00,
                        STA = 0.75, INT = 0.40, SPI = 0.25,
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
                    ST = {
                        WEAPON_DPS = 7.20, WEAPON_SPEED = 3.00,
                        STR = 2.15, AP = 1.00, AGI = 1.45,
                        HIT = 30.0, CRIT = 25.0, HASTE = 17.0,
                        STA = 0.08, ARMOR = 0.005,
                    },
                    AOE = {
                        WEAPON_DPS = 7.80, WEAPON_SPEED = 4.20,
                        STR = 2.15, AP = 1.00, AGI = 1.50,
                        HIT = 25.0, CRIT = 27.0, HASTE = 15.0,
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
                    ST = {
                        WEAPON_DPS = 8.00, WEAPON_SPEED = 6.50,
                        STR = 2.15, AP = 1.00, AGI = 1.40,
                        HIT = 29.0, CRIT = 26.0, HASTE = 15.0,
                        STA = 0.08,
                    },
                    AOE = {
                        WEAPON_DPS = 8.50, WEAPON_SPEED = 8.00,
                        STR = 2.15, AP = 1.00, AGI = 1.45,
                        HIT = 24.0, CRIT = 28.0, HASTE = 13.0,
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
                    ST = {
                        STA = 2.40, DEFENSE = 2.60, ARMOR = 0.12,
                        DODGE = 18.0, PARRY = 19.0, BLOCK_CHANCE = 14.0, BLOCK_VALUE = 1.15,
                        STR = 1.40, AGI = 1.50, AP = 0.55,
                        HIT = 22.0, CRIT = 14.0, WEAPON_DPS = 4.00,
                    },
                    AOE = {
                        STA = 2.50, DEFENSE = 2.40, ARMOR = 0.14,
                        DODGE = 17.0, PARRY = 18.0, BLOCK_CHANCE = 15.0, BLOCK_VALUE = 1.50,
                        STR = 1.50, AGI = 1.40, AP = 0.65,
                        HIT = 18.0, CRIT = 15.0, WEAPON_DPS = 4.00,
                    },
                    LEVELING = {
                        STA = 1.80, STR = 1.80, ARMOR = 0.10,
                        AGI = 1.30, DEFENSE = 1.40, DODGE = 12.0, BLOCK_CHANCE = 10.0,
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
                    -- Calibrated via wowsimcli v1.0.45 (Assassination Rogue)
                    ST = {
                        WEAPON_DPS = 7.00, WEAPON_SPEED = 2.00,
                        AGI = 1.65, STR = 1.15, AP = 1.00,
                        HIT = 26.0, CRIT = 18.5, HASTE = 10.9,
                        STA = 0.06,
                    },
                    AOE = {
                        WEAPON_DPS = 7.20, WEAPON_SPEED = 2.00,
                        AGI = 1.65, STR = 1.00, AP = 1.00,
                        HIT = 24.0, CRIT = 20.6, HASTE = 10.5,
                        STA = 0.06,
                    },
                    LEVELING = {
                        WEAPON_DPS = 6.50, WEAPON_SPEED = 1.50,
                        AGI = 2.15, STR = 1.00, AP = 1.00,
                        STA = 0.90, HIT = 18.0, CRIT = 18.0,
                    },
                },
            },
            SUBTLETY = {
                label = "Subtlety",
                weaponRole = "MELEE_SLOW_MH",
                hitCap = 8,
                hitOverflowFactor = 0.35,
                modes = {
                    -- Calibrated via wowsimcli v1.0.45 (Subtlety Rogue)
                    ST = {
                        WEAPON_DPS = 7.60, WEAPON_SPEED = 5.50,
                        AGI = 1.96, STR = 1.01, AP = 1.00,
                        HIT = 25.0, CRIT = 22.5, HASTE = 12.1,
                        STA = 0.06,
                    },
                    AOE = {
                        WEAPON_DPS = 7.80, WEAPON_SPEED = 5.50,
                        AGI = 1.75, STR = 1.20, AP = 1.00,
                        HIT = 23.0, CRIT = 20.2, HASTE = 8.9,
                        STA = 0.06,
                    },
                    LEVELING = {
                        WEAPON_DPS = 7.00, WEAPON_SPEED = 4.50,
                        AGI = 2.25, STR = 1.05, AP = 1.00,
                        STA = 0.90, HIT = 17.0, CRIT = 18.0,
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
                    -- Calibrated via wowsimcli v1.0.45 (Arcane Mage)
                    ST       = { SP = 1.00, HIT = 12.0, CRIT = 7.5, HASTE = 2.0, INT = 0.95, SPI = 0.65, MP5 = 0.90 },
                    AOE      = { SP = 1.00, HIT = 16.0, CRIT = 9.8, HASTE = 1.5, INT = 1.10, SPI = 0.75, MP5 = 1.00 },
                    LEVELING = { SP = 1.00, INT = 0.85, SPI = 0.65, STA = 0.45, CRIT = 7.0, HIT = 7.0, MP5 = 0.60, RANGED_DPS = 0.60 },
                },
            },
            FIRE = {
                label = "Fire",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.45 (Fire Mage)
                    ST       = { SP = 1.00, HIT = 11.5, CRIT = 8.5, HASTE = 2.0, INT = 0.75, SPI = 0.55, MP5 = 0.85 },
                    AOE      = { SP = 1.00, HIT = 12.6, CRIT = 9.8, HASTE = 1.5, INT = 0.80, SPI = 0.65, MP5 = 0.95 },
                    LEVELING = { SP = 1.00, INT = 0.80, SPI = 0.60, STA = 0.45, CRIT = 8.5, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            FROST = {
                label = "Frost",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.45 (Frost Mage)
                    ST       = { SP = 1.00, HIT = 12.4, CRIT = 7.5, HASTE = 2.0, INT = 0.80, SPI = 0.55, MP5 = 0.90 },
                    AOE      = { SP = 1.00, HIT = 16.5, CRIT = 14.0, HASTE = 2.0, INT = 1.35, SPI = 0.90, MP5 = 1.40, STA = 0.15 },
                    LEVELING = { SP = 1.00, INT = 0.85, SPI = 0.65, STA = 0.50, CRIT = 7.5, HIT = 6.5, RANGED_DPS = 0.60 },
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
                    -- Calibrated via wowsimcli v1.0.45 (Affliction Warlock)
                    ST       = { SP = 1.00, HIT = 11.0, CRIT = 8.6, HASTE = 2.0, INT = 0.26, SPI = 0.13, MP5 = 0.34, STA = 0.15 },
                    AOE      = { SP = 1.00, HIT = 10.5, CRIT = 7.0, HASTE = 2.0, INT = 0.24, SPI = 0.10, MP5 = 0.37, STA = 0.15 },
                    LEVELING = { SP = 1.00, STA = 0.70, INT = 0.65, SPI = 0.55, CRIT = 6.5, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            DEMONOLOGY = {
                label = "Demonology",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.45 (Demonology Warlock)
                    ST       = { SP = 1.00, HIT = 11.5, CRIT = 7.5, HASTE = 5.9, INT = 0.29, SPI = 0.10, MP5 = 0.31, STA = 0.25 },
                    AOE      = { SP = 1.00, HIT = 17.9, CRIT = 13.7, HASTE = 2.4, INT = 0.25, SPI = 0.35, MP5 = 0.55, STA = 0.25 },
                    LEVELING = { SP = 1.00, STA = 0.80, INT = 0.65, SPI = 0.50, CRIT = 7.0, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            DESTRUCTION = {
                label = "Destruction",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.45 (Destruction Warlock)
                    ST       = { SP = 1.00, HIT = 11.5, CRIT = 7.2, HASTE = 4.0, INT = 0.20, SPI = 0.19, MP5 = 0.26, STA = 0.10 },
                    AOE      = { SP = 1.00, HIT = 19.6, CRIT = 18.9, HASTE = 6.1, INT = 0.38, SPI = 0.25, MP5 = 1.10, STA = 0.10 },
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
                    ST       = { WEAPON_DPS = 7.80, WEAPON_SPEED = 6.00, STR = 2.15, AP = 1.00, AGI = 1.25, SP = 0.45, HIT = 28.0, CRIT = 24.0, HASTE = 16.0 },
                    AOE      = { WEAPON_DPS = 7.50, WEAPON_SPEED = 6.50, STR = 2.10, AP = 1.00, SP = 0.65, HIT = 24.0, CRIT = 25.0, HASTE = 15.0 },
                    LEVELING = { WEAPON_DPS = 7.20, WEAPON_SPEED = 4.50, STR = 2.10, STA = 1.05, INT = 0.45, AP = 1.00, HIT = 16.0, CRIT = 17.0 },
                },
            },
            HOLY = {
                label = "Holy",
                weaponRole = "CASTER",
                hitCap = 0,
                hitOverflowFactor = 0.0,
                modes = {
                    ST       = { HEAL = 1.00, SP = 0.05, INT = 0.95, CRIT = 11.5, MP5 = 1.50, HASTE = 9.0, SPI = 0.35 },
                    AOE      = { HEAL = 1.00, SP = 0.05, INT = 1.00, CRIT = 11.0, MP5 = 1.60, HASTE = 10.0, SPI = 0.35 },
                    LEVELING = { HEAL = 0.95, SP = 0.25, INT = 0.90, STA = 0.55, CRIT = 8.0, MP5 = 0.90 },
                },
            },
            PROTECTION = {
                label = "Protection",
                weaponRole = "TANK_1H_SHIELD",
                hitCap = 8,
                hitOverflowFactor = 0.0,
                defenseCap = 440,
                modes = {
                    -- Threat weights calibrated via wowsimcli v1.0.45 + Classic tank mitigation
                    ST       = { STA = 2.40, DEFENSE = 2.50, ARMOR = 0.12, DODGE = 17.0, PARRY = 18.0, BLOCK_CHANCE = 15.0, BLOCK_VALUE = 1.25, SP = 2.15, STR = 2.00, AGI = 1.30, HIT = 18.0, CRIT = 18.0, HASTE = 12.0 },
                    AOE      = { STA = 2.40, DEFENSE = 2.30, ARMOR = 0.14, BLOCK_CHANCE = 16.0, BLOCK_VALUE = 1.55, SP = 3.40, STR = 2.30, AGI = 1.80, INT = 0.40, HIT = 26.0, CRIT = 24.0, HASTE = 14.0 },
                    LEVELING = { STA = 1.80, STR = 1.50, SP = 0.90, ARMOR = 0.10, INT = 0.50, BLOCK_CHANCE = 10.0, WEAPON_DPS = 4.50 },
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
                    -- Calibrated via wowsimcli v1.0.45 (Elemental Shaman)
                    ST       = { SP = 1.00, HIT = 16.2, CRIT = 10.3, HASTE = 8.1, INT = 0.19, MP5 = 0.35 },
                    AOE      = { SP = 1.00, HIT = 18.9, CRIT = 12.4, HASTE = 4.6, INT = 1.17, SPI = 0.42, MP5 = 1.40 },
                    LEVELING = { SP = 1.00, INT = 0.85, STA = 0.55, SPI = 0.50, CRIT = 8.0, HIT = 7.0, MP5 = 0.65 },
                },
            },
            ENHANCEMENT = {
                label = "Enhancement",
                weaponRole = "MELEE_DW",
                hitCap = 8,
                hitOverflowFactor = 0.35,
                modes = {
                    -- Calibrated via wowsimcli v1.0.45 (Enhancement Shaman)
                    ST       = { WEAPON_DPS = 7.00, WEAPON_SPEED = 4.50, STR = 1.83, AGI = 1.35, AP = 1.00, SP = 1.70, HIT = 28.0, CRIT = 37.1, HASTE = 29.4 },
                    AOE      = { WEAPON_DPS = 7.20, WEAPON_SPEED = 4.50, STR = 2.53, AGI = 2.18, AP = 1.00, SP = 3.88, HIT = 24.0, CRIT = 63.4, HASTE = 39.5 },
                    LEVELING = { WEAPON_DPS = 6.50, WEAPON_SPEED = 4.00, STR = 1.95, AGI = 1.50, STA = 1.00, INT = 0.55, AP = 1.00, HIT = 16.0, CRIT = 17.0 },
                },
            },
            RESTORATION = {
                label = "Restoration",
                weaponRole = "CASTER",
                hitCap = 0,
                hitOverflowFactor = 0.0,
                modes = {
                    ST       = { HEAL = 1.00, SP = 0.05, MP5 = 1.75, INT = 0.80, CRIT = 9.0, HASTE = 10.5, SPI = 0.40 },
                    AOE      = { HEAL = 1.00, SP = 0.05, MP5 = 1.85, INT = 0.85, CRIT = 8.5, HASTE = 11.5, SPI = 0.40 },
                    LEVELING = { HEAL = 0.95, SP = 0.25, INT = 0.85, STA = 0.55, MP5 = 0.90, CRIT = 7.0 },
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
                    -- Calibrated via wowsimcli v1.0.45 (Balance Druid)
                    ST       = { SP = 1.00, HIT = 10.5, CRIT = 9.25, HASTE = 9.06, INT = 0.15, SPI = 0.10, MP5 = 0.25 },
                    AOE      = { SP = 1.00, HIT = 9.2, CRIT = 10.4, HASTE = 7.4, INT = 0.20, SPI = 0.12, MP5 = 0.20 },
                    LEVELING = { SP = 1.00, INT = 0.85, SPI = 0.65, STA = 0.55, CRIT = 7.5, HIT = 7.0 },
                },
            },
            FERAL = {
                label = "Feral (Cat)",
                weaponRole = "FERAL_CAT", -- Physical DPS; ignores melee white swing DPS, uses stats/Feral AP
                hitCap = 8,
                hitOverflowFactor = 0.0,
                modes = {
                    ST       = { STR = 2.20, AGI = 2.15, AP = 1.00, HIT = 28.0, CRIT = 24.0, HASTE = 16.0, STA = 0.25 },
                    AOE      = { STR = 2.20, AGI = 2.15, AP = 1.00, HIT = 24.0, CRIT = 25.0, HASTE = 15.0, STA = 0.25 },
                    LEVELING = { STR = 2.15, AGI = 2.00, STA = 1.15, AP = 1.00, SPI = 0.40, HIT = 16.0, CRIT = 18.0 },
                },
            },
            FERAL_TANK = {
                label = "Feral (Bear)",
                weaponRole = "FERAL_BEAR", -- Physical Tank; Armor, Stam, Agi, Defense, Hit; ignores white swing DPS
                hitCap = 8,
                hitOverflowFactor = 0.0,
                defenseCap = 440,
                modes = {
                    ST       = { STA = 2.80, ARMOR = 0.35, AGI = 2.30, DODGE = 20.0, DEFENSE = 2.20, STR = 1.40, AP = 0.70, HIT = 22.0, CRIT = 15.0 },
                    AOE      = { STA = 2.80, ARMOR = 0.38, AGI = 2.25, DODGE = 19.0, DEFENSE = 2.10, STR = 1.50, AP = 0.80, HIT = 18.0, CRIT = 16.0 },
                    LEVELING = { STA = 2.20, ARMOR = 0.25, AGI = 2.10, STR = 1.70, DODGE = 14.0, HIT = 15.0, CRIT = 14.0 },
                },
            },
            RESTORATION = {
                label = "Restoration",
                weaponRole = "CASTER",
                hitCap = 0,
                hitOverflowFactor = 0.0,
                modes = {
                    ST       = { HEAL = 1.00, SP = 0.05, SPI = 1.00, MP5 = 1.60, INT = 0.75, HASTE = 10.0, CRIT = 7.5 },
                    AOE      = { HEAL = 1.00, SP = 0.05, SPI = 1.05, MP5 = 1.70, INT = 0.80, HASTE = 11.0, CRIT = 7.5 },
                    LEVELING = { HEAL = 0.95, SP = 0.25, INT = 0.80, SPI = 0.80, STA = 0.55, MP5 = 0.80 },
                },
            },
        },
    },
}

-- =============================================================================
-- OPT-IN NICHE / RISKY / FUN BUILD PROFILES (niche = true; never auto-detected)
-- =============================================================================
local NICHE_SPECS = {
    WARRIOR = {
        FURY_PROT = {
            label = "Fury-Prot (DW Tank)",
            niche = true,
            weaponRole = "MELEE_DW",
            hitCap = 8,
            hitOverflowFactor = 0.05,
            modes = {
                ST = {
                    AP = 1.00, STR = 2.00, AGI = 1.65, CRIT = 26.0, HIT = 22.0, HASTE = 16.0,
                    STA = 1.45, ARMOR = 0.05, DEF = 1.10, DODGE = 10.0, PARRY = 10.0,
                    MH_DPS = 9.5, OH_DPS = 5.0,
                },
                AOE = {
                    AP = 1.00, STR = 2.00, AGI = 1.55, CRIT = 24.0, HIT = 18.0, HASTE = 15.0,
                    STA = 1.60, ARMOR = 0.06, DEF = 1.20, DODGE = 11.0, PARRY = 11.0,
                    MH_DPS = 10.0, OH_DPS = 5.0,
                },
                LEVELING = {
                    AP = 1.00, STR = 2.00, AGI = 1.50, STA = 1.55, ARMOR = 0.05,
                    CRIT = 18.0, HIT = 16.0, MH_DPS = 10.0, OH_DPS = 4.5,
                },
            },
        },
        GLASS_2H = {
            label = "2H Glass Cannon",
            niche = true,
            weaponRole = "MELEE_2H",
            hitCap = 8,
            hitOverflowFactor = 0.0,
            modes = {
                ST = {
                    AP = 1.00, STR = 2.05, AGI = 1.85, CRIT = 36.0, HIT = 24.0, HASTE = 14.0,
                    TWOHAND_DPS = 16.0, STA = 0.05,
                },
                AOE = {
                    AP = 1.00, STR = 2.05, AGI = 1.80, CRIT = 34.0, HIT = 20.0, HASTE = 14.0,
                    TWOHAND_DPS = 17.5, STA = 0.05,
                },
                LEVELING = {
                    AP = 1.00, STR = 2.00, AGI = 1.60, CRIT = 24.0, HIT = 18.0,
                    TWOHAND_DPS = 16.0, STA = 0.35,
                },
            },
        },
    },
    PALADIN = {
        SHOCKADIN = {
            label = "Shockadin (Spell)",
            niche = true,
            weaponRole = "CASTER",
            hitCap = 17,
            hitOverflowFactor = 0.0,
            modes = {
                ST = {
                    SP = 1.00, CRIT = 18.0, HIT = 11.0, HASTE = 8.0,
                    INT = 0.55, HEAL = 0.25, MP5 = 0.50, STA = 0.45,
                },
                AOE = {
                    SP = 1.00, CRIT = 15.0, HIT = 9.0, HASTE = 8.0,
                    INT = 0.65, HEAL = 0.20, MP5 = 0.60, STA = 0.55,
                },
                LEVELING = {
                    SP = 1.00, CRIT = 12.0, INT = 0.70, STA = 0.70, MP5 = 0.65, HEAL = 0.30,
                },
            },
        },
        PROT_AOE_FARM = {
            label = "AoE Prot Farm",
            niche = true,
            weaponRole = "TANK_1H_SHIELD",
            hitCap = 8,
            hitOverflowFactor = 0.0,
            modes = {
                ST = {
                    SP = 1.60, STA = 1.80, INT = 1.10, ARMOR = 0.08,
                    BLOCK_VAL = 0.90, BLOCK = 12.0, DEF = 1.40, DODGE = 8.0, MP5 = 0.80,
                },
                AOE = {
                    SP = 1.85, STA = 1.85, INT = 1.25, ARMOR = 0.09,
                    BLOCK_VAL = 1.05, BLOCK = 14.0, DEF = 1.50, MP5 = 1.00,
                },
                LEVELING = {
                    SP = 1.50, STA = 1.75, INT = 1.15, ARMOR = 0.08,
                    BLOCK_VAL = 0.85, BLOCK = 11.0, DEF = 1.20, MP5 = 0.85,
                },
            },
        },
    },
    SHAMAN = {
        SHAMAN_TANK = {
            label = "Shaman Tank",
            niche = true,
            weaponRole = "TANK_1H_SHIELD",
            hitCap = 8,
            hitOverflowFactor = 0.0,
            modes = {
                ST = {
                    STA = 2.00, ARMOR = 0.09, DEF = 1.65, DODGE = 14.0, PARRY = 14.0,
                    BLOCK = 12.0, BLOCK_VAL = 0.85, STR = 1.30, AGI = 1.40,
                    SP = 0.85, HIT = 15.0, INT = 0.55, MH_DPS = 6.5,
                },
                AOE = {
                    STA = 2.00, ARMOR = 0.09, DEF = 1.60, DODGE = 13.0, BLOCK = 12.0,
                    SP = 1.15, INT = 0.70, STR = 1.15, AGI = 1.30, MH_DPS = 6.0,
                },
                LEVELING = {
                    STA = 1.90, ARMOR = 0.08, STR = 1.40, AGI = 1.35, INT = 0.65,
                    DEF = 1.25, BLOCK = 10.0, SP = 0.75, MH_DPS = 7.0,
                },
            },
        },
        SPELLHANCE = {
            label = "Spellhance",
            niche = true,
            weaponRole = "MELEE_SLOW_MH",
            hitCap = 8,
            hitOverflowFactor = 0.05,
            modes = {
                ST = {
                    SP = 1.45, AP = 0.85, STR = 1.70, AGI = 1.35, CRIT = 22.0,
                    HIT = 18.0, HASTE = 14.0, INT = 0.75, MP5 = 0.55, MH_DPS = 7.5,
                },
                AOE = {
                    SP = 1.65, AP = 0.75, STR = 1.50, AGI = 1.20, CRIT = 20.0,
                    HIT = 15.0, INT = 0.85, MP5 = 0.65, MH_DPS = 7.0,
                },
                LEVELING = {
                    SP = 1.35, AP = 0.90, STR = 1.75, INT = 0.85, STA = 0.75,
                    CRIT = 16.0, HIT = 14.0, MH_DPS = 8.0,
                },
            },
        },
    },
    PRIEST = {
        SMITE_DPS = {
            label = "Smite DPS",
            niche = true,
            weaponRole = "CASTER",
            hitCap = 17,
            hitOverflowFactor = 0.0,
            modes = {
                ST = {
                    SP = 1.00, CRIT = 15.5, HIT = 14.5, HASTE = 7.0,
                    INT = 0.45, SPI = 0.35, MP5 = 0.45, STA = 0.08,
                },
                AOE = {
                    SP = 1.00, CRIT = 14.0, HIT = 12.0, HASTE = 7.5,
                    INT = 0.55, SPI = 0.40, MP5 = 0.55, STA = 0.15,
                },
                LEVELING = {
                    SP = 1.00, SPI = 0.85, INT = 0.70, STA = 0.45,
                    CRIT = 8.5, HIT = 7.0, MP5 = 0.70, RANGED_DPS = 0.80,
                },
            },
        },
    },
    MAGE = {
        AOE_BLIZZARD = {
            label = "AoE Blizzard Farm",
            niche = true,
            weaponRole = "CASTER",
            hitCap = 6,
            hitOverflowFactor = 0.0,
            modes = {
                ST = {
                    INT = 1.45, STA = 1.25, SPI = 0.75, SP = 0.35, ARMOR = 0.05, MP5 = 0.60,
                },
                AOE = {
                    INT = 1.60, STA = 1.35, SPI = 0.80, SP = 0.30, ARMOR = 0.06, MP5 = 0.65,
                },
                LEVELING = {
                    INT = 1.55, STA = 1.30, SPI = 0.85, SP = 0.30, ARMOR = 0.05, MP5 = 0.65,
                },
            },
        },
        POM_PYRO = {
            label = "PoM Pyro Burst",
            niche = true,
            weaponRole = "CASTER",
            hitCap = 3,
            hitOverflowFactor = 0.0,
            modes = {
                ST = {
                    SP = 1.00, CRIT = 22.0, HIT = 8.0, INT = 0.45, STA = 0.55, HASTE = 4.0,
                },
                AOE = {
                    SP = 1.00, CRIT = 20.0, HIT = 6.0, INT = 0.55, STA = 0.60,
                },
                LEVELING = {
                    SP = 1.00, CRIT = 16.0, INT = 0.65, STA = 0.65, SPI = 0.35,
                },
            },
        },
    },
    WARLOCK = {
        DRAIN_TANK = {
            label = "Drain Tank (SL)",
            niche = true,
            weaponRole = "CASTER",
            hitCap = 10,
            hitOverflowFactor = 0.0,
            modes = {
                ST = {
                    SP = 1.00, STA = 1.15, INT = 0.50, SPI = 0.45,
                    HIT = 9.0, CRIT = 6.5, MP5 = 0.40, ARMOR = 0.03,
                },
                AOE = {
                    SP = 1.00, STA = 1.25, INT = 0.55, SPI = 0.45, HIT = 7.5, CRIT = 6.0,
                },
                LEVELING = {
                    SP = 1.00, STA = 1.20, SPI = 0.65, INT = 0.55, HIT = 6.5, CRIT = 5.0,
                },
            },
        },
    },
    HUNTER = {
        MELEE_SURV = {
            label = "Melee Survival",
            niche = true,
            weaponRole = "MELEE_2H",
            hitCap = 8,
            hitOverflowFactor = 0.05,
            modes = {
                ST = {
                    AP = 1.00, AGI = 2.65, STR = 1.10, CRIT = 28.0, HIT = 22.0,
                    STA = 0.85, INT = 0.35, TWOHAND_DPS = 14.0,
                },
                AOE = {
                    AP = 1.00, AGI = 2.55, STR = 1.10, CRIT = 26.0, HIT = 18.0,
                    STA = 0.90, INT = 0.40, TWOHAND_DPS = 14.5,
                },
                LEVELING = {
                    AP = 1.00, AGI = 2.40, STR = 1.10, STA = 1.00, INT = 0.45,
                    CRIT = 20.0, HIT = 16.0, TWOHAND_DPS = 13.5,
                },
            },
        },
    },
    ROGUE = {
        HEMO_BURST = {
            label = "Hemo / Burst PvP",
            niche = true,
            weaponRole = "MELEE_SLOW_MH",
            hitCap = 5,
            hitOverflowFactor = 0.05,
            modes = {
                ST = {
                    AP = 1.00, AGI = 2.15, STR = 1.05, CRIT = 28.0, HIT = 16.0,
                    STA = 1.45, MH_DPS = 12.0, OH_DPS = 4.0,
                },
                AOE = {
                    AP = 1.00, AGI = 2.10, STR = 1.05, CRIT = 26.0, HIT = 14.0,
                    STA = 1.50, MH_DPS = 11.5, OH_DPS = 4.0,
                },
                LEVELING = {
                    AP = 1.00, AGI = 2.05, STR = 1.05, STA = 1.35,
                    CRIT = 22.0, HIT = 14.0, MH_DPS = 11.5, OH_DPS = 4.0,
                },
            },
        },
    },
    DRUID = {
        HOTW_HYBRID = {
            label = "HotW Hybrid",
            niche = true,
            weaponRole = "CASTER",
            hitCap = 0,
            hitOverflowFactor = 0.0,
            modes = {
                ST = {
                    INT = 1.20, STA = 1.15, HEAL = 0.90, SP = 0.65,
                    SPI = 0.70, MP5 = 1.10, ARMOR = 0.05, CRIT = 7.5,
                },
                AOE = {
                    INT = 1.25, STA = 1.20, HEAL = 0.90, SP = 0.70,
                    SPI = 0.75, MP5 = 1.15, ARMOR = 0.05, CRIT = 7.0,
                },
                LEVELING = {
                    INT = 1.15, STA = 1.15, HEAL = 0.80, SP = 0.70,
                    SPI = 0.75, STR = 0.45, AGI = 0.45, ARMOR = 0.05,
                },
            },
        },
    },
}

for classKey, specMap in pairs(NICHE_SPECS) do
    if GSF.Profiles[classKey] and GSF.Profiles[classKey].specs then
        for spKey, spCfg in pairs(specMap) do
            if not GSF.Profiles[classKey].specs[spKey] then
                GSF.Profiles[classKey].specs[spKey] = spCfg
            end
        end
    end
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

function GSF.GetWeights(classFile, specKey, mode)
    classFile = classFile or GSF.GetPlayerClass()
    specKey = specKey or GSF.GetActiveSpec()
    mode = mode or GSF.GetActiveMode()

    local specCfg = GSF.GetSpecConfig(classFile, specKey)
    if not specCfg then return {} end
    if mode == "PVP" and not specCfg.modes.PVP then
        specCfg.modes.PVP = BuildPvPWeights(specCfg)
    end
    local base = specCfg.modes[mode] or specCfg.modes.ST or {}

    local key = GSF.GetProfileKey(classFile, specKey, mode)
    local overrides = GearSimForeverCharDB and GearSimForeverCharDB.customWeights and GearSimForeverCharDB.customWeights[key]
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

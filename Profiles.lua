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
                    -- Calibrated via wowsimcli v1.0.177 (Shadow Priest P1 BiS — 180s ST + 45s AoE)
                    ST = {
                        SP = 1.00, HIT = 12.0, CRIT = 14.0, HASTE = 2.0,
                        INT = 0.27, SPI = 0.12, MP5 = 0.15, STA = 0.05,
                    },
                    AOE = {
                        SP = 1.00, HIT = 11.0, CRIT = 13.0, HASTE = 1.5,
                        INT = 0.25, SPI = 0.10, MP5 = 0.15, STA = 0.05,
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
                    -- Calibrated via wowsimcli v1.0.146 (Marksmanship Hunter — pet Haste inheritance, 180s ST + 45s AoE)
                    ST = {
                        RANGED_DPS = 14.0, RANGED_SPEED = 11.0,
                        AGI = 3.03, AP = 1.00, RAP = 1.00,
                        HIT = 26.0, CRIT = 38.7, HASTE = 24.7,
                        INT = 1.35, MP5 = 0.30, STA = 0.05,
                    },
                    AOE = {
                        RANGED_DPS = 14.5, RANGED_SPEED = 12.5,
                        AGI = 2.94, AP = 1.00, RAP = 1.00,
                        HIT = 22.0, CRIT = 35.6, HASTE = 23.5,
                        INT = 1.11, MP5 = 0.40, STA = 0.05,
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
                    -- Calibrated via wowsimcli v1.0.177 (Beast Mastery Hunter — 180s ST + 45s AoE)
                    ST = {
                        RANGED_DPS = 12.5, RANGED_SPEED = 6.5,
                        AGI = 3.07, AP = 1.00, RAP = 1.00,
                        HIT = 26.0, CRIT = 39.7, HASTE = 24.4,
                        INT = 1.15, STA = 0.10,
                    },
                    AOE = {
                        RANGED_DPS = 13.0, RANGED_SPEED = 7.5,
                        AGI = 2.96, AP = 1.00, RAP = 1.00,
                        HIT = 22.0, CRIT = 37.3, HASTE = 22.7,
                        INT = 1.11, STA = 0.10,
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
                    -- Calibrated via wowsimcli v1.0.177 (Survival Melee Hunter — 180s ST + 45s AoE)
                    ST = {
                        WEAPON_DPS = 11.0, WEAPON_SPEED = 5.5,
                        AGI = 2.81, STR = 1.10, AP = 1.00, SP = 0.36,
                        HIT = 26.3, CRIT = 46.4, HASTE = 30.1,
                        INT = 0.85, STA = 0.10,
                    },
                    AOE = {
                        WEAPON_DPS = 11.5, WEAPON_SPEED = 6.0,
                        AGI = 3.36, STR = 1.10, AP = 1.00, SP = 0.90,
                        HIT = 34.6, CRIT = 54.1, HASTE = 31.5,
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
                    -- Calibrated via wowsimcli v1.0.177 (Fury Warrior P1 BiS & updated APL — 180s ST + 45s AoE)
                    ST = {
                        WEAPON_DPS = 7.40, WEAPON_SPEED = 3.00,
                        STR = 2.20, AP = 1.00, AGI = 1.58,
                        HIT = 24.1, CRIT = 29.9, HASTE = 18.2,
                        STA = 0.08, ARMOR = 0.005,
                    },
                    AOE = {
                        WEAPON_DPS = 8.00, WEAPON_SPEED = 4.20,
                        STR = 2.20, AP = 1.00, AGI = 1.55,
                        HIT = 22.0, CRIT = 29.0, HASTE = 24.8,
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
                    -- Calibrated via wowsimcli v1.0.177 (Arms Warrior P1 BiS & updated APL — 180s ST + 45s AoE)
                    ST = {
                        WEAPON_DPS = 8.80, WEAPON_SPEED = 6.80,
                        STR = 2.20, AP = 1.00, AGI = 1.75,
                        HIT = 28.0, CRIT = 32.5, HASTE = 14.7,
                        STA = 0.08,
                    },
                    AOE = {
                        WEAPON_DPS = 9.20, WEAPON_SPEED = 8.20,
                        STR = 2.20, AP = 1.00, AGI = 1.05,
                        HIT = 24.0, CRIT = 18.5, HASTE = 14.5,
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
                    -- Calibrated from official wowsims/forever v1.0.177 EP_PRESET_COMBAT_SINISTER + fixed-talent AoE
                    ST = {
                        WEAPON_DPS = 7.50, WEAPON_SPEED = 5.00,
                        AGI = 1.96, STR = 1.10, AP = 1.00,
                        HIT = 24.2, CRIT = 23.8, HASTE = 17.2,
                        STA = 0.06,
                    },
                    AOE = {
                        WEAPON_DPS = 8.00, WEAPON_SPEED = 5.50,
                        AGI = 1.95, STR = 1.10, AP = 1.00,
                        HIT = 22.0, CRIT = 23.0, HASTE = 15.0,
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
                    -- Calibrated from official wowsims/forever v1.0.177 EP_PRESET_ASSASSINATION + fixed-talent AoE
                    ST = {
                        WEAPON_DPS = 7.00, WEAPON_SPEED = 2.00,
                        AGI = 2.06, STR = 1.10, AP = 1.00,
                        HIT = 28.0, CRIT = 28.3, HASTE = 19.3,
                        STA = 0.06,
                    },
                    AOE = {
                        WEAPON_DPS = 7.20, WEAPON_SPEED = 2.00,
                        AGI = 2.00, STR = 1.10, AP = 1.00,
                        HIT = 24.0, CRIT = 27.8, HASTE = 16.0,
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
                    -- Calibrated from official wowsims/forever v1.0.177 EP_PRESET_SUBTLETY + fixed-talent AoE
                    ST = {
                        WEAPON_DPS = 7.60, WEAPON_SPEED = 5.50,
                        AGI = 1.93, STR = 1.10, AP = 1.00,
                        HIT = 21.2, CRIT = 22.8, HASTE = 14.3,
                        STA = 0.06,
                    },
                    AOE = {
                        WEAPON_DPS = 7.80, WEAPON_SPEED = 5.50,
                        AGI = 1.93, STR = 1.10, AP = 1.00,
                        HIT = 21.0, CRIT = 23.0, HASTE = 14.5,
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
                    -- Calibrated via wowsimcli v1.0.177 (Arcane Mage — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 14.9, CRIT = 9.3, HASTE = 7.6, INT = 1.17, SPI = 0.68, MP5 = 0.80 },
                    AOE      = { SP = 1.00, HIT = 9.5, CRIT = 11.1, HASTE = 9.3, INT = 0.88, SPI = 0.15, MP5 = 0.15 },
                    LEVELING = { SP = 1.00, INT = 0.90, SPI = 0.70, MP5 = 0.65, STA = 0.40, CRIT = 7.0, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            FIRE = {
                label = "Fire",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.177 (Fire Mage — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 14.7, CRIT = 12.1, HASTE = 4.0, INT = 0.55, SPI = 0.10, MP5 = 0.22 },
                    AOE      = { SP = 1.00, HIT = 11.5, CRIT = 12.9, HASTE = 3.5, INT = 0.35, SPI = 0.10, MP5 = 0.20 },
                    LEVELING = { SP = 1.00, INT = 0.85, SPI = 0.65, MP5 = 0.60, STA = 0.40, CRIT = 8.5, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            FROST = {
                label = "Frost",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.177 (Frost Mage — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 12.6, CRIT = 9.4, HASTE = 12.0, INT = 0.27, SPI = 0.12, MP5 = 0.22 },
                    AOE      = { SP = 1.00, HIT = 14.0, CRIT = 22.1, HASTE = 7.2, INT = 0.41, SPI = 0.10, MP5 = 0.15, STA = 0.15 },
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
                    -- Calibrated via wowsimcli v1.0.177 (Affliction Warlock — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 9.5, CRIT = 10.5, HASTE = 1.5, INT = 0.27, SPI = 0.10, MP5 = 0.16, STA = 0.15 },
                    AOE      = { SP = 1.00, HIT = 9.5, CRIT = 10.0, HASTE = 3.8, INT = 0.18, SPI = 0.10, MP5 = 0.15, STA = 0.15 },
                    LEVELING = { SP = 1.00, STA = 0.70, INT = 0.65, SPI = 0.55, CRIT = 6.5, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            DEMONOLOGY = {
                label = "Demonology",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.177 (Demonology Warlock — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 13.2, CRIT = 12.5, HASTE = 10.8, INT = 0.48, SPI = 0.16, MP5 = 0.44, STA = 0.25 },
                    AOE      = { SP = 1.00, HIT = 24.0, CRIT = 22.8, HASTE = 9.2, INT = 0.42, SPI = 0.15, MP5 = 0.25, STA = 0.25 },
                    LEVELING = { SP = 1.00, STA = 0.80, INT = 0.65, SPI = 0.50, CRIT = 7.0, HIT = 7.0, RANGED_DPS = 0.60 },
                },
            },
            DESTRUCTION = {
                label = "Destruction",
                weaponRole = "CASTER",
                hitCap = 17,
                hitOverflowFactor = 0.0,
                modes = {
                    -- Calibrated via wowsimcli v1.0.177 (Destruction Warlock — fully buffed ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 11.0, CRIT = 9.8, HASTE = 5.7, INT = 0.32, SPI = 0.17, MP5 = 0.30, STA = 0.10 },
                    AOE      = { SP = 1.00, HIT = 18.0, CRIT = 27.6, HASTE = 11.6, INT = 0.48, SPI = 0.15, MP5 = 0.20, STA = 0.10 },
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
                    -- Calibrated via wowsimcli v1.0.177 (Unsealed Wrath Retribution Paladin — P1 BiS, 180s ST + 45s AoE)
                    ST       = { WEAPON_DPS = 7.80, WEAPON_SPEED = 6.00, STR = 2.40, AP = 1.00, AGI = 2.35, SP = 2.48, INT = 1.20, HIT = 26.0, CRIT = 45.6, HASTE = 35.6 },
                    AOE      = { WEAPON_DPS = 7.50, WEAPON_SPEED = 6.50, STR = 2.40, AP = 1.00, AGI = 2.55, SP = 3.09, INT = 1.20, HIT = 26.0, CRIT = 55.9, HASTE = 34.4 },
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
                    -- Threat ratios calibrated via wowsimcli v1.0.177 (P1 Balanced gear), scaled to Classic tank mitigation baseline
                    ST       = { STA = 2.40, DEFENSE = 2.50, ARMOR = 0.12, DODGE = 17.0, PARRY = 18.0, BLOCK_CHANCE = 15.0, BLOCK_VALUE = 1.25, STR = 1.45, SP = 1.35, AGI = 1.20, AP = 0.60, HIT = 18.0, CRIT = 19.5, HASTE = 15.0, WEAPON_DPS = 3.50, INT = 0.35, MP5 = 0.50 },
                    AOE      = { STA = 2.40, DEFENSE = 2.30, ARMOR = 0.14, DODGE = 16.0, PARRY = 17.0, BLOCK_CHANCE = 16.0, BLOCK_VALUE = 1.55, SP = 1.85, STR = 1.45, AGI = 1.20, AP = 0.65, HIT = 22.0, CRIT = 21.0, HASTE = 20.5, WEAPON_DPS = 3.50, INT = 0.45, MP5 = 0.60 },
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
                    -- Calibrated via wowsimcli v1.0.177 (Elemental Shaman — updated Chain Lightning APL, 180s ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 14.0, CRIT = 9.1, HASTE = 11.6, INT = 0.22, SPI = 0.08, MP5 = 0.10 },
                    AOE      = { SP = 1.00, HIT = 14.0, CRIT = 12.0, HASTE = 23.0, INT = 0.28, SPI = 0.12, MP5 = 0.25 },
                    LEVELING = { SP = 1.00, INT = 0.90, MP5 = 0.70, SPI = 0.60, STA = 0.45, CRIT = 8.0, HIT = 7.0 },
                },
            },
            ENHANCEMENT = {
                label = "Enhancement",
                weaponRole = "MELEE_DW",
                hitCap = 8,
                hitOverflowFactor = 0.35,
                modes = {
                    -- Calibrated via wowsimcli v1.0.177 (Enhancement Shaman — Windshaper Skyborne & P1 gear, 180s ST + 45s AoE)
                    ST       = { WEAPON_DPS = 7.00, WEAPON_SPEED = 4.50, STR = 2.20, AGI = 1.63, AP = 1.00, SP = 1.41, INT = 0.65, HIT = 26.0, CRIT = 41.7, HASTE = 33.1 },
                    AOE      = { WEAPON_DPS = 7.20, WEAPON_SPEED = 4.50, STR = 2.20, AGI = 1.96, AP = 1.00, SP = 1.99, INT = 0.65, HIT = 24.0, CRIT = 55.0, HASTE = 31.7 },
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
                    -- Calibrated via wowsimcli v1.0.177 (Balance Druid — 180s ST + 45s AoE)
                    ST       = { SP = 1.00, HIT = 11.8, CRIT = 10.1, HASTE = 10.1, INT = 0.25, SPI = 0.10, MP5 = 0.15 },
                    AOE      = { SP = 1.00, HIT = 10.0, CRIT = 9.5, HASTE = 9.1, INT = 0.18, SPI = 0.10, MP5 = 0.15 },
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
            desc = "WoW Forever 2-Handed Fury build calibrated via WoWSims v1.0.177 (high Crit, Hit, Haste & slow 2H DPS).",
            weights = {
                AP = 1.00, STR = 2.20, AGI = 1.80, HIT = 26.0, CRIT = 34.8, HASTE = 21.0,
                WEAPON_DPS = 8.50, WEAPON_SPEED = 5.50, STA = 0.08,
            },
        },
        {
            key = "FURY_DUNGEON", label = "Dungeon Fury (Unbuffed)",
            desc = "Calibrated for 60s unbuffed 5-man dungeons via WoWSims v1.0.177: without raid crit auras, rage starvation boosts Crit & Haste.",
            weights = {
                WEAPON_DPS = 7.40, WEAPON_SPEED = 3.00,
                STR = 2.00, AP = 1.00, AGI = 1.72,
                HIT = 18.9, CRIT = 34.0, HASTE = 16.0, STA = 0.15,
            },
        },
        {
            key = "ARMS_DUNGEON", label = "Dungeon Arms (Unbuffed)",
            desc = "Calibrated for 60s unbuffed 5-man dungeons via WoWSims v1.0.177: prioritizes Weapon DPS, Strength, Hit & Haste for short dungeon pulls.",
            weights = {
                WEAPON_DPS = 8.80, WEAPON_SPEED = 6.80,
                STR = 2.00, AP = 1.00, AGI = 0.90,
                HIT = 20.0, CRIT = 17.5, HASTE = 19.7, STA = 0.15,
            },
        },
        {
            key = "PROT_PROGRESSION", label = "Progression Tank (EHP)",
            desc = "Heavy Effective Health (Stamina, Armor, Defense, Avoidance) focus for hard-hitting progression raid bosses.",
            weights = {
                STA = 2.90, DEFENSE = 3.00, ARMOR = 0.15,
                DODGE = 20.0, PARRY = 21.0, BLOCK_CHANCE = 15.0, BLOCK_VALUE = 1.15,
                STR = 1.45, AGI = 1.50, AP = 0.50,
                HIT = 20.0, CRIT = 12.0, HASTE = 7.0, WEAPON_DPS = 3.60,
            },
        },
        {
            key = "ARMS_MS_PVP", label = "Arms Mortal Strike PvP", targetMode = "PVP",
            desc = "Track 2 calibrated PvP Arms: slow 2H top-end, high Stamina & Plate Armor for surviving focus fire, plus unbuffed Crit & Haste.",
            weights = {
                WEAPON_DPS = 9.20, WEAPON_SPEED = 9.00,
                STA = 3.80, ARMOR = 0.12, STR = 2.10, AP = 1.00, AGI = 1.85,
                HIT = 18.0, CRIT = 42.0, HASTE = 26.0,
            },
        },
    },
    PALADIN = {
        {
            key = "SHOCKADIN", label = "Shockadin (Holy Shock)",
            desc = "WoW Forever Holy Shock caster build calibrated via WoWSims v1.0.177 (Spellpower, Crit, Haste & Int).",
            weights = {
                SP = 1.00, CRIT = 19.6, HIT = 12.0, HASTE = 9.2,
                INT = 0.46, HEAL = 0.20, MP5 = 0.25, STA = 0.15,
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
        {
            key = "PROT_PROGRESSION", label = "Progression Tank (EHP)",
            desc = "Heavy Effective Health (Stamina, Armor, Defense, Avoidance) focus for hard-hitting progression raid bosses.",
            weights = {
                STA = 2.90, DEFENSE = 2.90, ARMOR = 0.15, DODGE = 19.0, PARRY = 20.0,
                BLOCK_CHANCE = 16.0, BLOCK_VALUE = 1.25, STR = 1.35, SP = 1.25, AGI = 1.20,
                AP = 0.55, HIT = 17.0, CRIT = 15.0, HASTE = 10.0, WEAPON_DPS = 3.20, INT = 0.40, MP5 = 0.60,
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
        {
            key = "ELE_BURST_PVP", label = "Elemental Burst PvP", targetMode = "PVP",
            desc = "Track 2 calibrated Elemental PvP: high Stamina & Mail/Shield Armor alongside 12s Chain Lightning Crit & Haste burst.",
            weights = {
                SP = 1.00, STA = 1.85, ARMOR = 0.065, CRIT = 15.0, HASTE = 16.0,
                INT = 0.55, HIT = 10.0, MP5 = 0.25,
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
        {
            key = "HEAL_PROG", label = "Long Prog Healer (5m)",
            desc = "5-minute progression raid healing: boosts MP5, Spirit, Intellect, and a Stamina safety floor for marathon fights.",
            weights = {
                HEAL = 1.00, SP = 0.05, MP5 = 0.95, SPI = 0.45, INT = 0.45,
                HASTE = 4.5, CRIT = 4.0, STA = 0.25,
            },
        },
        {
            key = "DISC_SURVIVAL_PVP", label = "Disc Survival PvP", targetMode = "PVP",
            desc = "PvP Discipline healer/dispel tank: heavy Stamina, Armor, and Intellect to survive melee trains while keeping teammates alive.",
            weights = {
                STA = 1.90, HEAL = 1.00, INT = 0.95, ARMOR = 0.06,
                CRIT = 8.5, MP5 = 0.55, SPI = 0.25, SP = 0.20,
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
            key = "FROST_SHATTER_PVP", label = "Frost Shatter PvP", targetMode = "PVP",
            desc = "Track 2 calibrated Frost PvP: heavy Stamina & Armor for control fights, plus 12s Shatter-window Haste & Crit burst.",
            weights = {
                SP = 1.00, STA = 1.75, ARMOR = 0.055, HASTE = 14.5, CRIT = 13.0,
                INT = 0.55, HIT = 8.0,
            },
        },
        {
            key = "FROSTFIRE_BOLT", label = "Frostfire Bolt",
            desc = "WoW Forever Frostfire Bolt hybrid build calibrated via WoWSims v1.0.138 (SP, Crit, Hit & Haste).",
            weights = {
                SP = 1.00, HIT = 13.5, CRIT = 13.3, HASTE = 3.3,
                INT = 0.38, SPI = 0.10, MP5 = 0.22,
            },
        },
        {
            key = "FIRE_PROG", label = "Fire Raid Prog (5m)",
            desc = "Calibrated for 5-minute progression bosses: high MP5, Spirit & Int to avoid the late-fight OOM cliff, plus a small Stamina floor.",
            weights = {
                SP = 1.00, MP5 = 2.20, SPI = 1.35, INT = 0.95,
                HIT = 12.0, CRIT = 7.5, HASTE = 1.5, STA = 0.25,
            },
        },
        {
            key = "FROST_DUNGEON", label = "Frost Dungeon (60s)",
            desc = "Calibrated for 60s unbuffed 5-man dungeon bosses: no OOM cliff, so Haste & Spellpower shine while MP5/Spirit drop near zero.",
            weights = {
                SP = 1.00, HASTE = 11.5, CRIT = 7.5, HIT = 8.0,
                INT = 0.25, SPI = 0.05, MP5 = 0.08,
            },
        },
        {
            key = "FROST_PROG", label = "Frost Raid Prog (5m)",
            desc = "Calibrated for 5-minute progression bosses: prioritizes MP5, Spirit & Int over Haste so you don't run dry mid-fight.",
            weights = {
                SP = 1.00, MP5 = 2.40, SPI = 1.25, INT = 1.00,
                HIT = 11.0, CRIT = 7.0, HASTE = 1.5, STA = 0.25,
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
            key = "SL_WARLOCK_PVP", label = "Soul Link PvP", targetMode = "PVP",
            desc = "Track 2 calibrated Soul Link PvP: maximum Stamina & Armor EHP scaling with Spellpower and 3% Spell Hit reliability.",
            weights = {
                STA = 2.15, SP = 1.00, ARMOR = 0.075, INT = 0.50,
                CRIT = 8.5, HASTE = 7.0, HIT = 9.0,
            },
        },
        {
            key = "SM_RUIN", label = "SM / Ruin",
            desc = "WoW Forever Shadow Mastery / Ruin raid build calibrated via WoWSims v1.0.138 (SP, Crit, Hit & Haste).",
            weights = {
                SP = 1.00, HIT = 11.0, CRIT = 11.3, HASTE = 6.5,
                INT = 0.41, SPI = 0.16, MP5 = 0.32, STA = 0.15,
            },
        },
    },
    HUNTER = {
        {
            key = "MELEE_SURV", label = "Melee Survival",
            desc = "2H Raptor Strike / Mongoose Bite melee Hunter build synced to v1.0.146 pet Haste scaling.",
            weights = {
                AP = 1.00, AGI = 2.81, STR = 1.10, SP = 0.35, CRIT = 44.0, HIT = 26.0, HASTE = 28.0,
                STA = 0.65, INT = 0.35, WEAPON_DPS = 10.50, WEAPON_SPEED = 5.50,
            },
        },
        {
            key = "SURV_WEAVE", label = "Survival Weave (Hybrid)",
            desc = "WoW Forever melee-ranged weave Survival build calibrated via WoWSims v1.0.146 Weave EPs (Raptor Strike + Multi/Auto Shot).",
            weights = {
                RANGED_DPS = 11.0, RANGED_SPEED = 8.0, WEAPON_DPS = 6.5,
                AGI = 2.56, AP = 1.00, RAP = 1.00, STR = 0.56, SP = 0.30,
                HIT = 28.0, CRIT = 29.8, HASTE = 13.3, INT = 1.13, STA = 0.10,
            },
        },
        {
            key = "MM_DUNGEON", label = "Dungeon MM (Unbuffed)",
            desc = "Calibrated for 60s unbuffed 5-man dungeons: without Blessing/Judgement of Wisdom or mana pots, Intellect jumps sharply in value.",
            weights = {
                RANGED_DPS = 14.0, RANGED_SPEED = 11.0,
                AGI = 3.00, AP = 1.00, RAP = 1.00, INT = 3.40,
                HIT = 20.0, CRIT = 36.0, HASTE = 16.0, MP5 = 0.50, STA = 0.10,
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
        {
            key = "BEAR_PROGRESSION", label = "Progression Bear (EHP)",
            desc = "Heavy Effective Health (Stamina, Armor, Defense, Dodge) focus for hard-hitting progression raid bosses.",
            weights = {
                STA = 3.35, ARMOR = 0.60, DEFENSE = 3.20, DODGE = 12.0,
                WEAPON_DPS = 6.80, STR = 1.10, AGI = 1.25, AP = 0.45,
                HIT = 17.0, CRIT = 11.0, HASTE = 3.5,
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
    local baseKey = classFile .. ":" .. specKey .. ":" .. mode
    if mode ~= "PVP" and GSF.IsHardcoreActive and GSF.IsHardcoreActive() then
        return baseKey .. ":HC"
    end
    return baseKey
end

-- Apply Track 3 Monte Carlo Hardcore survival layer (applies across LEVELING / ST / AOE; leaves PVP untouched)
local function ApplyHardcoreWeights(base, specCfg, mode)
    if not base or mode == "PVP" then return base end
    local out = {}
    for k, v in pairs(base) do out[k] = v end

    local role = (specCfg and specCfg.weaponRole) or "CASTER"
    local isCaster = (role == "CASTER")
    local isHealer = (out.HEAL or 0) > (out.SP or 0) * 1.15 and (out.HEAL or 0) > 0.3
    local isTank = (role == "TANK_1H_SHIELD" or role == "FERAL_BEAR")
    local isLvl = (mode == "LEVELING")

    if isTank then
        if out.STA then out.STA = math.floor(out.STA * 1.25 * 100 + 0.5) / 100 end
        if out.ARMOR then out.ARMOR = math.floor(out.ARMOR * 1.25 * 1000 + 0.5) / 1000 end
        if out.DEFENSE then out.DEFENSE = math.floor(out.DEFENSE * 1.20 * 100 + 0.5) / 100 end
        if out.DODGE then out.DODGE = math.floor(out.DODGE * 1.20 * 10 + 0.5) / 10 end
        if out.PARRY then out.PARRY = math.floor(out.PARRY * 1.20 * 10 + 0.5) / 10 end
        if out.HIT then out.HIT = math.floor(out.HIT * 1.15 * 10 + 0.5) / 10 end
    elseif isHealer then
        out.STA = math.max(out.STA or 0, 1.35)
        out.ARMOR = math.max(out.ARMOR or 0, 0.045)
        out.INT = math.max(out.INT or 0, 0.85)
    elseif isCaster then
        out.STA = math.max(out.STA or 0, isLvl and 1.55 or 0.85)
        out.ARMOR = math.max(out.ARMOR or 0, isLvl and 0.050 or 0.030)
        out.INT = math.max(out.INT or 0, isLvl and 0.65 or 0.45)
        if out.HIT then out.HIT = math.floor(out.HIT * 1.20 * 10 + 0.5) / 10 end
    else
        -- Physical & Ranged DPS (Track 3 Monte Carlo: ~1.8x-2.0x STA/ARMOR + stronger HIT reliability)
        out.STA = math.max(out.STA or 0, isLvl and 3.80 or 1.85)
        out.ARMOR = math.max(out.ARMOR or 0, isLvl and 0.125 or 0.065)
        out.DODGE = math.max(out.DODGE or 0, isLvl and 8.0 or 4.5)
        if out.HIT then out.HIT = math.floor(out.HIT * 1.25 * 10 + 0.5) / 10 end
    end

    return out
end

-- Build Track 2 EHP/TTK-calibrated PvP / Twink weights from a spec's ST profile (cached once per spec)
local function BuildPvPWeights(specCfg)
    local st = (specCfg and specCfg.modes and specCfg.modes.ST) or {}
    local out = {}
    for k, v in pairs(st) do out[k] = v end

    local role = (specCfg and specCfg.weaponRole) or "CASTER"
    local isCaster = (role == "CASTER")
    local isHealer = (st.HEAL or 0) > (st.SP or 0) * 1.15 and (st.HEAL or 0) > 0.3
    local isTank = (role == "TANK_1H_SHIELD" or role == "FERAL_BEAR")

    -- Track 2 EHP/TTK model: Stamina & Armor scale-matched to 12s burst DPS (SP=1.0 vs AP=1.0),
    -- while long-fight mana sustain (Spirit / MP5) drops sharply for PvP DPS.
    if isTank then
        out.STA = math.max(out.STA or 0, 3.20)
        out.ARMOR = math.max(out.ARMOR or 0, 0.14)
    elseif isHealer then
        out.STA = math.max(out.STA or 0, 1.65)
        out.INT = math.max(out.INT or 0, 0.90)
        out.ARMOR = math.max(out.ARMOR or 0, 0.05)
        if out.SPI then out.SPI = math.floor(out.SPI * 0.65 * 100 + 0.5) / 100 end
    elseif isCaster then
        out.STA = math.max(out.STA or 0, 1.65)
        out.INT = math.max(out.INT or 0, 0.55)
        if out.CRIT then out.CRIT = math.floor(out.CRIT * 1.25 * 10 + 0.5) / 10 end
        if out.HASTE then out.HASTE = math.floor(out.HASTE * 1.20 * 10 + 0.5) / 10 end
        if out.SPI then out.SPI = math.floor(out.SPI * 0.35 * 100 + 0.5) / 100 end
        if out.MP5 then out.MP5 = math.floor(out.MP5 * 0.35 * 100 + 0.5) / 100 end
        out.ARMOR = math.max(out.ARMOR or 0, 0.055)
    else
        -- Physical DPS (Hunter / Warrior / Rogue / Feral Cat / Ret / Enh)
        out.STA = math.max(out.STA or 0, 3.40)
        if out.CRIT then out.CRIT = math.floor(out.CRIT * 1.20 * 10 + 0.5) / 10 end
        if out.WEAPON_SPEED then out.WEAPON_SPEED = math.floor(out.WEAPON_SPEED * 1.30 * 10 + 0.5) / 10 end
        if out.RANGED_SPEED then out.RANGED_SPEED = math.floor(out.RANGED_SPEED * 1.30 * 10 + 0.5) / 10 end
        if out.SPI then out.SPI = math.floor(out.SPI * 0.35 * 100 + 0.5) / 100 end
        if out.MP5 then out.MP5 = math.floor(out.MP5 * 0.35 * 100 + 0.5) / 100 end
        out.ARMOR = math.max(out.ARMOR or 0, 0.11)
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
    if not ignoreCharDB and mode ~= "PVP" and GSF.IsHardcoreActive and GSF.IsHardcoreActive() then
        base = ApplyHardcoreWeights(base, specCfg, mode)
    end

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

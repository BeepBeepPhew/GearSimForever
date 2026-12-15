-- GearSimForever: Curated Proc & Iconic Effect Valuation Table
-- Provides role-aware estimated points for iconic Classic / WoW Forever procs & special effects
-- that cannot be derived purely from raw stats. Clearly labeled "[Est. Proc]" in "Why?".
local _, GSF = ...

GSF.ProcDB = {}

-- Categories:
--   MELEE  : Fury, Arms, Combat/Assassination/Subtlety Rogue, Enhancement, Survival, Retribution, Feral
--   RANGED : Marksmanship, Beast Mastery Hunter
--   CASTER : Shadow Priest, Mage, Warlock, Elemental, Balance
--   HEALER : Holy/Disc Priest, Holy Paladin, Resto Shaman, Resto Druid
--   TANK   : Protection Warrior, Protection Paladin

local SPEC_TO_CATEGORY = {
    SHADOW        = "CASTER",
    HOLY          = "HEALER",
    DISCIPLINE    = "HEALER",
    MARKSMANSHIP  = "RANGED",
    BEAST_MASTERY = "RANGED",
    SURVIVAL      = "MELEE",
    FURY          = "MELEE",
    ARMS          = "MELEE",
    PROTECTION    = "TANK",
    COMBAT        = "MELEE",
    ASSASSINATION = "MELEE",
    SUBTLETY      = "MELEE",
    ARCANE        = "CASTER",
    FIRE          = "CASTER",
    FROST         = "CASTER",
    AFFLICTION    = "CASTER",
    DEMONOLOGY    = "CASTER",
    DESTRUCTION   = "CASTER",
    RETRIBUTION   = "MELEE",
    ELEMENTAL     = "CASTER",
    ENHANCEMENT   = "MELEE",
    RESTORATION   = "HEALER",
    BALANCE       = "CASTER",
    FERAL         = "MELEE",
    FERAL_TANK    = "TANK",
}

-- [itemID] = { label = "short explanation", values = { MELEE = pts, RANGED = pts, CASTER = pts, HEALER = pts, TANK = pts } }
GSF.ProcDB.ITEMS = {
    -- Iconic Melee / Physical Trinkets & Weapons
    [11815] = { label = "Extra swing proc (~2% HoJ)",      values = { MELEE = 48, TANK = 22 } }, -- Hand of Justice
    [11684] = { label = "2x extra swings proc (Ironfoe)",  values = { MELEE = 65, TANK = 35 } }, -- Ironfoe
    [19289] = { label = "Lightning proc (DMC: Maelstrom)", values = { MELEE = 38, TANK = 18 } }, -- Darkmoon Card: Maelstrom
    [20130] = { label = "+75 Str / HoT burst (Flask)",     values = { MELEE = 42, TANK = 32 } }, -- Diamond Flask
    [17774] = { label = "2x extra swings (Thrash Blade)",  values = { MELEE = 28, TANK = 16 } }, -- Thrash Blade
    [13286] = { label = "Proc armor reduction (Rivenspike)", values = { MELEE = 18 } },          -- Rivenspike
    [19406] = { label = "AP + Hit + Dodge (DFT)",          values = { MELEE = 15, RANGED = 12, TANK = 15 } }, -- Drake Fang Talisman (bonus synergy)
    [23570] = { label = "+260 AP burst (Jom Gabbar)",      values = { MELEE = 55, RANGED = 55 } }, -- Jom Gabbar
    [21180] = { label = "+280 AP burst (Earthstrike)",     values = { MELEE = 46, RANGED = 46 } }, -- Earthstrike
    [22954] = { label = "20% Haste burst (Kiss of Spider)",values = { MELEE = 62, RANGED = 52 } }, -- Kiss of the Spider
    [23041] = { label = "+260 AP burst (Slayer's Crest)",  values = { MELEE = 58, RANGED = 58 } }, -- Slayer's Crest
    [7717]  = { label = "Whirlwind proc (Ravager AoE)",    values = { MELEE = 26 } },            -- Ravager

    -- Iconic Caster Trinkets
    [18820] = { label = "+175 SP burst (ToEP)",            values = { CASTER = 34, HEALER = 28 } }, -- Talisman of Ephemeral Power
    [19950] = { label = "Ramping SP burst (ZHC)",          values = { CASTER = 32, HEALER = 26 } }, -- Zandalarian Hero Charm
    [19339] = { label = "+33% Cast Speed burst (MQG)",     values = { CASTER = 45 } },              -- Mind Quickening Gem
    [23046] = { label = "+130 SP burst (Restrained Ess.)", values = { CASTER = 42, HEALER = 30 } }, -- Restrained Essence of Sapphiron
    [19379] = { label = "Top caster stat budget (Tear)",   values = { CASTER = 12 } },              -- Neltharion's Tear

    -- Iconic Healer Trinkets
    [19288] = { label = "100% mana regen proc (Blue Dragon)", values = { HEALER = 46, CASTER = 14 } }, -- Darkmoon Card: Blue Dragon
    [19958] = { label = "Mana/Heal burst (Hazza'rah's)",   values = { HEALER = 28 } },                 -- Hazza'rah's Charm of Healing
    [19395] = { label = "Premier Healing + MP5 (Rejuv Gem)", values = { HEALER = 14 } },               -- Rejuvenating Gem
    [18470] = { label = "Royal Seal healing/MP5",          values = { HEALER = 10 } },                 -- Royal Seal of Eldre'Thalas (Priest)
    [20636] = { label = "Spirit/Regen burst (Hibernation)",values = { HEALER = 32 } },                 -- Hibernation Crystal
    [11819] = { label = "Second Wind mana/heal burst",     values = { HEALER = 22 } },                 -- Second Wind (if same ID fallback)
    [11832] = { label = "Mana restore proc (Burst of Know)", values = { HEALER = 20, CASTER = 16 } },  -- Burst of Knowledge

    -- Iconic Tank Trinkets
    [11810] = { label = "Armor + Reflect (Force of Will)", values = { TANK = 24 } },               -- Force of Will
    [19431] = { label = "Top mitigation (Styleen's)",      values = { TANK = 28 } },               -- Styleen's Impeding Scarab
}

function GSF.ProcDB.GetBonus(itemID, specKey)
    if not itemID then return 0, nil end
    local entry = GSF.ProcDB.ITEMS[itemID]
    if not entry or not entry.values then return 0, nil end
    local cat = SPEC_TO_CATEGORY[specKey] or "CASTER"
    local val = entry.values[cat] or 0
    if val > 0 then
        return val, entry.label
    end
    return 0, nil
end

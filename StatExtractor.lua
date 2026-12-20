-- GearSimForever: Unified item stat, weapon speed/damage, rating conversion,
-- Equip/Use effect valuation, and class usability parser for WoW Forever (16001).
local _, GSF = ...

GSF.StatExtractor = {}
local SE = GSF.StatExtractor

-- Human-readable stat labels for tooltips and "Why?" breakdowns
GSF.STAT_LABELS = {
    STR          = "Strength",
    AGI          = "Agility",
    STA          = "Stamina",
    INT          = "Intellect",
    SPI          = "Spirit",
    ARMOR        = "Armor",
    AP           = "Attack Power",
    RAP          = "Ranged AP",
    FERAL_AP     = "Feral AP",
    SP           = "Spell Power",
    HEAL         = "Healing Power",
    SHADOW_SP    = "Shadow Damage",
    FIRE_SP      = "Fire Damage",
    FROST_SP     = "Frost Damage",
    ARCANE_SP    = "Arcane Damage",
    NATURE_SP    = "Nature Damage",
    HOLY_SP      = "Holy Damage",
    HIT          = "Hit %",
    CRIT         = "Crit %",
    SPELL_HIT    = "Spell Hit %",
    SPELL_CRIT   = "Spell Crit %",
    HASTE        = "Haste %",
    MP5          = "MP5",
    DEFENSE      = "Defense",
    DODGE        = "Dodge %",
    PARRY        = "Parry %",
    BLOCK_CHANCE = "Block %",
    BLOCK_VALUE  = "Block Value",
    FIRE_RES     = "Fire Res",
    NATURE_RES   = "Nature Res",
    FROST_RES    = "Frost Res",
    SHADOW_RES   = "Shadow Res",
    ARCANE_RES   = "Arcane Res",
    WEAPON_DPS   = "Weapon DPS",
    WEAPON_SPEED = "Weapon Speed",
    RANGED_DPS   = "Ranged DPS",
    RANGED_SPEED = "Ranged Speed",
    PROC_BONUS   = "Est. Proc/Effect",
}

-- Map Blizzard ITEM_MOD_* keys -> canonical GSF keys
-- Rating-based keys are flagged so we convert them to real % rather than treating raw rating as %.
local API_STAT_MAP = {
    ITEM_MOD_STRENGTH_SHORT             = { key = "STR" },
    ITEM_MOD_AGILITY_SHORT              = { key = "AGI" },
    ITEM_MOD_STAMINA_SHORT              = { key = "STA" },
    ITEM_MOD_INTELLECT_SHORT            = { key = "INT" },
    ITEM_MOD_SPIRIT_SHORT               = { key = "SPI" },
    RESISTANCE0_NAME                    = { key = "ARMOR" },
    ITEM_MOD_EXTRA_ARMOR_SHORT          = { key = "ARMOR" },
    ITEM_MOD_ATTACK_POWER_SHORT         = { key = "AP" },
    ITEM_MOD_RANGED_ATTACK_POWER_SHORT  = { key = "RAP" },
    ITEM_MOD_SPELL_POWER_SHORT          = { key = "SP" },
    ITEM_MOD_SPELL_DAMAGE_DONE_SHORT    = { key = "SP" },
    ITEM_MOD_SPELL_HEALING_DONE_SHORT   = { key = "HEAL" },
    ITEM_MOD_HIT_RATING_SHORT           = { key = "HIT",        rating = "HIT" },
    ITEM_MOD_HIT_MELEE_RATING_SHORT     = { key = "HIT",        rating = "HIT" },
    ITEM_MOD_HIT_RANGED_RATING_SHORT    = { key = "HIT",        rating = "HIT" },
    ITEM_MOD_HIT_SPELL_RATING_SHORT     = { key = "SPELL_HIT",  rating = "HIT" },
    ITEM_MOD_CRIT_RATING_SHORT          = { key = "CRIT",       rating = "CRIT" },
    ITEM_MOD_CRIT_MELEE_RATING_SHORT    = { key = "CRIT",       rating = "CRIT" },
    ITEM_MOD_CRIT_RANGED_RATING_SHORT   = { key = "CRIT",       rating = "CRIT" },
    ITEM_MOD_CRIT_SPELL_RATING_SHORT    = { key = "SPELL_CRIT", rating = "CRIT" },
    ITEM_MOD_HASTE_RATING_SHORT         = { key = "HASTE",   rating = "HASTE" },
    ITEM_MOD_HASTE_MELEE_RATING_SHORT   = { key = "HASTE",   rating = "HASTE" },
    ITEM_MOD_HASTE_RANGED_RATING_SHORT  = { key = "HASTE",   rating = "HASTE" },
    ITEM_MOD_HASTE_SPELL_RATING_SHORT   = { key = "HASTE",   rating = "HASTE" },
    ITEM_MOD_MANA_REGENERATION_SHORT    = { key = "MP5" },
    ITEM_MOD_POWER_REGEN0_SHORT         = { key = "MP5" },
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = { key = "DEFENSE", rating = "DEFENSE" },
    ITEM_MOD_DODGE_RATING_SHORT         = { key = "DODGE",        rating = "DODGE" },
    ITEM_MOD_PARRY_RATING_SHORT         = { key = "PARRY",        rating = "PARRY" },
    ITEM_MOD_BLOCK_RATING_SHORT         = { key = "BLOCK_CHANCE", rating = "BLOCK" },
    ITEM_MOD_BLOCK_VALUE_SHORT          = { key = "BLOCK_VALUE" },
    RESISTANCE1_NAME                    = { key = "HOLY_RES" },
    RESISTANCE2_NAME                    = { key = "FIRE_RES" },
    RESISTANCE3_NAME                    = { key = "NATURE_RES" },
    RESISTANCE4_NAME                    = { key = "FROST_RES" },
    RESISTANCE5_NAME                    = { key = "SHADOW_RES" },
    RESISTANCE6_NAME                    = { key = "ARCANE_RES" },
}

-- Class proficiency table (English itemSubType names + Enum.ItemArmorSubclass / ItemWeaponSubclass fallbacks)
local CLASS_ARMOR_PROF = {
    PRIEST  = { Cloth = true },
    MAGE    = { Cloth = true },
    WARLOCK = { Cloth = true },
    ROGUE   = { Cloth = true, Leather = true },
    DRUID   = { Cloth = true, Leather = true },
    HUNTER  = { Cloth = true, Leather = true, Mail = true },
    SHAMAN  = { Cloth = true, Leather = true, Mail = true, Shields = true },
    WARRIOR = { Cloth = true, Leather = true, Mail = true, Plate = true, Shields = true },
    PALADIN = { Cloth = true, Leather = true, Mail = true, Plate = true, Shields = true },
}

-- Allowed weapon subtypes per class (WoW Forever / Classic+)
local CLASS_WEAPON_PROF = {
    PRIEST  = { ["Daggers"] = true, ["One-Handed Maces"] = true, ["Staves"] = true, ["Wands"] = true },
    MAGE    = { ["Daggers"] = true, ["One-Handed Swords"] = true, ["Staves"] = true, ["Wands"] = true },
    WARLOCK = { ["Daggers"] = true, ["One-Handed Swords"] = true, ["Staves"] = true, ["Wands"] = true },
    ROGUE   = { ["Daggers"] = true, ["Fist Weapons"] = true, ["One-Handed Maces"] = true, ["One-Handed Swords"] = true, ["Bows"] = true, ["Crossbows"] = true, ["Guns"] = true, ["Thrown"] = true },
    DRUID   = { ["Daggers"] = true, ["Fist Weapons"] = true, ["One-Handed Maces"] = true, ["Two-Handed Maces"] = true, ["Staves"] = true },
    HUNTER  = { ["One-Handed Axes"] = true, ["Two-Handed Axes"] = true, ["Daggers"] = true, ["Fist Weapons"] = true, ["Polearms"] = true, ["Staves"] = true, ["One-Handed Swords"] = true, ["Two-Handed Swords"] = true, ["Bows"] = true, ["Crossbows"] = true, ["Guns"] = true },
    SHAMAN  = { ["One-Handed Axes"] = true, ["Two-Handed Axes"] = true, ["Daggers"] = true, ["Fist Weapons"] = true, ["One-Handed Maces"] = true, ["Two-Handed Maces"] = true, ["Staves"] = true },
    WARRIOR = { ["One-Handed Axes"] = true, ["Two-Handed Axes"] = true, ["Daggers"] = true, ["Fist Weapons"] = true, ["One-Handed Maces"] = true, ["Two-Handed Maces"] = true, ["Polearms"] = true, ["Staves"] = true, ["One-Handed Swords"] = true, ["Two-Handed Swords"] = true, ["Bows"] = true, ["Crossbows"] = true, ["Guns"] = true, ["Thrown"] = true },
    PALADIN = { ["One-Handed Axes"] = true, ["Two-Handed Axes"] = true, ["One-Handed Maces"] = true, ["Two-Handed Maces"] = true, ["Polearms"] = true, ["One-Handed Swords"] = true, ["Two-Handed Swords"] = true },
}

-- Rating-to-1% conversion (uses live WoW combat rating ratio if available, else level-60 Classic/Forever standard)
local DEFAULT_RATING_PER_PCT = {
    CRIT    = 14.0,
    HIT     = 10.0,
    HASTE   = 10.0,
    DODGE   = 12.0,
    PARRY   = 15.0,
    BLOCK   = 5.0,
    DEFENSE = 1.5,
}

local function RatingToPercent(ratingType, rawValue)
    if not rawValue or rawValue == 0 then return 0 end
    -- Try live Blizzard ratio first (exact at current character level!)
    local crConst = nil
    if ratingType == "CRIT" then crConst = CR_CRIT_MELEE or CR_CRIT_SPELL
    elseif ratingType == "HIT" then crConst = CR_HIT_MELEE or CR_HIT_SPELL
    elseif ratingType == "HASTE" then crConst = CR_HASTE_MELEE or CR_HASTE_SPELL
    elseif ratingType == "DODGE" then crConst = CR_DODGE
    elseif ratingType == "PARRY" then crConst = CR_PARRY
    elseif ratingType == "BLOCK" then crConst = CR_BLOCK
    elseif ratingType == "DEFENSE" then crConst = CR_DEFENSE_SKILL
    end

    if crConst and GetCombatRating and GetCombatRatingBonus then
        local ok1, r = pcall(GetCombatRating, crConst)
        local ok2, b = pcall(GetCombatRatingBonus, crConst)
        if ok1 and ok2 then
            local rn = GSF.SafeNumber(r)
            local bn = GSF.SafeNumber(b)
            if rn and bn and rn > 0 and bn > 0 then
                local perPct = rn / bn
                if perPct >= 1 and perPct <= 200 then
                    return rawValue / perPct
                end
            end
        end
    end

    -- Fallback: level-scaled Classic/Forever rating curve (at level 60 = DEFAULT_RATING_PER_PCT)
    local base = DEFAULT_RATING_PER_PCT[ratingType] or 14.0
    return rawValue / base
end

-- Cache parsed items by (evalLink)
local itemCache = {}

function SE.ClearCache()
    wipe(itemCache)
end

function SE.StripEnchantFromLink(link)
    if not link or type(link) ~= "string" then return link end
    local stripped = link:gsub("(|Hitem:%d+):[^:]*", "%1:", 1)
    return stripped
end

function SE.GetItemIDFromLink(link)
    if not link then return nil end
    if type(link) == "number" then return link end
    local id = link:match("item:(%d+)")
    return id and tonumber(id) or nil
end

-- Helper: detect Blizzard red "unusable" color on tooltip lines
local function IsRedColor(color)
    if not color then return false end
    local r = color.r or color[1] or 0
    local g = color.g or color[2] or 1
    local b = color.b or color[3] or 1
    return r > 0.90 and g < 0.25 and b < 0.25
end

-- Estimate average stat value of timed On-Use effects ("Use: Increases spell power by 130 for 20 sec. (2 Min Cooldown)")
local function ParseOnUseEffect(lowerText, result)
    -- Extract duration in seconds
    local dur = tonumber(lowerText:match("for (%d+)%s*sec"))
    if not dur or dur <= 0 then return false end

    -- Extract cooldown in seconds (default 120s if omitted on classic trinkets)
    local cdSec = 120
    local cdMin = tonumber(lowerText:match("(%d+)%s*min"))
    local cdS   = tonumber(lowerText:match("(%d+)%s*sec%s*cooldown"))
    if cdMin and cdMin > 0 then
        cdSec = cdMin * 60
    elseif cdS and cdS > 0 then
        cdSec = cdS
    end

    -- Burst uptime multiplier (1.15x because players align on-use with burn phases/cooldowns)
    local uptime = math.min(1.0, (dur / cdSec) * 1.15)
    local applied = false

    local sp = tonumber(lowerText:match("spell.-by up to (%d+)")) or tonumber(lowerText:match("spell power by (%d+)"))
    if sp then
        result.stats.SP = (result.stats.SP or 0) + (sp * uptime)
        table.insert(result.evaluatedEffects, string.format("On-Use: ~+%.1f avg SP", sp * uptime))
        applied = true
    end

    local heal = tonumber(lowerText:match("healing.-by up to (%d+)"))
    if heal and not sp then
        result.stats.HEAL = (result.stats.HEAL or 0) + (heal * uptime)
        table.insert(result.evaluatedEffects, string.format("On-Use: ~+%.1f avg Heal", heal * uptime))
        applied = true
    end

    local ap = tonumber(lowerText:match("attack power by (%d+)"))
    if ap then
        result.stats.AP = (result.stats.AP or 0) + (ap * uptime)
        table.insert(result.evaluatedEffects, string.format("On-Use: ~+%.1f avg AP", ap * uptime))
        applied = true
    end

    local haste = tonumber(lowerText:match("haste.-by (%d+%.?%d*)%%")) or tonumber(lowerText:match("attack speed by (%d+%.?%d*)%%"))
    if haste then
        result.stats.HASTE = (result.stats.HASTE or 0) + (haste * uptime)
        table.insert(result.evaluatedEffects, string.format("On-Use: ~+%.1f%% avg Haste", haste * uptime))
        applied = true
    end

    local crit = tonumber(lowerText:match("critical strike.-by (%d+%.?%d*)%%"))
    if crit then
        result.stats.CRIT = (result.stats.CRIT or 0) + (crit * uptime)
        table.insert(result.evaluatedEffects, string.format("On-Use: ~+%.1f%% avg Crit", crit * uptime))
        applied = true
    end

    return applied
end

-- Parse tooltip lines via C_TooltipInfo (12.0 / WoW Forever)
local CLASS_NAME_TO_FILE = {
    warrior = "WARRIOR", paladin = "PALADIN", hunter = "HUNTER", rogue = "ROGUE",
    priest = "PRIEST", shaman = "SHAMAN", mage = "MAGE", warlock = "WARLOCK", druid = "DRUID",
}

local SCHOOL_SP_KEYS = {
    shadow = "SHADOW_SP", fire = "FIRE_SP", frost = "FROST_SP",
    arcane = "ARCANE_SP", nature = "NATURE_SP", holy = "HOLY_SP",
}

local function IsTemporaryOrProcLine(lower)
    return lower:find("for %d+%s*sec")
        or lower:find("when struck")
        or lower:find("when hit")
        or lower:find("have a chance")
        or lower:find("has a %d*%%?%s*chance")
        or lower:find("chance on ")
        or lower:find("on melee")
        or lower:find("on spell")
        or lower:find("on ranged")
end

-- Parse a passive Equip: or (N) Set: stat line into targetStats; returns true if any stat matched.
local function ParsePassiveStatLine(lower, targetStats)
    local matchedStat = false

    -- 1. Split Healing + Damage ("Increases healing done by up to 67 and damage done by up to 22 for all magical spells and effects.")
    local splitHeal, splitDmg = lower:match("healing done by up to (%d+) and damage done by up to (%d+)")
    if splitHeal and splitDmg then
        local hVal, dVal = tonumber(splitHeal), tonumber(splitDmg)
        targetStats.HEAL = math.max(targetStats.HEAL or 0, hVal or 0)
        targetStats.SP   = math.max(targetStats.SP   or 0, dVal or 0)
        matchedStat = true
    end

    -- 2. Combined Spell Damage & Healing ("Increases damage and healing done by magical spells and effects by up to 22.")
    if not matchedStat then
        local spVal = lower:match("damage and healing done by magical spells.-by up to (%d+)")
                   or lower:match("increases spell power by (%d+)")
        if spVal then
            local val = tonumber(spVal)
            if val then
                targetStats.SP   = math.max(targetStats.SP   or 0, val)
                targetStats.HEAL = math.max(targetStats.HEAL or 0, val)
            end
            matchedStat = true
        end
    end

    -- 2b. Pure Spell Damage ("Increases damage done by magical spells and effects by up to 9.")
    if not matchedStat then
        local pureDmg = lower:match("increases damage done by magical spells.-by up to (%d+)")
        if pureDmg then
            local val = tonumber(pureDmg)
            if val then
                targetStats.SP = math.max(targetStats.SP or 0, val)
            end
            matchedStat = true
        end
    end

    -- 3. Pure Healing ("Increases healing done by spells and effects by up to 44.")
    if not matchedStat then
        local healVal = lower:match("increases healing done by spells.-by up to (%d+)")
        if healVal then
            targetStats.HEAL = math.max(targetStats.HEAL or 0, tonumber(healVal) or 0)
            matchedStat = true
        end
    end

    -- 4. School-specific spell damage (single or dual school, e.g. "Shadow spells" or "Frost and Shadow spells")
    if not matchedStat then
        local dualA, dualB, dualVal = lower:match("damage done by (%a+) and (%a+) spells and effects by up to (%d+)")
        if dualA and dualB and dualVal then
            local v = tonumber(dualVal)
            local kA, kB = SCHOOL_SP_KEYS[dualA], SCHOOL_SP_KEYS[dualB]
            if v and (kA or kB) then
                if kA then targetStats[kA] = math.max(targetStats[kA] or 0, v) end
                if kB then targetStats[kB] = math.max(targetStats[kB] or 0, v) end
                matchedStat = true
            end
        else
            local scName, scVal = lower:match("damage done by (%a+) spells and effects by up to (%d+)")
            local scKey = scName and SCHOOL_SP_KEYS[scName]
            if scKey and scVal then
                local v = tonumber(scVal)
                if v then
                    targetStats[scKey] = math.max(targetStats[scKey] or 0, v)
                    matchedStat = true
                end
            end
        end
    end

    -- 5. Hit % ("Improves your chance to hit with spells by 1%." vs physical/generic "chance to hit by 1%.")
    local hitPct = lower:match("chance to hit.-by (%d+%.?%d*)%%")
    if hitPct then
        local v = tonumber(hitPct) or 0
        if lower:find("with spells") or lower:find("spell hit") then
            targetStats.SPELL_HIT = math.max(targetStats.SPELL_HIT or 0, v)
        else
            targetStats.HIT = math.max(targetStats.HIT or 0, v)
        end
        matchedStat = true
    end

    -- 6. Crit % ("Improves your chance to get a critical strike with spells by 1%." vs physical/generic)
    local critPct = lower:match("critical strike.-by (%d+%.?%d*)%%")
    if critPct then
        local v = tonumber(critPct) or 0
        if lower:find("with spells") or lower:find("spell critical") then
            targetStats.SPELL_CRIT = math.max(targetStats.SPELL_CRIT or 0, v)
        else
            targetStats.CRIT = math.max(targetStats.CRIT or 0, v)
        end
        matchedStat = true
    end

    -- 7. Haste % ("Increases your attack and casting speed by 1%." — NEVER match mount/movement/run/swim speed!)
    if not (lower:find("mount speed") or lower:find("movement speed") or lower:find("run speed") or lower:find("swim speed")) then
        local hastePct = lower:match("attack and casting speed by (%d+%.?%d*)%%")
                      or lower:match("attack speed by (%d+%.?%d*)%%")
                      or lower:match("casting speed by (%d+%.?%d*)%%")
                      or lower:match("haste.-by (%d+%.?%d*)%%")
        if hastePct then
            targetStats.HASTE = math.max(targetStats.HASTE or 0, tonumber(hastePct) or 0)
            matchedStat = true
        end
    end

    -- 8. Attack Power / Ranged AP / Feral AP (exclude situational Undead/Demon AP!)
    local isSituationalAP = lower:find("when fighting") or lower:find("against ")
    if not isSituationalAP then
        if lower:find("forms only") or lower:find("cat, bear") then
            local fapVal = lower:match("%+(%d+) attack power") or lower:match("attack power by (%d+)")
            if fapVal then
                targetStats.FERAL_AP = math.max(targetStats.FERAL_AP or 0, tonumber(fapVal) or 0)
                matchedStat = true
            end
        else
            local rapVal = lower:match("ranged attack power by (%d+)") or lower:match("%+(%d+) ranged attack power")
            if rapVal then
                targetStats.RAP = math.max(targetStats.RAP or 0, tonumber(rapVal) or 0)
                matchedStat = true
            else
                local apVal = lower:match("attack power by (%d+)") or lower:match("%+(%d+) attack power")
                if apVal then
                    targetStats.AP = math.max(targetStats.AP or 0, tonumber(apVal) or 0)
                    matchedStat = true
                end
            end
        end
    end

    -- 9. MP5 ("Restores 5 Mana per 5 sec.")
    local mp5Val = lower:match("restores (%d+) mana per 5 sec")
    if mp5Val then
        targetStats.MP5 = math.max(targetStats.MP5 or 0, tonumber(mp5Val) or 0)
        matchedStat = true
    end

    -- 10. Defense / Dodge / Parry / Block % / Block Value / Armor
    local defVal = lower:match("increased defense %+(%d+)") or lower:match("increases defense by (%d+)") or lower:match("%+(%d+) defense")
    if defVal then
        targetStats.DEFENSE = math.max(targetStats.DEFENSE or 0, tonumber(defVal) or 0)
        matchedStat = true
    end
    local dodgeVal = lower:match("chance to dodge.-by (%d+%.?%d*)%%")
    if dodgeVal then
        targetStats.DODGE = math.max(targetStats.DODGE or 0, tonumber(dodgeVal) or 0)
        matchedStat = true
    end
    local parryVal = lower:match("chance to parry.-by (%d+%.?%d*)%%")
    if parryVal then
        targetStats.PARRY = math.max(targetStats.PARRY or 0, tonumber(parryVal) or 0)
        matchedStat = true
    end
    local blkPct = lower:match("chance to block.-by (%d+%.?%d*)%%")
    if blkPct then
        targetStats.BLOCK_CHANCE = math.max(targetStats.BLOCK_CHANCE or 0, tonumber(blkPct) or 0)
        matchedStat = true
    end
    local bvVal = lower:match("block value.-by (%d+)")
    if bvVal then
        targetStats.BLOCK_VALUE = math.max(targetStats.BLOCK_VALUE or 0, tonumber(bvVal) or 0)
        matchedStat = true
    end
    local armVal = lower:match("%+(%d+) armor") or lower:match("increases armor by (%d+)")
    if armVal then
        targetStats.ARMOR = math.max(targetStats.ARMOR or 0, tonumber(armVal) or 0)
        matchedStat = true
    end

    -- 11. Flat primary stats & resistances (common on Classic / Forever set bonuses)
    local flatMap = {
        { pat = "%+(%d+) strength",  key = "STR" },
        { pat = "%+(%d+) agility",   key = "AGI" },
        { pat = "%+(%d+) stamina",   key = "STA" },
        { pat = "%+(%d+) intellect", key = "INT" },
        { pat = "%+(%d+) spirit",    key = "SPI" },
    }
    for _, entry in ipairs(flatMap) do
        local fv = lower:match(entry.pat)
        if fv then
            targetStats[entry.key] = math.max(targetStats[entry.key] or 0, tonumber(fv) or 0)
            matchedStat = true
        end
    end
    local allRes = lower:match("%+(%d+) to all resistances") or lower:match("all resistances by (%d+)")
    if allRes then
        local rv = tonumber(allRes) or 0
        for _, rk in ipairs({ "FIRE_RES", "NATURE_RES", "FROST_RES", "SHADOW_RES", "ARCANE_RES" }) do
            targetStats[rk] = math.max(targetStats[rk] or 0, rv)
        end
        matchedStat = true
    end

    return matchedStat
end

local function ParseTooltipData(link, result)
    if not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then
        return
    end

    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if not ok or not data or not data.lines then
        return
    end

    local isRanged = (result.equipLoc == "INVTYPE_RANGED" or result.equipLoc == "INVTYPE_RANGEDRIGHT" or result.equipLoc == "INVTYPE_THROWN")

    for _, line in ipairs(data.lines) do
        local left = line.leftText or ""
        local right = line.rightText or ""
        local lower = left:lower()

        -- Detect live Reputation & PvP Rank requirements directly from WoW Forever tooltips!
        -- e.g., "Requires Silverwing Sentinels - Revered", "Requires The League of Arathor - Honored", "Requires Knight-Lieutenant"
        local repFaction, repStanding = left:match("^Requires%s+(.+)%s+%-%s+(Neutral|Friendly|Honored|Revered|Exalted)$")
        if repFaction and repStanding then
            result.repRequirement = repFaction .. " (" .. repStanding .. ")"
        elseif left:find("^Requires ") and not lower:find("^requires level") and not lower:find("^requires %a+ %(%d+%)") then
            -- Catch PvP Rank requirements ("Requires Sergeant", "Requires Knight-Lieutenant", "Requires Rank 7", etc.)
            local reqBody = left:match("^Requires%s+(.+)$")
            if reqBody and (reqBody:find("Rank") or reqBody:find("Private") or reqBody:find("Corporal")
                or reqBody:find("Sergeant") or reqBody:find("Master Sergeant") or reqBody:find("Knight")
                or reqBody:find("Commander") or reqBody:find("Marshal") or reqBody:find("Scout")
                or reqBody:find("Grunt") or reqBody:find("Stone Guard") or reqBody:find("Blood Guard")
                or reqBody:find("Legionnaire") or reqBody:find("Centurion") or reqBody:find("Champion")
                or reqBody:find("General") or reqBody:find("Warlord")) then
                result.pvpRequirement = reqBody
            end
        end

        -- Detect class-locked items ("Classes: Mage" / "Classes: Warrior, Paladin") regardless of color
        -- so BiS View and PartySync never recommend another class's tier or PvP set.
        if lower:find("^classes:") then
            local clsList = lower:match("^classes:%s*(.+)$")
            if clsList then
                result.allowedClasses = result.allowedClasses or {}
                for word in clsList:gmatch("[a-z]+") do
                    local cf = CLASS_NAME_TO_FILE[word]
                    if cf then
                        result.allowedClasses[cf] = true
                    end
                end
            end
        end

        -- Detect red unusable lines (wrong armor/weapon skill, wrong class, or level too high)
        if IsRedColor(line.rightColor) and right ~= "" then
            result.unusableReason = right
        elseif IsRedColor(line.leftColor) and left ~= "" then
            if lower:find("requires level") then
                result.levelTooHigh = true
            elseif lower:find("classes:") then
                result.unusableReason = left
            elseif lower:find("^requires ") and not result.repRequirement and not result.pvpRequirement then
                result.unusableReason = left
            end
        end

        -- Detect item set membership ("Devilsaur Armor (2/2)", "Vestments of Prophecy (3/8)")
        local sName, sCur, sMax = left:match("^(.+)%s+%((%d+)/(%d+)%)$")
        if sName and sCur and sMax and tonumber(sMax) and tonumber(sMax) >= 2 and tonumber(sMax) <= 10 then
            result.setName = sName:match("^%s*(.-)%s*$")
            result.setEquipped = tonumber(sCur) or 0
            result.setTotal = tonumber(sMax) or 0
        end

        -- Unique-Equipped detection
        if left:find("Unique%-Equipped") or left == "Unique" then
            result.isUnique = true
        end

        -- Weapon speed ("Speed 3.40")
        local speedStr = right:match("Speed%s+(%d+%.?%d*)") or left:match("Speed%s+(%d+%.?%d*)")
        if speedStr then
            local spd = tonumber(speedStr)
            if spd and spd > 0 then
                if isRanged then result.stats.RANGED_SPEED = spd else result.stats.WEAPON_SPEED = spd end
            end
        end

        -- Weapon min - max damage ("82 - 124 Damage")
        local minD, maxD = left:match("(%d+)%s*%-%s*(%d+)%s+Damage")
        if minD and maxD then
            result.weaponMin = tonumber(minD)
            result.weaponMax = tonumber(maxD)
        end

        -- Weapon DPS ("(30.3 damage per second)")
        local dpsStr = lower:match("%((%d+%.?%d*)%s+damage per second%)")
        if dpsStr then
            local dps = tonumber(dpsStr)
            if dps and dps > 0 then
                if isRanged then result.stats.RANGED_DPS = dps else result.stats.WEAPON_DPS = dps end
            end
        end

        -- Parse Equip: / (N) Set: / Use: / Chance on hit: lines (CASE-INSENSITIVE!)
        if lower:find("^equip:") then
            -- Never parse temporary/conditional Equip: procs (e.g. Argent Defender's "50% block for 10 sec"
            -- or "have a chance to increase ... for X sec") as permanent passive stats!
            if IsTemporaryOrProcLine(lower) then
                table.insert(result.specialEffects, left)
            else
                local matchedStat = ParsePassiveStatLine(lower, result.stats)
                if not matchedStat then
                    table.insert(result.specialEffects, left)
                end
            end
        elseif lower:find("^%(%d+%)%s*set:") then
            local reqStr, bodyText = left:match("^%((%d+)%)%s*[Ss][Ee][Tt]:%s*(.+)$")
            local reqNum = tonumber(reqStr)
            if reqNum and bodyText and bodyText ~= "" then
                local bodyLower = bodyText:lower()
                local bonusStats = {}
                local hasStats = false
                if not IsTemporaryOrProcLine(bodyLower) then
                    hasStats = ParsePassiveStatLine(bodyLower, bonusStats)
                end
                table.insert(result.setBonuses, {
                    req       = reqNum,
                    stats     = bonusStats,
                    hasStats  = hasStats,
                    text      = left,
                    shortText = bodyText,
                })
            end
        elseif lower:find("^use:") then
            local evaluated = ParseOnUseEffect(lower, result)
            if not evaluated then
                table.insert(result.specialEffects, left)
            end
        elseif lower:find("^chance on hit:") then
            table.insert(result.specialEffects, left)
        end
    end
end

-- Check if a specific class + level can equip this item (used for both player and party members!)
function SE.CanClassEquip(item, classFile, charLevel, allowHigherLevel)
    if not item or not classFile then return false, "Invalid item" end
    charLevel = charLevel or 60

    if item.allowedClasses and not item.allowedClasses[classFile] then
        return false, "Wrong class"
    end

    if (not allowHigherLevel) and item.reqLevel and item.reqLevel > charLevel then
        return false, "Requires Level " .. tostring(item.reqLevel)
    end

    local loc = item.equipLoc

    if item.itemType == "Armor" and item.itemSubType then
        local sub = item.itemSubType
        if loc ~= "INVTYPE_CLOAK" and loc ~= "INVTYPE_NECK" and loc ~= "INVTYPE_FINGER"
           and loc ~= "INVTYPE_TRINKET" and loc ~= "INVTYPE_HOLDABLE" and sub ~= "Miscellaneous" then
            local allowed = CLASS_ARMOR_PROF[classFile]
            if allowed and not allowed[sub] then
                return false, "Cannot wear " .. sub
            end
            if (classFile == "HUNTER" or classFile == "SHAMAN") and sub == "Mail" and charLevel < 40 then
                return false, "Mail unlocks at level 40"
            end
            if (classFile == "WARRIOR" or classFile == "PALADIN") and sub == "Plate" and charLevel < 40 then
                return false, "Plate unlocks at level 40"
            end
        end
    end

    if item.itemType == "Weapon" and item.itemSubType then
        local allowedWep = CLASS_WEAPON_PROF[classFile]
        if allowedWep and not allowedWep[item.itemSubType] then
            return false, "Cannot use " .. item.itemSubType
        end
        if item.itemSubType == "Polearms" and charLevel < 20 then
            return false, "Requires Level 20 for Polearms"
        end
    end

    return true, nil
end

-- Check if the player's class can actually equip this item (blocks Shields/Plate/etc. on Priest!)
-- When allowHigherLevel is true (browsing Upcoming / Pre-BiS / 60 BiS), future-unlockable proficiencies
-- (e.g. Plate/Mail at 40, Polearms at 20, untrained weapon types) are evaluated via CanClassEquip at effectiveLevel.
function SE.CanPlayerEquip(item, allowHigherLevel, effectiveLevel)
    if not item then return false, "Invalid item" end
    local pLvl = GSF.GetPlayerLevel()
    local effLvl = effectiveLevel or (allowHigherLevel and math.max(pLvl, item.reqLevel or pLvl) or pLvl)
    local canClass, classReason = SE.CanClassEquip(item, GSF.GetPlayerClass(), effLvl, allowHigherLevel)
    if not canClass then
        return false, classReason
    end
    if item.unusableReason then
        if not allowHigherLevel then
            return false, item.unusableReason
        end
        -- In future/BiS browsing, still block explicit class/profession/faction restrictions
        local rLower = item.unusableReason:lower()
        if rLower:find("classes:") or rLower:find("^requires ") then
            return false, item.unusableReason
        end
    end
    return true, nil
end

-- Extract full structured item data
function SE.Extract(link, forceIncludeEnchants)
    if not link then return nil end

    local strip = (not forceIncludeEnchants) and (GearSimForeverDB and GearSimForeverDB.stripEnchants ~= false)
    local evalLink = strip and SE.StripEnchantFromLink(link) or link

    local cached = itemCache[evalLink]
    if cached then
        return cached
    end

    local itemID = SE.GetItemIDFromLink(evalLink)
    local name, _, quality, itemLevel, reqLevel, itemType, itemSubType, _, equipLoc, icon, _, _, _, bindType = GSF.API.GetItemInfo(evalLink)
    if not name then
        if itemID then
            GSF.API.RequestLoadItemDataByID(itemID)
        end
        return nil
    end
    if not equipLoc or equipLoc == "" then
        return nil -- Loaded, just not equippable (never spam RequestLoadItemDataByID for potions/food/reagents!)
    end

    local result = {
        itemID           = itemID,
        link             = link,
        evalLink         = evalLink,
        name             = name,
        quality          = quality or 1,
        itemLevel        = itemLevel or 1,
        reqLevel         = reqLevel or 1,
        itemType         = itemType,
        itemSubType      = itemSubType,
        equipLoc         = equipLoc,
        icon             = icon,
        bindType         = bindType or 0, -- 1 = BoP, 2 = BoE
        isUnique         = false,
        unusableReason   = nil,
        levelTooHigh     = false,
        weaponMin        = nil,
        weaponMax        = nil,
        stats            = {},
        setBonuses       = {},
        specialEffects   = {},
        evaluatedEffects = {},
    }

    -- 1. Pull Blizzard API stats (converting ratings to real %)
    local rawStats = GSF.API.GetItemStats(evalLink)
    if rawStats then
        local isRanged = (equipLoc == "INVTYPE_RANGED" or equipLoc == "INVTYPE_RANGEDRIGHT" or equipLoc == "INVTYPE_THROWN")
        for apiKey, val in pairs(rawStats) do
            if type(val) == "number" and val ~= 0 then
                if apiKey == "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" then
                    if isRanged then
                        result.stats.RANGED_DPS = val
                    else
                        result.stats.WEAPON_DPS = val
                    end
                else
                    local mapping = API_STAT_MAP[apiKey]
                    if mapping then
                        local finalVal = mapping.rating and RatingToPercent(mapping.rating, val) or val
                        -- Avoid double-counting unified Hit/Crit/Haste or duplicate SP/HEAL API keys
                        if mapping.rating or mapping.key == "SP" or mapping.key == "HEAL" then
                            result.stats[mapping.key] = math.max(result.stats[mapping.key] or 0, finalVal)
                        else
                            result.stats[mapping.key] = (result.stats[mapping.key] or 0) + finalVal
                        end
                    end
                end
            end
        end
    end

    -- 2. Enrich with tooltip data (exact Equip % lines, split Heal/SP, weapon speed, On-Use valuation, usability)
    ParseTooltipData(evalLink, result)

    -- Guard against AP + RAP double-counting when Blizzard API returns generic AP under both keys
    if (result.stats.AP or 0) > 0 and (result.stats.RAP or 0) > 0 and result.stats.AP == result.stats.RAP then
        result.stats.RAP = nil
    end

    itemCache[evalLink] = result
    return result
end

GSF.RegisterCallback("PROFILE_CHANGED", function()
    SE.ClearCache()
end)

GSF.RegisterCallback("GEAR_CHANGED", function(equipChanged)
    if equipChanged then
        SE.ClearCache() -- Keeps dynamic setEquipped counts fresh!
    end
end)

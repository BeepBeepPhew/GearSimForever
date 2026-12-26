#!/usr/bin/env python3
"""
Generate EnchantDB.lua for GearSimForever directly from wowsims/forever's db.json.
Produces a compact, live-scorable enchant database (including WoW Forever custom enchants,
2H/Shield restrictions, budget/endgame tiers, and itemID lookups for enchant tooltips).
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DB_PATH = ROOT / "tools" / "cache" / "db.json"
OUT_PATH = ROOT / "EnchantDB.lua"

# Map proto Stat enum index -> GearSimForever stat key & unit divisor
# (Hit=10/%, Crit=14/%, Haste=10/%, Defense=1.5/def, Dodge=12/%, Parry=15/%, Block=5/%)
PROTO_STAT_MAP = {
    0:  ("STR",          1.0),
    1:  ("AGI",          1.0),
    2:  ("STA",          1.0),
    3:  ("INT",          1.0),
    4:  ("HEAL",         1.0),
    5:  ("SP",           1.0),
    6:  ("SP",           1.0),  # Arcane dmg (school-tagged below)
    7:  ("SP",           1.0),  # Fire dmg
    8:  ("SP",           1.0),  # Frost dmg
    9:  ("SP",           1.0),  # Holy dmg
    10: ("SP",           1.0),  # Nature dmg
    11: ("SP",           1.0),  # Shadow dmg
    13: ("SPI",          1.0),
    14: ("AP",           1.0),
    15: ("RAP",          1.0),
    17: ("HIT",          10.0),
    18: ("CRIT",         14.0),
    19: ("HASTE",        10.0),
    22: ("DEFENSE",      1.5),
    23: ("BLOCK_CHANCE", 5.0),
    24: ("BLOCK_VALUE",  1.0),
    25: ("DODGE",        12.0),
    26: ("PARRY",        15.0),
    27: ("ARMOR",        1.0),
    28: ("ARMOR",        1.0),  # BonusArmor
    29: ("STA",          10.0), # +Health -> equivalent Stamina (10 HP = 1 Sta)
    31: ("MP5",          1.0),
    32: ("ARCANE_RES",   1.0),
    33: ("FIRE_RES",     1.0),
    34: ("FROST_RES",    1.0),
    35: ("NATURE_RES",   1.0),
    36: ("SHADOW_RES",   1.0),
    37: ("WEAPON_DPS",   2.6),  # +Flat weapon dmg -> approx DPS
}

# Curated estimated stats for iconic proc / scope / utility enchants whose db.json stats[] are empty
SPECIAL_ENCHANT_STATS = {
    30:   {"RANGED_DPS": 0.35},  # Crude Scope (+1 dmg)
    32:   {"RANGED_DPS": 0.70},  # Standard Scope (+2 dmg)
    33:   {"RANGED_DPS": 1.05},  # Accurate Scope (+3 dmg)
    663:  {"RANGED_DPS": 1.75},  # Deadly Scope (+5 dmg)
    664:  {"RANGED_DPS": 2.45},  # Sniper Scope (+7 dmg)
    2523: {"HIT": 3.0},          # Biznicks 247x128 Accurascope (+3% Ranged Hit)
    803:  {"WEAPON_DPS": 3.8},   # Fiery Weapon (~40 fire proc @ 6 PPM)
    1900: {"STR": 33.0},         # Crusader (+100 Str ~33% uptime)
    7940: {"STR": 48.0},         # Grand Crusader (Forever upgrade)
    1898: {"STR": 18.0},         # Lifestealing (~30 shadow dmg + heal)
    911:  {"SPEED": 4.0},        # Minor Speed (+4% movement speed on WoW Forever)
}

# Enchant keywords that indicate endgame / expensive (60+) enchants vs budget/leveling enchants
EXPENSIVE_KEYWORDS = (
    "crusader", "spell power", "healing power", "superior", "mighty", "major",
    "biznicks", "sniper", "saf-t", "arcanum", "mantle of the dawn", "presence of sight",
    "prophetic", "falcons", "syncretist", "hoodoo", "vodou", "zandalar",
    "naxxramas", "scourge", "might of the scourge", "power of the scourge",
    "fortitude of the scourge", "resilience of the scourge", "critical strike",
)

# Direct 1:1 PseudoStat enum indices from proto/common.proto (already in % units)
PSEUDO_DIRECT_MAP = {
    4:  "DODGE",         # PseudoStatDodgePercent
    5:  "PARRY",         # PseudoStatParryPercent
    16: "BLOCK_CHANCE",  # PseudoStatBlockPercent
}

# Role-split PseudoStat groups: (melee_idx, ranged_idx, spell_idx) -> GSF stat key
PSEUDO_ROLE_GROUPS = (
    ("HIT",   12, 24, 13),  # MeleeHitPercent, RangedHitPercent, SpellHitPercent
    ("CRIT",  14, 25, 15),  # MeleeCritPercent, RangedCritPercent, SpellCritPercent
    ("HASTE", 20, 21, 22),  # MeleeHastePercent, RangedHastePercent, SpellHastePercent
)


CLASS_ID_TO_FILE = {
    1: "WARRIOR", 2: "PALADIN", 3: "HUNTER", 4: "ROGUE",
    5: "PRIEST", 7: "SHAMAN", 8: "MAGE", 9: "WARLOCK", 11: "DRUID",
}


def lua_escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ").replace("\r", "")


def clean_name(name: str) -> str:
    for prefix in (
        "Enchant Chest - ", "Enchant Bracer - ", "Enchant Gloves - ", "Enchant Boots - ",
        "Enchant Cloak - ", "Enchant Weapon - ", "Enchant 2H Weapon - ", "Enchant Shield - ",
        "Enchant Necklace - ", "Enchant: ",
    ):
        if name.startswith(prefix):
            return name[len(prefix):]
    return name


def main():
    data = json.loads(DB_PATH.read_text(encoding="utf-8"))
    enchs = data.get("enchants", [])

    records = []
    seen = set()

    for e in enchs:
        eid = e.get("effectId")
        stype = e.get("type")
        name = e.get("name") or ""
        if not eid or not stype or not name:
            continue
        # Skip profession-skill-only enchants (Mining/Herbalism/Skinning/Fishing/Riding)
        low = name.lower()
        if any(k in low for k in ("mining", "herbalism", "skinning", "fishing", "riding", "beastslaying", "demonslaying", "elemental slayer", "winter's might")):
            continue

        # Extract stats (and detect single-school spell damage enchants)
        SCHOOL_IDX = {6: "ARCANE", 7: "FIRE", 8: "FROST", 9: "HOLY", 10: "NATURE", 11: "SHADOW"}
        stats = {}
        school_tag = None
        role_tag = None
        unit_stats = e.get("unitStats") or {}
        raw_stats = unit_stats.get("stats") or e.get("stats") or []
        for idx, val in enumerate(raw_stats):
            if val and idx in PROTO_STAT_MAP:
                sk, div = PROTO_STAT_MAP[idx]
                v = round(float(val) / div, 2)
                if v > 0:
                    stats[sk] = round(stats.get(sk, 0.0) + v, 2)
                    if idx in SCHOOL_IDX:
                        school_tag = SCHOOL_IDX[idx]

        # Extract pseudoStats (Arcanum of Rapidity, Minor Haste, Counterweight, Scopes, ZG/Naxx %, Dodge/Block)
        raw_pseudo = unit_stats.get("pseudoStats") or []
        for idx, sk in PSEUDO_DIRECT_MAP.items():
            if idx < len(raw_pseudo) and raw_pseudo[idx]:
                v = round(float(raw_pseudo[idx]), 2)
                if v > 0:
                    stats[sk] = round(stats.get(sk, 0.0) + v, 2)

        for sk, m_idx, r_idx, s_idx in PSEUDO_ROLE_GROUPS:
            mv = float(raw_pseudo[m_idx]) if m_idx < len(raw_pseudo) and raw_pseudo[m_idx] else 0.0
            rv = float(raw_pseudo[r_idx]) if r_idx < len(raw_pseudo) and raw_pseudo[r_idx] else 0.0
            sv = float(raw_pseudo[s_idx]) if s_idx < len(raw_pseudo) and raw_pseudo[s_idx] else 0.0
            best_v = round(max(mv, rv, sv), 2)
            if best_v > 0:
                stats[sk] = round(stats.get(sk, 0.0) + best_v, 2)
                has_m, has_r, has_s = mv > 0, rv > 0, sv > 0
                if has_m and not has_r and not has_s:
                    role_tag = "MELEE"
                elif has_r and not has_m and not has_s:
                    role_tag = "RANGED"
                elif has_s and not has_m and not has_r:
                    role_tag = "CASTER"
                elif (has_m or has_r) and not has_s:
                    role_tag = "PHYS"

        if not stats and eid in SPECIAL_ENCHANT_STATS:
            stats = dict(SPECIAL_ENCHANT_STATS[eid])

        if not stats:
            continue

        # Deduplicate by (stype, eid, enchantType)
        etype = e.get("enchantType") or 0  # 1 = 2H only, 2 = Shield only, 5 = Off-Hand Holdable
        dedup_key = (stype, eid, etype)
        if dedup_key in seen:
            continue
        seen.add(dedup_key)

        item_id = e.get("itemId") or 0
        spell_id = e.get("spellId") or 0
        phase = e.get("phase") or 1
        cls_list = e.get("classAllowlist") or []
        cls_tag = CLASS_ID_TO_FILE.get(cls_list[0]) if len(cls_list) == 1 else None
        # Determine if budget-friendly (suitable while leveling < 60)
        is_endgame = any(k in low for k in EXPENSIVE_KEYWORDS) or (phase > 1)
        if eid in (803, 911, 30, 32, 33, 663):
            is_endgame = False

        records.append((eid, item_id, spell_id, stype, etype, clean_name(name), stats, 1 if is_endgame else 0, school_tag, cls_tag, phase, role_tag))

    lines = [
        "-- GearSimForever: WoW Forever Enchant Database & Dynamic Scorer",
        f"-- Auto-generated from github.com/wowsims/forever db.json ({len(records)} scorable enchants).",
        "local _, GSF = ...",
        "",
        "GSF.EnchantDB = {}",
        "local EDB = GSF.EnchantDB",
        "",
        "-- Fields: id (effectId), item (itemId), sp (spellId), t (slotType), et (0=any,1=2H,2=Shield,5=Holdable), sc (spell school), rl (role mask), cls (class), ph (phase>1), n (name), eg (1=endgame), st (stats)",
        "EDB.ENCHANTS = {",
    ]

    for eid, item_id, spell_id, stype, etype, name, stats, eg, sc, cls, ph, rl in records:
        st_parts = ",".join(f"{k}={v}" for k, v in sorted(stats.items()))
        et_part = f",et={etype}" if etype else ""
        it_part = f",item={item_id}" if item_id else ""
        sp_part = f",sp={spell_id}" if spell_id else ""
        eg_part = ",eg=1" if eg else ""
        sc_part = f',sc="{sc}"' if sc else ""
        rl_part = f',rl="{rl}"' if rl else ""
        cls_part = f',cls="{cls}"' if cls else ""
        ph_part = f",ph={ph}" if ph > 1 else ""
        lines.append(f'    {{id={eid}{it_part}{sp_part},t={stype}{et_part}{eg_part}{sc_part}{rl_part}{cls_part}{ph_part},n="{lua_escape(name)}",st={{{st_parts}}}}},')

    lines.extend([
        "}",
        "",
        "-- Index by slotType, by (slotType, effectId), by effectId, and by itemId",
        "local bySlotType = {}",
        "local bySlotAndID = {}",
        "local byEffectID = {}",
        "local byItemID = {}",
        "",
        "for _, rec in ipairs(EDB.ENCHANTS) do",
        "    bySlotType[rec.t] = bySlotType[rec.t] or {}",
        "    table.insert(bySlotType[rec.t], rec)",
        "    bySlotAndID[rec.t .. ':' .. rec.id] = rec",
        "    if not byEffectID[rec.id] then byEffectID[rec.id] = rec end",
        "    if rec.item and rec.item > 0 then byItemID[rec.item] = rec end",
        "end",
        "",
        "-- Map WoW inventory slotID -> db.json enchant slotType",
        "local SLOT_TO_ETYPE = {",
        "    [1]  = 1,  -- Head (Arcanums/Librams)",
        "    [2]  = 2,  -- Neck (Forever custom enchants!)",
        "    [3]  = 3,  -- Shoulder",
        "    [15] = 4,  -- Back",
        "    [5]  = 5,  -- Chest",
        "    [9]  = 6,  -- Wrist",
        "    [10] = 7,  -- Hands",
        "    [7]  = 1,  -- Legs (shares Libram/Arcanum pool with Head)",
        "    [8]  = 10, -- Feet",
        "    [16] = 13, -- Main Hand",
        "    [17] = 13, -- Off Hand / Shield",
        "    [18] = 14, -- Ranged (Scopes)",
        "}",
        "",
        "function EDB.GetEnchantIDFromLink(link)",
        "    if not link then return nil end",
        "    local enchStr = link:match('item:%d+:(%d+)')",
        "    local id = enchStr and tonumber(enchStr) or 0",
        "    return (id and id > 0) and id or nil",
        "end",
        "",
        "function EDB.GetByItemID(itemID)",
        "    return itemID and byItemID[itemID] or nil",
        "end",
        "",
        "local SHORT_STAT = {",
        "    STR = 'Str', AGI = 'Agi', STA = 'Sta', INT = 'Int', SPI = 'Spi',",
        "    AP = 'AP', RAP = 'RAP', SP = 'SP', HEAL = 'Heal', MP5 = 'MP5',",
        "    HIT = '% Hit', CRIT = '% Crit', HASTE = '% Haste', DEFENSE = 'Def',",
        "    DODGE = '% Dodge', PARRY = '% Parry', BLOCK_CHANCE = '% Block', BLOCK_VALUE = 'BV',",
        "    ARMOR = 'Armor', WEAPON_DPS = 'Wep DPS', RANGED_DPS = 'Rng DPS', SPEED = '% Move Speed',",
        "    FIRE_RES = 'FR', FROST_RES = 'FrR', NATURE_RES = 'NR', SHADOW_RES = 'SR', ARCANE_RES = 'AR',",
        "}",
        "",
        "function EDB.FormatStats(rec)",
        "    if not rec or not rec.st then return '' end",
        "    local parts = {}",
        "    for stat, val in pairs(rec.st) do",
        "        if type(val) == 'number' and val ~= 0 then",
        "            local lbl = SHORT_STAT[stat] or stat",
        "            local numStr = (math.abs(val - math.floor(val + 0.5)) < 0.05) and tostring(math.floor(val + 0.5)) or string.format('%.1f', val)",
        "            if lbl:sub(1, 1) == '%' then",
        "                table.insert(parts, '+' .. numStr .. lbl)",
        "            else",
        "                table.insert(parts, '+' .. numStr .. ' ' .. lbl)",
        "            end",
        "        end",
        "    end",
        "    table.sort(parts)",
        "    return table.concat(parts, ', ')",
        "end",
        "",
        "function EDB.GetSourceHint(rec)",
        "    if not rec then return 'Enchanting' end",
        "    local low = (rec.n or ''):lower()",
        "    if rec.t == 14 or low:find('scope') then return 'Engineering (Scope)' end",
        "    if low:find('amalgamation') or low:find('arcanum') or low:find('constitution') or low:find('voracity') or low:find('rumination') then",
        "        return 'Libram (Burning Steppes / Dire Maul)'",
        "    end",
        "    if low:find('animist') or low:find('presence of sight') or low:find('prophetic') or low:find('syncretist')",
        "       or low:find('hoodoo') or low:find('falcon') or low:find('vodou') or low:find(\"death's embrace\") or low:find('zandalar') then",
        "        return 'Zul\\'Gurub (Idol / Rep)'",
        "    end",
        "    if low:find('scourge') then return 'Naxxramas (Sapphiron)' end",
        "    if low:find('dawn') then return 'Argent Dawn (Reputation)' end",
        "    if low:find('armor kit') or low:find('patch') then return 'Leatherworking (Armor Kit)' end",
        "    if low:find('counterweight') then return 'Blacksmithing (Counterweight)' end",
        "    return 'Enchanting'",
        "end",
        "",
        "function EDB.GetCurrentEnchant(link, slotID)",
        "    local eid = EDB.GetEnchantIDFromLink(link)",
        "    if not eid then return nil, nil end",
        "    local stype = slotID and SLOT_TO_ETYPE[slotID]",
        "    local rec = (stype and bySlotAndID[stype .. ':' .. eid]) or byEffectID[eid]",
        "    return eid, rec",
        "end",
        "",
        "-- Spec -> primary spell school multipliers for school-specific enchants (e.g. Fire/Frost/Shadow Power)",
        "local SPEC_SCHOOLS = {",
        "    MAGE_FIRE          = { FIRE = 1.0 },",
        "    MAGE_FROST         = { FROST = 1.0 },",
        "    MAGE_ARCANE        = { ARCANE = 1.0 },",
        "    WARLOCK_AFFLICTION = { SHADOW = 1.0, FIRE = 0.25 },",
        "    WARLOCK_DEMONOLOGY = { SHADOW = 0.90, FIRE = 0.45 },",
        "    WARLOCK_DESTRUCTION = { FIRE = 0.85, SHADOW = 0.85 },",
        "    PRIEST_SHADOW      = { SHADOW = 1.0 },",
        "    PRIEST_DISC        = { HOLY = 0.50 },",
        "    PRIEST_HOLY        = { HOLY = 0.50 },",
        "    DRUID_BALANCE      = { ARCANE = 0.65, NATURE = 0.65 },",
        "    SHAMAN_ELEMENTAL   = { NATURE = 0.85, FIRE = 0.35 },",
        "    SHAMAN_ENHANCEMENT = { NATURE = 0.45, FIRE = 0.35 },",
        "    PALADIN_RET        = { HOLY = 0.70 },",
        "    PALADIN_PROT       = { HOLY = 0.85 },",
        "}",
        "",
        "function EDB.ScoreEnchant(rec, weights, specCfg, mode, slotID, classFile, specKey)",
        "    if not rec or not rec.st or not weights then return 0 end",
        "    local cf = classFile or GSF.GetPlayerClass()",
        "    if rec.cls and cf and rec.cls ~= cf then return 0 end",
        "    local role = (specCfg and specCfg.weaponRole) or 'CASTER'",
        "    local total = 0",
        "    for stat, val in pairs(rec.st) do",
        "        if stat == 'SPEED' then",
        "            -- Minor Speed (+8% move speed): valued in Leveling & PvP modes",
        "            if mode == 'LEVELING' or mode == 'PVP' then",
        "                local isCaster = (role == 'CASTER')",
        "                total = total + (isCaster and 14.0 or 26.0)",
        "            else",
        "                total = total + 4.0",
        "            end",
        "        elseif stat == 'WEAPON_DPS' then",
        "            if role ~= 'CASTER' and role ~= 'RANGED_STATSTICK' and role ~= 'FERAL_CAT' and role ~= 'FERAL_BEAR' then",
        "                local mult = (slotID == 17) and 0.55 or 1.0",
        "                total = total + (val * (weights.WEAPON_DPS or 0) * mult)",
        "            end",
        "        elseif stat == 'RANGED_DPS' then",
        "            if role == 'RANGED_STATSTICK' then",
        "                total = total + (val * (weights.RANGED_DPS or 0))",
        "            end",
        "        else",
        "            local w = weights[stat] or 0",
        "            if (stat == 'HIT' or stat == 'CRIT') and slotID == 18 and role ~= 'RANGED_STATSTICK' then",
        "                w = 0 -- Scopes only apply to ranged attacks",
        "            end",
        "            if rec.rl and (stat == 'HIT' or stat == 'CRIT' or stat == 'HASTE') then",
        "                if rec.rl == 'MELEE' and (role == 'CASTER' or role == 'RANGED_STATSTICK') then w = 0 end",
        "                if rec.rl == 'PHYS' and role == 'CASTER' then w = 0 end",
        "                if rec.rl == 'RANGED' and role ~= 'RANGED_STATSTICK' then w = 0 end",
        "                if rec.rl == 'CASTER' and role ~= 'CASTER' then w = 0 end",
        "            end",
        "            if stat == 'SP' and rec.sc then",
        "                local cf = classFile or GSF.GetPlayerClass()",
        "                local sk = specKey or GSF.GetActiveSpec()",
        "                local scMap = SPEC_SCHOOLS[(cf or '') .. '_' .. (sk or '')]",
        "                w = w * ((scMap and scMap[rec.sc]) or 0)",
        "            end",
        "            total = total + (val * w)",
        "        end",
        "    end",
        "    return total",
        "end",
        "",
        "-- Return { currentRec, currentScore, best, budget } for an equipped slot",
        "function EDB.GetRecommendationsForSlot(slotID, equipLoc, mode, specKey, currentLink)",
        "    local stype = SLOT_TO_ETYPE[slotID]",
        "    if not stype then return nil end",
        "    local pool = bySlotType[stype]",
        "    if not pool then return nil end",
        "",
        "    local classFile = GSF.GetPlayerClass()",
        "    mode = mode or GSF.GetActiveMode()",
        "    specKey = specKey or GSF.GetActiveSpec()",
        "    local specCfg = GSF.GetSpecConfig(classFile, specKey)",
        "    local weights = GSF.GetWeights(classFile, specKey, mode)",
        "    local pLvl = GSF.GetPlayerLevel()",
        "",
        "    -- Non-hunters cannot use Ranged Scopes",
        "    if slotID == 18 and (not specCfg or specCfg.weaponRole ~= 'RANGED_STATSTICK') then return nil end",
        "",
        "    local is2H = (equipLoc == 'INVTYPE_2HWEAPON')",
        "    local isShield = (equipLoc == 'INVTYPE_SHIELD')",
        "    local isHoldable = (equipLoc == 'INVTYPE_HOLDABLE')",
        "",
        "    local curID, curRec = EDB.GetCurrentEnchant(currentLink, slotID)",
        "    local curScore = curRec and EDB.ScoreEnchant(curRec, weights, specCfg, mode, slotID, classFile, specKey) or 0",
        "",
        "    local best, bestScore = nil, 0.25",
        "    local budget, budgetScore = nil, 0.25",
        "",
        "    local hideUnreleased = (not GearSimForeverDB) or (GearSimForeverDB.hideUnreleasedEnchants ~= false)",
        "    for _, rec in ipairs(pool) do",
        "        local ok = true",
        "        if hideUnreleased and (rec.ph or 1) > 1 then ok = false end",
        "        if rec.cls and rec.cls ~= classFile then ok = false end",
        "        if stype == 13 then",
        "            if isShield then",
        "                ok = (rec.et == 2)",
        "            elseif isHoldable then",
        "                ok = (rec.et == 5)",
        "            else",
        "                if rec.et == 2 or rec.et == 5 then ok = false end",
        "                if rec.et == 1 and not is2H then ok = false end",
        "            end",
        "        end",
        "        if ok then",
        "            local sc = EDB.ScoreEnchant(rec, weights, specCfg, mode, slotID, classFile, specKey)",
        "            if sc > bestScore then",
        "                bestScore = sc",
        "                best = rec",
        "            end",
        "            if (not rec.eg or rec.eg == 0) and sc > budgetScore then",
        "                budgetScore = sc",
        "                budget = rec",
        "            end",
        "        end",
        "    end",
        "",
        "    if not best then return nil end",
        "    if budget and budget.id == best.id then budget = nil end",
        "    if pLvl >= 60 then budget = nil end",
        "",
        "    return {",
        "        currentID    = curID,",
        "        currentRec   = curRec,",
        "        currentScore = curScore,",
        "        best         = best,",
        "        bestScore    = bestScore,",
        "        bestDelta    = bestScore - curScore,",
        "        budget       = budget,",
        "        budgetScore  = budgetScore,",
        "        budgetDelta  = budget and (budgetScore - curScore) or 0,",
        "    }",
        "end",
        "",
        "-- Subtle summary of worthwhile unenchanted slots (Rare+ items or Level 55+)",
        "function EDB.GetMissingEnchantSummary(mode, specKey)",
        "    local pLvl = GSF.GetPlayerLevel()",
        "    local missingCount = 0",
        "    local totalGain = 0",
        "    local missingSlots = {}",
        "    for slotID, _ in pairs(SLOT_TO_ETYPE) do",
        "        local link = GetInventoryItemLink('player', slotID)",
        "        if link and not EDB.GetEnchantIDFromLink(link) then",
        "            local _, _, quality, _, _, _, _, _, equipLoc = GSF.API.GetItemInfo(link)",
        "            if (quality and quality >= 3) or pLvl >= 55 then",
        "                local recInfo = EDB.GetRecommendationsForSlot(slotID, equipLoc, mode, specKey, link)",
        "                if recInfo and recInfo.best and recInfo.bestScore >= 1.0 then",
        "                    missingCount = missingCount + 1",
        "                    totalGain = totalGain + recInfo.bestScore",
        "                    table.insert(missingSlots, { slotID = slotID, best = recInfo.best.n, pts = recInfo.bestScore })",
        "                end",
        "            end",
        "        end",
        "    end",
        "    return missingCount, totalGain, missingSlots",
        "end",
        "",
    ])

    OUT_PATH.write_text("\n".join(lines), encoding="utf-8")
    print(f"Generated {OUT_PATH} with {len(records)} scorable enchants.")


if __name__ == "__main__":
    main()

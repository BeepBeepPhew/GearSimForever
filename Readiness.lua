-- GearSimForever: Level-Relative Gear Readiness & 1-60 Progression Scale
-- Scale-invariant: compares your live equipped gear against calibrated WoW Forever
-- level benchmarks scored with your ACTIVE spec & mode weights (zero GearScore toxicity,
-- zero server queries, works cleanly for all classes/specs across levels 1-60 + Raid).
local _, GSF = ...

GSF.Readiness = {}
local RD = GSF.Readiness

-- Calibrated against WoW Forever db.json Rare (blue) item medians across levels 1-60
-- Level 65 represents typical Level 60 Raid (MC/BWL/AQ) tier.
local CURVE_PRIM = {
    { 1, 0.0 }, { 5, 0.5 }, { 10, 6.0 }, { 15, 11.5 }, { 20, 16.5 },
    { 30, 23.5 }, { 40, 28.0 }, { 48, 34.0 }, { 55, 40.0 },
    { 60, 44.0 }, { 65, 55.0 },
}

local CURVE_SP = {
    { 1, 0.0 }, { 22, 0.0 }, { 30, 5.0 }, { 40, 12.5 },
    { 48, 16.0 }, { 55, 20.0 }, { 60, 25.0 }, { 65, 38.0 },
}

local CURVE_HEAL = {
    { 1, 0.0 }, { 22, 0.0 }, { 30, 8.0 }, { 40, 18.0 },
    { 48, 24.0 }, { 55, 32.0 }, { 60, 40.0 }, { 65, 58.0 },
}

local CURVE_AP = {
    { 1, 0.0 }, { 24, 0.0 }, { 35, 12.0 }, { 45, 20.0 },
    { 55, 28.0 }, { 60, 34.0 }, { 65, 48.0 },
}

local CURVE_1H_DPS = {
    { 1, 1.4 }, { 5, 3.8 }, { 10, 9.0 }, { 15, 13.5 }, { 20, 15.8 },
    { 30, 22.3 }, { 40, 30.2 }, { 48, 35.3 }, { 55, 39.6 },
    { 60, 41.5 }, { 65, 55.0 },
}

local CURVE_2H_DPS = {
    { 1, 1.8 }, { 5, 5.0 }, { 10, 12.0 }, { 15, 18.4 }, { 20, 19.8 },
    { 30, 29.0 }, { 40, 38.9 }, { 48, 45.9 }, { 55, 50.6 },
    { 60, 53.9 }, { 65, 71.0 },
}

local CURVE_RANGED_DPS = {
    { 1, 1.4 }, { 5, 3.5 }, { 10, 7.5 }, { 15, 12.7 }, { 20, 13.4 },
    { 30, 18.1 }, { 40, 24.7 }, { 48, 28.2 }, { 55, 31.9 },
    { 60, 32.4 }, { 65, 44.0 },
}

local CURVE_CHEST_ARMOR = {
    { 1, 45 }, { 10, 130 }, { 20, 210 }, { 30, 310 },
    { 40, 460 }, { 50, 590 }, { 60, 720 }, { 65, 880 },
}

local function Interp(curve, lvl)
    if lvl <= curve[1][1] then return curve[1][2] end
    local n = #curve
    if lvl >= curve[n][1] then return curve[n][2] end
    for i = 1, n - 1 do
        local x0, y0 = curve[i][1], curve[i][2]
        local x1, y1 = curve[i + 1][1], curve[i + 1][2]
        if lvl >= x0 and lvl <= x1 then
            local t = (lvl - x0) / (x1 - x0)
            return y0 + (y1 - y0) * t
        end
    end
    return curve[n][2]
end

-- Armor/jewelry slots with level-appropriate unlock thresholds and Classic budget multipliers
local ARMOR_SLOTS = {
    { id = 1,  name = "Head",      filter = "HEAD",     unlock = 20, mult = 1.00 },
    { id = 2,  name = "Neck",      filter = "NECK",     unlock = 15, mult = 0.56 },
    { id = 3,  name = "Shoulders", filter = "SHOULDER", unlock = 15, mult = 0.75 },
    { id = 15, name = "Back",      filter = "BACK",     unlock = 8,  mult = 0.56 },
    { id = 5,  name = "Chest",     filter = "CHEST",    unlock = 5,  mult = 1.00 },
    { id = 9,  name = "Wrists",    filter = "WRIST",    unlock = 6,  mult = 0.56 },
    { id = 10, name = "Hands",     filter = "HANDS",    unlock = 6,  mult = 0.75 },
    { id = 6,  name = "Waist",     filter = "WAIST",    unlock = 6,  mult = 0.75 },
    { id = 7,  name = "Legs",      filter = "LEGS",     unlock = 5,  mult = 1.00 },
    { id = 8,  name = "Feet",      filter = "FEET",     unlock = 5,  mult = 0.75 },
    { id = 11, name = "Ring 1",    filter = "RING",     unlock = 15, mult = 0.56 },
    { id = 12, name = "Ring 2",    filter = "RING",     unlock = 20, mult = 0.56 },
    { id = 13, name = "Trinket 1", filter = "TRINKET",  unlock = 35, mult = 0.62 },
    { id = 14, name = "Trinket 2", filter = "TRINKET",  unlock = 45, mult = 0.62 },
}

local DW_UNLOCK_LEVEL = {
    ROGUE   = 10,
    WARRIOR = 20,
    HUNTER  = 20,
    SHAMAN  = 20,
}

local PRIMARY_KEYS = { "STR", "AGI", "INT", "SPI", "STA" }
local RESIST_KEYS = { FIRE_RES = true, NATURE_RES = true, FROST_RES = true, SHADOW_RES = true, ARCANE_RES = true }

local function CleanWeightsForReadiness(weights)
    local out = {}
    for k, v in pairs(weights or {}) do
        if not RESIST_KEYS[k] then
            out[k] = v
        end
    end
    return out
end

-- Identify top 2 primary stats for this spec's active weights
local function GetTopPrimaries(weights)
    local list = {}
    for _, k in ipairs(PRIMARY_KEYS) do
        local w = weights[k] or 0
        if w > 0 then
            table.insert(list, { key = k, w = w })
        end
    end
    table.sort(list, function(a, b) return a.w > b.w end)
    return (list[1] and list[1].key) or "STA", (list[2] and list[2].key) or "STA"
end

-- Synthesize a realistic Rare (blue) benchmark armor/jewelry item for (level, mult)
local function BuildVirtualArmorItem(lvl, mult, weights, specCfg, slotID)
    local prim1, prim2 = GetTopPrimaries(weights)
    local primBudget = Interp(CURVE_PRIM, lvl) * mult
    local stats = {}

    -- Split primary stats 60/40 across top 2 primaries (or 100% if identical)
    if prim1 == prim2 then
        stats[prim1] = primBudget
    else
        stats[prim1] = primBudget * 0.58
        stats[prim2] = primBudget * 0.42
    end

    -- Secondary/power stats (only if the spec meaningfully weights them)
    local role = specCfg and specCfg.weaponRole or "CASTER"
    local isHealer = (weights.HEAL or 0) > (weights.SP or 0) * 1.15 and (weights.HEAL or 0) > 0.3
    local isTank = (role == "TANK_1H_SHIELD" or role == "FERAL_BEAR") or ((weights.DEFENSE or 0) >= 0.8 and (weights.ARMOR or 0) >= 0.04)
    local isCaster = (not isTank) and (role == "CASTER" or ((weights.SP or 0) >= 0.5 and (weights.AP or 0) < 0.35 and (weights.WEAPON_DPS or 0) < 2.0))

    if isHealer then
        stats.HEAL = Interp(CURVE_HEAL, lvl) * mult * 0.72
        if lvl >= 40 and (weights.MP5 or 0) > 0 then
            stats.MP5 = (lvl - 32) * 0.16 * mult
        end
    elseif isCaster then
        stats.SP = Interp(CURVE_SP, lvl) * mult * 0.75
        if lvl >= 45 and (weights.CRIT or 0) > 0 then
            stats.CRIT = ((lvl - 40) / 25) * 0.65 * mult
        end
    else
        -- Physical DPS / Tank / Hybrid Melee
        if lvl >= 30 and (weights.AP or 0) > 0 then
            stats.AP = Interp(CURVE_AP, lvl) * mult * 0.45
        end
        if lvl >= 42 and (weights.CRIT or 0) > 0 and not isTank then
            stats.CRIT = ((lvl - 38) / 27) * 0.65 * mult
        end
        if isTank then
            -- Realistic armor for non-jewelry slots
            local isJewelry = (slotID == 2 or slotID == 11 or slotID == 12 or slotID == 13 or slotID == 14)
            if not isJewelry and (weights.ARMOR or 0) > 0 then
                local classArmorMult = (GSF.GetPlayerClass() == "DRUID") and 0.68 or 1.0
                stats.ARMOR = Interp(CURVE_CHEST_ARMOR, lvl) * mult * classArmorMult
            end
            if lvl >= 48 and (weights.DEFENSE or 0) > 0 then
                stats.DEFENSE = ((lvl - 44) / 21) * 5.0 * mult
            end
            if (weights.SP or 0) >= 0.5 then
                stats.SP = Interp(CURVE_SP, lvl) * mult * 0.35
            end
        end
    end

    return {
        stats = stats,
        equipLoc = "INVTYPE_CHEST",
        specialEffects = {},
    }
end

-- Score virtual weapon pair (MH + OH or 2H) at level `lvl`
local function ScoreVirtualWeapons(lvl, weights, specCfg, specKey)
    local role = (specCfg and specCfg.weaponRole) or "CASTER"
    local prim1, prim2 = GetTopPrimaries(weights)
    local primBudget = Interp(CURVE_PRIM, lvl)

    if role == "MELEE_2H" then
        local w2h = {
            stats = {
                WEAPON_DPS = Interp(CURVE_2H_DPS, lvl),
                WEAPON_SPEED = 3.4,
                [prim1] = primBudget * 0.65,
                [prim2] = primBudget * 0.35,
            },
            equipLoc = "INVTYPE_2HWEAPON",
            specialEffects = {},
        }
        return GSF.Scorer.ScoreItem(w2h, weights, specCfg, "TWOHAND", specKey)
    elseif role == "MELEE_DW" or role == "MELEE_SLOW_MH" then
        local dwReq = DW_UNLOCK_LEVEL[GSF.GetPlayerClass() or ""] or 10
        local mhSpeed = (lvl < 10) and 1.8 or 2.6
        local mh = {
            stats = {
                WEAPON_DPS = Interp(CURVE_1H_DPS, lvl),
                WEAPON_SPEED = mhSpeed,
                [prim1] = primBudget * 0.35,
            },
            equipLoc = "INVTYPE_WEAPON",
            specialEffects = {},
        }
        local s1 = GSF.Scorer.ScoreItem(mh, weights, specCfg, "MH", specKey)
        if lvl < dwReq then
            return s1
        end
        local oh = {
            stats = {
                WEAPON_DPS = Interp(CURVE_1H_DPS, lvl) * 0.94,
                WEAPON_SPEED = 1.8,
                [prim1] = primBudget * 0.30,
            },
            equipLoc = "INVTYPE_WEAPON",
            specialEffects = {},
        }
        local s2 = GSF.Scorer.ScoreItem(oh, weights, specCfg, "OH", specKey)
        return s1 + s2
    elseif role == "TANK_1H_SHIELD" then
        local mh = {
            stats = {
                WEAPON_DPS = Interp(CURVE_1H_DPS, lvl),
                WEAPON_SPEED = 2.2,
                [prim1] = primBudget * 0.35,
            },
            equipLoc = "INVTYPE_WEAPON",
            specialEffects = {},
        }
        local sh = {
            stats = {
                ARMOR = Interp(CURVE_CHEST_ARMOR, lvl) * 2.6,
                STA = primBudget * 0.45,
                STR = primBudget * 0.25,
                DEFENSE = (lvl >= 45) and ((lvl - 40) * 0.32) or 0,
            },
            equipLoc = "INVTYPE_SHIELD",
            specialEffects = {},
        }
        local s1 = GSF.Scorer.ScoreItem(mh, weights, specCfg, "MH", specKey)
        local s2 = GSF.Scorer.ScoreItem(sh, weights, specCfg, "OH", specKey)
        return s1 + s2
    elseif role == "RANGED_STATSTICK" or role == "FERAL_CAT" or role == "FERAL_BEAR" then
        local stick = {
            stats = {
                [prim1] = primBudget * 0.72,
                [prim2] = primBudget * 0.38,
                AP = (lvl >= 35) and (Interp(CURVE_AP, lvl) * 0.60) or 0,
            },
            equipLoc = "INVTYPE_2HWEAPON",
            specialEffects = {},
        }
        return GSF.Scorer.ScoreItem(stick, weights, specCfg, "TWOHAND", specKey)
    else
        -- CASTER (Staff / 1H+OH)
        local isHealer = (weights.HEAL or 0) > (weights.SP or 0) * 1.15 and (weights.HEAL or 0) > 0.3
        local staff = {
            stats = {
                [prim1] = primBudget * 0.75,
                [prim2] = primBudget * 0.50,
                SP = (not isHealer) and (Interp(CURVE_SP, lvl) * 1.45) or 0,
                HEAL = isHealer and (Interp(CURVE_HEAL, lvl) * 1.55) or 0,
            },
            equipLoc = "INVTYPE_2HWEAPON",
            specialEffects = {},
        }
        return GSF.Scorer.ScoreItem(staff, weights, specCfg, "TWOHAND", specKey)
    end
end

local function ScoreVirtualRanged(lvl, weights, specCfg, specKey, classToken)
    -- Classic / WoW Forever Relics (Totems, Librams, Idols) grant spell-specific effects rather than raw stats;
    -- excluding them from the raw-stat benchmark prevents false 0% penalties for Shamans, Paladins, and Druids.
    if GSF.IsRelicClass and GSF.IsRelicClass(classToken) then
        return 0
    end
    local role = (specCfg and specCfg.weaponRole) or "CASTER"
    if role == "RANGED_STATSTICK" then
        local bow = {
            stats = {
                RANGED_DPS = Interp(CURVE_RANGED_DPS, lvl),
                RANGED_SPEED = 2.9,
                AGI = Interp(CURVE_PRIM, lvl) * 0.28,
            },
            equipLoc = "INVTYPE_RANGED",
            specialEffects = {},
        }
        return GSF.Scorer.ScoreItem(bow, weights, specCfg, "NORMAL", specKey)
    elseif lvl >= 15 then
        local v = BuildVirtualArmorItem(lvl, 0.36, weights, specCfg, 18)
        v.equipLoc = "INVTYPE_RANGED"
        return GSF.Scorer.ScoreItem(v, weights, specCfg, "NORMAL", specKey)
    end
    return 0
end

-- Total expected benchmark score at target level `lvl` (1..60, or 65 for 60 Raid)
function RD.GetBenchmarkScoreForLevel(lvl, weights, specCfg, specKey, classToken)
    local cleanW = CleanWeightsForReadiness(weights)
    local total = 0
    for _, s in ipairs(ARMOR_SLOTS) do
        if lvl >= s.unlock then
            local v = BuildVirtualArmorItem(lvl, s.mult, cleanW, specCfg, s.id)
            local pts = GSF.Scorer.ScoreItem(v, cleanW, specCfg, "NORMAL", specKey)
            total = total + math.max(0, pts or 0)
        end
    end
    total = total + math.max(0, ScoreVirtualWeapons(lvl, cleanW, specCfg, specKey) or 0)
    total = total + math.max(0, ScoreVirtualRanged(lvl, cleanW, specCfg, specKey, classToken or GSF.GetPlayerClass()) or 0)
    return math.max(1.0, total)
end

-- Friendly non-toxic tier mapping (PvE and PvP variants)
function RD.GetTierInfo(pct, isPvP)
    if isPvP then
        if pct >= 95 then
            return "Twink / BiS Tier", GSF.COLORS.GREEN_HEX, { 0.22, 0.96, 0.62 }
        elseif pct >= 80 then
            return "Well-Geared", GSF.COLORS.GREEN_HEX, { 0.30, 0.88, 0.56 }
        elseif pct >= 65 then
            return "BG-Ready", GSF.COLORS.ACCENT_HEX, { 0.28, 0.78, 0.96 }
        elseif pct >= 45 then
            return "Skirmish-Ready", GSF.COLORS.YELLOW_HEX, { 0.96, 0.80, 0.34 }
        else
            return "Underdog", GSF.COLORS.RED_HEX, { 0.95, 0.52, 0.36 }
        end
    end
    if pct >= 95 then
        return "Ahead of Curve", GSF.COLORS.GREEN_HEX, { 0.22, 0.96, 0.62 }
    elseif pct >= 80 then
        return "Well-Geared", GSF.COLORS.GREEN_HEX, { 0.30, 0.88, 0.56 }
    elseif pct >= 65 then
        return "Dungeon-Ready", GSF.COLORS.ACCENT_HEX, { 0.28, 0.78, 0.96 }
    elseif pct >= 45 then
        return "Quest-Ready", GSF.COLORS.YELLOW_HEX, { 0.96, 0.80, 0.34 }
    else
        return "Catching Up", GSF.COLORS.RED_HEX, { 0.95, 0.52, 0.36 }
    end
end

-- Return (minLvl, maxLvl, label) for the player's current 10-level Battleground bracket
function RD.GetBGBracket(lvl)
    lvl = math.max(1, math.min(60, tonumber(lvl) or GSF.GetPlayerLevel() or 1))
    if lvl >= 60 then
        return 55, 60, "60"
    elseif lvl >= 50 then
        return 50, 59, "50-59"
    elseif lvl >= 40 then
        return 40, 49, "40-49"
    elseif lvl >= 30 then
        return 30, 39, "30-39"
    elseif lvl >= 20 then
        return 20, 29, "20-29"
    else
        return 10, 19, "10-19"
    end
end

local MILESTONE_DEFS = {
    { lvl = 10, label = "Lvl 10",     short = "10",    desc = "Starter zones & first green upgrades." },
    { lvl = 20, label = "Lvl 20",     short = "20",    desc = "Deadmines / WC / SFK dungeon blues." },
    { lvl = 30, label = "Lvl 30",     short = "30",    desc = "RFK / Gnomeregan / Scarlet Monastery early." },
    { lvl = 40, label = "Lvl 40",     short = "40",    desc = "SM Armory & Cathedral / Uldaman gear." },
    { lvl = 50, label = "Lvl 50",     short = "50",    desc = "Maraudon / Sunken Temple / early BRD." },
    { lvl = 60, label = "60 Pre-BiS", short = "60",    desc = "Level 60 dungeon & crafted Pre-Raid BiS." },
    { lvl = 65, label = "60 Raid",    short = "Raid",  desc = "Molten Core, BWL, AQ & Naxxramas tier." },
}

-- Main entry point: evaluate player's live equipped gear (or a cached alt snapshot) against their level & the 1-60 curve
function RD.EvaluatePlayer(mode, specKey, snap)
    local classToken = (snap and snap.class) or GSF.GetPlayerClass()
    mode = mode or (snap and snap.mode) or GSF.GetActiveMode()
    specKey = specKey or (snap and snap.spec) or GSF.GetActiveSpec()
    local specCfg = GSF.GetSpecConfig(classToken, specKey)
    local rawWeights = snap
        and GSF.GetWeights(classToken, specKey, mode, snap.customWeights, true)
        or GSF.GetWeights(classToken, specKey, mode)
    local cleanW = CleanWeightsForReadiness(rawWeights)
    local lvl = math.max(1, math.min(60, (snap and snap.level) or GSF.GetPlayerLevel() or 1))

    local function GetSlotLink(slotID)
        if snap then
            return snap.slots and snap.slots[slotID] or nil
        end
        return GetInventoryItemLink("player", slotID)
    end

    local equippedTotal = 0
    local benchTotal = 0
    local slotAudits = {}

    -- 1. Armor & Jewelry slots
    for _, s in ipairs(ARMOR_SLOTS) do
        local isActive = (lvl >= s.unlock)
        local link = GetSlotLink(s.id)
        local eqScore = 0
        local eqName = nil
        if link then
            local item = GSF.StatExtractor.Extract(link)
            if item then
                eqName = item.name
                eqScore = math.max(0, GSF.Scorer.ScoreItem(item, cleanW, specCfg, "NORMAL", specKey) or 0)
            end
        end

        if isActive then
            local v = BuildVirtualArmorItem(lvl, s.mult, cleanW, specCfg, s.id)
            local bScore = math.max(0.5, GSF.Scorer.ScoreItem(v, cleanW, specCfg, "NORMAL", specKey) or 0)
            equippedTotal = equippedTotal + eqScore
            benchTotal = benchTotal + bScore
            table.insert(slotAudits, {
                slotID = s.id,
                name = s.name,
                filter = s.filter,
                equippedScore = eqScore,
                benchScore = bScore,
                pct = math.min(150, (eqScore / bScore) * 100),
                equippedName = eqName,
            })
        else
            -- Bonus credit if the player already filled a future-unlocked slot early!
            equippedTotal = equippedTotal + eqScore
        end
    end

    -- 2. Weapon pair (Slots 16 + 17)
    local mhLink = GetSlotLink(16)
    local ohLink = GetSlotLink(17)
    local wEqScore = 0
    local wName = nil
    if mhLink then
        local mhItem = GSF.StatExtractor.Extract(mhLink)
        if mhItem then
            wName = mhItem.name
            local mhRole = (mhItem.equipLoc == "INVTYPE_2HWEAPON") and "TWOHAND" or "MH"
            wEqScore = wEqScore + math.max(0, GSF.Scorer.ScoreItem(mhItem, cleanW, specCfg, mhRole, specKey) or 0)
        end
    end
    if ohLink then
        local ohItem = GSF.StatExtractor.Extract(ohLink)
        if ohItem then
            wName = wName and (wName .. " + " .. (ohItem.name or "OH")) or ohItem.name
            wEqScore = wEqScore + math.max(0, GSF.Scorer.ScoreItem(ohItem, cleanW, specCfg, "OH", specKey) or 0)
        end
    end
    local wBenchRaw = ScoreVirtualWeapons(lvl, cleanW, specCfg, specKey) or 0
    if wBenchRaw >= 0.5 then
        equippedTotal = equippedTotal + wEqScore
        benchTotal = benchTotal + wBenchRaw
        table.insert(slotAudits, {
            slotID = 16,
            name = "Weapons",
            filter = "MH",
            equippedScore = wEqScore,
            benchScore = wBenchRaw,
            pct = math.min(150, (wEqScore / wBenchRaw) * 100),
            equippedName = wName,
        })
    else
        equippedTotal = equippedTotal + wEqScore
    end

    -- 3. Ranged / Wand / Relic (Slot 18)
    local rBench = ScoreVirtualRanged(lvl, cleanW, specCfg, specKey, classToken) or 0
    if rBench > 0.5 then
        local rLink = GetSlotLink(18)
        local rEqScore = 0
        local rName = nil
        if rLink then
            local rItem = GSF.StatExtractor.Extract(rLink)
            if rItem then
                rName = rItem.name
                rEqScore = math.max(0, GSF.Scorer.ScoreItem(rItem, cleanW, specCfg, "NORMAL", specKey) or 0)
            end
        end
        equippedTotal = equippedTotal + rEqScore
        benchTotal = benchTotal + rBench
        table.insert(slotAudits, {
            slotID = 18,
            name = (GSF.GetRangedSlotLabel and GSF.GetRangedSlotLabel(classToken)) or "Ranged / Wand",
            filter = "RANGED",
            equippedScore = rEqScore,
            benchScore = rBench,
            pct = math.min(150, (rEqScore / rBench) * 100),
            equippedName = rName,
        })
    end

    local isPvP = (mode == "PVP")
    local pct, tierLabel, tierHex, tierRGB
    if lvl < 5 and benchTotal < 0.5 then
        -- Level 1-4 starter characters (e.g. Casters before green stat gear exists)
        benchTotal = 1.0
        pct = 100
        tierLabel = "Starter-Ready"
        tierHex = GSF.COLORS.GREEN_HEX
        tierRGB = { 0.30, 0.88, 0.56 }
    else
        benchTotal = math.max(1.0, benchTotal)
        pct = math.floor(((equippedTotal / benchTotal) * 100) + 0.5)
        tierLabel, tierHex, tierRGB = RD.GetTierInfo(pct, isPvP)
    end

    -- Dual PvP Readiness: also compare against the ceiling of the player's current BG bracket (disabled on Hardcore realms where BGs are off)
    local isHC = (not snap) and GSF.IsHardcoreActive and GSF.IsHardcoreActive() or false
    local bgMin, bgMax, bgLabel = RD.GetBGBracket(lvl)
    local bgPct, bgTierLabel, bgTierHex, bgTierRGB, bgLevelGap = nil, nil, nil, nil, 0
    if isPvP and not isHC then
        local bgBench = math.max(1.0, RD.GetBenchmarkScoreForLevel(bgMax, cleanW, specCfg, specKey))
        bgPct = math.floor(((equippedTotal / bgBench) * 100) + 0.5)
        bgTierLabel, bgTierHex, bgTierRGB = RD.GetTierInfo(bgPct, true)
        bgLevelGap = math.max(0, bgMax - lvl)
    end

    -- Compute 1-60 (+ Raid) milestones for this exact spec & mode
    local milestones = {}
    for _, m in ipairs(MILESTONE_DEFS) do
        local bScore = RD.GetBenchmarkScoreForLevel(m.lvl, cleanW, specCfg, specKey)
        table.insert(milestones, {
            lvl = m.lvl,
            label = m.label,
            short = m.short,
            desc = m.desc,
            benchScore = bScore,
            relPct = math.floor(((equippedTotal / bScore) * 100) + 0.5),
            dps1h = Interp(CURVE_1H_DPS, m.lvl),
            dps2h = Interp(CURVE_2H_DPS, m.lvl),
            dpsRanged = Interp(CURVE_RANGED_DPS, m.lvl),
            primChest = Interp(CURVE_PRIM, m.lvl),
            spChest = Interp(CURVE_SP, m.lvl),
            healChest = Interp(CURVE_HEAL, m.lvl),
        })
    end

    -- Estimate equivalent dungeon-blue level (1..60, or "60 Raid")
    local equivLabel = "Lvl 1"
    if equippedTotal >= milestones[#milestones].benchScore * 0.92 then
        equivLabel = "Lvl 60 Raid"
    else
        local bestLvl = 1
        for checkLvl = 1, 60 do
            local b = RD.GetBenchmarkScoreForLevel(checkLvl, cleanW, specCfg, specKey)
            if equippedTotal >= b * 0.88 then
                bestLvl = checkLvl
            else
                break
            end
        end
        equivLabel = (bestLvl >= 60) and "Lvl 60 Pre-BiS" or ("Lvl " .. bestLvl .. " Dungeon")
    end

    -- Identify top 3 lagging slots (below 85% of level benchmark)
    table.sort(slotAudits, function(a, b)
        if math.abs(a.pct - b.pct) > 0.5 then return a.pct < b.pct end
        return a.benchScore > b.benchScore
    end)

    local laggingSlots = {}
    for _, sa in ipairs(slotAudits) do
        if sa.pct < 85 and #laggingSlots < 3 then
            table.insert(laggingSlots, sa)
        end
    end

    return {
        level = lvl,
        mode = mode,
        isPvP = isPvP,
        pct = pct,
        displayPct = math.min(125, pct),
        tierLabel = tierLabel,
        tierHex = tierHex,
        tierRGB = tierRGB,
        bgMin = bgMin,
        bgMax = bgMax,
        bgLabel = bgLabel,
        bgPct = bgPct,
        bgTierLabel = bgTierLabel,
        bgTierHex = bgTierHex,
        bgTierRGB = bgTierRGB,
        bgLevelGap = bgLevelGap,
        equivLabel = equivLabel,
        equippedTotal = equippedTotal,
        benchTotal = benchTotal,
        laggingSlots = laggingSlots,
        allSlots = slotAudits,
        milestones = milestones,
    }
end

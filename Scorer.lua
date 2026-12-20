-- GearSimForever: Cap-aware scoring engine, "Why?" explainer, and 1H+OH/DW vs 2H bag solver
local _, GSF = ...

GSF.Scorer = {}
local Scorer = GSF.Scorer

-- Standard slot mapping from equipLoc -> inventory slot IDs
local EQUIP_LOC_TO_SLOTS = {
    INVTYPE_HEAD           = { 1 },
    INVTYPE_NECK           = { 2 },
    INVTYPE_SHOULDER       = { 3 },
    INVTYPE_CLOAK          = { 15 },
    INVTYPE_CHEST          = { 5 },
    INVTYPE_ROBE           = { 5 },
    INVTYPE_WRIST          = { 9 },
    INVTYPE_HAND           = { 10 },
    INVTYPE_WAIST          = { 6 },
    INVTYPE_LEGS           = { 7 },
    INVTYPE_FEET           = { 8 },
    INVTYPE_FINGER         = { 11, 12 },
    INVTYPE_TRINKET        = { 13, 14 },
    INVTYPE_RANGED         = { 18 },
    INVTYPE_RANGEDRIGHT    = { 18 },
    INVTYPE_THROWN         = { 18 },
    INVTYPE_RELIC          = { 18 },
    INVTYPE_WEAPON         = { 16, 17 },
    INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND  = { 17 },
    INVTYPE_2HWEAPON       = { 16 },
    INVTYPE_HOLDABLE       = { 17 },
    INVTYPE_SHIELD         = { 17 },
}

local WEAPON_EQUIP_LOCS = {
    INVTYPE_WEAPON         = true,
    INVTYPE_WEAPONMAINHAND = true,
    INVTYPE_WEAPONOFFHAND  = true,
    INVTYPE_2HWEAPON       = true,
    INVTYPE_HOLDABLE       = true,
    INVTYPE_SHIELD         = true,
}

Scorer.EQUIP_LOC_TO_SLOTS = EQUIP_LOC_TO_SLOTS
Scorer.WEAPON_EQUIP_LOCS = WEAPON_EQUIP_LOCS

-- Cached bag items as immutable { item, bag, slot } wrappers (never mutate shared itemCache!)
local bagCache = {
    all = {},
}

function Scorer.RefreshBagCache()
    wipe(bagCache.all)

    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local numSlots = GSF.API.GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
            local link = GSF.API.GetContainerItemLink(bag, slot)
            if link then
                local item = GSF.StatExtractor.Extract(link)
                if item and item.equipLoc and EQUIP_LOC_TO_SLOTS[item.equipLoc] then
                    table.insert(bagCache.all, {
                        item = item,
                        bag  = bag,
                        slot = slot,
                    })
                end
            end
        end
    end
end

function Scorer.GetBagItems()
    return bagCache.all
end

-- Read player's live Hit % safely on WoW Forever (12.0 secret-value safe, respects 0% Hit!)
local lastKnownHitPct = 0

function Scorer.GetPlayerHitPercent(specCfg)
    local isCaster = specCfg and specCfg.weaponRole == "CASTER"
    local gotValidNumber = false
    local best = 0

    local function CheckAPI(fn, arg)
        if not fn then return end
        local ok, val = pcall(fn, arg)
        local n = ok and GSF.SafeNumber(val) or nil
        if n ~= nil then
            gotValidNumber = true
            if n > best then best = n end
        end
    end

    if isCaster then
        CheckAPI(GetSpellHitModifier)
        if CR_HIT_SPELL then CheckAPI(GetCombatRatingBonus, CR_HIT_SPELL) end
        if CR_HIT_MELEE then CheckAPI(GetCombatRatingBonus, CR_HIT_MELEE) end
    else
        CheckAPI(GetHitModifier)
        if CR_HIT_MELEE then CheckAPI(GetCombatRatingBonus, CR_HIT_MELEE) end
    end

    if gotValidNumber then
        lastKnownHitPct = best
        return best
    end

    -- Only fall back to equipped gear sum / cache if API returned secret values during combat
    local sum = 0
    for slot = 1, 18 do
        if slot ~= 4 then
            local link = GetInventoryItemLink("player", slot)
            if link then
                local item = GSF.StatExtractor.Extract(link)
                if item and item.stats.HIT then
                    sum = sum + item.stats.HIT
                end
            end
        end
    end
    return (sum > 0) and sum or lastKnownHitPct
end

-- Effective Hit cap for the active spec and character level
function Scorer.GetEffectiveHitCap(specCfg, mode)
    if not specCfg or not specCfg.hitCap or specCfg.hitCap <= 0 then
        return 0
    end
    if mode == "PVP" then
        -- Equal-level PvP hit cap: 3% spell / 5% melee & ranged
        local isCaster = (specCfg.weaponRole == "CASTER")
        return math.min(specCfg.hitCap, isCaster and 3 or 5)
    end
    if mode == "LEVELING" then
        -- Against same-level / +1 leveling mobs, hit cap is ~5%
        return math.min(specCfg.hitCap, 5)
    end
    return specCfg.hitCap
end

-- Spec-aware school spell damage multipliers (applied against weights.SP; wrong schools score 0)
local SCHOOL_SP_STATS = {
    SHADOW_SP = true, FIRE_SP = true, FROST_SP = true,
    ARCANE_SP = true, NATURE_SP = true, HOLY_SP = true,
}

local SPEC_SCHOOL_MULT = {
    MAGE_FIRE           = { FIRE_SP = 1.00 },
    MAGE_FROST          = { FROST_SP = 1.00 },
    MAGE_ARCANE         = { ARCANE_SP = 1.00, FROST_SP = 0.25 },
    WARLOCK_AFFLICTION  = { SHADOW_SP = 1.00, FIRE_SP = 0.20 },
    WARLOCK_DEMONOLOGY  = { SHADOW_SP = 0.90, FIRE_SP = 0.40 },
    WARLOCK_DESTRUCTION = { FIRE_SP = 0.85, SHADOW_SP = 0.85 },
    PRIEST_SHADOW       = { SHADOW_SP = 1.00 },
    PRIEST_DISCIPLINE   = { HOLY_SP = 0.80, SHADOW_SP = 0.35 },
    PRIEST_HOLY         = { HOLY_SP = 0.80, SHADOW_SP = 0.35 },
    DRUID_BALANCE       = { ARCANE_SP = 0.65, NATURE_SP = 0.65 },
    SHAMAN_ELEMENTAL    = { NATURE_SP = 0.85, FIRE_SP = 0.35 },
    SHAMAN_ENHANCEMENT  = { NATURE_SP = 0.45, FIRE_SP = 0.35 },
    PALADIN_RETRIBUTION = { HOLY_SP = 0.70 },
    PALADIN_PROTECTION  = { HOLY_SP = 0.85 },
}

-- Score a single item in a given slotRole ("NORMAL", "MH", "OH", "TWOHAND")
-- Returns: totalScore, statBreakdownTable ({ [stat] = points })
function Scorer.ScoreItem(item, weights, specCfg, slotRole, specKey, classFile)
    if not item then return 0, {} end
    slotRole = slotRole or "NORMAL"
    local role = (specCfg and specCfg.weaponRole) or "CASTER"
    local cf = classFile or GSF.GetPlayerClass()
    local sk = specKey or GSF.GetActiveSpec()
    local schoolMap = SPEC_SCHOOL_MULT[(cf or "") .. "_" .. (sk or "")]
    local pts = {}
    local total = 0

    for stat, val in pairs(item.stats) do
        if type(val) == "number" and val ~= 0 then
            local w = weights[stat] or 0
            local contribution = 0

            if SCHOOL_SP_STATS[stat] then
                local mult = (schoolMap and schoolMap[stat]) or 0
                contribution = val * (weights.SP or 0) * mult
            elseif stat == "SPELL_HIT" then
                if role == "CASTER" then
                    contribution = val * (weights.HIT or 0)
                end
            elseif stat == "SPELL_CRIT" then
                if role == "CASTER" then
                    contribution = val * (weights.CRIT or 0)
                end
            elseif stat == "FERAL_AP" then
                if role == "FERAL_CAT" or role == "FERAL_BEAR" then
                    contribution = val * (weights.AP or 0)
                end
            elseif stat == "WEAPON_DPS" then
                if role == "CASTER" or role == "RANGED_STATSTICK" or role == "FERAL_CAT" or role == "FERAL_BEAR" then
                    contribution = 0
                elseif slotRole == "OH" then
                    local ohMult = (role == "MELEE_2H") and 0.45 or 0.55
                    contribution = val * w * ohMult
                elseif slotRole == "TWOHAND" then
                    local thMult = (role == "MELEE_DW") and 1.15 or 1.00
                    if role == "TANK_1H_SHIELD" then thMult = 0.70 end
                    contribution = val * w * thMult
                else -- MH
                    local mhMult = (role == "MELEE_2H") and 0.90 or 1.00
                    contribution = val * w * mhMult
                end
            elseif stat == "WEAPON_SPEED" then
                if role == "CASTER" or role == "RANGED_STATSTICK" or role == "TANK_1H_SHIELD" or role == "FERAL_CAT" or role == "FERAL_BEAR" then
                    contribution = 0
                elseif slotRole == "TWOHAND" then
                    -- Slow 2H bonus relative to 2.6 baseline
                    contribution = math.max(0, val - 2.6) * w
                elseif slotRole == "MH" then
                    -- Slow MH bonus relative to 2.0 baseline
                    contribution = math.max(0, val - 2.0) * w
                elseif slotRole == "OH" then
                    -- Fast OH bonus for DW/Rogue procs relative to 2.2 baseline (respects WEAPON_SPEED > 0)
                    if w > 0 then
                        local fastScale = (role == "MELEE_SLOW_MH") and 2.5 or 1.0
                        contribution = math.max(0, 2.2 - val) * fastScale
                    end
                end
            elseif stat == "RANGED_SPEED" then
                -- Slow ranged weapon bonus (Aimed Shot / Multi-Shot) relative to 2.4 baseline
                contribution = math.max(0, val - 2.4) * w
            else
                contribution = val * w
            end

            if contribution ~= 0 then
                pts[stat] = (pts[stat] or 0) + contribution
                total = total + contribution
            end
        end
    end

    -- Add curated ProcDB bonus if applicable (and not already covered by parsed Use: stats)
    if GSF.ProcDB and GSF.ProcDB.GetBonus and item.itemID then
        local procPts = GSF.ProcDB.GetBonus(item.itemID, specKey or GSF.GetActiveSpec())
        if procPts and procPts > 0 and #(item.evaluatedEffects or {}) == 0 then
            pts.PROC_BONUS = (pts.PROC_BONUS or 0) + procPts
            total = total + procPts
        end
    end

    return total, pts
end

-- Helper to check if two items violate Unique-Equipped or are literally the same bag slot
local function CanPairItems(itemA, itemB, bagA, slotA, bagB, slotB)
    if not itemA or not itemB then return true end
    if bagA and bagB and bagA == bagB and slotA == slotB then
        return false
    end
    if (itemA.isUnique or itemB.isUnique) and itemA.itemID == itemB.itemID then
        return false
    end
    return true
end

-- Helper: can an item go into Off-Hand?
local function IsValidOffHand(item, canDW)
    if not item then return false end
    local loc = item.equipLoc
    if loc == "INVTYPE_HOLDABLE" or loc == "INVTYPE_SHIELD" then
        return true
    end
    if canDW and (loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND") then
        return true
    end
    return false
end

-- Helper: can an item go into Main-Hand as a 1H?
local function IsValidMainHand1H(item)
    if not item then return false end
    return item.equipLoc == "INVTYPE_WEAPON" or item.equipLoc == "INVTYPE_WEAPONMAINHAND"
end

-- Evaluate gained/lost set bonus thresholds between oldSetup and newSetup.
-- Works for both the player (slotsTable == nil) and inspected/cached members (slotsTable == member.slots).
local function EvaluateSetBonusTransitions(oldSetup, newSetup, slotsTable, weights, specCfg, specKey, classFile)
    local touched = nil
    local function Touch(setup, field)
        for _, entry in ipairs(setup) do
            local it = entry.item
            if it and it.setName then
                touched = touched or {}
                local info = touched[it.setName]
                if not info then
                    info = { item = it, removed = 0, added = 0 }
                    touched[it.setName] = info
                elseif (not info.item.setBonuses or #info.item.setBonuses == 0) and it.setBonuses and #it.setBonuses > 0 then
                    info.item = it
                end
                info[field] = info[field] + 1
            end
        end
    end
    Touch(oldSetup, "removed")
    Touch(newSetup, "added")
    if not touched then
        return 0, 0, nil, nil, nil, nil, nil, nil, nil
    end

    -- Count currently equipped pieces for each touched set
    local equippedCounts = {}
    if slotsTable then
        for _, slLink in pairs(slotsTable) do
            local slItem = slLink and GSF.StatExtractor.Extract(slLink) or nil
            if slItem and slItem.setName and touched[slItem.setName] then
                equippedCounts[slItem.setName] = (equippedCounts[slItem.setName] or 0) + 1
            end
        end
    else
        for slot = 1, 18 do
            if slot ~= 4 then
                local slLink = GetInventoryItemLink("player", slot)
                local slItem = slLink and GSF.StatExtractor.Extract(slLink) or nil
                if slItem and slItem.setName and touched[slItem.setName] then
                    equippedCounts[slItem.setName] = (equippedCounts[slItem.setName] or 0) + 1
                end
            end
        end
    end

    local lostScore, gainedScore = 0, 0
    local lostStats, gainedStats = {}, {}
    local lostPts, gainedPts = {}, {}
    local breaksSet = nil
    local alerts, notes = {}, {}

    for setName, info in pairs(touched) do
        if info.removed ~= info.added then
            local curCount = equippedCounts[setName] or 0
            if (not slotsTable) and curCount == 0 and info.removed > 0 and (info.item.setEquipped or 0) > 0 then
                curCount = info.item.setEquipped
            end
            local oldCount = curCount
            local newCount = math.max(0, curCount - info.removed + info.added)
            local bonuses = info.item.setBonuses
            if bonuses and #bonuses > 0 then
                for _, b in ipairs(bonuses) do
                    local wasActive = (oldCount >= b.req)
                    local isActive  = (newCount >= b.req)
                    if wasActive and not isActive then
                        if not breaksSet then
                            breaksSet = string.format("%s (%d/%d)", setName, oldCount, info.item.setTotal or oldCount)
                        end
                        if b.hasStats and b.stats then
                            local bScore, bPts = Scorer.ScoreItem({ stats = b.stats }, weights, specCfg, "NORMAL", specKey, classFile)
                            lostScore = lostScore + bScore
                            for k, v in pairs(b.stats) do lostStats[k] = (lostStats[k] or 0) + v end
                            for k, v in pairs(bPts or {}) do lostPts[k] = (lostPts[k] or 0) + v end
                            table.insert(notes, string.format("Losing (%d) Set [%s]: %s (%.1f pts)", b.req, setName, b.shortText or b.text, -bScore))
                        else
                            table.insert(alerts, string.format("Breaks (%d) Set bonus: %s", b.req, b.text))
                        end
                    elseif (not wasActive) and isActive then
                        if b.hasStats and b.stats then
                            local bScore, bPts = Scorer.ScoreItem({ stats = b.stats }, weights, specCfg, "NORMAL", specKey, classFile)
                            gainedScore = gainedScore + bScore
                            for k, v in pairs(b.stats) do gainedStats[k] = (gainedStats[k] or 0) + v end
                            for k, v in pairs(bPts or {}) do gainedPts[k] = (gainedPts[k] or 0) + v end
                            table.insert(notes, string.format("Gaining (%d) Set [%s]: %s (+%.1f pts)", b.req, setName, b.shortText or b.text, bScore))
                        else
                            table.insert(notes, string.format("Activates (%d) Set [%s]: %s", b.req, setName, b.shortText or b.text))
                        end
                    end
                end
            elseif oldCount >= 2 and newCount < oldCount then
                local setTag = string.format("%s (%d/%d)", setName, oldCount, info.item.setTotal or oldCount)
                if not breaksSet then breaksSet = setTag end
                table.insert(alerts, string.format("May break set bonus: %s equipped", setTag))
            end
        end
    end

    return lostScore, gainedScore, lostStats, gainedStats, lostPts, gainedPts, breaksSet, alerts, notes
end

-- Build a unified comparison result between oldSetup and newSetup
local function BuildComparison(oldSetup, newSetup, mode, specKey, summaryLabel, pairedItem, pairedBag, pairedSlot)
    local classFile = GSF.GetPlayerClass()
    specKey = specKey or GSF.GetActiveSpec()
    mode = mode or GSF.GetActiveMode()

    local specCfg = GSF.GetSpecConfig(classFile, specKey)
    local weights = GSF.GetWeights(classFile, specKey, mode)

    local oldStats, newStats = {}, {}
    local oldPts, newPts = {}, {}
    local oldTotal, newTotal = 0, 0
    local replacedItems, specialNotes = {}, {}

    for _, entry in ipairs(oldSetup) do
        if entry.item then
            table.insert(replacedItems, entry.item)
            local s, p = Scorer.ScoreItem(entry.item, weights, specCfg, entry.role, specKey)
            oldTotal = oldTotal + s
            for k, v in pairs(entry.item.stats) do oldStats[k] = (oldStats[k] or 0) + v end
            for k, v in pairs(p) do oldPts[k] = (oldPts[k] or 0) + v end
            if GSF.ProcDB and entry.item.itemID and #(entry.item.evaluatedEffects or {}) == 0 then
                local pp, plbl = GSF.ProcDB.GetBonus(entry.item.itemID, specKey)
                if pp > 0 and plbl then table.insert(specialNotes, "Losing [Est. Proc]: " .. plbl) end
            end
            for _, eff in ipairs(entry.item.specialEffects or {}) do
                table.insert(specialNotes, "Losing: " .. eff)
            end
            for _, eff in ipairs(entry.item.evaluatedEffects or {}) do
                table.insert(specialNotes, "Losing (" .. eff .. ")")
            end
        end
    end

    for _, entry in ipairs(newSetup) do
        if entry.item then
            local s, p = Scorer.ScoreItem(entry.item, weights, specCfg, entry.role, specKey)
            newTotal = newTotal + s
            for k, v in pairs(entry.item.stats) do newStats[k] = (newStats[k] or 0) + v end
            for k, v in pairs(p) do newPts[k] = (newPts[k] or 0) + v end
            if GSF.ProcDB and entry.item.itemID and #(entry.item.evaluatedEffects or {}) == 0 then
                local pp, plbl = GSF.ProcDB.GetBonus(entry.item.itemID, specKey)
                if pp > 0 and plbl then table.insert(specialNotes, "Included [Est. Proc]: " .. plbl) end
            end
            for _, eff in ipairs(entry.item.specialEffects or {}) do
                table.insert(specialNotes, "Gaining: " .. eff)
            end
            for _, eff in ipairs(entry.item.evaluatedEffects or {}) do
                table.insert(specialNotes, "Included (" .. eff .. ")")
            end
        end
    end

    -- Dynamic Hit cap adjustment!
    local capAlerts = {}
    local hitCap = Scorer.GetEffectiveHitCap(specCfg, mode)
    local hitWeight = weights.HIT or 0
    if hitCap > 0 and hitWeight > 0 then
        local oldHit = oldStats.HIT or 0
        local newHit = newStats.HIT or 0
        local hitDelta = newHit - oldHit
        if hitDelta ~= 0 then
            local currentTotalHit = Scorer.GetPlayerHitPercent(specCfg)
            local baseHitWithoutOld = math.max(0, currentTotalHit - oldHit)
            local projectedHit = baseHitWithoutOld + newHit
            local overflowMult = (specCfg and specCfg.hitOverflowFactor) or 0

            -- Effective value of oldHit vs newHit given the player's actual cap position
            local function EffectiveHitPoints(baseHit, addedHit)
                local below = math.max(0, math.min(baseHit + addedHit, hitCap) - math.min(baseHit, hitCap))
                local above = math.max(0, addedHit - below)
                return (below * hitWeight) + (above * hitWeight * overflowMult)
            end

            local effOldHitPts = EffectiveHitPoints(baseHitWithoutOld, oldHit)
            local effNewHitPts = EffectiveHitPoints(baseHitWithoutOld, newHit)

            -- Adjust totals and HIT point delta to reflect true cap-aware value
            oldTotal = oldTotal - (oldPts.HIT or 0) + effOldHitPts
            newTotal = newTotal - (newPts.HIT or 0) + effNewHitPts
            oldPts.HIT = effOldHitPts
            newPts.HIT = effNewHitPts

            if currentTotalHit >= hitCap and projectedHit < hitCap then
                table.insert(capAlerts, string.format(
                    "Drops Hit %.1f%% -> %.1f%% (below %.0f%% cap!)",
                    currentTotalHit, projectedHit, hitCap
                ))
            elseif projectedHit > hitCap and hitDelta > 0 then
                local wastedNote = (overflowMult == 0) and "excess Hit wasted" or string.format("excess Hit %.0f%% value", overflowMult * 100)
                table.insert(capAlerts, string.format(
                    "Over Hit cap: %.1f%% -> %.1f%% (%.0f%% cap, %s)",
                    currentTotalHit, projectedHit, hitCap, wastedNote
                ))
            elseif currentTotalHit < hitCap and projectedHit >= hitCap then
                table.insert(capAlerts, string.format(
                    "Reaches %.0f%% Hit cap! (%.1f%% -> %.1f%%)",
                    hitCap, currentTotalHit, projectedHit
                ))
            end
        end
    end

    -- Tank Defense Cap Alert (440 Defense at Level 60 = uncrittable vs raid bosses)
    local defCap = specCfg and specCfg.defenseCap
    if defCap and defCap > 0 and GSF.GetPlayerLevel() >= 58 then
        local oldDef = oldStats.DEFENSE or 0
        local newDef = newStats.DEFENSE or 0
        if newDef ~= oldDef and UnitDefense then
            local ok, baseDef, armorDef = pcall(UnitDefense, "player")
            local bd = ok and GSF.SafeNumber(baseDef) or nil
            local ad = ok and GSF.SafeNumber(armorDef, 0) or 0
            if bd then
                local curDef = bd + ad
                local projDef = curDef - oldDef + newDef
                if curDef >= defCap and projDef < defCap then
                    table.insert(capAlerts, string.format("Drops Defense %d -> %d (below %d uncrittable cap!)", curDef, projDef, defCap))
                elseif curDef < defCap and projDef >= defCap then
                    table.insert(capAlerts, string.format("Reaches %d Defense cap! (%d -> %d)", defCap, curDef, projDef))
                end
            end
        end
    end

    -- Dynamic Set-Bonus Scoring & Break Alerts (scores parsed (N) Set: stats & warns on proc/ability sets!)
    local setLostScore, setGainScore, setLostStats, setGainStats, setLostPts, setGainPts, breaksSet, setAlerts, setNotes =
        EvaluateSetBonusTransitions(oldSetup, newSetup, nil, weights, specCfg, specKey, classFile)
    if setLostScore and setLostScore ~= 0 then
        oldTotal = oldTotal + setLostScore
        for k, v in pairs(setLostStats or {}) do oldStats[k] = (oldStats[k] or 0) + v end
        for k, v in pairs(setLostPts or {}) do oldPts[k] = (oldPts[k] or 0) + v end
    end
    if setGainScore and setGainScore ~= 0 then
        newTotal = newTotal + setGainScore
        for k, v in pairs(setGainStats or {}) do newStats[k] = (newStats[k] or 0) + v end
        for k, v in pairs(setGainPts or {}) do newPts[k] = (newPts[k] or 0) + v end
    end
    for _, a in ipairs(setAlerts or {}) do table.insert(capAlerts, a) end
    for _, n in ipairs(setNotes or {}) do table.insert(specialNotes, n) end

    local delta = newTotal - oldTotal
    local pct = (oldTotal > 0.01) and ((delta / oldTotal) * 100) or nil

    local verdict = "SIDEGRADE"
    if delta > 0.25 then
        verdict = "UPGRADE"
    elseif delta < -0.25 then
        verdict = "DOWNGRADE"
    end

    -- Collect stat diffs sorted by absolute point impact (biggest "Why?" drivers first)
    local seen = {}
    local statDiffs = {}
    for k in pairs(oldStats) do seen[k] = true end
    for k in pairs(newStats) do seen[k] = true end
    for k in pairs(oldPts) do seen[k] = true end
    for k in pairs(newPts) do seen[k] = true end

    for stat in pairs(seen) do
        local dVal = (newStats[stat] or 0) - (oldStats[stat] or 0)
        local dPts = (newPts[stat] or 0) - (oldPts[stat] or 0)
        if math.abs(dVal) > 0.001 or math.abs(dPts) > 0.05 then
            table.insert(statDiffs, {
                stat     = stat,
                label    = GSF.STAT_LABELS[stat] or stat,
                deltaVal = dVal,
                deltaPts = dPts,
                oldVal   = oldStats[stat] or 0,
                newVal   = newStats[stat] or 0,
            })
        end
    end

    table.sort(statDiffs, function(a, b)
        if math.abs(a.deltaPts) ~= math.abs(b.deltaPts) then
            return math.abs(a.deltaPts) > math.abs(b.deltaPts)
        end
        return math.abs(a.deltaVal) > math.abs(b.deltaVal)
    end)

    return {
        mode          = mode,
        specKey       = specKey,
        oldTotal      = oldTotal,
        newTotal      = newTotal,
        delta         = delta,
        pct           = pct,
        verdict       = verdict,
        summaryLabel  = summaryLabel,
        pairedItem    = pairedItem,
        pairedBag     = pairedBag,
        pairedSlot    = pairedSlot,
        replacedItems = replacedItems,
        statDiffs     = statDiffs,
        capAlerts     = capAlerts,
        breaksSet     = breaksSet,
        specialNotes  = specialNotes,
    }
end

-- Smart weapon solver: compares 1H+OH / Dual-Wield vs. 2H automatically using equipped + cached bag items
local function CompareWeaponCandidate(candidate, mode, specKey, candBag, candSlot)
    local classFile = GSF.GetPlayerClass()
    specKey = specKey or GSF.GetActiveSpec()
    mode = mode or GSF.GetActiveMode()

    local specCfg = GSF.GetSpecConfig(classFile, specKey)
    local weights = GSF.GetWeights(classFile, specKey, mode)
    local canDW = GSF.CanDualWield()

    local eqMHLink = GetInventoryItemLink("player", 16)
    local eqOHLink = GetInventoryItemLink("player", 17)
    local eqMH = eqMHLink and GSF.StatExtractor.Extract(eqMHLink) or nil
    local eqOH = eqOHLink and GSF.StatExtractor.Extract(eqOHLink) or nil

    local currentSetup = {}
    if eqMH then
        local mhRole = (eqMH.equipLoc == "INVTYPE_2HWEAPON") and "TWOHAND" or "MH"
        table.insert(currentSetup, { item = eqMH, role = mhRole })
    end
    if eqOH then
        table.insert(currentSetup, { item = eqOH, role = "OH" })
    end

    local function CurrentLabel()
        if eqMH and eqOH then
            return eqMH.name .. " + " .. eqOH.name
        elseif eqMH then
            return eqMH.name
        elseif eqOH then
            return eqOH.name
        else
            return "Empty Weapon Slot"
        end
    end

    -- Case 1: Candidate is a Two-Handed weapon
    if candidate.equipLoc == "INVTYPE_2HWEAPON" then
        local newSetup = { { item = candidate, role = "TWOHAND" } }
        local label = (eqMH and eqOH)
            and ("2H vs " .. eqMH.name .. " + " .. eqOH.name)
            or ("vs " .. CurrentLabel())
        local res = BuildComparison(currentSetup, newSetup, mode, specKey, label, nil, nil, nil)
        res.targetSlotID = 16
        return res
    end

    -- Collect candidate partner pools (equipped + equippable bags)
    local ohPool = {}
    if eqOH and IsValidOffHand(eqOH, canDW) then
        table.insert(ohPool, { item = eqOH, source = "Equipped" })
    end
    for _, bagEntry in ipairs(bagCache.all) do
        local bagItem = bagEntry.item
        if IsValidOffHand(bagItem, canDW) and GSF.StatExtractor.CanPlayerEquip(bagItem, false) then
            table.insert(ohPool, { item = bagItem, source = "Bag", bag = bagEntry.bag, slot = bagEntry.slot })
        end
    end

    local mhPool = {}
    if eqMH and IsValidMainHand1H(eqMH) then
        table.insert(mhPool, { item = eqMH, source = "Equipped" })
    end
    for _, bagEntry in ipairs(bagCache.all) do
        local bagItem = bagEntry.item
        if IsValidMainHand1H(bagItem) and GSF.StatExtractor.CanPlayerEquip(bagItem, false) then
            table.insert(mhPool, { item = bagItem, source = "Bag", bag = bagEntry.bag, slot = bagEntry.slot })
        end
    end

    local bestSetup, bestScore, bestLabel, bestPartner, bestPartnerBag, bestPartnerSlot = nil, -1e9, nil, nil, nil, nil
    local bestCandSlotID, bestPartnerSlotID = 16, nil

    local function TrySetup(setup, label, partner, pBag, pSlot, candSlotID, partnerSlotID)
        local score = 0
        for _, e in ipairs(setup) do
            score = score + (Scorer.ScoreItem(e.item, weights, specCfg, e.role, specKey))
        end
        if score > bestScore then
            bestScore = score
            bestSetup = setup
            bestLabel = label
            bestPartner = partner
            bestPartnerBag = pBag
            bestPartnerSlot = pSlot
            bestCandSlotID = candSlotID
            bestPartnerSlotID = partnerSlotID
        end
    end

    -- Case 2: Candidate can go in Main Hand (1H or MH-only)
    if IsValidMainHand1H(candidate) then
        TrySetup({ { item = candidate, role = "MH" } }, "vs " .. CurrentLabel(), nil, nil, nil, 16, nil)
        for _, p in ipairs(ohPool) do
            if CanPairItems(candidate, p.item, candBag, candSlot, p.bag, p.slot) then
                local lbl = string.format("MH + %s (%s) vs %s", p.item.name, p.source, CurrentLabel())
                TrySetup({ { item = candidate, role = "MH" }, { item = p.item, role = "OH" } }, lbl, p.item, p.bag, p.slot, 16, 17)
            end
        end
    end

    -- Case 3: Candidate can go in Off Hand (OH-only, Holdable, Shield, or 1H if DW)
    if IsValidOffHand(candidate, canDW) then
        TrySetup({ { item = candidate, role = "OH" } }, "vs " .. CurrentLabel(), nil, nil, nil, 17, nil)
        for _, p in ipairs(mhPool) do
            if CanPairItems(p.item, candidate, p.bag, p.slot, candBag, candSlot) then
                local lbl = string.format("%s (%s) + OH vs %s", p.item.name, p.source, CurrentLabel())
                TrySetup({ { item = p.item, role = "MH" }, { item = candidate, role = "OH" } }, lbl, p.item, p.bag, p.slot, 17, 16)
            end
        end
    end

    if not bestSetup then
        bestSetup = { { item = candidate, role = "MH" } }
        bestLabel = "vs " .. CurrentLabel()
        bestCandSlotID = 16
        bestPartnerSlotID = nil
    end

    local res = BuildComparison(currentSetup, bestSetup, mode, specKey, bestLabel, bestPartner, bestPartnerBag, bestPartnerSlot)
    res.targetSlotID = bestCandSlotID
    res.pairedTargetSlotID = bestPartnerSlotID
    return res
end

-- Public entry point: compare any candidate item link against current equipment
function Scorer.CompareItem(link, mode, specKey, allowHigherLevel, candBag, candSlot)
    local candidate = GSF.StatExtractor.Extract(link)
    if not candidate or not candidate.equipLoc then return nil end

    -- Skip items the player's class cannot equip (e.g., Shields/Plate on Priest)
    local canEquip = GSF.StatExtractor.CanPlayerEquip(candidate, allowHigherLevel ~= false)
    if not canEquip then return nil end

    local slots = EQUIP_LOC_TO_SLOTS[candidate.equipLoc]
    if not slots then return nil end

    mode = mode or GSF.GetActiveMode()
    specKey = specKey or GSF.GetActiveSpec()

    -- Weapons / Off-hands / Shields use the smart 1H+OH/DW vs 2H solver
    if WEAPON_EQUIP_LOCS[candidate.equipLoc] then
        return CompareWeaponCandidate(candidate, mode, specKey, candBag, candSlot)
    end

    -- 2-slot items (Rings / Trinkets): compare against the WORSE equipped slot, respecting Unique
    if #slots == 2 then
        local eq1Link = GetInventoryItemLink("player", slots[1])
        local eq2Link = GetInventoryItemLink("player", slots[2])
        local eq1 = eq1Link and GSF.StatExtractor.Extract(eq1Link) or nil
        local eq2 = eq2Link and GSF.StatExtractor.Extract(eq2Link) or nil

        local targetSlotItem = nil
        local targetSlotID = slots[1]
        if candidate.isUnique and eq1 and eq1.itemID == candidate.itemID then
            targetSlotItem = eq1
            targetSlotID = slots[1]
        elseif candidate.isUnique and eq2 and eq2.itemID == candidate.itemID then
            targetSlotItem = eq2
            targetSlotID = slots[2]
        elseif not eq1 then
            targetSlotItem = nil
            targetSlotID = slots[1]
        elseif not eq2 then
            targetSlotItem = nil
            targetSlotID = slots[2]
        else
            local specCfg = GSF.GetSpecConfig(GSF.GetPlayerClass(), specKey)
            local weights = GSF.GetWeights(GSF.GetPlayerClass(), specKey, mode)
            local s1 = Scorer.ScoreItem(eq1, weights, specCfg, "NORMAL", specKey)
            local s2 = Scorer.ScoreItem(eq2, weights, specCfg, "NORMAL", specKey)
            if s1 <= s2 then
                targetSlotItem = eq1
                targetSlotID = slots[1]
            else
                targetSlotItem = eq2
                targetSlotID = slots[2]
            end
        end

        local oldSetup = targetSlotItem and { { item = targetSlotItem, role = "NORMAL" } } or {}
        local newSetup = { { item = candidate, role = "NORMAL" } }
        local label = targetSlotItem and ("vs " .. targetSlotItem.name) or "vs Empty Slot"
        local res = BuildComparison(oldSetup, newSetup, mode, specKey, label, nil, nil, nil)
        res.targetSlotID = targetSlotID
        return res
    end

    -- Standard 1-slot armor / ranged item
    local eqLink = GetInventoryItemLink("player", slots[1])
    local eqItem = eqLink and GSF.StatExtractor.Extract(eqLink) or nil
    local oldSetup = eqItem and { { item = eqItem, role = "NORMAL" } } or {}
    local newSetup = { { item = candidate, role = "NORMAL" } }
    local label = eqItem and ("vs " .. eqItem.name) or "vs Empty Slot"
    local res = BuildComparison(oldSetup, newSetup, mode, specKey, label, nil, nil, nil)
    res.targetSlotID = slots[1]
    return res
end

-- Find all upgrades currently sitting in the player's bags (must be equippable at current level & class)
-- When includeOffSpec is true, also appends tracked off-spec upgrades (sorted after main-spec upgrades).
function Scorer.FindBagUpgrades(mode, specKey, includeOffSpec)
    mode = mode or GSF.GetActiveMode()
    specKey = specKey or GSF.GetActiveSpec()

    local offSpecTarget = includeOffSpec and GSF.GetOffSpecTarget and GSF.GetOffSpecTarget() or "OFF"
    local upgrades = {}
    for _, bagEntry in ipairs(bagCache.all) do
        local bagItem = bagEntry.item
        if GSF.StatExtractor.CanPlayerEquip(bagItem, false) then
            local cmp = Scorer.CompareItem(bagItem.link, mode, specKey, false, bagEntry.bag, bagEntry.slot)
            if cmp and cmp.verdict == "UPGRADE" then
                table.insert(upgrades, {
                    item       = bagItem,
                    bag        = bagEntry.bag,
                    slot       = bagEntry.slot,
                    comparison = cmp,
                    isOffSpec  = false,
                })
            elseif includeOffSpec and offSpecTarget ~= "OFF" and Scorer.CheckOffSpecUpgrade then
                local osUp = Scorer.CheckOffSpecUpgrade(bagItem.link, bagEntry.bag, bagEntry.slot, false, mode, specKey)
                if osUp and osUp.comparison then
                    table.insert(upgrades, {
                        item         = bagItem,
                        bag          = bagEntry.bag,
                        slot         = bagEntry.slot,
                        comparison   = osUp.comparison,
                        isOffSpec    = true,
                        offSpecLabel = osUp.label,
                        offSpecKey   = osUp.specKey,
                        offSpecMode  = osUp.mode,
                    })
                end
            end
        end
    end

    table.sort(upgrades, function(a, b)
        local aOS = a.isOffSpec == true
        local bOS = b.isOffSpec == true
        if aOS ~= bOS then return not aOS end
        return (a.comparison.delta or 0) > (b.comparison.delta or 0)
    end)

    return upgrades
end

-- Find all equippable bag items that fit a specific inventory slotID (including sidegrades/off-spec)
function Scorer.FindBagItemsForSlot(slotID, mode, specKey)
    mode = mode or GSF.GetActiveMode()
    specKey = specKey or GSF.GetActiveSpec()
    local matches = {}

    for _, bagEntry in ipairs(bagCache.all) do
        local bagItem = bagEntry.item
        if GSF.StatExtractor.CanPlayerEquip(bagItem, false) then
            local slots = EQUIP_LOC_TO_SLOTS[bagItem.equipLoc]
            local fits = false
            if slots then
                for _, s in ipairs(slots) do
                    if s == slotID then fits = true break end
                end
            end
            if not fits and (slotID == 16 or slotID == 17) and WEAPON_EQUIP_LOCS[bagItem.equipLoc] then
                fits = true
            end
            if fits then
                local cmp = Scorer.CompareItem(bagItem.link, mode, specKey, false, bagEntry.bag, bagEntry.slot)
                if cmp then
                    table.insert(matches, { item = bagItem, bag = bagEntry.bag, slot = bagEntry.slot, comparison = cmp })
                end
            end
        end
    end

    table.sort(matches, function(a, b)
        return (a.comparison.delta or 0) > (b.comparison.delta or 0)
    end)
    return matches
end

-- Find all upgrades currently stored in the player's Classic bank snapshot (must be equippable at current level & class)
-- When includeOffSpec is true, also appends tracked off-spec upgrades (sorted after main-spec upgrades).
function Scorer.FindBankUpgrades(mode, specKey, includeOffSpec)
    mode = mode or GSF.GetActiveMode()
    specKey = specKey or GSF.GetActiveSpec()

    local upgrades = {}
    if not (GSF.Vault and GSF.Vault.GetBankItems) then
        return upgrades
    end

    local offSpecTarget = includeOffSpec and GSF.GetOffSpecTarget and GSF.GetOffSpecTarget() or "OFF"
    for _, bankEntry in ipairs(GSF.Vault.GetBankItems()) do
        local bankItem = bankEntry.item
        if bankItem and GSF.StatExtractor.CanPlayerEquip(bankItem, false) then
            local cmp = Scorer.CompareItem(bankItem.link, mode, specKey, false, nil, nil)
            if cmp and cmp.verdict == "UPGRADE" then
                table.insert(upgrades, {
                    item       = bankItem,
                    bag        = bankEntry.bag,
                    slot       = bankEntry.slot,
                    bound      = bankEntry.bound,
                    source     = "BANK",
                    comparison = cmp,
                    isOffSpec  = false,
                })
            elseif includeOffSpec and offSpecTarget ~= "OFF" and Scorer.CheckOffSpecUpgrade then
                local osUp = Scorer.CheckOffSpecUpgrade(bankItem.link, nil, nil, false, mode, specKey)
                if osUp and osUp.comparison then
                    table.insert(upgrades, {
                        item         = bankItem,
                        bag          = bankEntry.bag,
                        slot         = bankEntry.slot,
                        bound        = bankEntry.bound,
                        source       = "BANK",
                        comparison   = osUp.comparison,
                        isOffSpec    = true,
                        offSpecLabel = osUp.label,
                        offSpecKey   = osUp.specKey,
                        offSpecMode  = osUp.mode,
                    })
                end
            end
        end
    end

    table.sort(upgrades, function(a, b)
        local aOS = a.isOffSpec == true
        local bOS = b.isOffSpec == true
        if aOS ~= bOS then return not aOS end
        return (a.comparison.delta or 0) > (b.comparison.delta or 0)
    end)

    return upgrades
end

-- Find all equippable bank items that fit a specific inventory slotID (for Paperdoll slot inspection)
function Scorer.FindBankItemsForSlot(slotID, mode, specKey)
    mode = mode or GSF.GetActiveMode()
    specKey = specKey or GSF.GetActiveSpec()
    local matches = {}
    if not (GSF.Vault and GSF.Vault.GetBankItems) then
        return matches
    end

    for _, bankEntry in ipairs(GSF.Vault.GetBankItems()) do
        local bankItem = bankEntry.item
        if bankItem and GSF.StatExtractor.CanPlayerEquip(bankItem, false) then
            local slots = EQUIP_LOC_TO_SLOTS[bankItem.equipLoc]
            local fits = false
            if slots then
                for _, s in ipairs(slots) do
                    if s == slotID then fits = true break end
                end
            end
            if not fits and (slotID == 16 or slotID == 17) and WEAPON_EQUIP_LOCS[bankItem.equipLoc] then
                fits = true
            end
            if fits then
                local cmp = Scorer.CompareItem(bankItem.link, mode, specKey, false, nil, nil)
                if cmp then
                    table.insert(matches, {
                        item       = bankItem,
                        bag        = bankEntry.bag,
                        slot       = bankEntry.slot,
                        source     = "BANK",
                        comparison = cmp,
                    })
                end
            end
        end
    end

    table.sort(matches, function(a, b)
        return (a.comparison.delta or 0) > (b.comparison.delta or 0)
    end)
    return matches
end

-- Pawn-style cross-spec check: returns ONLY specs (other than activeSpec) where this item is an UPGRADE
function Scorer.FindOtherSpecUpgrades(link, mode, activeSpecKey, bag, slot, ignoreLevel)
    local classFile = GSF.GetPlayerClass()
    local classData = GSF.Profiles[classFile]
    if not classData or not classData.specs then return {} end

    mode = mode or GSF.GetActiveMode()
    activeSpecKey = activeSpecKey or GSF.GetActiveSpec()
    if ignoreLevel == nil then ignoreLevel = true end

    local results = {}
    for _, spKey in ipairs(classData.tabToSpec or {}) do
        if spKey ~= activeSpecKey and classData.specs[spKey] then
            local cmp = Scorer.CompareItem(link, mode, spKey, ignoreLevel, bag, slot)
            if cmp and cmp.verdict == "UPGRADE" then
                table.insert(results, {
                    specKey    = spKey,
                    label      = classData.specs[spKey].label or spKey,
                    delta      = cmp.delta,
                    pct        = cmp.pct,
                    breaksSet  = cmp.breaksSet,
                    comparison = cmp,
                    mode       = mode,
                })
            end
        end
    end

    table.sort(results, function(a, b) return a.delta > b.delta end)
    return results
end

-- Check whether an item is an upgrade for the player's configured Off-Spec / Secondary Spec target
function Scorer.CheckOffSpecUpgrade(link, bag, slot, ignoreLevel, activeModeOverride, activeSpecOverride)
    local target = GSF.GetOffSpecTarget and GSF.GetOffSpecTarget() or "OFF"
    if not target or target == "OFF" or not link then return nil end

    local activeMode = activeModeOverride or GSF.GetActiveMode()
    local activeSpec = activeSpecOverride or GSF.GetActiveSpec()

    if target == "PVP" then
        if activeMode == "PVP" then return nil end
        local cmp = Scorer.CompareItem(link, "PVP", activeSpec, ignoreLevel, bag, slot)
        if cmp and cmp.verdict == "UPGRADE" then
            return {
                specKey    = "PVP",
                label      = "PvP",
                delta      = cmp.delta,
                pct        = cmp.pct,
                breaksSet  = cmp.breaksSet,
                comparison = cmp,
                mode       = "PVP",
            }
        end
        return nil
    elseif target == "ANY" then
        local others = Scorer.FindOtherSpecUpgrades(link, activeMode, activeSpec, bag, slot, ignoreLevel)
        if others and #others > 0 then
            return others[1]
        end
        return nil
    else
        if target == activeSpec then return nil end
        local classData = GSF.Profiles and GSF.Profiles[GSF.GetPlayerClass()]
        local spCfg = classData and classData.specs and classData.specs[target]
        if not spCfg then return nil end
        local cmp = Scorer.CompareItem(link, activeMode, target, ignoreLevel, bag, slot)
        if cmp and cmp.verdict == "UPGRADE" then
            return {
                specKey    = target,
                label      = spCfg.label or target,
                delta      = cmp.delta,
                pct        = cmp.pct,
                breaksSet  = cmp.breaksSet,
                comparison = cmp,
                mode       = activeMode,
            }
        end
        return nil
    end
end

-- Compare any candidate item against a cached party member's or alt's equipped gear
function Scorer.CompareItemForMember(link, member, modeOverride, detailed)
    if not link or not member or not member.classFile or not member.slots then return nil end
    local candidate = GSF.StatExtractor.Extract(link)
    if not candidate or not candidate.equipLoc then return nil end

    -- Check class proficiency (allow slightly higher level when not strict, or respect member.strictLevel)
    if not GSF.StatExtractor.CanClassEquip(candidate, member.classFile, member.level or 60, not member.strictLevel) then
        return nil
    end

    local slots = EQUIP_LOC_TO_SLOTS[candidate.equipLoc]
    if not slots then return nil end

    local mode = modeOverride or member.mode or (((member.level or 60) < 60) and "LEVELING" or "ST")
    local specKey = member.specKey or member.spec
    local specCfg = GSF.GetSpecConfig(member.classFile, specKey)
    local weights = GSF.GetWeights(member.classFile, specKey, mode, member.customWeights, true)
    if not specCfg or not weights then return nil end

    -- Guard: if any relevant equipped slot on the member/alt has a link that isn't cached yet,
    -- request its item data and bail out instead of scoring an uncached item as 0 (empty slot)!
    local checkSlots = WEAPON_EQUIP_LOCS[candidate.equipLoc] and { 16, 17 } or slots
    for _, sid in ipairs(checkSlots) do
        local eqLink = member.slots[sid]
        if eqLink and not GSF.StatExtractor.Extract(eqLink) then
            local eqID = GSF.StatExtractor.GetItemIDFromLink and GSF.StatExtractor.GetItemIDFromLink(eqLink)
            if eqID then GSF.API.RequestLoadItemDataByID(eqID) end
            return nil
        end
    end

    local function ScoreLink(eqLink, role)
        if not eqLink then return 0, {} end
        local it = GSF.StatExtractor.Extract(eqLink)
        if not it then return 0, {} end
        return Scorer.ScoreItem(it, weights, specCfg, role, specKey, member.classFile)
    end

    local oldScore, newScore = 0, 0
    local replacedItems = {}
    local oldSetup, newSetup = {}, {}
    local summaryLabel = nil
    local targetSlotID = slots[1]

    if WEAPON_EQUIP_LOCS[candidate.equipLoc] then
        local mhLink = member.slots[16]
        local ohLink = member.slots[17]
        local mhItem = mhLink and GSF.StatExtractor.Extract(mhLink) or nil
        local ohItem = ohLink and GSF.StatExtractor.Extract(ohLink) or nil
        local mhRole = (mhItem and mhItem.equipLoc == "INVTYPE_2HWEAPON") and "TWOHAND" or "MH"
        oldScore = (ScoreLink(mhLink, mhRole)) + (ScoreLink(ohLink, "OH"))
        if mhItem then table.insert(oldSetup, { item = mhItem, role = mhRole }) end
        if ohItem then table.insert(oldSetup, { item = ohItem, role = "OH" }) end

        if candidate.equipLoc == "INVTYPE_2HWEAPON" then
            newScore = (Scorer.ScoreItem(candidate, weights, specCfg, "TWOHAND", specKey, member.classFile))
            newSetup = { { item = candidate, role = "TWOHAND" } }
            targetSlotID = 16
            if mhItem then table.insert(replacedItems, mhItem) end
            if ohItem then table.insert(replacedItems, ohItem) end
            summaryLabel = mhItem and ("vs " .. mhItem.name .. (ohItem and (" + " .. ohItem.name) or "")) or "vs Empty Slot"
        elseif candidate.equipLoc == "INVTYPE_WEAPONOFFHAND" or candidate.equipLoc == "INVTYPE_HOLDABLE" or candidate.equipLoc == "INVTYPE_SHIELD" then
            local keepMH = (mhItem and mhItem.equipLoc ~= "INVTYPE_2HWEAPON") and (ScoreLink(mhLink, "MH")) or 0
            newScore = keepMH + (Scorer.ScoreItem(candidate, weights, specCfg, "OH", specKey, member.classFile))
            if mhItem and mhItem.equipLoc ~= "INVTYPE_2HWEAPON" then
                table.insert(newSetup, { item = mhItem, role = "MH" })
            end
            table.insert(newSetup, { item = candidate, role = "OH" })
            targetSlotID = 17
            if ohItem then table.insert(replacedItems, ohItem) end
            if mhItem and mhItem.equipLoc == "INVTYPE_2HWEAPON" then table.insert(replacedItems, mhItem) end
            summaryLabel = ohItem and ("vs " .. ohItem.name) or "vs Empty Off-Hand"
        else
            -- Test BOTH MH placement and (if DW-capable) OH placement!
            local keepOH = (ScoreLink(ohLink, "OH"))
            local asMH = (Scorer.ScoreItem(candidate, weights, specCfg, "MH", specKey, member.classFile)) + keepOH
            local asOH = -1e9
            if candidate.equipLoc == "INVTYPE_WEAPON" and mhItem and mhItem.equipLoc ~= "INVTYPE_2HWEAPON"
               and (specCfg.weaponRole == "MELEE_DW" or specCfg.weaponRole == "MELEE_SLOW_MH" or member.classFile == "ROGUE" or member.classFile == "WARRIOR") then
                if not (candidate.isUnique and mhItem.itemID == candidate.itemID) then
                    asOH = (ScoreLink(mhLink, "MH")) + (Scorer.ScoreItem(candidate, weights, specCfg, "OH", specKey, member.classFile))
                end
            end
            if asOH > asMH then
                newScore = asOH
                targetSlotID = 17
                if mhItem then table.insert(newSetup, { item = mhItem, role = "MH" }) end
                table.insert(newSetup, { item = candidate, role = "OH" })
                if ohItem then table.insert(replacedItems, ohItem) end
                summaryLabel = ohItem and ("vs " .. ohItem.name .. " (OH)") or "vs Empty Off-Hand"
            else
                newScore = asMH
                targetSlotID = 16
                table.insert(newSetup, { item = candidate, role = "MH" })
                if ohItem then table.insert(newSetup, { item = ohItem, role = "OH" }) end
                if mhItem then table.insert(replacedItems, mhItem) end
                summaryLabel = mhItem and ("vs " .. mhItem.name .. " (MH)") or "vs Empty Main Hand"
            end
        end
    elseif #slots == 2 then
        local eq1 = member.slots[slots[1]] and GSF.StatExtractor.Extract(member.slots[slots[1]]) or nil
        local eq2 = member.slots[slots[2]] and GSF.StatExtractor.Extract(member.slots[slots[2]]) or nil
        local rep = nil
        if candidate.isUnique and eq1 and eq1.itemID == candidate.itemID then
            oldScore = (ScoreLink(member.slots[slots[1]], "NORMAL"))
            rep = eq1; targetSlotID = slots[1]
        elseif candidate.isUnique and eq2 and eq2.itemID == candidate.itemID then
            oldScore = (ScoreLink(member.slots[slots[2]], "NORMAL"))
            rep = eq2; targetSlotID = slots[2]
        else
            local s1 = (ScoreLink(member.slots[slots[1]], "NORMAL"))
            local s2 = (ScoreLink(member.slots[slots[2]], "NORMAL"))
            if s1 <= s2 then
                oldScore = s1; rep = eq1; targetSlotID = slots[1]
            else
                oldScore = s2; rep = eq2; targetSlotID = slots[2]
            end
        end
        if rep then
            table.insert(replacedItems, rep)
            table.insert(oldSetup, { item = rep, role = "NORMAL" })
        end
        newSetup = { { item = candidate, role = "NORMAL" } }
        newScore = (Scorer.ScoreItem(candidate, weights, specCfg, "NORMAL", specKey, member.classFile))
        summaryLabel = rep and ("vs " .. rep.name) or "vs Empty Slot"
    else
        local eq = member.slots[slots[1]] and GSF.StatExtractor.Extract(member.slots[slots[1]]) or nil
        oldScore = (ScoreLink(member.slots[slots[1]], "NORMAL"))
        newScore = (Scorer.ScoreItem(candidate, weights, specCfg, "NORMAL", specKey, member.classFile))
        if eq then
            table.insert(replacedItems, eq)
            table.insert(oldSetup, { item = eq, role = "NORMAL" })
        end
        newSetup = { { item = candidate, role = "NORMAL" } }
        summaryLabel = eq and ("vs " .. eq.name) or "vs Empty Slot"
    end

    -- Dynamic Set-Bonus Scoring & Break Alerts for member (Party Upgrades & Alt Vault)
    local setLostScore, setGainScore, setLostStats, setGainStats, setLostPts, setGainPts, breaksSet, setAlerts, setNotes =
        EvaluateSetBonusTransitions(oldSetup, newSetup, member.slots, weights, specCfg, specKey, member.classFile)
    oldScore = oldScore + (setLostScore or 0)
    newScore = newScore + (setGainScore or 0)

    local delta = newScore - oldScore
    if not detailed and delta <= 0.5 then return nil end

    local pct = (oldScore > 0.01) and ((delta / oldScore) * 100) or nil
    if not detailed then
        return {
            delta     = delta,
            pct       = pct,
            breaksSet = breaksSet,
        }
    end

    -- Build full statDiffs & verdict for rich "What Changes & Why" display in Alt-View
    local oldStats, newStats = {}, {}
    local oldPts, newPts = {}, {}
    for _, entry in ipairs(oldSetup) do
        local _, pMap = Scorer.ScoreItem(entry.item, weights, specCfg, entry.role, specKey, member.classFile)
        for st, v in pairs(entry.item.stats or {}) do oldStats[st] = (oldStats[st] or 0) + v end
        for st, p in pairs(pMap or {}) do oldPts[st] = (oldPts[st] or 0) + p end
    end
    for _, entry in ipairs(newSetup) do
        local _, pMap = Scorer.ScoreItem(entry.item, weights, specCfg, entry.role, specKey, member.classFile)
        for st, v in pairs(entry.item.stats or {}) do newStats[st] = (newStats[st] or 0) + v end
        for st, p in pairs(pMap or {}) do newPts[st] = (newPts[st] or 0) + p end
    end
    for st, v in pairs(setLostStats or {}) do oldStats[st] = (oldStats[st] or 0) + v end
    for st, p in pairs(setLostPts or {}) do oldPts[st] = (oldPts[st] or 0) + p end
    for st, v in pairs(setGainStats or {}) do newStats[st] = (newStats[st] or 0) + v end
    for st, p in pairs(setGainPts or {}) do newPts[st] = (newPts[st] or 0) + p end

    local allStats = {}
    for st in pairs(oldStats) do allStats[st] = true end
    for st in pairs(newStats) do allStats[st] = true end
    for st in pairs(oldPts) do allStats[st] = true end
    for st in pairs(newPts) do allStats[st] = true end

    local statDiffs = {}
    for st in pairs(allStats) do
        local dVal = (newStats[st] or 0) - (oldStats[st] or 0)
        local dPts = (newPts[st] or 0) - (oldPts[st] or 0)
        if math.abs(dVal) >= 0.05 or math.abs(dPts) >= 0.05 then
            table.insert(statDiffs, {
                stat     = st,
                label    = GSF.STAT_LABELS[st] or st,
                deltaVal = dVal,
                deltaPts = dPts,
            })
        end
    end
    table.sort(statDiffs, function(a, b) return math.abs(a.deltaPts) > math.abs(b.deltaPts) end)

    local verdict = (delta > 0.25 and "UPGRADE") or (delta < -0.25 and "DOWNGRADE") or "SIDEGRADE"
    local capAlerts = {}
    for _, a in ipairs(setAlerts or {}) do table.insert(capAlerts, a) end
    local specialNotes = {}
    for _, n in ipairs(setNotes or {}) do table.insert(specialNotes, n) end
    for _, eff in ipairs(candidate.specialEffects or {}) do
        table.insert(specialNotes, eff)
    end

    return {
        verdict      = verdict,
        delta        = delta,
        pct          = pct,
        oldScore     = oldScore,
        newScore     = newScore,
        summaryLabel = summaryLabel,
        statDiffs    = statDiffs,
        capAlerts    = capAlerts,
        specialNotes = specialNotes,
        breaksSet    = breaksSet,
        targetSlotID = targetSlotID,
    }
end

-- Find upgrades inside a cached character snapshot's bags or bank (used for Alt-View)
function Scorer.FindSnapshotUpgrades(snap, containerKey, mode, specKey)
    local upgrades = {}
    if not snap or not snap[containerKey] then return upgrades end
    local member = {
        classFile     = snap.class,
        level         = snap.level or 60,
        specKey       = specKey or snap.spec,
        mode          = mode or snap.mode,
        slots         = snap.slots or {},
        customWeights = snap.customWeights,
        strictLevel   = true,
    }
    for _, entry in ipairs(snap[containerKey]) do
        if entry.link then
            local item = GSF.StatExtractor.Extract(entry.link)
            if item then
                local cmp = Scorer.CompareItemForMember(entry.link, member, member.mode, true)
                if cmp and cmp.verdict == "UPGRADE" then
                    table.insert(upgrades, {
                        item       = item,
                        bag        = entry.b,
                        slot       = entry.s,
                        bound      = entry.bound == true,
                        source     = (containerKey == "bank") and "BANK" or "BAG",
                        comparison = cmp,
                    })
                end
            end
        end
    end
    table.sort(upgrades, function(a, b) return a.comparison.delta > b.comparison.delta end)
    return upgrades
end

-- Find items in a cached character snapshot's bags or bank fitting a specific slotID
function Scorer.FindSnapshotItemsForSlot(snap, containerKey, slotID, mode, specKey)
    local matches = {}
    if not snap or not snap[containerKey] then return matches end
    local member = {
        classFile     = snap.class,
        level         = snap.level or 60,
        specKey       = specKey or snap.spec,
        mode          = mode or snap.mode,
        slots         = snap.slots or {},
        customWeights = snap.customWeights,
        strictLevel   = true,
    }
    for _, entry in ipairs(snap[containerKey]) do
        if entry.link then
            local item = GSF.StatExtractor.Extract(entry.link)
            if item and GSF.StatExtractor.CanClassEquip(item, member.classFile, member.level, false) then
                local slots = EQUIP_LOC_TO_SLOTS[item.equipLoc]
                local fits = false
                if slots then
                    for _, s in ipairs(slots) do
                        if s == slotID then fits = true break end
                    end
                end
                if not fits and (slotID == 16 or slotID == 17) and WEAPON_EQUIP_LOCS[item.equipLoc] then
                    fits = true
                end
                if fits then
                    local cmp = Scorer.CompareItemForMember(entry.link, member, member.mode, true)
                    if cmp then
                        table.insert(matches, { item = item, comparison = cmp })
                    end
                end
            end
        end
    end
    table.sort(matches, function(a, b) return (a.comparison.delta or 0) > (b.comparison.delta or 0) end)
    return matches
end

-- Pull: Find unbound BoE upgrades sitting on other same-realm/same-faction alts for targetSnap (or self if nil)
function Scorer.FindAltBoEUpgrades(targetSnap, mode, specKey)
    local upgrades = {}
    if not (GSF.Vault and GSF.Vault.GetAltBoEItems) then return upgrades end

    local isAlt = (targetSnap ~= nil)
    local faction = isAlt and targetSnap.faction or nil
    local excludeName = isAlt and targetSnap.name or nil
    local boeList = GSF.Vault.GetAltBoEItems(faction, excludeName)

    local member = nil
    if isAlt then
        member = {
            classFile     = targetSnap.class,
            level         = targetSnap.level or 60,
            specKey       = specKey or targetSnap.spec,
            mode          = mode or targetSnap.mode,
            slots         = targetSnap.slots or {},
            customWeights = targetSnap.customWeights,
            strictLevel   = true,
        }
    end

    for _, entry in ipairs(boeList) do
        local item = entry.item
        if item then
            local cmp
            if isAlt then
                cmp = Scorer.CompareItemForMember(item.link, member, member.mode, true)
            elseif GSF.StatExtractor.CanPlayerEquip(item, false) then
                cmp = Scorer.CompareItem(item.link, mode, specKey, false, nil, nil)
            end
            if cmp and cmp.verdict == "UPGRADE" then
                table.insert(upgrades, {
                    item       = item,
                    source     = "ALT",
                    ownerName  = entry.ownerName,
                    ownerClass = entry.ownerClass,
                    locLabel   = entry.locLabel,
                    comparison = cmp,
                })
            end
        end
    end

    table.sort(upgrades, function(a, b) return a.comparison.delta > b.comparison.delta end)
    return upgrades
end

-- Push: Check whether an unbound BoE item is an upgrade for any tracked alt (opt-in tooltip setting)
function Scorer.FindTooltipAltUpgrades(link)
    if not GearSimForeverDB or GearSimForeverDB.showAltUpgradesInTooltip ~= true then
        return nil
    end
    if not link or not (GSF.Vault and GSF.Vault.GetTrackedAltsForTooltip) then
        return nil
    end
    local candidate = GSF.StatExtractor.Extract(link)
    if not candidate or candidate.bindType ~= 2 then
        return nil
    end

    local alts = GSF.Vault.GetTrackedAltsForTooltip()
    if not alts or #alts == 0 then return nil end

    local maxDiff = (GearSimForeverDB and GearSimForeverDB.altUpgradeMaxLevelDiff ~= nil)
        and tonumber(GearSimForeverDB.altUpgradeMaxLevelDiff) or 8
    local itemReq = candidate.reqLevel or 1

    local results = {}
    for _, alt in ipairs(alts) do
        local altLvl = alt.level or 1
        local withinBracket = (maxDiff < 0) or (itemReq <= (altLvl + maxDiff))
        if withinBracket then
            local cmp = Scorer.CompareItemForMember(link, alt, alt.mode, false)
            if cmp and cmp.delta and cmp.delta > 0.5 then
                local spCfg = GSF.GetSpecConfig(alt.classFile, alt.specKey)
                table.insert(results, {
                    name      = alt.name,
                    classFile = alt.classFile,
                    level     = altLvl,
                    reqLevel  = itemReq,
                    specLabel = (spCfg and spCfg.label) or alt.specKey or "",
                    delta     = cmp.delta,
                    pct       = cmp.pct,
                    breaksSet = cmp.breaksSet,
                })
            end
        end
    end

    if #results == 0 then return nil end
    table.sort(results, function(a, b) return a.delta > b.delta end)
    return results
end

-- Keep bag cache fresh
GSF.RegisterCallback("GEAR_CHANGED", function()
    Scorer.RefreshBagCache()
end)

GSF.RegisterCallback("PROFILE_CHANGED", function()
    Scorer.RefreshBagCache()
end)

GSF.RegisterCallback("ADDON_READY", function()
    Scorer.RefreshBagCache()
end)

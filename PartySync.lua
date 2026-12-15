-- GearSimForever: Polite, Out-of-Combat Party Gear Inspect Cache
-- Quietly inspects party1..party4 when in range out of combat so item tooltips
-- can show whether a drop or tradeable item is an upgrade for your teammates.
local _, GSF = ...

GSF.PartySync = {}
local PS = GSF.PartySync

-- Cached party member snapshots keyed by GUID:
-- [guid] = { name, classFile, level, specKey, specLabel, specSource, slots = { [1..18] = link }, updatedAt }
local memberCache = {}
local manualSpecs = {} -- [guid] = specKey (preserved across periodic re-inspects)
local lastAttemptByGUID = {} -- [guid] = timestamp (prevents repeated NotifyInspect if server doesn't respond)
local pendingGUID = nil
local pendingUnit = nil
local lastRequestTime = 0

local function InferMemberSpec(unit, classFile, slots)
    local classData = GSF.Profiles and GSF.Profiles[classFile]
    if not classData then return "DEFAULT", "Default", "Default" end

    -- 0. Primary on WoW Forever (12.0 engine): C_Traits inspect config (-1 / INSPECT_TRAIT_CONFIG_ID)
    if GSF.ReadTraitTreePoints then
        local inspectCfgID = (Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID) or -1
        local bestIdx, tabPts = GSF.ReadTraitTreePoints(inspectCfgID)
        if bestIdx and tabPts and classData.tabToSpec and classData.tabToSpec[bestIdx] then
            local spKey = classData.tabToSpec[bestIdx]
            local spCfg = classData.specs[spKey]
            local srcStr = string.format("Talents %d/%d/%d", tabPts[1] or 0, tabPts[2] or 0, tabPts[3] or 0)
            return spKey, (spCfg and spCfg.label) or spKey, srcStr
        end
    end

    -- 1. Try Classic+ 3-tree inspect talent tabs fallback (GetTalentTabInfo(i, true) -> isInspect=true!)
    local getNumTabs = GetNumTalentTabs or (C_SpecializationInfo and C_SpecializationInfo.GetNumTalentTabs)
    local getTabInfo = GetTalentTabInfo or (C_SpecializationInfo and C_SpecializationInfo.GetTalentTabInfo)
    if getNumTabs and getTabInfo then
        local okN, numTabs = pcall(getNumTabs, true)
        if not okN or not numTabs or numTabs <= 0 then
            okN, numTabs = pcall(getNumTabs)
        end
        if okN and type(numTabs) == "number" and numTabs > 0 then
            local bestIdx, bestPoints = nil, 0
            local tabPts = {}
            for i = 1, numTabs do
                local okT, a, b, c, d, e = pcall(getTabInfo, i, true)
                local pts = 0
                if okT then
                    if type(a) == "number" and type(e) == "number" and e <= 100 then
                        pts = e
                    elseif type(a) == "string" and type(c) == "number" and c <= 100 then
                        pts = c
                    elseif type(e) == "number" and e <= 100 then
                        pts = e
                    elseif type(c) == "number" and c <= 100 then
                        pts = c
                    end
                    if pts > bestPoints then
                        bestPoints = pts
                        bestIdx = i
                    end
                end
                tabPts[i] = pts
            end
            if bestIdx and bestPoints > 0 and classData.tabToSpec and classData.tabToSpec[bestIdx] then
                local spKey = classData.tabToSpec[bestIdx]
                local spCfg = classData.specs[spKey]
                local srcStr = string.format("Talents %d/%d/%d", tabPts[1] or 0, tabPts[2] or 0, tabPts[3] or 0)
                return spKey, (spCfg and spCfg.label) or spKey, srcStr
            end
        end
    end

    -- 2. Try Retail/12.0 GetInspectSpecialization if available
    if GetInspectSpecialization then
        local ok, specID = pcall(GetInspectSpecialization, unit)
        if ok and type(specID) == "number" and specID > 0 and GetSpecializationInfoByID then
            local ok2, _, specName = pcall(GetSpecializationInfoByID, specID)
            if ok2 and type(specName) == "string" then
                local low = specName:lower()
                for spKey, spCfg in pairs(classData.specs) do
                    if (spCfg.label or ""):lower():find(low, 1, true) then
                        return spKey, spCfg.label, "Inspect Spec"
                    end
                end
            end
        end
    end

    -- 3. Infer from Dungeon Role (Tank / Healer / DPS)
    local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit) or "NONE"
    if role == "TANK" then
        if classData.specs.PROTECTION then return "PROTECTION", classData.specs.PROTECTION.label, "Role: Tank" end
        if classData.specs.FERAL_TANK then return "FERAL_TANK", classData.specs.FERAL_TANK.label, "Role: Tank" end
    elseif role == "HEALER" then
        if classData.specs.HOLY then return "HOLY", classData.specs.HOLY.label, "Role: Healer" end
        if classData.specs.RESTORATION then return "RESTORATION", classData.specs.RESTORATION.label, "Role: Healer" end
        if classData.specs.DISCIPLINE then return "DISCIPLINE", classData.specs.DISCIPLINE.label, "Role: Healer" end
    end

    -- 4. Infer from equipped Off-Hand (Shield on Warrior/Paladin -> Protection)
    if slots and slots[17] then
        local _, _, _, loc = GSF.API.GetItemInfoInstant(slots[17])
        if loc == "INVTYPE_SHIELD" and classData.specs.PROTECTION then
            return "PROTECTION", classData.specs.PROTECTION.label, "Gear: Shield"
        end
    end

    -- 5. Fallback to class default spec
    local defKey = classData.defaultSpec or "DEFAULT"
    local defCfg = classData.specs[defKey]
    return defKey, (defCfg and defCfg.label) or defKey, "Default"
end

local function CaptureInspectedUnit(unit)
    if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then return end
    local guid = UnitGUID(unit)
    if not guid then return end

    local _, classFile = UnitClass(unit)
    local name = UnitName(unit) or "Teammate"
    local level = UnitLevel(unit) or 60
    if level <= 0 then level = 60 end

    local slots = {}
    local foundAny = false
    for s = 1, 18 do
        if s ~= 4 then
            local link = GetInventoryItemLink(unit, s)
            if link then
                slots[s] = link
                foundAny = true
            end
        end
    end
    if not foundAny then return end

    local specKey, specLabel, specSource = InferMemberSpec(unit, classFile, slots)
    local overrideKey = manualSpecs[guid]
    if overrideKey then
        local classData = GSF.Profiles and GSF.Profiles[classFile]
        local ovCfg = classData and classData.specs and classData.specs[overrideKey]
        if ovCfg then
            specKey, specLabel, specSource = overrideKey, ovCfg.label or overrideKey, "Manual"
        end
    end

    memberCache[guid] = {
        guid       = guid,
        name       = name,
        classFile  = classFile,
        level      = level,
        specKey    = specKey,
        specLabel  = specLabel,
        specSource = specSource,
        slots      = slots,
        updatedAt  = GetTime(),
    }
end

local function TryInspectNextPartyMember()
    if not GearSimForeverDB or GearSimForeverDB.showPartyUpgrades == false then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if InspectFrame and InspectFrame:IsShown() then return end
    if not IsInGroup or not IsInGroup() or (IsInRaid and IsInRaid()) then return end

    local now = GetTime()
    if (now - lastRequestTime) < 1.8 then return end

    local num = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
    if num <= 0 then return end

    for i = 1, num do
        local unit = "party" .. i
        if UnitExists(unit) and UnitIsConnected(unit) and CanInspect(unit, false) then
            local guid = UnitGUID(unit)
            local cached = guid and memberCache[guid]
            -- Inspect if never cached, older than 30s (if Default fallback), or older than 90s
            -- Always enforce a 20s per-teammate attempt cooldown so unresponsive units are never spammed.
            local staleAfter = (cached and cached.specSource == "Default") and 30 or 90
            local lastTry = guid and lastAttemptByGUID[guid] or 0
            if guid and (now - lastTry) >= 20 and (not cached or (now - cached.updatedAt) > staleAfter) then
                pendingGUID = guid
                pendingUnit = unit
                lastRequestTime = now
                lastAttemptByGUID[guid] = now
                pcall(NotifyInspect, unit)
                return
            end
        end
    end
end

-- Public: find which cached party members would get an upgrade from `link`
function PS.FindPartyUpgrades(link)
    if not GearSimForeverDB or GearSimForeverDB.showPartyUpgrades == false then return {} end
    if not IsInGroup or not IsInGroup() then return {} end

    local results = {}
    local num = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
    for i = 1, num do
        local unit = "party" .. i
        local guid = UnitExists(unit) and UnitGUID(unit) or nil
        local member = guid and memberCache[guid]
        if member then
            local cmp = GSF.Scorer.CompareItemForMember(link, member)
            if cmp and cmp.delta > 0.5 then
                local altMode = ((member.level or 60) < 60) and "ST" or "AOE"
                local altCmp = GSF.Scorer.CompareItemForMember(link, member, altMode)
                table.insert(results, {
                    name      = member.name,
                    classFile = member.classFile,
                    specLabel = member.specLabel,
                    delta     = cmp.delta,
                    pct       = cmp.pct,
                    breaksSet = cmp.breaksSet,
                    altLabel  = (altMode == "ST") and "ST" or "AoE",
                    altDelta  = altCmp and altCmp.delta or nil,
                })
            end
        end
    end

    table.sort(results, function(a, b) return a.delta > b.delta end)
    return results
end

-- Public: return ordered snapshot of current 5-man party members for the UI popover
function PS.GetPartySnapshot()
    local list = {}
    if not (IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid()) then return list end
    local num = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
    for i = 1, num do
        local unit = "party" .. i
        if UnitExists(unit) then
            local guid = UnitGUID(unit)
            local name = UnitName(unit) or unit
            local _, classFile = UnitClass(unit)
            local level = UnitLevel(unit) or 0
            local m = guid and memberCache[guid]
            local slotCount = 0
            if m and m.slots then
                for _ in pairs(m.slots) do slotCount = slotCount + 1 end
            end
            table.insert(list, {
                unit       = unit,
                guid       = guid,
                name       = (m and m.name) or name,
                classFile  = (m and m.classFile) or classFile or "WARRIOR",
                level      = (m and m.level) or (level > 0 and level or 60),
                slotCount  = slotCount,
                specKey    = m and m.specKey or nil,
                specLabel  = (m and m.specLabel) or "Not scanned",
                specSource = (m and m.specSource) or "Pending",
                cached     = m ~= nil,
                inRange    = (CanInspect and CanInspect(unit, false)) or false,
            })
        end
    end
    return list
end

-- Public: cycle a teammate's spec override (cycles class specs -> back to Auto)
function PS.CycleMemberSpec(guid, classFile)
    if not guid or not classFile then return end
    local classData = GSF.Profiles and GSF.Profiles[classFile]
    if not classData or not classData.specs then return end

    local order, seen = {}, {}
    for _, spKey in ipairs(classData.tabToSpec or {}) do
        if classData.specs[spKey] and not seen[spKey] then
            seen[spKey] = true
            table.insert(order, spKey)
        end
    end
    for spKey in pairs(classData.specs) do
        if not seen[spKey] then
            seen[spKey] = true
            table.insert(order, spKey)
        end
    end
    if #order == 0 then return end

    local cur = manualSpecs[guid] or (memberCache[guid] and memberCache[guid].specKey)
    local nextKey = order[1]
    for i, k in ipairs(order) do
        if k == cur then
            nextKey = (i == #order and manualSpecs[guid]) and nil or order[(i % #order) + 1]
            break
        end
    end

    manualSpecs[guid] = nextKey
    local m = memberCache[guid]
    if m then
        if nextKey and classData.specs[nextKey] then
            m.specKey = nextKey
            m.specLabel = classData.specs[nextKey].label or nextKey
            m.specSource = "Manual"
        else
            m.updatedAt = 0
            m.specSource = "Auto (rescanning)"
            TryInspectNextPartyMember()
        end
    end
    GSF.FireCallback("PARTY_CACHE_UPDATED")
end

-- Public: force an immediate polite re-inspect of all in-range party members
function PS.ForceRescan()
    for _, m in pairs(memberCache) do
        m.updatedAt = 0
    end
    wipe(lastAttemptByGUID)
    lastRequestTime = 0
    TryInspectNextPartyMember()
    GSF.FireCallback("PARTY_CACHE_UPDATED")
end

-- Print cached party sync status (and optional item link comparison trace) for /gsf party [link]
function PS.PrintStatus(testLink)
    if not (IsInGroup and IsInGroup()) then
        GSF.Print("PartySync: You are not currently in a party.")
        return
    end
    local num = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
    GSF.Print("PartySync status (" .. num .. " party member(s)):")
    for i = 1, num do
        local unit = "party" .. i
        local name = UnitName(unit) or unit
        local guid = UnitGUID(unit)
        local m = guid and memberCache[guid]
        if m then
            local cnt = 0
            for _ in pairs(m.slots) do cnt = cnt + 1 end
            GSF.Print(string.format("  %s (Lvl %d %s - %s [%s]): %d slots cached",
                m.name, m.level, m.classFile, m.specLabel, m.specSource or "?", cnt))
            if testLink and testLink ~= "" then
                local cand = GSF.StatExtractor.Extract(testLink)
                if not cand then
                    GSF.Print("    -> Extract failed for link")
                else
                    local okEquip, reason = GSF.StatExtractor.CanClassEquip(cand, m.classFile, m.level or 60, true)
                    local cmp = okEquip and GSF.Scorer.CompareItemForMember(testLink, m) or nil
                    GSF.Print(string.format("    -> %s: canEquip=%s (%s) delta=%s",
                        cand.name or "?", tostring(okEquip), tostring(reason or "ok"),
                        cmp and string.format("%.1f", cmp.delta) or "nil/downgrade"))
                end
            end
        else
            local inRange = CanInspect and CanInspect(unit, false)
            GSF.Print(string.format("  %s: not cached yet (%s)", name, inRange and "in range - inspecting soon" or "too far to inspect"))
        end
    end
end

-- Event driver + gentle background ticker (every 5s out of combat when in a 5-man party)
local lastInspectedGUID = nil
local psFrame = CreateFrame("Frame")
psFrame:RegisterEvent("INSPECT_READY")
psFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
psFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
psFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")

psFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "INSPECT_READY" then
        lastInspectedGUID = arg1
        -- Capture BOTH our own background inspects AND manual player inspects of party members!
        -- NEVER call ClearInspectPlayer() here — doing so wipes Blizzard's own Inspect window!
        local matchedUnit = nil
        if pendingGUID and arg1 == pendingGUID and pendingUnit then
            matchedUnit = pendingUnit
            pendingGUID = nil
            pendingUnit = nil
        elseif arg1 and IsInGroup and IsInGroup() then
            local num = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
            for i = 1, num do
                local u = "party" .. i
                if UnitExists(u) and UnitGUID(u) == arg1 then
                    matchedUnit = u
                    break
                end
            end
        end
        if matchedUnit then
            local expectedGUID = UnitGUID(matchedUnit)
            CaptureInspectedUnit(matchedUnit)
            GSF.FireCallback("PARTY_CACHE_UPDATED")
            -- Retry at 0.25s and 0.65s (talent data can arrive slightly after gear data!)
            -- Guard with lastInspectedGUID so another addon's NotifyInspect cannot cross-contaminate talents.
            if C_Timer and C_Timer.After and expectedGUID then
                local uCopy = matchedUnit
                C_Timer.After(0.25, function()
                    if lastInspectedGUID == expectedGUID and UnitExists(uCopy) and UnitGUID(uCopy) == expectedGUID and not (InspectFrame and InspectFrame:IsShown()) then
                        CaptureInspectedUnit(uCopy)
                        GSF.FireCallback("PARTY_CACHE_UPDATED")
                    end
                end)
                C_Timer.After(0.65, function()
                    local cur = memberCache[expectedGUID]
                    if lastInspectedGUID == expectedGUID and cur and cur.specSource == "Default" and UnitExists(uCopy) and UnitGUID(uCopy) == expectedGUID and not (InspectFrame and InspectFrame:IsShown()) then
                        CaptureInspectedUnit(uCopy)
                        GSF.FireCallback("PARTY_CACHE_UPDATED")
                    end
                end)
            end
        end
    elseif event == "UNIT_INVENTORY_CHANGED" then
        -- When a party member equips new loot in a dungeon, invalidate their cache immediately
        -- so the next out-of-combat inspect refreshes their gear right away.
        if type(arg1) == "string" and arg1:match("^party[1-4]$") then
            local guid = UnitGUID(arg1)
            if guid then
                lastAttemptByGUID[guid] = nil
                if memberCache[guid] then
                    memberCache[guid].updatedAt = 0
                end
                if not (InCombatLockdown and InCombatLockdown()) then
                    TryInspectNextPartyMember()
                end
            end
        end
    elseif event == "GROUP_ROSTER_UPDATE" then
        if not (IsInGroup and IsInGroup()) then
            wipe(memberCache)
            wipe(manualSpecs)
            wipe(lastAttemptByGUID)
            GSF.FireCallback("PARTY_CACHE_UPDATED")
        else
            TryInspectNextPartyMember()
            GSF.FireCallback("PARTY_CACHE_UPDATED")
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        TryInspectNextPartyMember()
    end
end)

GSF.RegisterCallback("ADDON_READY", function()
    if C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(5.0, TryInspectNextPartyMember)
    end
end)

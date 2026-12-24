-- GearSimForever: Tab 2 ("Gear to Get" Upgrade Browser, Slot Strip, Dungeon Sub-Filter & Wishlist)
local _, GSF = ...

GSF.UI = GSF.UI or {}
local UI = GSF.UI

local gearToGetFilter = "ALL"
local gearToGetPreset = nil
local gearToGetMinLvl = nil
local gearToGetMaxLvl = nil
local gearToGetDungeon = "ALL"
local gearToGetZone = "ALL"
local lastGearPending = 0
local gearToGetSlot = "ALL"
local gearToGetSearch = ""
local selectedGetGearItemID = nil
local dungeonMenuFrame = nil
local zoneMenuFrame = nil
local twinkMenuFrame = nil
local whereToGoFrame = nil
local gearToGetBiSMode = false
local activeTwinkKey = "NONE"
local lastGearToGetMode = nil

local function IsCraftedAllowed(rec, playerProfs, onlyMyProf)
    if rec.category ~= "CRAFTED" then return true end
    local hasProf = (rec.profession and playerProfs and playerProfs[rec.profession]) == true
    -- BoP (bindType == 1) crafted items are ONLY obtainable if the character has that profession!
    if rec.item and rec.item.bindType == 1 and not hasProf then
        return false
    end
    if onlyMyProf and not hasProf then
        return false
    end
    return true
end

local function OpenMapAndPin(mapID, x, y, label)
    if not mapID then return false end
    local hasCoords = (type(x) == "number" and type(y) == "number" and x > 0 and y > 0)

    -- 1. Native Blizzard Map Pin + 3D SuperTrack arrow (zero external addon dependency!)
    if hasCoords and C_Map and C_Map.CanSetUserWaypointOnMap and UiMapPoint and UiMapPoint.CreateFromCoordinates then
        local okCan, canPin = pcall(C_Map.CanSetUserWaypointOnMap, mapID)
        if okCan and canPin then
            local pt = UiMapPoint.CreateFromCoordinates(mapID, x / 100, y / 100)
            if pt then
                pcall(C_Map.SetUserWaypoint, pt)
                if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                    pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
                end
            end
        end
    end

    -- 2. Optional TomTom waypoint if installed (completely optional)
    if hasCoords and TomTom and TomTom.AddWaypoint then
        pcall(TomTom.AddWaypoint, TomTom, mapID, x / 100, y / 100, { title = label or "GearSim Target" })
    end

    -- 3. Open World Map & zoom directly to the target zone (works natively with Blizzard Map & OpenMap)
    if OpenWorldMap then
        pcall(OpenWorldMap, mapID)
    else
        if ToggleWorldMap and not (WorldMapFrame and WorldMapFrame:IsShown()) then
            pcall(ToggleWorldMap)
        end
        if WorldMapFrame and WorldMapFrame.SetMapID then
            pcall(WorldMapFrame.SetMapID, WorldMapFrame, mapID)
        end
    end

    local mapInfo = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    local zoneName = (mapInfo and mapInfo.name) or ("Map " .. tostring(mapID))
    if hasCoords then
        GSF.Print(string.format("Pinned %s in %s (%.1f, %.1f) on your map.", label or "target", zoneName, x, y))
    else
        GSF.Print(string.format("Opened map to %s for %s.", zoneName, label or "target"))
    end
    return true
end

local function IsQuestCompleted(qid)
    if not qid then return false end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, qid)
        if ok then return done == true end
    elseif IsQuestFlaggedCompleted then
        local ok, done = pcall(IsQuestFlaggedCompleted, qid)
        if ok then return done == true end
    end
    return false
end

local function IsOnQuest(qid)
    if not qid then return false end
    if C_QuestLog and C_QuestLog.IsOnQuest then
        local ok, on = pcall(C_QuestLog.IsOnQuest, qid)
        if ok then return on == true end
    end
    return false
end

-- Return "DONE", "INLOG" (on reward quest), "ONPRE" (on prereq quest), "READY" (prereq done), "CHAIN", or nil
local function GetQuestChainState(rec)
    if GSF.Vault and GSF.Vault.IsViewingAlt and GSF.Vault.IsViewingAlt() then return nil end
    if not rec or rec.category ~= "QUEST" then return nil end
    if rec.qid and IsQuestCompleted(rec.qid) then
        return "DONE"
    end
    if rec.qid and IsOnQuest(rec.qid) then
        return "INLOG"
    end
    if rec.pq then
        if IsQuestCompleted(rec.pq) then return "READY" end
        if IsOnQuest(rec.pq) then return "ONPRE" end
        return "CHAIN"
    end
    return nil
end

local function GetDungeonInfo(zoneName)
    if not zoneName then return nil end
    local tbl = GSF.GearDB and GSF.GearDB.DUNGEON_LEVELS
    return tbl and tbl[zoneName:lower()] or nil
end

local function BuildWhereToGoSummary(rawUpgrades, playerProfs, feasibleCap, capLabel, isPlanningFuture, playerLvl)
    local dungeons = {}
    local questZones = {}
    local craftedProfs = {}
    local craftedAll = { count = 0, bestBySlot = {} }
    local onlyMyProf = (GearSimForeverDB and GearSimForeverDB.onlyMyProfessions == true)
        or (GSF.IsSelfFoundActive and GSF.IsSelfFoundActive())
    local isHCSub60 = (GSF.IsHardcoreActive and GSF.IsHardcoreActive()) and ((playerLvl or GSF.GetPlayerLevel()) < 60)
    playerLvl = playerLvl or GSF.GetPlayerLevel()

    local function IsItemFeasible(rec)
        if isPlanningFuture then return true end
        local req = (rec.item and rec.item.reqLevel) or 0
        local effLvl = (req > 0) and req or (rec.recLevel or 1)
        return effLvl <= feasibleCap
    end

    local function IsQuestFeasible(rec)
        if GetQuestChainState(rec) == "DONE" then return false end
        if isPlanningFuture then
            return (not rec.qMin) or (rec.qMin <= feasibleCap)
        end
        if rec.qMin and rec.qMin > 0 then
            local ql = rec.qLvl or rec.recLevel or rec.qMin
            return (playerLvl >= rec.qMin) and (ql <= (playerLvl + 3))
        end
        return (rec.recLevel or 1) <= feasibleCap
    end

    local function IsDungeonFeasible(zoneName)
        local dInfo = GetDungeonInfo(zoneName)
        if not dInfo then return false end
        if isPlanningFuture then
            return dInfo.recMin <= (feasibleCap + 2)
        end
        return playerLvl >= (dInfo.recMin - 2)
    end

    local function IsLowDropSource(rec)
        local s = rec and rec.source or ""
        return (s:find("%(Trash%)") ~= nil) or (s:find("^World Drop") ~= nil)
    end

    local function AddToBucket(map, name, slotKey, val, isQuest, dInfo, isLowDrop)
        local b = map[name]
        if not b then
            b = { name = name, drops = 0, quests = 0, lowDrops = 0, count = 0, bestBySlot = {}, bestSlotIsLow = {}, dInfo = dInfo }
            map[name] = b
        end
        b.count = b.count + 1
        if isQuest then
            b.quests = b.quests + 1
        else
            b.drops = b.drops + 1
            if isLowDrop then b.lowDrops = b.lowDrops + 1 end
        end
        -- Track 4 (24h sub-60 HC dungeon lockout): prioritize guaranteed Dungeon Quest rewards over RNG boss drops
        local effVal = (isHCSub60 and isQuest and dInfo) and (val * 1.25) or val
        if effVal > (b.bestBySlot[slotKey] or 0) then
            b.bestBySlot[slotKey] = effVal
            b.bestSlotIsLow[slotKey] = (not isQuest) and (isLowDrop == true)
        end
    end

    -- First pass: record all feasible dungeon drops & crafted items
    for _, rec in ipairs(rawUpgrades or {}) do
        if IsItemFeasible(rec) then
            local val = (rec.isBiS and rec.rawScore) or (rec.comparison and rec.comparison.delta) or 0
            if val > 0.25 then
                local loc = (rec.item and rec.item.equipLoc) or "OTHER"
                if loc == "INVTYPE_ROBE" then loc = "INVTYPE_CHEST" end

                if rec.category == "DUNGEON" and rec.source then
                    local zone = rec.source:match("^([^%(]+)")
                    zone = zone and zone:match("^%s*(.-)%s*$")
                    if zone and zone ~= "" and not rec.source:find("^Drop:") and not rec.source:find("^Rep:") then
                        if IsDungeonFeasible(zone) then
                            AddToBucket(dungeons, zone, loc, val, false, GetDungeonInfo(zone), IsLowDropSource(rec))
                        end
                    end
                elseif rec.category == "CRAFTED" then
                    local prof = rec.profession or "Crafted"
                    if IsCraftedAllowed(rec, playerProfs, onlyMyProf) then
                        AddToBucket(craftedProfs, prof, loc, val, false, nil, false)
                        craftedAll.count = craftedAll.count + 1
                        if val > (craftedAll.bestBySlot[loc] or 0) then
                            craftedAll.bestBySlot[loc] = val
                        end
                    end
                end
            end
        end
    end

    -- Second pass: fold feasible dungeon quests into their dungeon, and outdoor quests into questZones
    for _, rec in ipairs(rawUpgrades or {}) do
        if rec.category == "QUEST" and IsQuestFeasible(rec) and rec.source and not rec.source:find("^Vendor:") then
            local val = (rec.isBiS and rec.rawScore) or (rec.comparison and rec.comparison.delta) or 0
            if val > 0.25 then
                local loc = (rec.item and rec.item.equipLoc) or "OTHER"
                if loc == "INVTYPE_ROBE" then loc = "INVTYPE_CHEST" end
                local zone = rec.source:match("%(([^%(%)]+)%)%s*$")
                if zone and zone ~= "" then
                    local dInfo = GetDungeonInfo(zone)
                    if dInfo then
                        if IsDungeonFeasible(zone) then
                            AddToBucket(dungeons, zone, loc, val, true, dInfo)
                        end
                    else
                        AddToBucket(questZones, zone, loc, val, true, nil)
                    end
                end
            end
        end
    end

    local function FinalizeList(map)
        local out = {}
        for _, b in pairs(map) do
            local total, slots, lowSlots = 0, 0, 0
            for sk, v in pairs(b.bestBySlot) do
                total = total + v
                slots = slots + 1
                if b.bestSlotIsLow and b.bestSlotIsLow[sk] then
                    lowSlots = lowSlots + 1
                end
            end
            b.totalGain = total
            b.slotCount = slots
            b.lowSlotCount = lowSlots
            if total > 0.5 then table.insert(out, b) end
        end
        table.sort(out, function(a, b)
            if math.abs(a.totalGain - b.totalGain) > 0.5 then return a.totalGain > b.totalGain end
            return a.count > b.count
        end)
        return out
    end

    local dungeonList = FinalizeList(dungeons)
    local questList = FinalizeList(questZones)
    local craftList = FinalizeList(craftedProfs)

    local cTotal, cSlots = 0, 0
    for _, v in pairs(craftedAll.bestBySlot) do cTotal = cTotal + v; cSlots = cSlots + 1 end
    craftedAll.totalGain = cTotal
    craftedAll.slotCount = cSlots

    local topDGain = (dungeonList[1] and dungeonList[1].totalGain) or 0
    local craftVerdict
    if cTotal <= 0.5 then
        craftVerdict = onlyMyProf
            and "No upgrades from your learned professions right now (toggle 'My Profs' in Settings to see AH gear)."
            or "Dungeons & quests are your best path right now."
    elseif topDGain <= 0.5 or cTotal >= (topDGain * 0.85) then
        craftVerdict = string.format("Strong right now! +%.0f pts across %d slot(s) — rivals/beats dungeon farming.", cTotal, cSlots)
    else
        craftVerdict = string.format("Viable supplement: +%.0f pts across %d slot(s) alongside dungeon runs.", cTotal, cSlots)
    end

    return {
        dungeons = dungeonList,
        questZones = questList,
        craftedProfs = craftList,
        craftedAll = craftedAll,
        craftVerdict = craftVerdict,
        capLabel = capLabel,
        playerProfs = playerProfs or {},
        onlyMyProf = onlyMyProf,
    }
end

local TWINK_PRESETS = {
    { key = "NONE",   label = "Off (Normal)",         short = "BG Bracket: Off", minL = nil, maxL = nil, bis = false },
    { key = "MYBG",   label = "My BG Bracket (Auto)", short = "My BG",       minL = nil, maxL = nil, bis = true },
    { key = "T19",    label = "Twink 18-19 BiS",      short = "Twink 19",    minL = 10,  maxL = 19,  bis = true },
    { key = "T29",    label = "Twink 28-29 BiS",      short = "Twink 29",    minL = 20,  maxL = 29,  bis = true },
    { key = "T39",    label = "Twink 38-39 BiS",      short = "Twink 39",    minL = 30,  maxL = 39,  bis = true },
    { key = "T49",    label = "Twink 48-49 BiS",      short = "Twink 49",    minL = 40,  maxL = 49,  bis = true },
    { key = "T59",    label = "Twink 58-59 BiS",      short = "Twink 59",    minL = 50,  maxL = 59,  bis = true },
    { key = "PVP60",  label = "60 PvP BiS",           short = "60 PvP BiS",  minL = 55,  maxL = 60,  bis = true },
}

local function ApplyMyBGBracket()
    local bMin, bMax, bLbl = 10, 19, "10-19"
    if GSF.Readiness and GSF.Readiness.GetBGBracket then
        bMin, bMax, bLbl = GSF.Readiness.GetBGBracket(GSF.GetPlayerLevel())
    end
    activeTwinkKey = "MYBG"
    gearToGetPreset = "TWINK"
    gearToGetMinLvl, gearToGetMaxLvl = bMin, bMax
    gearToGetBiSMode = true
    return bLbl
end

-- Concise PvP / Twink enchant recommendations by equipLoc & weaponRole
local function GetPvPEnchantHint(equipLoc, specCfg, maxLvl)
    if not equipLoc then return nil end
    local role = (specCfg and specCfg.weaponRole) or "CASTER"
    local isCaster = (role == "CASTER")
    local isRanged = (role == "RANGED_STATSTICK")
    local isLowTwink = (maxLvl and maxLvl <= 39)

    if equipLoc == "INVTYPE_HEAD" or equipLoc == "INVTYPE_LEGS" then
        return "Lesser Arcanum of Constitution (+100 HP)"
    elseif equipLoc == "INVTYPE_CHEST" or equipLoc == "INVTYPE_ROBE" then
        return isLowTwink and "+100 Health (or +4 All Stats)" or "+100 Health / +4 All Stats"
    elseif equipLoc == "INVTYPE_FEET" then
        return "Minor Speed (+8% Move Speed) or +7 Stamina"
    elseif equipLoc == "INVTYPE_WRIST" then
        return isCaster and "+9 Stamina (or +7 Intellect)" or "+9 Stamina (or +9 Strength)"
    elseif equipLoc == "INVTYPE_CLOAK" then
        return isLowTwink and "+70 Armor (or +3 Agility / +5 All Res)" or "+5 All Resist / +3 Agility"
    elseif equipLoc == "INVTYPE_HAND" then
        if isCaster then return "+20 Spell Power / +15 Healing / +7 Stamina"
        elseif isRanged then return "+15 Agility (or +7 Agility)"
        else return "+15 Agility / +7 Strength / Riding Skill" end
    elseif equipLoc == "INVTYPE_SHIELD" then
        return "+7 Stamina (or Mithril Spike)"
    elseif equipLoc == "INVTYPE_RANGED" or equipLoc == "INVTYPE_RANGEDRIGHT" then
        if isRanged then return isLowTwink and "Deadly Scope (+5 Dmg) / Sniper Scope (+7 Dmg)" or "Biznicks 247x128 (+3% Hit) / Sniper Scope" end
        return nil
    elseif equipLoc == "INVTYPE_2HWEAPON" or equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_WEAPONMAINHAND" or equipLoc == "INVTYPE_WEAPONOFFHAND" then
        if isCaster then return "+30 Spell Power / +55 Healing / +22 Intellect"
        elseif isRanged or role == "FERAL_CAT" or role == "FERAL_BEAR" then return "+25 Agility (2H) or +15 Agility (1H)"
        else return isLowTwink and "Fiery Weapon / Crusader / +15 Agility" or "Crusader / +25 Agility (2H) / +15 Agility" end
    end
    return nil
end

local gearQueryCache = { key = nil, raw = nil, pending = 0 }

UI.DEFAULT_PRESET_OPTIONS = {
    { key = "MYLVL",    label = "My Level (-/+)" },
    { key = "UPCOMING", label = "Upcoming (+15)" },
    { key = "PREBIS",   label = "Pre-BiS (52-60)" },
    { key = "BIS60",    label = "60 BiS (58-60)" },
}

local SLOT_FILTERS = {
    { key = "ALL",      label = "All Slots", icon = "Interface\\Icons\\INV_Misc_Bag_08" },
    { key = "HEAD",     label = "Head",      icon = "Interface\\Icons\\INV_Helmet_03" },
    { key = "NECK",     label = "Neck",      icon = "Interface\\Icons\\INV_Jewelry_Necklace_07" },
    { key = "SHOULDER", label = "Shoulders", icon = "Interface\\Icons\\INV_Shoulder_09" },
    { key = "BACK",     label = "Back",      icon = "Interface\\Icons\\INV_Misc_Cape_18" },
    { key = "CHEST",    label = "Chest",     icon = "Interface\\Icons\\INV_Chest_Chain_05" },
    { key = "WRIST",    label = "Wrists",    icon = "Interface\\Icons\\INV_Bracer_07" },
    { key = "HANDS",    label = "Hands",     icon = "Interface\\Icons\\INV_Gauntlets_05" },
    { key = "WAIST",    label = "Waist",     icon = "Interface\\Icons\\INV_Belt_04" },
    { key = "LEGS",     label = "Legs",      icon = "Interface\\Icons\\INV_Pants_02" },
    { key = "FEET",     label = "Feet",      icon = "Interface\\Icons\\INV_Boots_05" },
    { key = "RING",     label = "Rings",     icon = "Interface\\Icons\\INV_Jewelry_Ring_03" },
    { key = "TRINKET",  label = "Trinkets",  icon = "Interface\\Icons\\INV_Jewelry_Talisman_07" },
    { key = "MH",       label = "Main Hand", icon = "Interface\\Icons\\INV_Sword_04" },
    { key = "OH",       label = "Off Hand",  icon = "Interface\\Icons\\INV_Shield_04" },
    { key = "RANGED",   label = "Ranged",    icon = "Interface\\Icons\\INV_Weapon_Bow_07" },
}

function UI.InvalidateGearQueryCache()
    gearQueryCache.key = nil
    gearQueryCache.raw = nil
    if GSF.GearDB and GSF.GearDB.InvalidateScan then
        GSF.GearDB.InvalidateScan()
    end
end

function UI.HideGearToGetPopups()
    if dungeonMenuFrame then dungeonMenuFrame:Hide() end
    if zoneMenuFrame then zoneMenuFrame:Hide() end
    if twinkMenuFrame then twinkMenuFrame:Hide() end
    if whereToGoFrame then whereToGoFrame:Hide() end
end

function UI.ApplyPresetBounds(presetKey)
    local lvl = GSF.GetPlayerLevel()
    local below = (GearSimForeverDB and tonumber(GearSimForeverDB.myLvlBelow)) or 12
    local above = (GearSimForeverDB and tonumber(GearSimForeverDB.myLvlAbove)) or 6
    gearToGetPreset = presetKey or "MYLVL"
    if gearToGetPreset == "PREBIS" then
        gearToGetMinLvl, gearToGetMaxLvl = 52, 60
    elseif gearToGetPreset == "BIS60" then
        gearToGetMinLvl, gearToGetMaxLvl = 58, 60
    elseif gearToGetPreset == "UPCOMING" then
        gearToGetMinLvl, gearToGetMaxLvl = math.max(1, lvl), math.min(60, lvl + 15)
    else
        if lvl >= 58 then
            gearToGetMinLvl, gearToGetMaxLvl = 52, 60
        elseif lvl < 10 then
            -- First dungeon & crafted upgrades in WoW Forever begin at Lvl 10-15
            gearToGetMinLvl = 1
            gearToGetMaxLvl = math.max(15, lvl + above)
        else
            gearToGetMinLvl = math.max(1, lvl - below)
            gearToGetMaxLvl = math.min(60, lvl + above)
        end
    end
end

function UI.GetGearToGetPreset()
    return gearToGetPreset
end

function UI.JumpToSlotUpgrades(slotFilterKey)
    gearToGetSlot = slotFilterKey or "ALL"
    gearToGetFilter = "ALL"
    gearToGetDungeon = "ALL"
    gearToGetZone = "ALL"
    gearToGetSearch = ""
    selectedGetGearItemID = nil
    UI.InvalidateGearQueryCache()
    if UI.mainFrame and UI.mainFrame.getGearSearchBox then
        UI.mainFrame.getGearSearchBox:SetText("")
    end
    if UI.SwitchTab then
        UI.SwitchTab("GETGEAR")
    end
end

local function EnsureDefaultLevelRange()
    if gearToGetMinLvl and gearToGetMaxLvl and gearToGetPreset then return end
    UI.ApplyPresetBounds((GearSimForeverDB and GearSimForeverDB.defaultGearPreset) or "MYLVL")
end

local function GetEquipSignature()
    local parts = {}
    for s = 1, 18 do
        if s ~= 4 then parts[#parts + 1] = GetInventoryItemLink("player", s) or "" end
    end
    return table.concat(parts, "|")
end

local function ExtractDungeonName(sourceStr)
    if not sourceStr then return nil end
    if sourceStr:find("^Rep:") or sourceStr:find("^Drop:") or sourceStr == "World Drop" then return nil end
    local zone = sourceStr:match("^([^%(]+)")
    if zone then
        zone = zone:match("^%s*(.-)%s*$")
        if zone ~= "" then return zone end
    end
    return nil
end

-- Return (dungeonName, isDungeonQuest) if this item drops in OR is a quest inside a known dungeon
local function GetRecordDungeon(rec)
    if not rec or not rec.source then return nil, false end
    if rec.category == "DUNGEON" then
        local dz = ExtractDungeonName(rec.source)
        return dz, false
    elseif rec.category == "QUEST" and not rec.source:find("^Vendor:") then
        local zone = rec.source:match("%(([^%(%)]+)%)%s*$")
        if zone and GetDungeonInfo(zone) then
            return zone, true
        end
    end
    return nil, false
end

local function MatchesSlotFilter(equipLoc, slotFilter)
    if not slotFilter or slotFilter == "ALL" then return true end
    if not equipLoc then return false end
    if slotFilter == "HEAD"     then return equipLoc == "INVTYPE_HEAD" end
    if slotFilter == "NECK"     then return equipLoc == "INVTYPE_NECK" end
    if slotFilter == "SHOULDER" then return equipLoc == "INVTYPE_SHOULDER" end
    if slotFilter == "BACK"     then return equipLoc == "INVTYPE_CLOAK" end
    if slotFilter == "CHEST"    then return equipLoc == "INVTYPE_CHEST" or equipLoc == "INVTYPE_ROBE" end
    if slotFilter == "WRIST"    then return equipLoc == "INVTYPE_WRIST" end
    if slotFilter == "HANDS"    then return equipLoc == "INVTYPE_HAND" end
    if slotFilter == "WAIST"    then return equipLoc == "INVTYPE_WAIST" end
    if slotFilter == "LEGS"     then return equipLoc == "INVTYPE_LEGS" end
    if slotFilter == "FEET"     then return equipLoc == "INVTYPE_FEET" end
    if slotFilter == "RING"     then return equipLoc == "INVTYPE_FINGER" end
    if slotFilter == "TRINKET"  then return equipLoc == "INVTYPE_TRINKET" end
    if slotFilter == "MH"       then return equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_2HWEAPON" or equipLoc == "INVTYPE_WEAPONMAINHAND" end
    if slotFilter == "OH"       then return equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_WEAPONOFFHAND" or equipLoc == "INVTYPE_HOLDABLE" or equipLoc == "INVTYPE_SHIELD" end
    if slotFilter == "RANGED"   then return equipLoc == "INVTYPE_RANGED" or equipLoc == "INVTYPE_RANGEDRIGHT" or equipLoc == "INVTYPE_THROWN" or equipLoc == "INVTYPE_RELIC" end
    return true
end

function UI.UpdateSlotStripTheme()
    local panel = UI.mainFrame and UI.mainFrame.getGearPanel
    if not panel or not panel.slotStripBtns then return end
    for k, sb in pairs(panel.slotStripBtns) do
        if k == gearToGetSlot then
            sb:SetBackdropColor(GSF.COLORS.TAB_ACTIVE_BG[1], GSF.COLORS.TAB_ACTIVE_BG[2], GSF.COLORS.TAB_ACTIVE_BG[3], 0.98)
            sb:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
        else
            sb:SetBackdropColor(GSF.COLORS.BG_PANEL[1], GSF.COLORS.BG_PANEL[2], GSF.COLORS.BG_PANEL[3], 0.95)
            sb:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
        end
    end
    for _, dd in ipairs({ panel.twinkBtn, panel.dungeonBtn, panel.zoneBtn }) do
        if dd then
            if dd.sep then dd.sep:SetColorTexture(GSF.COLORS.BORDER[1], GSF.COLORS.BORDER[2], GSF.COLORS.BORDER[3], 0.55) end
            if dd.arrow then dd.arrow:SetVertexColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.95) end
        end
    end
end

function UI.HasPendingGearItems()
    return lastGearPending > 0
end

local pendingTimerActive = false

function UI.RefreshGearToGetTab(isBackgroundRefresh)
    local f = UI.mainFrame
    if not f or not f.getGearPanel then return end
    local panel = f.getGearPanel

    for _, row in ipairs(panel.rows) do row:Hide() end

    EnsureDefaultLevelRange()
    local viewSnap, isAltView = nil, false
    if GSF.Vault and GSF.Vault.GetViewedChar then
        viewSnap, isAltView = GSF.Vault.GetViewedChar()
    end
    local mode = (isAltView and viewSnap and viewSnap.mode) or GSF.GetActiveMode()
    local specKey = (isAltView and viewSnap and viewSnap.spec) or GSF.GetActiveSpec()

    -- When switching to/from an alt in MYLVL preset, re-center level bounds around the viewed character's level
    local curViewKey = (isAltView and viewSnap and viewSnap.name) or "__SELF__"
    if panel._lastViewCharKey ~= curViewKey then
        panel._lastViewCharKey = curViewKey
        if gearToGetPreset == "MYLVL" then
            local vLvl = (isAltView and viewSnap and viewSnap.level) or GSF.GetPlayerLevel()
            local below = (GearSimForeverDB and tonumber(GearSimForeverDB.myLvlBelow)) or 12
            local above = (GearSimForeverDB and tonumber(GearSimForeverDB.myLvlAbove)) or 6
            gearToGetMinLvl = math.max(1, vLvl - below)
            gearToGetMaxLvl = (vLvl < 10) and math.max(15, vLvl + above) or math.min(60, vLvl + above)
        end
    end

    local isHC = (not isAltView) and GSF.IsHardcoreActive and GSF.IsHardcoreActive() or false
    -- In HC Mode, Battlegrounds & Twink brackets are disabled: clear any active BG bracket
    if isHC and activeTwinkKey ~= "NONE" then
        activeTwinkKey = "NONE"
        gearToGetBiSMode = false
        UI.ApplyPresetBounds((GearSimForeverDB and GearSimForeverDB.defaultGearPreset) or "MYLVL")
    end

    -- Auto-snap to BG bracket ONLY when transitioning into PvP mode on non-HC realms
    if mode ~= lastGearToGetMode then
        local prevMode = lastGearToGetMode
        lastGearToGetMode = mode
        if (not isHC) and mode == "PVP" and activeTwinkKey == "NONE" and gearToGetPreset ~= "CUSTOM" then
            ApplyMyBGBracket()
        elseif prevMode == "PVP" and mode ~= "PVP" and activeTwinkKey == "MYBG" then
            activeTwinkKey = "NONE"
            gearToGetBiSMode = false
            UI.ApplyPresetBounds((GearSimForeverDB and GearSimForeverDB.defaultGearPreset) or "MYLVL")
        end
    end
    local isWishlistView = (gearToGetFilter == "WISHLIST")
    local rawUpgrades, pending, hasMoreQueue

    if isWishlistView then
        rawUpgrades, pending = GSF.GearDB.FindWishlistItems(mode, specKey)
        hasMoreQueue = false
    else
        local hideU = (GearSimForeverDB and GearSimForeverDB.hideUnreleased ~= false) and "1" or "0"
        local bisFlag = gearToGetBiSMode and "1" or "0"
        local myProfFlag = ((GearSimForeverDB and GearSimForeverDB.onlyMyProfessions == true) or (GSF.IsSelfFoundActive and GSF.IsSelfFoundActive())) and "1" or "0"
        local hcFlag = (not isAltView and GSF.IsHardcoreActive and GSF.IsHardcoreActive()) and "1" or "0"
        local sfFlag = (not isAltView and GSF.IsSelfFoundActive and GSF.IsSelfFoundActive()) and "1" or "0"
        myProfFlag = myProfFlag .. hcFlag .. sfFlag
        local excludeRaid = (gearToGetPreset == "PREBIS")
        local cacheKey = table.concat({
            curViewKey, mode, specKey, tostring(gearToGetMinLvl), tostring(gearToGetMaxLvl), hideU, bisFlag, myProfFlag, excludeRaid and "NR" or "AR", isAltView and tostring(viewSnap.updatedAt or 0) or GetEquipSignature()
        }, ":")
        if (not isBackgroundRefresh) and gearQueryCache.key == cacheKey and gearQueryCache.raw and gearQueryCache.pending == 0 then
            rawUpgrades = gearQueryCache.raw
            pending = 0
            hasMoreQueue = false
        elseif GSF.GearDB and GSF.GearDB.StartOrStepScan then
            rawUpgrades, pending, hasMoreQueue = GSF.GearDB.StartOrStepScan(
                cacheKey, mode, specKey, gearToGetMinLvl, gearToGetMaxLvl,
                gearToGetBiSMode, isAltView and viewSnap or nil, excludeRaid, 4.0
            )
            gearQueryCache.key = cacheKey
            gearQueryCache.raw = rawUpgrades
            gearQueryCache.pending = pending or 0
        else
            rawUpgrades, pending = GSF.GearDB.FindRecommendedUpgrades(mode, specKey, "ALL", gearToGetMinLvl, gearToGetMaxLvl, gearToGetBiSMode, isAltView and viewSnap or nil)
            gearQueryCache.key = cacheKey
            gearQueryCache.raw = rawUpgrades
            gearQueryCache.pending = pending or 0
            hasMoreQueue = false
        end
    end
    lastGearPending = pending or 0

    -- Time-sliced continuation: fast 30ms steps while chewing local queue (<=4ms/frame), polite 0.35s steps while waiting on server cache; pauses immediately when tab/window is hidden!
    if lastGearPending > 0 and not pendingTimerActive and C_Timer and C_Timer.After then
        pendingTimerActive = true
        local delay = hasMoreQueue and 0.03 or 0.35
        C_Timer.After(delay, function()
            pendingTimerActive = false
            if UI.mainFrame and UI.mainFrame:IsShown() and UI.mainFrame.getGearPanel and UI.mainFrame.getGearPanel:IsShown() and lastGearPending > 0 then
                UI.RefreshGearToGetTab(true)
            end
        end)
    end

    -- Available dungeon names for Dungeon sub-filter (includes BOTH boss drops & dungeon quests!)
    local dungeonSet, availableDungeons = {}, {}
    for _, rec in ipairs(rawUpgrades) do
        local dz = GetRecordDungeon(rec)
        if dz and not dungeonSet[dz] then
            dungeonSet[dz] = true
            table.insert(availableDungeons, dz)
        end
    end
    table.sort(availableDungeons)
    local playerProfs = (isAltView and viewSnap and viewSnap.profs) or (GSF.GetPlayerProfessions and GSF.GetPlayerProfessions()) or {}
    local onlyMyProf = (GearSimForeverDB and GearSimForeverDB.onlyMyProfessions == true)
        or (not isAltView and GSF.IsSelfFoundActive and GSF.IsSelfFoundActive())
    local pLvl = (isAltView and viewSnap and viewSnap.level) or GSF.GetPlayerLevel()
    local isStarterPlanning = (pLvl < 10 and gearToGetPreset == "MYLVL")
    local isPlanningFuture = gearToGetBiSMode or gearToGetPreset == "PREBIS" or gearToGetPreset == "BIS60" or isStarterPlanning
    local feasibleCap = isPlanningFuture and gearToGetMaxLvl or math.min(60, pLvl + 1)
    local capLabel = isStarterPlanning
        and string.format("First upcoming upgrades (<= Lvl %d) — level up in your starter zone first!", feasibleCap)
        or (isPlanningFuture
            and string.format("Target bracket <= Lvl %d • exact dungeon & quest pickup levels", feasibleCap)
            or string.format("Feasible now for Lvl %d • exact dungeon ranges & quest pickup levels", pLvl))
    if not isAltView and GSF.IsHardcoreActive and GSF.IsHardcoreActive() then
        capLabel = capLabel .. " • HC (No BGs)"
    end
    if not isAltView and GSF.IsSelfFoundActive and GSF.IsSelfFoundActive() then
        capLabel = capLabel .. " • Self-Found"
    end

    panel._availableDungeons = availableDungeons
    -- Build tiered quest zone list for the active level bracket (includes 0-upgrade zones too)
    local zoneUpgradeCounts = {}
    for _, rec in ipairs(rawUpgrades) do
        if rec.category == "QUEST" and rec.source and not rec.source:find("^Vendor:") then
            local zName = rec.source:match("%(([^%(%)]+)%)%s*$")
            if zName and zName ~= "" then
                zoneUpgradeCounts[zName] = (zoneUpgradeCounts[zName] or 0) + 1
            end
        end
    end
    local availableZones = (GSF.GearDB and GSF.GearDB.GetQuestZonesForLevelRange)
        and GSF.GearDB.GetQuestZonesForLevelRange(gearToGetMinLvl, gearToGetMaxLvl) or {}
    local zoneSet = {}
    for _, z in ipairs(availableZones) do
        z.count = zoneUpgradeCounts[z.name] or 0
        zoneSet[z.name] = true
    end
    panel._availableZones = availableZones
    if gearToGetZone ~= "ALL" and not zoneSet[gearToGetZone] then
        gearToGetZone = "ALL"
    end

    panel._whereToGo = (not isWishlistView) and BuildWhereToGoSummary(rawUpgrades, playerProfs, feasibleCap, capLabel, isPlanningFuture, pLvl) or nil
    if gearToGetDungeon ~= "ALL" and not dungeonSet[gearToGetDungeon] then
        gearToGetDungeon = "ALL"
    end

    if panel.dungeonBtn then
        if gearToGetFilter == "DUNGEON" then
            panel.dungeonBtn:Show()
            panel.dungeonBtn.label:SetText((gearToGetDungeon == "ALL") and "All Dungeons" or gearToGetDungeon)
        else
            panel.dungeonBtn:Hide()
            if dungeonMenuFrame then dungeonMenuFrame:Hide() end
        end
    end
    if panel.zoneBtn then
        if gearToGetFilter == "QUEST" then
            panel.zoneBtn:Show()
            panel.zoneBtn.label:SetText((gearToGetZone == "ALL") and "All Zones" or gearToGetZone)
        else
            panel.zoneBtn:Hide()
            if zoneMenuFrame then zoneMenuFrame:Hide() end
        end
    end

    local slotCounts = { ALL = 0 }
    local upgrades = {}
    local q = (gearToGetSearch or ""):lower():match("^%s*(.-)%s*$")
    for _, rec in ipairs(rawUpgrades) do
        local recDungeon, isDungeonQuest = GetRecordDungeon(rec)
        local recZone = (rec.category == "QUEST" and rec.source and not rec.source:find("^Vendor:"))
            and rec.source:match("%(([^%(%)]+)%)%s*$") or nil
        local catOk = isWishlistView
            or (gearToGetFilter == "ALL")
            or (rec.category == gearToGetFilter)
            or (gearToGetFilter == "DUNGEON" and isDungeonQuest)
        local presetOk = (gearToGetPreset ~= "PREBIS") or (rec.category ~= "RAID")
        local profOk = isWishlistView or IsCraftedAllowed(rec, playerProfs, onlyMyProf)
        local dungeonOk = (gearToGetFilter ~= "DUNGEON" or gearToGetDungeon == "ALL") or (recDungeon == gearToGetDungeon)
        local zoneOk = (gearToGetFilter ~= "QUEST" or gearToGetZone == "ALL") or (recZone == gearToGetZone)
        local searchOk = true
        if q ~= "" then
            local hay = ((rec.item and rec.item.name or "") .. " " .. (rec.source or "") .. " " .. (rec.profession or "")):lower()
            searchOk = hay:find(q, 1, true) ~= nil
        end
        if catOk and presetOk and profOk and dungeonOk and zoneOk and searchOk then
            slotCounts.ALL = slotCounts.ALL + 1
            local loc = rec.item and rec.item.equipLoc
            for _, sf in ipairs(SLOT_FILTERS) do
                if sf.key ~= "ALL" and MatchesSlotFilter(loc, sf.key) then
                    slotCounts[sf.key] = (slotCounts[sf.key] or 0) + 1
                end
            end
            if MatchesSlotFilter(loc, gearToGetSlot) then
                table.insert(upgrades, rec)
            end
        end
    end

    local modeLabel = (mode == "ST" and "Single Target")
                   or (mode == "AOE" and "AoE")
                   or (mode == "PVP" and (isHC and "Mak'gora / PvP" or "PvP / Twink"))
                   or "Leveling"
    local specCfg = GSF.GetSpecConfig(GSF.GetPlayerClass(), specKey)
    local specLabel = (specCfg and specCfg.label) or specKey

    if panel.bisToggleBtn then
        panel.bisToggleBtn.label:SetText(gearToGetBiSMode and "All (By Score)" or "Upgrades Only")
        if gearToGetBiSMode then
            UI.StyleBox(panel.bisToggleBtn, GSF.COLORS.TAB_ACTIVE_BG, GSF.COLORS.ACCENT, nil, true)
        else
            UI.StyleBox(panel.bisToggleBtn, GSF.COLORS.BG_ELEVATED, GSF.COLORS.BORDER, nil, true)
        end
    end
    local showTwink = (not isHC) and ((mode == "PVP") or (activeTwinkKey ~= "NONE"))
    if panel.twinkBtn then
        panel.twinkBtn:SetShown(showTwink)
        if not showTwink and twinkMenuFrame then twinkMenuFrame:Hide() end
        local tShort = "BG Bracket: Off"
        if activeTwinkKey == "MYBG" and GSF.Readiness and GSF.Readiness.GetBGBracket then
            local _, _, bLbl = GSF.Readiness.GetBGBracket(GSF.GetPlayerLevel())
            tShort = "BG " .. bLbl
        else
            for _, tp in ipairs(TWINK_PRESETS) do
                if tp.key == activeTwinkKey then tShort = tp.short break end
            end
        end
        panel.twinkBtn.label:SetText(tShort)
        if activeTwinkKey ~= "NONE" then
            UI.StyleBox(panel.twinkBtn, GSF.COLORS.TAB_ACTIVE_BG, GSF.COLORS.ACCENT, nil, true)
        else
            UI.StyleBox(panel.twinkBtn, GSF.COLORS.BG_ELEVATED, GSF.COLORS.BORDER, nil, true)
        end
    end
    if panel.dungeonBtn then
        panel.dungeonBtn:ClearAllPoints()
        if showTwink and panel.twinkBtn then
            panel.dungeonBtn:SetPoint("LEFT", panel.twinkBtn, "RIGHT", 6, 0)
        elseif UI.mainFrame and UI.mainFrame.getGearSearchBox then
            panel.dungeonBtn:SetPoint("LEFT", UI.mainFrame.getGearSearchBox, "RIGHT", 6, 0)
        end
    end
    if panel.zoneBtn then
        panel.zoneBtn:ClearAllPoints()
        if showTwink and panel.twinkBtn then
            panel.zoneBtn:SetPoint("LEFT", panel.twinkBtn, "RIGHT", 6, 0)
        elseif UI.mainFrame and UI.mainFrame.getGearSearchBox then
            panel.zoneBtn:SetPoint("LEFT", UI.mainFrame.getGearSearchBox, "RIGHT", 6, 0)
        end
    end
    if panel.resetFiltersBtn then
        local hasActiveFilter = (gearToGetFilter ~= "ALL")
            or (gearToGetSlot ~= "ALL")
            or (gearToGetDungeon ~= "ALL")
            or (gearToGetZone ~= "ALL")
            or ((gearToGetSearch or "") ~= "")
            or (activeTwinkKey ~= "NONE")
            or gearToGetBiSMode
        panel.resetFiltersBtn:SetShown(hasActiveFilter)
    end

    if panel.minLvlBox and not panel.minLvlBox:HasFocus() then panel.minLvlBox:SetText(tostring(gearToGetMinLvl)) end
    if panel.maxLvlBox and not panel.maxLvlBox:HasFocus() then panel.maxLvlBox:SetText(tostring(gearToGetMaxLvl)) end

    if panel.presetBtns then
        for k, pb in pairs(panel.presetBtns) do
            pb._activeHighlight = (k == gearToGetPreset)
            if k == gearToGetPreset then
                UI.StyleBox(pb, GSF.COLORS.TAB_ACTIVE_BG, GSF.COLORS.ACCENT, nil, true)
            else
                UI.StyleBox(pb, GSF.COLORS.BG_ELEVATED, GSF.COLORS.BORDER, nil, true)
            end
        end
    end

    if panel.slotStripBtns then
        local filteringSingleSlot = (gearToGetSlot ~= "ALL")
        for _, sf in ipairs(SLOT_FILTERS) do
            local sb = panel.slotStripBtns[sf.key]
            if sb then
                local cnt = slotCounts[sf.key] or 0
                sb._count = cnt
                if sf.key == gearToGetSlot then
                    sb:SetBackdropColor(GSF.COLORS.TAB_ACTIVE_BG[1], GSF.COLORS.TAB_ACTIVE_BG[2], GSF.COLORS.TAB_ACTIVE_BG[3], 0.98)
                    sb:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
                    sb.icon:SetDesaturated(false); sb.icon:SetAlpha(1.0)
                else
                    sb:SetBackdropColor(GSF.COLORS.BG_PANEL[1], GSF.COLORS.BG_PANEL[2], GSF.COLORS.BG_PANEL[3], 0.95)
                    sb:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
                    sb.icon:SetDesaturated(cnt == 0 and sf.key ~= "ALL")
                    local baseAlpha = filteringSingleSlot and 0.72 or 0.92
                    sb.icon:SetAlpha((cnt > 0 or sf.key == "ALL") and baseAlpha or 0.35)
                end
                if sb.dot then sb.dot:SetShown(cnt > 0 and sf.key ~= "ALL") end
            end
        end
    end

    local noun = gearToGetBiSMode and "bracket item(s)" or "upgrade(s)"
    local statusStr = string.format("%d %s found for %s • %s", #upgrades, noun, specLabel, modeLabel)
    if #upgrades > 40 then statusStr = statusStr .. " (showing top 40)" end
    local pLvl = GSF.GetPlayerLevel() or 1
    local cfgAbove = (GearSimForeverDB and tonumber(GearSimForeverDB.myLvlAbove)) or 6
    if gearToGetPreset == "MYLVL" and pLvl < 10 and (gearToGetMaxLvl or 0) > (pLvl + cfgAbove) then
        statusStr = statusStr .. "  (auto-extended to Lvl " .. tostring(gearToGetMaxLvl) .. " for starter chars)"
    end
    if pending > 0 then statusStr = statusStr .. string.format("  |cffF4C95D(loading %d items...)|r", pending) end
    panel.statusText:SetText(GSF.ColorText(statusStr, GSF.COLORS.MUTED_HEX))

    for k, b in pairs(panel.filterBtns) do
        b._activeHighlight = (k == gearToGetFilter)
        if k == gearToGetFilter then
            UI.StyleBox(b, GSF.COLORS.TAB_ACTIVE_BG, GSF.COLORS.ACCENT, nil, true)
        else
            UI.StyleBox(b, GSF.COLORS.BG_ELEVATED, GSF.COLORS.BORDER, nil, true)
        end
    end

    local function ShowGetGearWhy(rec)
        if not rec then
            selectedGetGearItemID = nil
            if #upgrades == 0 then
                panel.whyTitle:SetText(GSF.ColorText("No Matching Upgrades", GSF.COLORS.WHITE_HEX))
                if gearToGetSlot == "RANGED" and GSF.IsRelicClass and GSF.IsRelicClass() then
                    local rLbl = GSF.GetRangedSlotLabel and GSF.GetRangedSlotLabel() or "Relic"
                    panel.whyBody:SetText(GSF.ColorText(
                        rLbl .. "s (Class Relics) grant spell-specific effects rather than raw stats, so they aren't ranked by raw stat weights.\n\nTry selecting another slot or toggling BiS View.",
                        GSF.COLORS.MUTED_HEX
                    ))
                else
                    panel.whyBody:SetText(GSF.ColorText(
                        "No upgrades match the current filters and level band.\n\nTry widening the level range, switching to All categories, or clicking Reset.",
                        GSF.COLORS.MUTED_HEX
                    ))
                end
            else
                panel.whyTitle:SetText(GSF.ColorText("Upgrade Details", GSF.COLORS.WHITE_HEX))
                panel.whyBody:SetText(GSF.ColorText("Click any item on the left to see why it's an upgrade, where it drops, or which recipe crafts it.", GSF.COLORS.MUTED_HEX))
            end
            panel.pinBtn:Hide()
            if panel.mapBtn then panel.mapBtn:Hide() end
            panel.whyScrollChild:SetHeight(120)
            panel.whyScroll:SetVerticalScroll(0)
            return
        end
        selectedGetGearItemID = rec.item and rec.item.itemID or nil
        if selectedGetGearItemID then
            local pinned = GSF.IsWishlisted(selectedGetGearItemID)
            panel.pinBtn.label:SetText(pinned and GSF.ColorText("* Wishlisted", GSF.COLORS.YELLOW_HEX) or "+ Wishlist")
            panel.pinBtn._itemID = selectedGetGearItemID
            panel.pinBtn:Show()
        end

        local chainState = GetQuestChainState(rec)

        if panel.mapBtn then
            local useStarter = (chainState == "CHAIN") and rec.startMapID
            local targetMap = useStarter and rec.startMapID or rec.mapID
            local targetX   = useStarter and rec.startMapX  or rec.mapX
            local targetY   = useStarter and rec.startMapY  or rec.mapY
            local targetLbl = useStarter
                and ("Chain Start: " .. (rec.chainStart or "Quest"))
                or (rec.source or (rec.item and rec.item.name) or "GearSim Target")

            if targetMap then
                panel.mapBtn._mapID = targetMap
                panel.mapBtn._mapX = targetX
                panel.mapBtn._mapY = targetY
                panel.mapBtn._label = targetLbl
                if useStarter then
                    panel.mapBtn.label:SetText("Map: Chain")
                else
                    panel.mapBtn.label:SetText((targetX and targetY) and "Show on Map" or "Open Map")
                end
                panel.mapBtn:Show()
            else
                panel.mapBtn:Hide()
            end
        end

        local cmp = rec.comparison
        local lines = {}
        if rec.isBiS and rec.rawScore then
            local scoreHdr = (activeTwinkKey ~= "NONE") and "BRACKET BiS SCORE: " or "ITEM SCORE: "
            table.insert(lines, GSF.ColorText(string.format("%s%.1f pts", scoreHdr, rec.rawScore or 0), GSF.COLORS.ACCENT_HEX))
            if cmp and cmp.delta and cmp.delta > 0.25 then
                table.insert(lines, GSF.ColorText("Also Upgrade over Worn: " .. GSF.FormatSigned(cmp.delta, 1) .. " pts", GSF.COLORS.GREEN_HEX))
            end
        else
            local pctStr = cmp.pct and (" (" .. GSF.FormatSigned(cmp.pct, 1) .. "%)") or ""
            table.insert(lines, GSF.ColorText("UPGRADE: " .. GSF.FormatSigned(cmp.delta, 1) .. " pts" .. pctStr, GSF.COLORS.GREEN_HEX))
        end
        local lvlNote
        if rec.category == "QUEST" and rec.qMin and rec.qMin > 0 then
            lvlNote = string.format("Quest Lvl %d • Pickup %d+", rec.qLvl or rec.recLevel, rec.qMin)
        elseif rec.category == "QUEST" and rec.qLvl and rec.qLvl > 0 then
            lvlNote = string.format("Quest Lvl %d", rec.qLvl)
        else
            lvlNote = "Lvl " .. rec.recLevel
        end
        local recDng, isDngQuest = GetRecordDungeon(rec)
        local isTrashOrWorld = rec.source and (rec.source:find("%(Trash%)") ~= nil or rec.source:find("^World Drop") ~= nil)
        local srcTypeTag = ""
        if isDngQuest then
            srcTypeTag = GSF.ColorText("Dungeon Quest: ", GSF.COLORS.ACCENT_HEX)
        elseif rec.category == "DUNGEON" and recDng and GetDungeonInfo(recDng) then
            srcTypeTag = isTrashOrWorld
                and GSF.ColorText("Dungeon Trash: ", GSF.COLORS.YELLOW_HEX)
                or GSF.ColorText("Boss Drop: ", GSF.COLORS.GREEN_HEX)
        end
        table.insert(lines, " ")
        table.insert(lines, srcTypeTag .. GSF.ColorText(rec.source, GSF.COLORS.WHITE_HEX))
        table.insert(lines, GSF.ColorText("  " .. lvlNote, GSF.COLORS.MUTED_HEX))
        local iid = rec.item and rec.item.itemID
        local vCost = iid and GSF.VendorSync and GSF.VendorSync.FormatCost(iid, true)
        if vCost then
            local vEntry = GSF.VendorSync.GetEntry(iid)
            local syncTag = (vEntry and vEntry.s) and GSF.ColorText(" [Synced]", GSF.COLORS.MUTED_HEX) or ""
            table.insert(lines, GSF.ColorText("  Vendor Cost: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(vCost, GSF.COLORS.YELLOW_HEX) .. syncTag)
        end
        if isTrashOrWorld then
            table.insert(lines, GSF.ColorText("  ! Very low drop rate (Trash / World Drop)", GSF.COLORS.YELLOW_HEX))
        elseif rec.category == "QUEST" then
            table.insert(lines, GSF.ColorText("  Guaranteed quest reward", GSF.COLORS.GREEN_HEX))
        end
        if rec.category == "QUEST" and rec.qMin and rec.qMin > pLvl then
            table.insert(lines, GSF.ColorText("  Requires Level " .. rec.qMin .. " to pick up", GSF.COLORS.RED_HEX))
        end
        if chainState == "DONE" then
            table.insert(lines, GSF.ColorText("  Status: Already completed", GSF.COLORS.MUTED_HEX))
        elseif chainState == "INLOG" then
            table.insert(lines, GSF.ColorText("  Status: Active in your Quest Log!", GSF.COLORS.ACCENT_HEX))
        elseif chainState == "ONPRE" then
            table.insert(lines, GSF.ColorText(string.format("  Chain (%d steps): Prereq active in Quest Log", rec.chainLen or 2), GSF.COLORS.ACCENT_HEX))
        elseif chainState == "READY" then
            table.insert(lines, GSF.ColorText(string.format("  Chain (%d steps): Ready to pick up!", rec.chainLen or 2), GSF.COLORS.GREEN_HEX))
        elseif chainState == "CHAIN" then
            local startStr = rec.chainStart and (" • Starts: " .. rec.chainStart) or ""
            table.insert(lines, GSF.ColorText(string.format("  Chain (%d steps)", rec.chainLen or 2), GSF.COLORS.YELLOW_HEX) .. GSF.ColorText(startStr, GSF.COLORS.WHITE_HEX))
        end
        local dispMap = ((chainState == "CHAIN") and rec.startMapID) or rec.mapID
        local dispX   = ((chainState == "CHAIN") and rec.startMapID) and rec.startMapX or rec.mapX
        local dispY   = ((chainState == "CHAIN") and rec.startMapID) and rec.startMapY or rec.mapY
        if dispMap then
            local mInfo = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(dispMap)
            local zStr = (mInfo and mInfo.name) or "World Map"
            local cStr = (dispX and dispY) and string.format(" (%.1f, %.1f)", dispX, dispY) or ""
            local prefix = ((chainState == "CHAIN") and rec.startMapID) and "  Start Pin: " or "  Map: "
            table.insert(lines, GSF.ColorText(prefix .. zStr .. cStr, GSF.COLORS.MUTED_HEX))
        end

        local repText = (rec.item and rec.item.repRequirement) or rec.repReq
        if repText then table.insert(lines, GSF.ColorText("Reputation: " .. repText, GSF.COLORS.ACCENT_HEX)) end
        if rec.item and rec.item.pvpRequirement then table.insert(lines, GSF.ColorText("PvP Rank: " .. rec.item.pvpRequirement, GSF.COLORS.RED_HEX)) end

        if (mode == "PVP" or activeTwinkKey ~= "NONE") and rec.item then
            local enchHint = GetPvPEnchantHint(rec.item.equipLoc, specCfg, gearToGetMaxLvl)
            if enchHint then
                table.insert(lines, GSF.ColorText("Top PvP/Twink Enchant: ", GSF.COLORS.ACCENT_HEX) .. GSF.ColorText(enchHint, GSF.COLORS.WHITE_HEX))
            end
        end

        if rec.profession then
            table.insert(lines, " ")
            local canCraftTag = playerProfs[rec.profession] and GSF.ColorText("  [You Craft]", GSF.COLORS.GREEN_HEX) or ""
            if rec.recipeName and rec.recipeSrc then
                table.insert(lines, GSF.ColorText("Crafted Recipe:", GSF.COLORS.ACCENT_HEX) .. canCraftTag)
                table.insert(lines, GSF.ColorText("  " .. rec.recipeName, GSF.COLORS.WHITE_HEX))
                table.insert(lines, GSF.ColorText("  Source: " .. rec.recipeSrc, GSF.COLORS.MUTED_HEX))
            else
                table.insert(lines, GSF.ColorText("Crafted (" .. rec.profession .. "):", GSF.COLORS.ACCENT_HEX) .. canCraftTag)
                table.insert(lines, GSF.ColorText("  Recipe source not in DB (check Trainer / AH)", GSF.COLORS.MUTED_HEX))
            end
        end

        if cmp.summaryLabel then
            table.insert(lines, " ")
            table.insert(lines, GSF.ColorText(cmp.summaryLabel, GSF.COLORS.MUTED_HEX))
        end
        table.insert(lines, " ")
        table.insert(lines, GSF.ColorText("Why:", GSF.COLORS.ACCENT_HEX))
        local shownWhy = 0
        for _, d in ipairs(cmp.statDiffs) do
            if shownWhy >= 6 then break end
            if math.abs(d.deltaPts) >= 0.05 then
                table.insert(lines, "  " .. UI.FormatStatChangeLine(d))
                shownWhy = shownWhy + 1
            end
        end
        for _, alert in ipairs(cmp.capAlerts or {}) do
            table.insert(lines, GSF.ColorText("! " .. alert, GSF.COLORS.YELLOW_HEX))
        end
        for i = 1, math.min(2, #(cmp.specialNotes or {})) do
            table.insert(lines, GSF.ColorText("* " .. cmp.specialNotes[i], GSF.COLORS.ACCENT_HEX))
        end

        panel.whyTitle:SetText(rec.item.link or rec.item.name)
        panel.whyBody:SetText(table.concat(lines, "\n"))
        local h = panel.whyBody:GetStringHeight() or 160
        panel.whyScrollChild:SetHeight(math.max(160, h + 16))
        panel.whyScroll:SetVerticalScroll(0)
    end

    if #upgrades == 0 then
        panel.emptyText:Show()
        ShowGetGearWhy(nil)
        panel.scrollChild:SetHeight(60)
        return
    end

    panel.emptyText:Hide()
    local maxShow = math.min(40, #upgrades)
    local preservedRec = nil
    for i = 1, maxShow do
        local rec = upgrades[i]
        if selectedGetGearItemID and rec.item and rec.item.itemID == selectedGetGearItemID then
            preservedRec = rec
        end
        local row = panel.rows[i]
        if not row then
            row = CreateFrame("Button", nil, panel.scrollChild, "BackdropTemplate")
            row:SetSize(376, 38)
            UI.StyleBox(row, nil, nil, "ELEVATED")

            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(28, 28)
            row.icon:SetPoint("LEFT", 6, 0)

            row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, -2)
            row.name:SetWidth(250); row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)

            row.src = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.src:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 8, 2)
            row.src:SetWidth(250); row.src:SetJustifyH("LEFT"); row.src:SetWordWrap(false)

            row.delta = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            row.delta:SetPoint("RIGHT", -8, 0)

            row:SetScript("OnEnter", function(self)
                self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
                if self._rec and self._rec.item and self._rec.item.link then
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetHyperlink(self._rec.item.link)
                    GameTooltip:Show()
                end
            end)
            row:SetScript("OnLeave", function(self)
                self:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
                GameTooltip:Hide()
            end)
            row:SetScript("OnClick", function(self)
                if self._rec then
                    if self._rec.item and UI.HandleItemLinkClick(self._rec.item.link) then return end
                    ShowGetGearWhy(self._rec)
                end
            end)

            panel.rows[i] = row
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -((i - 1) * 42))
        row.icon:SetTexture(rec.item.icon)
        local starPrefix = (rec.item.itemID and GSF.IsWishlisted(rec.item.itemID)) and GSF.ColorText("* ", GSF.COLORS.YELLOW_HEX) or ""
        local ownedTag = ""
        if rec.item.itemID and GSF.Vault then
            local inBank = isAltView
                and (GSF.Vault.HasItemInSnapshotBank and GSF.Vault.HasItemInSnapshotBank(viewSnap, rec.item.itemID))
                or (GSF.Vault.HasItemInBank and GSF.Vault.HasItemInBank(rec.item.itemID))
            if inBank then
                ownedTag = GSF.ColorText(" [In Bank]", GSF.COLORS.ACCENT_HEX)
            elseif GSF.Vault.FindAltBoEOwner then
                local altOwner = GSF.Vault.FindAltBoEOwner(
                    rec.item.itemID,
                    isAltView and viewSnap and viewSnap.faction or nil,
                    isAltView and viewSnap and viewSnap.name or nil
                )
                if altOwner then
                    ownedTag = GSF.ColorText(" [On " .. altOwner .. "]", GSF.COLORS.YELLOW_HEX)
                end
            end
        end
        row.name:SetText(starPrefix .. (rec.item.link or rec.item.name) .. ownedTag)
        local craftBadge = (rec.profession and playerProfs[rec.profession]) and GSF.ColorText(" [You Craft]", GSF.COLORS.GREEN_HEX) or ""
        local recDngRow, isDngQuestRow = GetRecordDungeon(rec)
        local kindBadge = ""
        if isDngQuestRow then
            kindBadge = GSF.ColorText(" [Dng Quest]", GSF.COLORS.ACCENT_HEX)
        elseif rec.category == "DUNGEON" and recDngRow and GetDungeonInfo(recDngRow) then
            if rec.source:find("%(Trash%)") then
                kindBadge = GSF.ColorText(" [Low Drop]", GSF.COLORS.YELLOW_HEX)
            else
                kindBadge = GSF.ColorText(" [Boss]", GSF.COLORS.GREEN_HEX)
            end
        elseif rec.source and rec.source:find("^World Drop") then
            kindBadge = GSF.ColorText(" [Low Drop]", GSF.COLORS.YELLOW_HEX)
        end
        local reqBadge = ""
        if (rec.item and rec.item.pvpRequirement) or (rec.repReq and rec.repReq:find("PvP")) then
            reqBadge = GSF.ColorText(" [PvP]", GSF.COLORS.RED_HEX)
        elseif (rec.item and rec.item.repRequirement) or rec.repReq then
            reqBadge = GSF.ColorText(" [Rep]", GSF.COLORS.ACCENT_HEX)
        end
        local cState = GetQuestChainState(rec)
        local chainBadge = ""
        if cState == "DONE" then
            chainBadge = GSF.ColorText(" [Done]", GSF.COLORS.MUTED_HEX)
        elseif cState == "INLOG" then
            chainBadge = GSF.ColorText(" [In Log]", GSF.COLORS.ACCENT_HEX)
        elseif cState == "ONPRE" then
            chainBadge = GSF.ColorText(" [On Prereq]", GSF.COLORS.ACCENT_HEX)
        elseif cState == "READY" then
            chainBadge = GSF.ColorText(" [Ready]", GSF.COLORS.GREEN_HEX)
        elseif cState == "CHAIN" then
            chainBadge = GSF.ColorText(" [Chain]", GSF.COLORS.YELLOW_HEX)
        end
        local lvlTag
        if rec.category == "QUEST" and rec.qMin and rec.qMin > 0 then
            lvlTag = string.format(" • Q%d (%d+)", rec.qLvl or rec.recLevel, rec.qMin)
        elseif rec.category == "QUEST" and rec.qLvl and rec.qLvl > 0 then
            lvlTag = string.format(" • Q%d", rec.qLvl)
        else
            lvlTag = " • Lvl " .. rec.recLevel
        end
        local costBadge = ""
        local rIid = rec.item and rec.item.itemID
        local shortCost = rIid and GSF.VendorSync and GSF.VendorSync.FormatCost(rIid, false)
        if shortCost then
            costBadge = GSF.ColorText(" [" .. shortCost .. "]", GSF.COLORS.YELLOW_HEX)
        end
        row.src:SetText(GSF.ColorText(rec.source .. lvlTag, GSF.COLORS.MUTED_HEX) .. costBadge .. kindBadge .. reqBadge .. craftBadge .. chainBadge)
        if rec.isBiS and rec.rawScore then
            row.delta:SetText(GSF.ColorText(string.format("%.1f", rec.rawScore), GSF.COLORS.ACCENT_HEX))
        else
            row.delta:SetText(GSF.ColorText(GSF.FormatSigned(rec.comparison.delta, 1), GSF.COLORS.GREEN_HEX))
        end
        row._rec = rec
        row:Show()
    end

    panel.scrollChild:SetHeight(math.max(80, (maxShow * 42) + 8))
    if not isBackgroundRefresh then panel.scroll:SetVerticalScroll(0) end
    ShowGetGearWhy(preservedRec or upgrades[1])
end

function UI.BuildGearToGetTab(f, sidebar)
    local getGearPanel = CreateFrame("Frame", nil, f)
    getGearPanel:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 0, 0)
    getGearPanel:SetPoint("BOTTOMRIGHT", 0, 0)
    getGearPanel:Hide()

    local ggTitle = getGearPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    ggTitle:SetPoint("TOPLEFT", 16, -14)
    ggTitle:SetText(GSF.ColorText("Gear to Get", GSF.COLORS.WHITE_HEX))

    getGearPanel.statusText = getGearPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    getGearPanel.statusText:SetPoint("TOPLEFT", ggTitle, "BOTTOMLEFT", 0, -4)

    -- "Where to Go?" Smart Source Recommender (Hover summary + Click interactive filter popover)
    local function ToggleWhereToGoPopover(anchorBtn)
        if whereToGoFrame and whereToGoFrame:IsShown() then
            whereToGoFrame:Hide()
            return
        end
        if dungeonMenuFrame then dungeonMenuFrame:Hide() end
        if twinkMenuFrame then twinkMenuFrame:Hide() end

        local sum = getGearPanel._whereToGo
        if not sum then return end

        if not whereToGoFrame then
            local wf = CreateFrame("Frame", nil, getGearPanel, "BackdropTemplate")
            wf:SetFrameStrata("DIALOG")
            wf:SetWidth(374)
            UI.StyleBox(wf, nil, nil, "DARK")

            local wHdr = wf:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            wHdr:SetPoint("TOPLEFT", 12, -10)
            wHdr:SetText(GSF.ColorText("Where to Go Next", GSF.COLORS.ACCENT_HEX))

            local wSub = wf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            wSub:SetPoint("TOPLEFT", 12, -26)
            wSub:SetWidth(350); wSub:SetJustifyH("LEFT")
            wf.subText = wSub

            local wClose = UI.CreateButton(wf, 22, 20, "X", function() wf:Hide() end)
            wClose:SetPoint("TOPRIGHT", -8, -8)

            wf.rows = {}
            wf.headers = {}
            wf.verdictText = wf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            wf.verdictText:SetWidth(350); wf.verdictText:SetJustifyH("LEFT")
            whereToGoFrame = wf
        end

        for _, r in ipairs(whereToGoFrame.rows) do r:Hide() end
        for _, h in ipairs(whereToGoFrame.headers) do h:Hide() end

        if whereToGoFrame.subText then
            whereToGoFrame.subText:SetText(GSF.ColorText(sum.capLabel or "", GSF.COLORS.MUTED_HEX))
        end

        local y = -46
        local hIdx, rIdx = 0, 0
        local function AddSectionHeader(text)
            hIdx = hIdx + 1
            local fs = whereToGoFrame.headers[hIdx]
            if not fs then
                fs = whereToGoFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                whereToGoFrame.headers[hIdx] = fs
            end
            fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", 12, y)
            fs:SetText(GSF.ColorText(text, GSF.COLORS.YELLOW_HEX))
            fs:Show()
            y = y - 16
        end

        local function AddPickRow(leftText, rightText, onClick)
            rIdx = rIdx + 1
            local row = whereToGoFrame.rows[rIdx]
            if not row then
                row = CreateFrame("Button", nil, whereToGoFrame, "BackdropTemplate")
                row:SetSize(350, 24)
                UI.StyleBox(row, nil, nil, "PANEL")
                row.lTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.lTxt:SetPoint("LEFT", 8, 0); row.lTxt:SetWidth(240); row.lTxt:SetJustifyH("LEFT"); row.lTxt:SetWordWrap(false)
                row.rTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.rTxt:SetPoint("RIGHT", -8, 0)
                row:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT)) end)
                row:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER)) end)
                whereToGoFrame.rows[rIdx] = row
            end
            row:ClearAllPoints(); row:SetPoint("TOPLEFT", 12, y)
            row.lTxt:SetText(leftText)
            row.rTxt:SetText(rightText)
            row:SetScript("OnClick", function()
                whereToGoFrame:Hide()
                onClick()
            end)
            row:Show()
            y = y - 28
        end

        if #sum.dungeons > 0 then
            AddSectionHeader("Top Dungeons to Run (Drops + Dungeon Quests)")
            for i = 1, math.min(4, #sum.dungeons) do
                local d = sum.dungeons[i]
                local detail = (d.quests > 0)
                    and string.format("%dd+%dq", d.drops, d.quests)
                    or string.format("%d drop%s", d.drops, d.drops == 1 and "" or "s")
                local rngStr = d.dInfo and string.format(" [%d-%d]", d.dInfo.recMin, d.dInfo.recMax) or ""
                local lowTag = ""
                if (d.lowSlotCount or 0) > 0 then
                    lowTag = (d.lowSlotCount >= d.slotCount)
                        and GSF.ColorText(" [Low Drop]", GSF.COLORS.YELLOW_HEX)
                        or GSF.ColorText(" [~Low Drop]", GSF.COLORS.YELLOW_HEX)
                end
                AddPickRow(
                    GSF.ColorText(i .. ". " .. d.name, GSF.COLORS.WHITE_HEX) .. GSF.ColorText(rngStr .. " (" .. detail .. ")", GSF.COLORS.MUTED_HEX) .. lowTag,
                    GSF.ColorText(string.format("+%.0f pts (%ds)", d.totalGain, d.slotCount), GSF.COLORS.GREEN_HEX),
                    function()
                        gearToGetFilter = "DUNGEON"
                        gearToGetDungeon = d.name
                        gearToGetSearch = ""
                        if f.getGearSearchBox then f.getGearSearchBox:SetText("") end
                        UI.RefreshGearToGetTab(false)
                    end
                )
            end
            y = y - 4
        end

        if #sum.questZones > 0 then
            AddSectionHeader("Top Outdoor Quest Zones")
            for i = 1, math.min(3, #sum.questZones) do
                local qz = sum.questZones[i]
                AddPickRow(
                    GSF.ColorText(i .. ". " .. qz.name, GSF.COLORS.WHITE_HEX) .. GSF.ColorText(string.format(" (%d quest%s)", qz.quests, qz.quests == 1 and "" or "s"), GSF.COLORS.MUTED_HEX),
                    GSF.ColorText(string.format("+%.0f pts (%ds)", qz.totalGain, qz.slotCount), GSF.COLORS.ACCENT_HEX),
                    function()
                        gearToGetFilter = "QUEST"
                        gearToGetDungeon = "ALL"
                        gearToGetZone = qz.name
                        gearToGetSearch = ""
                        if f.getGearSearchBox then f.getGearSearchBox:SetText("") end
                        UI.RefreshGearToGetTab(false)
                    end
                )
            end
            y = y - 4
        end

        AddSectionHeader("Crafting / Auction House Viability")
        whereToGoFrame.verdictText:ClearAllPoints()
        whereToGoFrame.verdictText:SetPoint("TOPLEFT", 12, y)
        whereToGoFrame.verdictText:SetText(GSF.ColorText(sum.craftVerdict, GSF.COLORS.WHITE_HEX))
        y = y - math.max(26, (whereToGoFrame.verdictText:GetStringHeight() or 20) + 8)

        for i = 1, math.min(2, #sum.craftedProfs) do
            local cp = sum.craftedProfs[i]
            local ownTag = (sum.playerProfs and sum.playerProfs[cp.name]) and GSF.ColorText(" [You Craft]", GSF.COLORS.GREEN_HEX) or ""
            AddPickRow(
                GSF.ColorText(cp.name, GSF.COLORS.WHITE_HEX) .. ownTag .. GSF.ColorText(string.format(" (%d)", cp.count), GSF.COLORS.MUTED_HEX),
                GSF.ColorText(string.format("+%.0f pts (%ds)", cp.totalGain, cp.slotCount), GSF.COLORS.YELLOW_HEX),
                function()
                    gearToGetFilter = "CRAFTED"
                    gearToGetDungeon = "ALL"
                    gearToGetSearch = cp.name
                    if f.getGearSearchBox then f.getGearSearchBox:SetText(cp.name) end
                    UI.RefreshGearToGetTab(false)
                end
            )
        end

        whereToGoFrame:SetHeight(math.abs(y) + 12)
        whereToGoFrame:ClearAllPoints()
        whereToGoFrame:SetPoint("TOPRIGHT", anchorBtn, "BOTTOMRIGHT", 0, -4)
        whereToGoFrame:Show()
    end

    local whereToGoBtn = UI.CreateButton(getGearPanel, 126, 26, "Where to Go?", function(self) ToggleWhereToGoPopover(self) end)
    whereToGoBtn:SetPoint("TOPRIGHT", -16, -14)
    local wtgIcon = whereToGoBtn:CreateTexture(nil, "ARTWORK")
    wtgIcon:SetSize(15, 15); wtgIcon:SetPoint("LEFT", 7, 0)
    wtgIcon:SetTexture("Interface\\Icons\\INV_Misc_Map_01"); wtgIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    whereToGoBtn.label:ClearAllPoints(); whereToGoBtn.label:SetPoint("LEFT", wtgIcon, "RIGHT", 6, 0)
    whereToGoBtn:HookScript("OnEnter", function(self)
        local sum = getGearPanel._whereToGo
        if not sum then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine("Where to Go Next", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        if sum.capLabel then
            GameTooltip:AddLine(sum.capLabel, 0.62, 0.68, 0.76, true)
        end
        if #sum.dungeons > 0 then
            GameTooltip:AddLine("Top Dungeons (incl. dungeon quests):", 0.96, 0.80, 0.34)
            for i = 1, math.min(3, #sum.dungeons) do
                local d = sum.dungeons[i]
                local qStr = d.quests > 0 and string.format(" + %d quest(s)", d.quests) or ""
                local rngStr = d.dInfo and string.format(" [%d-%d]", d.dInfo.recMin, d.dInfo.recMax) or ""
                local lowNote = ""
                if (d.lowSlotCount or 0) > 0 then
                    lowNote = (d.lowSlotCount >= d.slotCount)
                        and " — very low drop rate (trash)"
                        or " — incl. low-drop trash"
                end
                GameTooltip:AddLine(string.format("  %d. %s%s — %d drop(s)%s (+%.0f pts, %d slots)%s", i, d.name, rngStr, d.drops, qStr, d.totalGain, d.slotCount, lowNote), 0.90, 0.94, 0.98)
            end
        end
        if #sum.questZones > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Top Quest Zones:", 0.96, 0.80, 0.34)
            for i = 1, math.min(2, #sum.questZones) do
                local qz = sum.questZones[i]
                GameTooltip:AddLine(string.format("  %d. %s — %d quest(s) (+%.0f pts)", i, qz.name, qz.quests, qz.totalGain), 0.85, 0.92, 0.98)
            end
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Crafting: " .. sum.craftVerdict, 0.30, 0.92, 0.62, true)
        GameTooltip:AddLine("Click to open & filter directly to any Dungeon, Zone, or Profession.", 0.58, 0.65, 0.74)
        GameTooltip:Show()
    end)
    whereToGoBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    getGearPanel.whereToGoBtn = whereToGoBtn

    -- Source filter pills
    getGearPanel.filterBtns = {}
    local filters = {
        { key = "ALL",      label = "All",      w = 30 },
        { key = "DUNGEON",  label = "Dungeons", w = 60 },
        { key = "QUEST",    label = "Quests",   w = 48 },
        { key = "RAID",     label = "Raids",    w = 40 },
        { key = "CRAFTED",  label = "Crafted",  w = 50 },
        { key = "VENDOR",   label = "Vendors",  w = 54 },
        { key = "WISHLIST", label = "Wishlist", w = 52 },
    }
    local fx = 16
    for _, fl in ipairs(filters) do
        local b = UI.CreateButton(getGearPanel, fl.w, 22, fl.label, function()
            gearToGetFilter = fl.key
            if fl.key == "ALL" then
                gearToGetDungeon = "ALL"
                if gearToGetSearch ~= "" then
                    gearToGetSearch = ""
                    if f.getGearSearchBox then f.getGearSearchBox:SetText("") end
                end
            elseif fl.key == "RAID" and gearToGetPreset == "PREBIS" then
                gearToGetPreset = "BIS60"
                gearToGetMinLvl, gearToGetMaxLvl = 58, 60
            end
            UI.RefreshGearToGetTab(false)
        end, true)
        b:SetPoint("TOPLEFT", fx, -54)
        getGearPanel.filterBtns[fl.key] = b
        fx = fx + fl.w + 3
    end

    -- Explicit Min - Max Level Range controls (flush with right edge of slot strip)
    local maxLvlBox = CreateFrame("EditBox", nil, getGearPanel, "BackdropTemplate")
    maxLvlBox:SetSize(28, 22)
    maxLvlBox:SetPoint("TOPRIGHT", -16, -54)
    maxLvlBox:SetAutoFocus(false); maxLvlBox:SetNumeric(true); maxLvlBox:SetMaxLetters(2)
    maxLvlBox:SetFontObject(GameFontHighlightSmall); maxLvlBox:SetJustifyH("CENTER")
    UI.StyleBox(maxLvlBox, nil, nil, "PANEL")

    local dashLbl = getGearPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dashLbl:SetPoint("RIGHT", maxLvlBox, "LEFT", -3, 0)
    dashLbl:SetText(GSF.ColorText("–", GSF.COLORS.MUTED_HEX))

    local minLvlBox = CreateFrame("EditBox", nil, getGearPanel, "BackdropTemplate")
    minLvlBox:SetSize(28, 22)
    minLvlBox:SetPoint("RIGHT", dashLbl, "LEFT", -3, 0)
    minLvlBox:SetAutoFocus(false); minLvlBox:SetNumeric(true); minLvlBox:SetMaxLetters(2)
    minLvlBox:SetFontObject(GameFontHighlightSmall); minLvlBox:SetJustifyH("CENTER")
    UI.StyleBox(minLvlBox, nil, nil, "PANEL")

    local lvlPrefix = getGearPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lvlPrefix:SetPoint("RIGHT", minLvlBox, "LEFT", -4, 0)
    lvlPrefix:SetText(GSF.ColorText("Lvl", GSF.COLORS.MUTED_HEX))

    local function ApplyLevelInputs()
        local mn = tonumber(minLvlBox:GetText())
        local mx = tonumber(maxLvlBox:GetText())
        local newMin = mn and math.max(1, math.min(60, mn)) or gearToGetMinLvl
        local newMax = mx and math.max(1, math.min(60, mx)) or gearToGetMaxLvl
        if newMin and newMax and newMin > newMax then newMin, newMax = newMax, newMin end
        if newMin ~= gearToGetMinLvl or newMax ~= gearToGetMaxLvl then
            gearToGetMinLvl, gearToGetMaxLvl = newMin, newMax
            gearToGetPreset = "CUSTOM"
            UI.InvalidateGearQueryCache()
            UI.RefreshGearToGetTab(false)
        end
    end
    minLvlBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    minLvlBox:SetScript("OnEditFocusLost", ApplyLevelInputs)
    minLvlBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    maxLvlBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    maxLvlBox:SetScript("OnEditFocusLost", ApplyLevelInputs)
    maxLvlBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    getGearPanel.minLvlBox = minLvlBox
    getGearPanel.maxLvlBox = maxLvlBox

    -- Quick Presets: [My Lvl] [Pre-BiS] [60 BiS]
    getGearPanel.presetBtns = {}
    local bis60Btn = UI.CreateButton(getGearPanel, 50, 22, "60 BiS", function()
        activeTwinkKey = "NONE"; gearToGetBiSMode = false
        gearToGetPreset = "BIS60"; gearToGetMinLvl, gearToGetMaxLvl = 58, 60
        if gearToGetFilter == "WISHLIST" then gearToGetFilter = "ALL" end
        UI.InvalidateGearQueryCache()
        UI.RefreshGearToGetTab(false)
    end, true)
    bis60Btn:SetPoint("RIGHT", lvlPrefix, "LEFT", -6, 0)
    getGearPanel.presetBtns["BIS60"] = bis60Btn

    local preBisBtn = UI.CreateButton(getGearPanel, 56, 22, "Pre-BiS", function()
        activeTwinkKey = "NONE"; gearToGetBiSMode = false
        gearToGetPreset = "PREBIS"; gearToGetMinLvl, gearToGetMaxLvl = 52, 60
        if gearToGetFilter == "RAID" or gearToGetFilter == "WISHLIST" then gearToGetFilter = "ALL" end
        UI.InvalidateGearQueryCache()
        UI.RefreshGearToGetTab(false)
    end, true)
    preBisBtn:SetPoint("RIGHT", bis60Btn, "LEFT", -4, 0)
    getGearPanel.presetBtns["PREBIS"] = preBisBtn

    local myLvlBtn = UI.CreateButton(getGearPanel, 50, 22, "My Lvl", function()
        activeTwinkKey = "NONE"; gearToGetBiSMode = false
        UI.ApplyPresetBounds("MYLVL")
        UI.InvalidateGearQueryCache()
        UI.RefreshGearToGetTab(false)
    end, true)
    myLvlBtn:SetPoint("RIGHT", preBisBtn, "LEFT", -4, 0)
    getGearPanel.presetBtns["MYLVL"] = myLvlBtn

    -- Horizontal 16-Slot Icon Strip
    getGearPanel.slotStripBtns = {}
    local sx = 16
    for _, sf in ipairs(SLOT_FILTERS) do
        local sb = CreateFrame("Button", nil, getGearPanel, "BackdropTemplate")
        sb._skipThemeRegistry = true
        sb:SetSize(36, 30)
        sb:SetPoint("TOPLEFT", sx, -82)
        sb:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
        sb:SetBackdropColor(GSF.COLORS.BG_PANEL[1], GSF.COLORS.BG_PANEL[2], GSF.COLORS.BG_PANEL[3], 0.95)
        sb:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))

        sb.icon = sb:CreateTexture(nil, "ARTWORK")
        sb.icon:SetSize(22, 22); sb.icon:SetPoint("CENTER")
        sb.icon:SetTexture(sf.icon); sb.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        local dot = sb:CreateTexture(nil, "OVERLAY")
        dot:SetSize(5, 5); dot:SetPoint("TOPRIGHT", -3, -3)
        dot:SetColorTexture(0.22, 0.92, 0.56, 0.90); dot:Hide()
        sb.dot = dot

        sb:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            local cnt = self._count or 0
            GameTooltip:AddLine(GSF.ColorText(sf.label, GSF.COLORS.WHITE_HEX))
            GameTooltip:AddLine(GSF.ColorText(cnt .. " upgrade(s)", cnt > 0 and GSF.COLORS.GREEN_HEX or GSF.COLORS.MUTED_HEX))
            GameTooltip:Show()
        end)
        sb:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(unpack(sf.key == gearToGetSlot and GSF.COLORS.ACCENT or GSF.COLORS.BORDER))
            GameTooltip:Hide()
        end)
        sb:SetScript("OnClick", function()
            gearToGetSlot = sf.key
            UI.RefreshGearToGetTab(false)
        end)

        getGearPanel.slotStripBtns[sf.key] = sb
        sx = sx + 40
    end

    -- Search box (with active-filter accent highlight + inline X clear button)
    local searchBox = CreateFrame("EditBox", nil, getGearPanel, "BackdropTemplate")
    searchBox:SetPoint("TOPLEFT", 16, -118)
    searchBox:SetSize(206, 22)
    searchBox:SetAutoFocus(false); searchBox:SetFontObject(GameFontHighlightSmall); searchBox:SetTextInsets(8, 22, 0, 0)
    UI.StyleBox(searchBox, nil, nil, "PANEL")

    local searchPlaceholder = searchBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    searchPlaceholder:SetPoint("LEFT", 8, 0)
    searchPlaceholder:SetText(GSF.ColorText("Search item, boss, zone...", GSF.COLORS.MUTED_HEX))

    local clearSearchBtn = CreateFrame("Button", nil, searchBox)
    clearSearchBtn:SetSize(18, 18)
    clearSearchBtn:SetPoint("RIGHT", -3, 0)
    local clearTxt = clearSearchBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    clearTxt:SetPoint("CENTER", 0, 0)
    clearTxt:SetText(GSF.ColorText("x", GSF.COLORS.YELLOW_HEX))
    clearSearchBtn:SetScript("OnClick", function()
        searchBox:SetText("")
        searchBox:ClearFocus()
        UI.RefreshGearToGetTab(false)
    end)
    clearSearchBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Clear active search / zone filter", 1, 1, 1)
        GameTooltip:Show()
    end)
    clearSearchBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    clearSearchBtn:Hide()

    searchBox:SetScript("OnTextChanged", function(self, isUserInput)
        gearToGetSearch = self:GetText() or ""
        local hasText = (gearToGetSearch ~= "")
        searchPlaceholder:SetShown(not hasText)
        clearSearchBtn:SetShown(hasText)
        self:SetBackdropBorderColor(unpack(hasText and GSF.COLORS.ACCENT or GSF.COLORS.BORDER))
        if isUserInput then
            UI.RefreshGearToGetTab(false)
        end
    end)
    searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    f.getGearSearchBox = searchBox

    local function ToggleTwinkDropdown(anchorBtn)
        if twinkMenuFrame and twinkMenuFrame:IsShown() then
            twinkMenuFrame:Hide()
            return
        end
        if dungeonMenuFrame then dungeonMenuFrame:Hide() end
        if not twinkMenuFrame then
            local tm = CreateFrame("Frame", nil, getGearPanel, "BackdropTemplate")
            tm:SetFrameStrata("DIALOG"); tm:SetWidth(158)
            UI.StyleBox(tm, nil, nil, "DARK")
            tm.rows = {}
            twinkMenuFrame = tm
        end
        twinkMenuFrame:SetHeight((#TWINK_PRESETS * 22) + 8)
        twinkMenuFrame:ClearAllPoints()
        twinkMenuFrame:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -2)

        for idx, tp in ipairs(TWINK_PRESETS) do
            local row = twinkMenuFrame.rows[idx]
            if not row then
                row = CreateFrame("Button", nil, twinkMenuFrame, "BackdropTemplate")
                row:SetSize(150, 20)
                row.txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.txt:SetPoint("LEFT", 8, 0); row.txt:SetWidth(136); row.txt:SetJustifyH("LEFT")
                row:SetScript("OnEnter", function(self)
                    self:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
                    self:SetBackdropColor(GSF.COLORS.TAB_ACTIVE_BG[1], GSF.COLORS.TAB_ACTIVE_BG[2], GSF.COLORS.TAB_ACTIVE_BG[3], 0.9)
                end)
                row:SetScript("OnLeave", function(self) self:SetBackdrop(nil) end)
                twinkMenuFrame.rows[idx] = row
            end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 4, -4 - ((idx - 1) * 22))
            local hex = (tp.key == activeTwinkKey) and GSF.COLORS.ACCENT_HEX or GSF.COLORS.WHITE_HEX
            row.txt:SetText(GSF.ColorText(tp.label, hex))
            row:SetScript("OnClick", function()
                activeTwinkKey = tp.key
                twinkMenuFrame:Hide()
                if tp.key == "NONE" then
                    gearToGetBiSMode = false
                    UI.ApplyPresetBounds((GearSimForeverDB and GearSimForeverDB.defaultGearPreset) or "MYLVL")
                elseif tp.key == "MYBG" then
                    ApplyMyBGBracket()
                    if gearToGetFilter == "WISHLIST" then gearToGetFilter = "ALL" end
                    if GSF.GetActiveMode() ~= "PVP" then GSF.SetActiveMode("PVP") end
                else
                    gearToGetPreset = "TWINK"
                    gearToGetMinLvl, gearToGetMaxLvl = tp.minL, tp.maxL
                    gearToGetBiSMode = tp.bis
                    if gearToGetFilter == "WISHLIST" then gearToGetFilter = "ALL" end
                    if GSF.GetActiveMode() ~= "PVP" then
                        GSF.SetActiveMode("PVP")
                    end
                end
                UI.InvalidateGearQueryCache()
                UI.RefreshGearToGetTab(false)
            end)
            row:Show()
        end
        twinkMenuFrame:Show()
    end

    local function DecorateDropdownBtn(btn)
        local sep = btn:CreateTexture(nil, "ARTWORK")
        sep:SetSize(1, 12)
        sep:SetPoint("RIGHT", -20, 0)
        sep:SetColorTexture(GSF.COLORS.BORDER[1], GSF.COLORS.BORDER[2], GSF.COLORS.BORDER[3], 0.55)
        btn.sep = sep

        local arrow = btn:CreateTexture(nil, "OVERLAY")
        arrow:SetSize(11, 11)
        arrow:SetPoint("RIGHT", -5, -1)
        arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
        arrow:SetVertexColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.95)
        btn.arrow = arrow

        btn.label:ClearAllPoints()
        btn.label:SetPoint("LEFT", 8, 0)
        btn.label:SetPoint("RIGHT", sep, "LEFT", -4, 0)
        btn.label:SetJustifyH("LEFT")
        btn.label:SetWordWrap(false)
        return btn
    end

    local twinkBtn = DecorateDropdownBtn(UI.CreateButton(getGearPanel, 126, 22, "BG Bracket: Off", function(self) ToggleTwinkDropdown(self) end, true))
    twinkBtn:SetPoint("LEFT", searchBox, "RIGHT", 6, 0)
    twinkBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Battleground / Twink Bracket Filter", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("• Off (Normal): Uses your regular level filter (My Lvl / Pre-BiS / 60 BiS).\n• My BG Bracket / Twink 18-19 .. 60 PvP BiS: Locks the level band to that Battleground bracket and enables BiS View so you can plan PvP/Twink gear.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    twinkBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    getGearPanel.twinkBtn = twinkBtn

    local bisToggleBtn = UI.CreateButton(getGearPanel, 108, 22, "Upgrades Only", function()
        gearToGetBiSMode = not gearToGetBiSMode
        UI.InvalidateGearQueryCache()
        UI.RefreshGearToGetTab(false)
    end, true)
    bisToggleBtn:SetPoint("TOPRIGHT", -16, -118)
    bisToggleBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Upgrades Only vs. All (By Score)", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("• Upgrades Only: Show only items stronger than what you currently wear.\n• All (By Score): Rank all items in the selected level band by raw score, including items you already outgear.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    bisToggleBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    getGearPanel.bisToggleBtn = bisToggleBtn

    local resetFiltersBtn = UI.CreateButton(getGearPanel, 52, 22, "Reset", function()
        gearToGetFilter = "ALL"
        gearToGetSlot = "ALL"
        gearToGetDungeon = "ALL"
        gearToGetZone = "ALL"
        gearToGetSearch = ""
        activeTwinkKey = "NONE"
        gearToGetBiSMode = false
        if f.getGearSearchBox then f.getGearSearchBox:SetText("") end
        UI.ApplyPresetBounds((GearSimForeverDB and GearSimForeverDB.defaultGearPreset) or "MYLVL")
        UI.InvalidateGearQueryCache()
        UI.RefreshGearToGetTab(false)
    end)
    resetFiltersBtn:SetPoint("RIGHT", bisToggleBtn, "LEFT", -6, 0)
    resetFiltersBtn:Hide()
    getGearPanel.resetFiltersBtn = resetFiltersBtn

    local function ToggleDungeonDropdown(anchorBtn)
        if dungeonMenuFrame and dungeonMenuFrame:IsShown() then
            dungeonMenuFrame:Hide()
            return
        end
        if not dungeonMenuFrame then
            local dm = CreateFrame("Frame", nil, getGearPanel, "BackdropTemplate")
            dm:SetFrameStrata("DIALOG"); dm:SetWidth(204); dm:SetClipsChildren(true)
            UI.StyleBox(dm, nil, nil, "DARK")
            local dScroll = CreateFrame("ScrollFrame", nil, dm)
            dScroll:SetPoint("TOPLEFT", 4, -4); dScroll:SetPoint("BOTTOMRIGHT", -4, 4)
            dScroll:EnableMouseWheel(true); dScroll:SetClipsChildren(true)
            local dChild = CreateFrame("Frame", nil, dScroll)
            dChild:SetSize(196, 120); dScroll:SetScrollChild(dChild)
            dScroll:SetScript("OnMouseWheel", function(self, delta)
                local cur = self:GetVerticalScroll()
                local maxS = math.max(0, (dChild:GetHeight() or 0) - self:GetHeight())
                self:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 22))))
            end)
            UI.AttachScrollbar(dScroll, dChild, 2)
            dm.scroll = dScroll; dm.child = dChild; dm.rows = {}
            dungeonMenuFrame = dm
        end
        for _, r in ipairs(dungeonMenuFrame.rows) do r:Hide() end

        local list = { "ALL" }
        for _, dz in ipairs(getGearPanel._availableDungeons or {}) do table.insert(list, dz) end
        local visibleRows = math.min(10, #list)
        dungeonMenuFrame:SetHeight((visibleRows * 22) + 8)
        dungeonMenuFrame:ClearAllPoints()
        dungeonMenuFrame:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -2)

        for idx, val in ipairs(list) do
            local row = dungeonMenuFrame.rows[idx]
            if not row then
                row = CreateFrame("Button", nil, dungeonMenuFrame.child, "BackdropTemplate")
                row:SetSize(196, 20)
                row.txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.txt:SetPoint("LEFT", 8, 0); row.txt:SetWidth(180); row.txt:SetJustifyH("LEFT"); row.txt:SetWordWrap(false)
                row:SetScript("OnEnter", function(self)
                    self:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
                    self:SetBackdropColor(GSF.COLORS.TAB_ACTIVE_BG[1], GSF.COLORS.TAB_ACTIVE_BG[2], GSF.COLORS.TAB_ACTIVE_BG[3], 0.9)
                end)
                row:SetScript("OnLeave", function(self) self:SetBackdrop(nil) end)
                dungeonMenuFrame.rows[idx] = row
            end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, -((idx - 1) * 22))
            local disp = (val == "ALL") and "All Dungeons" or val
            local hex = (val == gearToGetDungeon) and GSF.COLORS.ACCENT_HEX or GSF.COLORS.WHITE_HEX
            row.txt:SetText(GSF.ColorText(disp, hex))
            row:SetScript("OnClick", function()
                gearToGetDungeon = val
                dungeonMenuFrame:Hide()
                UI.RefreshGearToGetTab(false)
            end)
            row:Show()
        end
        dungeonMenuFrame.child:SetHeight(#list * 22)
        dungeonMenuFrame.scroll:SetVerticalScroll(0)
        dungeonMenuFrame:Show()
    end

    local dungeonBtn = DecorateDropdownBtn(UI.CreateButton(getGearPanel, 132, 22, "All Dungeons", function(self) ToggleDungeonDropdown(self) end))
    dungeonBtn:SetPoint("LEFT", twinkBtn, "RIGHT", 6, 0)
    dungeonBtn:Hide()
    getGearPanel.dungeonBtn = dungeonBtn

    -- Tiered Quest Zone dropdown (only shown when Quests filter is active; scoped to active level bracket & faction)
    local function ToggleZoneDropdown(anchorBtn)
        if zoneMenuFrame and zoneMenuFrame:IsShown() then
            zoneMenuFrame:Hide()
            return
        end
        if twinkMenuFrame then twinkMenuFrame:Hide() end
        if dungeonMenuFrame then dungeonMenuFrame:Hide() end
        if not zoneMenuFrame then
            local zm = CreateFrame("Frame", nil, getGearPanel, "BackdropTemplate")
            zm:SetFrameStrata("DIALOG")
            zm:SetWidth(238)
            UI.StyleBox(zm, nil, nil, "DARK")
            zm.scroll = CreateFrame("ScrollFrame", nil, zm)
            zm.scroll:SetPoint("TOPLEFT", 4, -4)
            zm.scroll:SetPoint("BOTTOMRIGHT", -16, 4)
            zm.scroll:EnableMouseWheel(true)
            zm.scroll:SetClipsChildren(true)
            zm.child = CreateFrame("Frame", nil, zm.scroll)
            zm.child:SetSize(218, 200)
            zm.scroll:SetScrollChild(zm.child)
            zm.scroll:SetScript("OnMouseWheel", function(self, delta)
                local cur = self:GetVerticalScroll()
                local maxS = math.max(0, (zm.child:GetHeight() or 0) - self:GetHeight())
                self:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 26))))
            end)
            UI.AttachScrollbar(zm.scroll, zm.child, 4)
            zm.rows = {}
            zoneMenuFrame = zm
        end

        local list = { { key = "ALL", label = "All Zones", count = nil } }
        for _, z in ipairs(getGearPanel._availableZones or {}) do
            local lvlStr = (z.minL == z.maxL) and tostring(z.minL) or (z.minL .. "-" .. z.maxL)
            table.insert(list, {
                key   = z.name,
                label = z.name .. " (" .. lvlStr .. ")",
                count = z.count or 0,
            })
        end

        local visRows = math.min(11, #list)
        zoneMenuFrame:SetHeight((visRows * 22) + 8)
        zoneMenuFrame:ClearAllPoints()
        zoneMenuFrame:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -2)

        for _, r in ipairs(zoneMenuFrame.rows) do r:Hide() end
        for idx, item in ipairs(list) do
            local row = zoneMenuFrame.rows[idx]
            if not row then
                row = CreateFrame("Button", nil, zoneMenuFrame.child, "BackdropTemplate")
                row:SetSize(216, 20)
                row.txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.txt:SetPoint("LEFT", 6, 0); row.txt:SetPoint("RIGHT", -34, 0)
                row.txt:SetJustifyH("LEFT"); row.txt:SetWordWrap(false)
                row.cnt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.cnt:SetPoint("RIGHT", -4, 0); row.cnt:SetJustifyH("RIGHT")
                row:SetScript("OnEnter", function(self)
                    self:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
                    self:SetBackdropColor(GSF.COLORS.TAB_ACTIVE_BG[1], GSF.COLORS.TAB_ACTIVE_BG[2], GSF.COLORS.TAB_ACTIVE_BG[3], 0.9)
                end)
                row:SetScript("OnLeave", function(self) self:SetBackdrop(nil) end)
                zoneMenuFrame.rows[idx] = row
            end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, -((idx - 1) * 22))
            local isSel = (item.key == gearToGetZone)
            local hex = isSel and GSF.COLORS.ACCENT_HEX
                     or ((item.count == nil or item.count > 0) and GSF.COLORS.WHITE_HEX or GSF.COLORS.MUTED_HEX)
            row.txt:SetText(GSF.ColorText(item.label, hex))
            if item.count and item.count > 0 then
                row.cnt:SetText(GSF.ColorText("(" .. item.count .. ")", GSF.COLORS.GREEN_HEX))
            elseif item.count == 0 then
                row.cnt:SetText(GSF.ColorText("(0)", GSF.COLORS.MUTED_HEX))
            else
                row.cnt:SetText("")
            end
            row:SetScript("OnClick", function()
                gearToGetZone = item.key
                zoneMenuFrame:Hide()
                UI.RefreshGearToGetTab(false)
            end)
            row:Show()
        end
        zoneMenuFrame.child:SetHeight(#list * 22)
        zoneMenuFrame.scroll:SetVerticalScroll(0)
        zoneMenuFrame:Show()
    end

    local zoneBtn = DecorateDropdownBtn(UI.CreateButton(getGearPanel, 138, 22, "All Zones", function(self) ToggleZoneDropdown(self) end))
    zoneBtn:SetPoint("LEFT", searchBox, "RIGHT", 6, 0)
    zoneBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Quest Zone Filter", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Lists your faction's quest zones within the active level band, sorted by level tier — including zones with (0) upgrades so you can check them with 'All (By Score)'.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    zoneBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    zoneBtn:Hide()
    getGearPanel.zoneBtn = zoneBtn

    -- Left Upgrade List
    local ggListBg = CreateFrame("Frame", nil, getGearPanel, "BackdropTemplate")
    ggListBg:SetPoint("TOPLEFT", 16, -146); ggListBg:SetPoint("BOTTOMLEFT", 16, 14); ggListBg:SetWidth(396)
    ggListBg:SetClipsChildren(true)
    UI.StyleBox(ggListBg, nil, nil, "PANEL")

    getGearPanel.emptyText = ggListBg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    getGearPanel.emptyText:SetPoint("TOPLEFT", 12, -14)
    getGearPanel.emptyText:SetText(GSF.ColorText("No upgrades found for this filter/level band.", GSF.COLORS.MUTED_HEX))

    local ggScroll = CreateFrame("ScrollFrame", nil, ggListBg)
    ggScroll:SetPoint("TOPLEFT", 10, -8); ggScroll:SetPoint("BOTTOMRIGHT", -10, 8)
    ggScroll:EnableMouseWheel(true); ggScroll:SetClipsChildren(true)
    local ggChild = CreateFrame("Frame", nil, ggScroll)
    ggChild:SetSize(376, 300); ggScroll:SetScrollChild(ggChild)
    ggScroll:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        local maxS = math.max(0, (ggChild:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 36))))
    end)
    UI.AttachScrollbar(ggScroll, ggChild, 6)
    getGearPanel.scroll = ggScroll; getGearPanel.scrollChild = ggChild; getGearPanel.rows = {}

    -- Right "Why it's an Upgrade" Inspector
    local ggWhyBg = CreateFrame("Frame", nil, getGearPanel, "BackdropTemplate")
    ggWhyBg:SetPoint("TOPLEFT", ggListBg, "TOPRIGHT", 10, 0); ggWhyBg:SetPoint("BOTTOMRIGHT", -14, 14)
    ggWhyBg:SetClipsChildren(true)
    UI.StyleBox(ggWhyBg, nil, nil, "ACCENT_PANEL")

    getGearPanel.whyTitle = ggWhyBg:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    getGearPanel.whyTitle:SetPoint("TOPLEFT", 10, -10); getGearPanel.whyTitle:SetWidth(234)
    getGearPanel.whyTitle:SetJustifyH("LEFT"); getGearPanel.whyTitle:SetWordWrap(false)

    local ggWhyScroll = CreateFrame("ScrollFrame", nil, ggWhyBg)
    ggWhyScroll:SetPoint("TOPLEFT", 10, -32); ggWhyScroll:SetPoint("BOTTOMRIGHT", -10, 36)
    ggWhyScroll:EnableMouseWheel(true); ggWhyScroll:SetClipsChildren(true)

    local pinBtn = UI.CreateButton(ggWhyBg, 104, 22, "+ Wishlist", function(self)
        if self._itemID then GSF.ToggleWishlist(self._itemID) end
    end)
    pinBtn:SetPoint("BOTTOMRIGHT", -10, 8); pinBtn:Hide()
    pinBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local pinned = self._itemID and GSF.IsWishlisted(self._itemID)
        GameTooltip:AddLine(pinned and "Remove from Wishlist" or "Add to Wishlist", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine(pinned and "Click to remove this item from your Wishlist." or "Click to save this item to your Wishlist for quick tracking.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    pinBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    getGearPanel.pinBtn = pinBtn

    local mapBtn = UI.CreateButton(ggWhyBg, 108, 22, "Show on Map", function(self)
        if self._mapID then
            OpenMapAndPin(self._mapID, self._mapX, self._mapY, self._label)
        end
    end)
    mapBtn:SetPoint("BOTTOMLEFT", 10, 8); mapBtn:Hide()
    mapBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Open Map & Drop Waypoint Pin", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Opens the World Map zoomed to this dungeon entrance, quest giver, or vendor and sets a native map pin.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    mapBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    getGearPanel.mapBtn = mapBtn

    local ggWhyChild = CreateFrame("Frame", nil, ggWhyScroll)
    ggWhyChild:SetSize(234, 240); ggWhyScroll:SetScrollChild(ggWhyChild)
    ggWhyScroll:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        local maxS = math.max(0, (ggWhyChild:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 26))))
    end)
    UI.AttachScrollbar(ggWhyScroll, ggWhyChild, 6)

    getGearPanel.whyBody = ggWhyChild:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    getGearPanel.whyBody:SetPoint("TOPLEFT", 0, 0); getGearPanel.whyBody:SetWidth(232)
    getGearPanel.whyBody:SetJustifyH("LEFT"); getGearPanel.whyBody:SetSpacing(3)
    getGearPanel.whyScroll = ggWhyScroll; getGearPanel.whyScrollChild = ggWhyChild

    f.getGearPanel = getGearPanel
end

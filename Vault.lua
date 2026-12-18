-- GearSimForever: Persistent Character & Bank Vault (Phase 1: Own Bank; schema ready for Phase 2 Alts)
local _, GSF = ...

GSF.Vault = {}
local Vault = GSF.Vault

local BANK_BAG_ID = (Enum and Enum.BagIndex and Enum.BagIndex.Bank) or BANK_CONTAINER or -1

local isBankOpen = false
local scanPending = false
local bankScanPending = false
local warmPending = false

-- Fast runtime caches for the currently logged-in character's bank & Alt-View state
local bankItemIDSet = {}
local bankExtractedCache = nil -- rebuilt lazily on VAULT_UPDATED / PROFILE_CHANGED
local pendingWarmIDs = {}      -- [itemID] = true for requested alt/bank item warm-ups
local viewedCharName = nil     -- nil = currently logged-in character; string = cached realm alt name

local function GetRealmKey()
    return (GetRealmName and GetRealmName()) or "Default"
end

local function GetCharName()
    return (UnitName and UnitName("player")) or "Player"
end

local function GetPlayerFaction()
    if UnitFactionGroup then
        local f = UnitFactionGroup("player")
        if f and f ~= "" then return f end
    end
    return "Neutral"
end

local function GetPlayerRaceGender()
    local raceID = nil
    if UnitRace then
        local _, _, id = UnitRace("player")
        raceID = id
    end
    local sex = UnitSex and UnitSex("player") or 2
    local gender = (sex == 3) and 1 or 0 -- 0 = Male, 1 = Female (for DressUpModel:SetCustomRace)
    return raceID, gender
end

local function IsSlotBound(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
        if ok and info and info.isBound ~= nil then
            return info.isBound == true
        end
    end
    if C_Item and C_Item.IsBound and ItemLocation and ItemLocation.CreateFromBagAndSlot then
        local ok, loc = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
        if ok and loc then
            local okB, bound = pcall(C_Item.IsBound, loc)
            if okB then return bound == true end
        end
    end
    return false
end

local function IsEquippableLink(link)
    if not link then return false, nil, nil end
    local itemID, _, _, equipLoc = GSF.API.GetItemInfoInstant(link)
    if not equipLoc or not (GSF.Scorer and GSF.Scorer.EQUIP_LOC_TO_SLOTS and GSF.Scorer.EQUIP_LOC_TO_SLOTS[equipLoc]) then
        return false, itemID, equipLoc
    end
    return true, itemID, equipLoc
end

local function CaptureStatStripSnapshot()
    local function SafeStat(idx)
        if not UnitStat then return 0 end
        local ok, _, eff = pcall(UnitStat, "player", idx)
        local n = ok and GSF.SafeNumber(eff) or nil
        return n and math.floor(n) or 0
    end

    local maxSP = 0
    if GetSpellBonusDamage then
        for school = 2, 7 do
            local ok, val = pcall(GetSpellBonusDamage, school)
            local n = ok and GSF.SafeNumber(val) or nil
            if n and n > maxSP then maxSP = n end
        end
    end

    local heal = 0
    if GetSpellBonusHealing then
        local ok, val = pcall(GetSpellBonusHealing)
        local n = ok and GSF.SafeNumber(val) or nil
        if n then heal = math.floor(n) end
    end

    local ap = 0
    if UnitAttackPower then
        local ok, base, pos, neg = pcall(UnitAttackPower, "player")
        local bn = ok and GSF.SafeNumber(base) or nil
        if bn then ap = math.floor(bn + GSF.SafeNumber(pos, 0) + GSF.SafeNumber(neg, 0)) end
    end

    local rap = 0
    if UnitRangedAttackPower then
        local ok, base, pos, neg = pcall(UnitRangedAttackPower, "player")
        local bn = ok and GSF.SafeNumber(base) or nil
        if bn then rap = math.floor(bn + GSF.SafeNumber(pos, 0) + GSF.SafeNumber(neg, 0)) end
    end

    local crit, scrit = 0, 0
    if GetCritChance then
        local ok, val = pcall(GetCritChance)
        local n = ok and GSF.SafeNumber(val) or nil
        if n then crit = n end
    end
    if GetSpellCritChance then
        local ok, val = pcall(GetSpellCritChance, 2)
        local n = ok and GSF.SafeNumber(val) or nil
        if n then scrit = n end
    end

    local armor = 0
    if UnitArmor then
        local ok, _, eff = pcall(UnitArmor, "player")
        local n = ok and GSF.SafeNumber(eff) or nil
        if n then armor = math.floor(n) end
    end

    local specCfg = GSF.GetSpecConfig and GSF.GetSpecConfig(GSF.GetPlayerClass(), GSF.GetActiveSpec())
    local hit = (GSF.Scorer and GSF.Scorer.GetPlayerHitPercent and specCfg) and GSF.Scorer.GetPlayerHitPercent(specCfg) or 0

    return {
        sp    = math.floor(maxSP),
        heal  = heal,
        ap    = ap,
        rap   = rap,
        crit  = crit,
        scrit = scrit,
        hit   = hit,
        armor = armor,
        agi   = SafeStat(2),
        sta   = SafeStat(3),
        int   = SafeStat(4),
        spi   = SafeStat(5),
    }
end

local function EnsureSelfRecord()
    if not GearSimForeverDB then return nil end
    GearSimForeverDB.vault = GearSimForeverDB.vault or {}
    local realm = GetRealmKey()
    local name = GetCharName()
    GearSimForeverDB.vault[realm] = GearSimForeverDB.vault[realm] or {}
    local rec = GearSimForeverDB.vault[realm][name]
    if not rec then
        local lvl = GSF.GetPlayerLevel()
        rec = {
            name          = name,
            realm         = realm,
            class         = GSF.GetPlayerClass(),
            level         = lvl,
            faction       = GetPlayerFaction(),
            spec          = GSF.GetActiveSpec(),
            mode          = GSF.GetActiveMode(),
            trackUpgrades = (lvl >= 10), -- Bank mules (<10) default off for tooltip push; still supply BoEs
            slots         = {},
            bags          = {},
            bank          = {},
            bankScanned   = false,
            bankUpdatedAt = 0,
            updatedAt     = 0,
        }
        GearSimForeverDB.vault[realm][name] = rec
    end
    return rec
end

local function RebuildBankItemIDSet()
    wipe(bankItemIDSet)
    bankExtractedCache = nil
    local rec = Vault.GetSelfSnapshot()
    if not rec or not rec.bank then return end
    for _, entry in ipairs(rec.bank) do
        if entry.id then
            bankItemIDSet[entry.id] = true
        end
    end
end

function Vault.GetBankContainerIDs()
    local ids = { BANK_BAG_ID }
    local firstBag = (NUM_BAG_SLOTS or 4) + 1
    local numBankBags = NUM_BANKBAGSLOTS or 7
    for bag = firstBag, firstBag + numBankBags - 1 do
        table.insert(ids, bag)
    end
    return ids
end

function Vault.IsBankOpen()
    if isBankOpen then return true end
    if BankFrame and BankFrame.IsShown and BankFrame:IsShown() then return true end
    return false
end

function Vault.GetSelfKey()
    return GetRealmKey(), GetCharName()
end

function Vault.GetSelfSnapshot()
    if not GearSimForeverDB or not GearSimForeverDB.vault then return nil end
    local realmTbl = GearSimForeverDB.vault[GetRealmKey()]
    return realmTbl and realmTbl[GetCharName()] or nil
end

function Vault.GetCharacterSnapshot(charName)
    if not charName or charName == GetCharName() then
        return Vault.GetSelfSnapshot()
    end
    if not GearSimForeverDB or not GearSimForeverDB.vault then return nil end
    local realmTbl = GearSimForeverDB.vault[GetRealmKey()]
    return realmTbl and realmTbl[charName] or nil
end

function Vault.WarmSnapshot(rec)
    if not rec or type(rec) ~= "table" then return 0 end
    local requested = 0
    local function TryWarm(link, id)
        if not link then return end
        local itemID = id or (GSF.StatExtractor and GSF.StatExtractor.GetItemIDFromLink and GSF.StatExtractor.GetItemIDFromLink(link))
        if not itemID then return end
        if not GSF.API.GetItemInfo(link) then
            pendingWarmIDs[itemID] = true
            GSF.API.RequestLoadItemDataByID(itemID)
            requested = requested + 1
        end
    end
    if rec.slots then
        for _, link in pairs(rec.slots) do TryWarm(link, nil) end
    end
    if rec.bags then
        for _, entry in ipairs(rec.bags) do TryWarm(entry.link, entry.id) end
    end
    if rec.bank then
        for _, entry in ipairs(rec.bank) do TryWarm(entry.link, entry.id) end
    end
    return requested
end

-- Viewed Character context (used ONLY by the main GearSim window; never affects live tooltips/overlays!)
function Vault.SetViewedChar(charName)
    local selfName = GetCharName()
    local nextName = (charName and charName ~= selfName) and charName or nil
    local snap = nextName and Vault.GetCharacterSnapshot(nextName) or nil
    if nextName and not snap then
        nextName = nil
    end
    if viewedCharName ~= nextName then
        viewedCharName = nextName
        if snap then
            Vault.WarmSnapshot(snap)
        end
        GSF.FireCallback("VIEWED_CHAR_CHANGED", viewedCharName)
    end
end

function Vault.ResetViewedChar()
    if viewedCharName ~= nil then
        viewedCharName = nil
        GSF.FireCallback("VIEWED_CHAR_CHANGED", nil)
    end
end

function Vault.GetViewedChar()
    local selfName = GetCharName()
    if viewedCharName and viewedCharName ~= selfName then
        local snap = Vault.GetCharacterSnapshot(viewedCharName)
        if snap then
            return snap, true
        end
        viewedCharName = nil
    end
    return Vault.GetSelfSnapshot(), false
end

function Vault.IsViewingAlt()
    local _, isAlt = Vault.GetViewedChar()
    return isAlt == true
end

-- Sorted list of cached characters on the current realm (self first, then alts by level desc, name asc)
-- Respects GearSimForeverDB.showCrossFactionAlts (default OFF: same faction only) unless includeAllFactions is passed.
function Vault.GetRealmCharacters(includeAllFactions)
    local out = {}
    if not GearSimForeverDB or not GearSimForeverDB.vault then return out end
    local realmTbl = GearSimForeverDB.vault[GetRealmKey()]
    if not realmTbl then return out end

    local allowCrossFac = (includeAllFactions == true) or (GearSimForeverDB.showCrossFactionAlts == true)
    local selfName = GetCharName()
    local selfFac = GetPlayerFaction()
    for name, rec in pairs(realmTbl) do
        if type(rec) == "table" then
            local recFac = rec.faction or "Neutral"
            local isSelf = (name == selfName)
            local sameFac = isSelf or (recFac == "Neutral" or selfFac == "Neutral" or recFac == selfFac)
            if allowCrossFac or sameFac then
                table.insert(out, {
                    name          = rec.name or name,
                    class         = rec.class or "WARRIOR",
                    level         = rec.level or 1,
                    faction       = recFac,
                    sameFaction   = sameFac,
                    spec          = rec.spec or "DEFAULT",
                    mode          = rec.mode or "LEVELING",
                    trackUpgrades = (rec.trackUpgrades ~= false),
                    bankScanned   = rec.bankScanned == true,
                    bankUpdatedAt = rec.bankUpdatedAt or 0,
                    updatedAt     = rec.updatedAt or 0,
                    isSelf        = isSelf,
                    snapshot      = rec,
                })
            end
        end
    end

    table.sort(out, function(a, b)
        if a.isSelf ~= b.isSelf then return a.isSelf end
        if a.level ~= b.level then return a.level > b.level end
        return a.name < b.name
    end)
    return out
end

function Vault.SetAltTracked(charName, tracked)
    if not charName or not GearSimForeverDB or not GearSimForeverDB.vault then return false end
    local realmTbl = GearSimForeverDB.vault[GetRealmKey()]
    local rec = realmTbl and realmTbl[charName]
    if not rec then return false end
    rec.trackUpgrades = (tracked == true)
    GSF.FireCallback("SETTINGS_CHANGED")
    GSF.FireCallback("VAULT_UPDATED")
    return true
end

function Vault.DeleteAlt(charName)
    if not charName or charName == GetCharName() then return false end
    if not GearSimForeverDB or not GearSimForeverDB.vault then return false end
    local realmTbl = GearSimForeverDB.vault[GetRealmKey()]
    if not realmTbl or not realmTbl[charName] then return false end
    realmTbl[charName] = nil
    if viewedCharName == charName then
        viewedCharName = nil
        GSF.FireCallback("VIEWED_CHAR_CHANGED", nil)
    end
    GSF.FireCallback("SETTINGS_CHANGED")
    GSF.FireCallback("VAULT_UPDATED")
    return true
end

-- Returns all OTHER same-realm, same-faction alts with trackUpgrades enabled (for Push tooltips)
function Vault.GetTrackedAltsForTooltip()
    local out = {}
    if not GearSimForeverDB or not GearSimForeverDB.vault then return out end
    local realmTbl = GearSimForeverDB.vault[GetRealmKey()]
    if not realmTbl then return out end

    local selfName = GetCharName()
    local selfFac = GetPlayerFaction()
    for name, rec in pairs(realmTbl) do
        if name ~= selfName and type(rec) == "table" and rec.trackUpgrades == true then
            local sameFac = (not rec.faction or rec.faction == "Neutral" or selfFac == "Neutral" or rec.faction == selfFac)
            if sameFac and rec.slots then
                table.insert(out, {
                    name          = rec.name or name,
                    classFile     = rec.class or "WARRIOR",
                    level         = rec.level or 1,
                    specKey       = rec.spec,
                    mode          = rec.mode,
                    slots         = rec.slots,
                    customWeights = rec.customWeights,
                })
            end
        end
    end
    table.sort(out, function(a, b)
        if a.level ~= b.level then return a.level > b.level end
        return a.name < b.name
    end)
    return out
end

-- Returns all unbound BoE equippable items held in bags OR bank by OTHER same-realm/same-faction alts
-- (Includes bank mules even when trackUpgrades == false!)
function Vault.GetAltBoEItems(targetFaction, excludeCharName)
    local out = {}
    if not GearSimForeverDB or not GearSimForeverDB.vault then return out end
    local realmTbl = GearSimForeverDB.vault[GetRealmKey()]
    if not realmTbl then return out end

    targetFaction = targetFaction or GetPlayerFaction()
    excludeCharName = excludeCharName or GetCharName()

    for name, rec in pairs(realmTbl) do
        if name ~= excludeCharName and type(rec) == "table" then
            local sameFac = (not rec.faction or rec.faction == "Neutral" or targetFaction == "Neutral" or rec.faction == targetFaction)
            if sameFac then
                local function ScanBucket(list, locLabel)
                    if not list then return end
                    for _, entry in ipairs(list) do
                        if entry.link and not entry.bound then
                            local item = GSF.StatExtractor.Extract(entry.link)
                            if item and item.bindType == 2 and item.equipLoc and GSF.Scorer.EQUIP_LOC_TO_SLOTS[item.equipLoc] then
                                table.insert(out, {
                                    item       = item,
                                    ownerName  = rec.name or name,
                                    ownerClass = rec.class or "WARRIOR",
                                    locLabel   = locLabel,
                                    link       = entry.link,
                                    id         = entry.id or item.itemID,
                                })
                            elseif not item and entry.id then
                                GSF.API.RequestLoadItemDataByID(entry.id)
                            end
                        end
                    end
                end
                ScanBucket(rec.bags, "Bags")
                ScanBucket(rec.bank, "Bank")
            end
        end
    end
    return out
end

-- Fast check: does any other same-realm/same-faction alt hold an unbound BoE copy of itemID?
function Vault.FindAltBoEOwner(itemID, targetFaction, excludeCharName)
    if not itemID or not GearSimForeverDB or not GearSimForeverDB.vault then return nil end
    local realmTbl = GearSimForeverDB.vault[GetRealmKey()]
    if not realmTbl then return nil end

    targetFaction = targetFaction or GetPlayerFaction()
    excludeCharName = excludeCharName or GetCharName()

    for name, rec in pairs(realmTbl) do
        if name ~= excludeCharName and type(rec) == "table" then
            local sameFac = (not rec.faction or rec.faction == "Neutral" or targetFaction == "Neutral" or rec.faction == targetFaction)
            if sameFac then
                for _, bucket in ipairs({ rec.bags, rec.bank }) do
                    if bucket then
                        for _, entry in ipairs(bucket) do
                            if entry.id == itemID and not entry.bound then
                                local _, _, _, _, _, _, _, _, _, _, _, _, _, bindType = GSF.API.GetItemInfo(entry.link or itemID)
                                if bindType == 2 then
                                    return rec.name or name
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

function Vault.HasItemInSnapshotBank(snap, itemID)
    if not snap or not snap.bank or not itemID then return false end
    for _, entry in ipairs(snap.bank) do
        if entry.id == itemID then return true end
    end
    return false
end

function Vault.HasItemInBank(itemID)
    if not itemID then return false end
    return bankItemIDSet[itemID] == true
end

function Vault.FormatAge(ts)
    if not ts or ts <= 0 then return "never" end
    local now = (time and time()) or 0
    if now <= 0 then return "recently" end
    local diff = math.max(0, now - ts)
    if diff < 60 then return "just now"
    elseif diff < 3600 then return math.floor(diff / 60) .. "m ago"
    elseif diff < 86400 then return math.floor(diff / 3600) .. "h ago"
    else return math.floor(diff / 86400) .. "d ago" end
end

local function WarmUncachedBankLinks()
    local requested = 0
    local seen = {}
    local function TryWarm(link, id)
        if not link then return end
        local itemID = id or (GSF.StatExtractor and GSF.StatExtractor.GetItemIDFromLink and GSF.StatExtractor.GetItemIDFromLink(link))
        if not itemID or seen[itemID] then return end
        seen[itemID] = true
        if not GSF.API.GetItemInfo(link) then
            pendingWarmIDs[itemID] = true
            GSF.API.RequestLoadItemDataByID(itemID)
            requested = requested + 1
        end
    end

    local realmTbl = GearSimForeverDB and GearSimForeverDB.vault and GearSimForeverDB.vault[GetRealmKey()]
    if not realmTbl then return 0 end
    for _, rec in pairs(realmTbl) do
        if type(rec) == "table" then
            if rec.slots then
                for _, link in pairs(rec.slots) do TryWarm(link, nil) end
            end
            if rec.bank then
                for _, entry in ipairs(rec.bank) do TryWarm(entry.link, entry.id) end
            end
            if rec.bags then
                for _, entry in ipairs(rec.bags) do
                    if not entry.bound then TryWarm(entry.link, entry.id) end
                end
            end
        end
    end
    return requested
end

-- Returns extracted bank item wrappers { item, bag, slot, bound, link, id } for the current character
function Vault.GetBankItems()
    if bankExtractedCache then
        return bankExtractedCache
    end
    local out = {}
    local rec = Vault.GetSelfSnapshot()
    if not rec or not rec.bank then
        bankExtractedCache = out
        return out
    end

    local anyMissing = false
    for _, entry in ipairs(rec.bank) do
        if entry.link then
            local item = GSF.StatExtractor.Extract(entry.link)
            if item and item.equipLoc and GSF.Scorer.EQUIP_LOC_TO_SLOTS[item.equipLoc] then
                table.insert(out, {
                    item  = item,
                    bag   = entry.b,
                    slot  = entry.s,
                    bound = entry.bound == true,
                    link  = entry.link,
                    id    = entry.id or item.itemID,
                })
            elseif entry.id then
                GSF.API.RequestLoadItemDataByID(entry.id)
                anyMissing = true
            end
        end
    end

    if not anyMissing then
        bankExtractedCache = out
    end
    return out
end

function Vault.InvalidateBankExtractCache()
    bankExtractedCache = nil
end

function Vault.ScanBank()
    if not Vault.IsBankOpen() then return false end
    -- Guard: never wipe cached bank if the bank container reports 0 slots (bank closed/not ready)
    local mainSlots = GSF.API.GetContainerNumSlots(BANK_BAG_ID) or 0
    if mainSlots <= 0 then return false end

    local rec = EnsureSelfRecord()
    if not rec then return false end

    local bankList = {}
    for _, bag in ipairs(Vault.GetBankContainerIDs()) do
        local numSlots = GSF.API.GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
            local link = GSF.API.GetContainerItemLink(bag, slot)
            if link then
                local okEquip, itemID = IsEquippableLink(link)
                if okEquip then
                    table.insert(bankList, {
                        link  = link,
                        id    = itemID,
                        bound = IsSlotBound(bag, slot),
                        b     = bag,
                        s     = slot,
                    })
                end
            end
        end
    end

    rec.bank = bankList
    rec.bankScanned = true
    rec.bankUpdatedAt = (time and time()) or 0
    rec.updatedAt = rec.bankUpdatedAt

    RebuildBankItemIDSet()
    GSF.FireCallback("VAULT_UPDATED")
    return true
end

function Vault.ScanSelf(includeBank)
    local rec = EnsureSelfRecord()
    if not rec then return end

    rec.name    = GetCharName()
    rec.realm   = GetRealmKey()
    rec.class   = GSF.GetPlayerClass()
    rec.level   = GSF.GetPlayerLevel()
    rec.faction = GetPlayerFaction()
    rec.raceID, rec.gender = GetPlayerRaceGender()
    rec.spec    = GSF.GetActiveSpec()
    rec.mode    = GSF.GetActiveMode()
    rec.profs   = GSF.GetPlayerProfessions and GSF.GetPlayerProfessions() or {}

    -- Snapshot equipped slots (1..18, excluding shirt slot 4)
    local slots = {}
    for slot = 1, 18 do
        if slot ~= 4 then
            local link = GetInventoryItemLink("player", slot)
            if link then slots[slot] = link end
        end
    end
    rec.slots = slots

    -- Snapshot compact stat strip numbers (for Phase 2 Alt-View)
    rec.statStrip = CaptureStatStripSnapshot()

    -- Mirror active custom weights if the player customized this profile (for Phase 2 frozen Alt-View)
    if GearSimForeverCharDB and GearSimForeverCharDB.customWeights and GSF.GetProfileKey then
        local pKey = GSF.GetProfileKey()
        local cw = GearSimForeverCharDB.customWeights[pKey]
        if cw then
            local copy = {}
            for k, v in pairs(cw) do copy[k] = v end
            rec.customWeights = copy
        else
            rec.customWeights = nil
        end
    end

    -- Snapshot equippable items in player bags (0..NUM_BAG_SLOTS)
    local bagList = {}
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local numSlots = GSF.API.GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
            local link = GSF.API.GetContainerItemLink(bag, slot)
            if link then
                local okEquip, itemID = IsEquippableLink(link)
                if okEquip then
                    table.insert(bagList, {
                        link  = link,
                        id    = itemID,
                        bound = IsSlotBound(bag, slot),
                        b     = bag,
                        s     = slot,
                    })
                end
            end
        end
    end
    rec.bags = bagList
    rec.updatedAt = (time and time()) or 0

    if includeBank and Vault.IsBankOpen() then
        Vault.ScanBank()
    end
end

local function ScheduleSelfScan()
    if scanPending then return end
    scanPending = true
    local function Run()
        scanPending = false
        Vault.ScanSelf(Vault.IsBankOpen())
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.15, Run)
    else
        Run()
    end
end

local function ScheduleBankScan()
    if bankScanPending then return end
    bankScanPending = true
    local function Run()
        bankScanPending = false
        if Vault.IsBankOpen() then
            Vault.ScanBank()
        end
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.1, Run)
    else
        Run()
    end
end

-- Event wiring for Classic Bank & async item cache warm-up
local vaultFrame = CreateFrame("Frame")
vaultFrame:RegisterEvent("BANKFRAME_OPENED")
vaultFrame:RegisterEvent("BANKFRAME_CLOSED")
vaultFrame:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
vaultFrame:RegisterEvent("BAG_UPDATE_DELAYED")
vaultFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")

vaultFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "BANKFRAME_OPENED" then
        isBankOpen = true
        Vault.ScanBank()
        ScheduleBankScan()
    elseif event == "BANKFRAME_CLOSED" then
        isBankOpen = false
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
        if Vault.IsBankOpen() then
            ScheduleBankScan()
        end
    elseif event == "BAG_UPDATE_DELAYED" then
        if Vault.IsBankOpen() then
            ScheduleBankScan()
        end
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        local hitPending = (arg1 and pendingWarmIDs[arg1]) == true
        if hitPending then pendingWarmIDs[arg1] = nil end
        if hitPending or bankExtractedCache == nil then
            if not warmPending then
                warmPending = true
                if C_Timer and C_Timer.After then
                    C_Timer.After(0.25, function()
                        warmPending = false
                        GSF.FireCallback("VAULT_UPDATED")
                    end)
                else
                    warmPending = false
                    GSF.FireCallback("VAULT_UPDATED")
                end
            end
        end
    end
end)

GSF.RegisterCallback("ADDON_READY", function()
    RebuildBankItemIDSet()
    WarmUncachedBankLinks()
    ScheduleSelfScan()
end)

GSF.RegisterCallback("GEAR_CHANGED", function()
    ScheduleSelfScan()
end)

GSF.RegisterCallback("PROFILE_CHANGED", function()
    Vault.InvalidateBankExtractCache()
    ScheduleSelfScan()
end)

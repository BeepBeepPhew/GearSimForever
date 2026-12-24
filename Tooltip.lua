-- GearSimForever: Zero-taint native item tooltip integration (12.0 TooltipDataProcessor)
local _, GSF = ...

GSF.Tooltip = {}
local Tip = GSF.Tooltip

-- Weak-keyed per-tooltip state (NEVER mutate Blizzard's global GameTooltip / ItemRefTooltip frames!)
local tooltipInjected = setmetatable({}, { __mode = "k" })

-- Memoized comparison cache cleared on GEAR_CHANGED / PROFILE_CHANGED / PARTY_CACHE_UPDATED
local tipCache = {}

local function ClearTipCache()
    wipe(tipCache)
end

local function VerdictColor(verdict)
    if verdict == "UPGRADE" then
        return GSF.COLORS.GREEN_HEX
    elseif verdict == "DOWNGRADE" then
        return GSF.COLORS.RED_HEX
    else
        return GSF.COLORS.YELLOW_HEX
    end
end

local function GetClassHex(classFile)
    if RAID_CLASS_COLORS and classFile and RAID_CLASS_COLORS[classFile] then
        local c = RAID_CLASS_COLORS[classFile]
        return string.format("%02x%02x%02x", math.floor((c.r or 1) * 255), math.floor((c.g or 1) * 255), math.floor((c.b or 1) * 255))
    end
    return GSF.COLORS.WHITE_HEX
end

local function IsCurrentlyEquippedLink(tooltip, link, item)
    if not link then return false end
    local owner = tooltip and tooltip.GetOwner and tooltip:GetOwner()
    local oName = owner and owner.GetName and owner:GetName()
    if oName and oName:find("^Character.+Slot$") then
        return true
    end
    -- For non-unique dual-slot items (Rings, Trinkets, 1H Weapons), a 2nd copy in bags/loot
    -- can still be equipped in the other slot, so don't short-circuit as "Currently Equipped".
    if item and not item.isUnique then
        local loc = item.equipLoc
        if loc == "INVTYPE_FINGER" or loc == "INVTYPE_TRINKET" or loc == "INVTYPE_WEAPON" then
            return false
        end
    end
    local eval = GSF.StatExtractor.StripEnchantFromLink(link)
    for slot = 1, 18 do
        if slot ~= 4 then
            local eq = GetInventoryItemLink("player", slot)
            if eq and GSF.StatExtractor.StripEnchantFromLink(eq) == eval then
                return true
            end
        end
    end
    return false
end

local function AppendPartyUpgradeLines(tooltip, partyUps, expanded)
    if not partyUps or #partyUps == 0 then return end
    tooltip:AddLine(" ")
    tooltip:AddLine(GSF.ColorText(">> Party Upgrades <<", GSF.COLORS.YELLOW_HEX))
    for i = 1, math.min(4, #partyUps) do
        local p = partyUps[i]
        local cHex = GetClassHex(p.classFile)
        local pctStr = p.pct and (" (" .. GSF.FormatSigned(p.pct, 1) .. "%)") or ""
        local setWarn = p.breaksSet and GSF.ColorText(" [breaks set]", GSF.COLORS.YELLOW_HEX) or ""
        local altStr = ""
        if expanded and p.altLabel and p.altDelta then
            local altHex = (p.altDelta > 0.25 and GSF.COLORS.GREEN_HEX) or (p.altDelta < -0.25 and GSF.COLORS.RED_HEX) or GSF.COLORS.YELLOW_HEX
            altStr = GSF.ColorText(" | " .. p.altLabel .. ": ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(GSF.FormatSigned(p.altDelta, 1), altHex)
        end
        tooltip:AddDoubleLine(
            "  " .. GSF.ColorText(p.name, cHex) .. GSF.ColorText(" (" .. (p.specLabel or "") .. ")", GSF.COLORS.MUTED_HEX),
            GSF.ColorText(GSF.FormatSigned(p.delta, 1) .. " pts" .. pctStr, GSF.COLORS.GREEN_HEX) .. altStr .. setWarn
        )
    end
end

local function IsExpandModifierDown()
    local key = (GearSimForeverDB and GearSimForeverDB.tooltipExpandKey) or "ALT"
    if key == "SHIFT" then
        return IsShiftKeyDown and IsShiftKeyDown() or false
    elseif key == "CTRL" then
        return IsControlKeyDown and IsControlKeyDown() or false
    else
        return IsAltKeyDown and IsAltKeyDown() or false
    end
end

local function GetExpandKeyLabel()
    local key = (GearSimForeverDB and GearSimForeverDB.tooltipExpandKey) or "ALT"
    if key == "SHIFT" then return "Shift"
    elseif key == "CTRL" then return "Ctrl"
    else return "Alt" end
end

local OFFENSE_STATS = {
    AP = true, RAP = true, FERAL_AP = true, STR = true, AGI = true, SP = true, HEAL = true,
    CRIT = true, HIT = true, HASTE = true, SPELL_CRIT = true, SPELL_HIT = true,
    WEAPON_DPS = true, WEAPON_SPEED = true, RANGED_DPS = true, RANGED_SPEED = true,
    PROC_BONUS = true,
    FIRE_SP = true, FROST_SP = true, SHADOW_SP = true, ARCANE_SP = true, NATURE_SP = true, HOLY_SP = true,
}
local SURV_STATS = {
    STA = true, ARMOR = true, DEFENSE = true, DODGE = true, PARRY = true,
    BLOCK_CHANCE = true, BLOCK_VALUE = true,
    FIRE_RES = true, NATURE_RES = true, FROST_RES = true, SHADOW_RES = true, ARCANE_RES = true,
}
local SUSTAIN_STATS = {
    INT = true, SPI = true, MP5 = true,
}

-- Deterministic plain-English takeaway ("More damage, less survivability" / "Stronger across the board")
local function BuildTakeawayLine(cmp, specCfg)
    if not cmp or not cmp.statDiffs or #cmp.statDiffs == 0 then return nil, false end

    local stW = specCfg and specCfg.modes and specCfg.modes.ST
    local isHealer = stW and ((stW.HEAL or 0) > (stW.SP or 0) * 1.15) and ((stW.HEAL or 0) > 0.3)
    local offLabel = isHealer and "healing" or "damage"

    local offPts, survPts, sustPts = 0, 0, 0
    for _, diff in ipairs(cmp.statDiffs) do
        local p = diff.deltaPts or 0
        if OFFENSE_STATS[diff.stat] then
            offPts = offPts + p
        elseif SURV_STATS[diff.stat] then
            survPts = survPts + p
        elseif SUSTAIN_STATS[diff.stat] then
            sustPts = sustPts + p
        end
    end

    local THRESH = 0.4
    local gains, losses = {}, {}
    local function CheckBucket(pts, lbl)
        if pts >= THRESH then table.insert(gains, lbl)
        elseif pts <= -THRESH then table.insert(losses, lbl) end
    end
    CheckBucket(offPts, offLabel)
    CheckBucket(survPts, "survivability")
    CheckBucket(sustPts, "sustain")

    if #gains > 0 and #losses > 0 then
        local txt = "Trade-off: More " .. table.concat(gains, " & ") .. ", less " .. table.concat(losses, " & ")
        return GSF.ColorText(txt, GSF.COLORS.YELLOW_HEX), true
    elseif #gains >= 2 then
        return GSF.ColorText("Stronger across the board", GSF.COLORS.GREEN_HEX), false
    elseif #gains == 1 then
        return GSF.ColorText("More " .. gains[1], GSF.COLORS.GREEN_HEX), false
    elseif #losses >= 2 then
        return GSF.ColorText("Weaker across the board", GSF.COLORS.RED_HEX), false
    elseif #losses == 1 then
        return GSF.ColorText("Less " .. losses[1], GSF.COLORS.RED_HEX), false
    end
    return nil, false
end

local MODE_SHORT_LABELS = {
    ST       = "ST",
    AOE      = "AoE",
    LEVELING = "Leveling",
    PVP      = "PvP",
}
local ALL_MODES_ORDER = { "ST", "AOE", "LEVELING", "PVP" }

local function IsTooltipOwnerBound(tooltip)
    local owner = tooltip and tooltip.GetOwner and tooltip:GetOwner()
    if not owner then return false end
    local bag = owner.GetBagID and owner:GetBagID()
    local slot = owner.GetID and owner:GetID()
    if not bag and owner.GetParent then
        local p = owner:GetParent()
        if p and p.GetID and slot then
            local pName = p.GetName and p:GetName()
            if pName and pName:find("^ContainerFrame") then
                bag = p:GetID()
            end
        end
    end
    if bag and slot and C_Container and C_Container.GetContainerItemInfo then
        local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
        if ok and info and info.isBound == true then
            return true
        end
    end
    return false
end

local function AppendAltUpgradeLines(tooltip, altUps)
    if not altUps or #altUps == 0 then return end
    if IsTooltipOwnerBound(tooltip) then return end
    local parts = {}
    for i = 1, math.min(3, #altUps) do
        local a = altUps[i]
        local cHex = GetClassHex(a.classFile)
        local pStr = a.pct and (" (" .. GSF.FormatSigned(a.pct, 0) .. "%)") or ""
        local lvlStr = (a.reqLevel and a.level and a.reqLevel > a.level)
            and GSF.ColorText(" [Lvl " .. a.reqLevel .. "]", GSF.COLORS.MUTED_HEX)
            or ""
        table.insert(parts,
            GSF.ColorText(a.name, cHex)
            .. " " .. GSF.ColorText(GSF.FormatSigned(a.delta, 1) .. pStr, GSF.COLORS.GREEN_HEX)
            .. lvlStr
        )
    end
    tooltip:AddLine(
        "  " .. GSF.ColorText("Alt upgrade: ", GSF.COLORS.MUTED_HEX) .. table.concat(parts, GSF.ColorText(", ", GSF.COLORS.MUTED_HEX)),
        1, 1, 1, true
    )
end

local function GetOrComputeTooltipData(link, mode, specKey)
    local strip = (not GearSimForeverDB) or (GearSimForeverDB.stripEnchants ~= false)
    local showCrossModes = (not GearSimForeverDB) or (GearSimForeverDB.showBothModesInTooltip ~= false)
    local showAltUps = (GearSimForeverDB and GearSimForeverDB.showAltUpgradesInTooltip == true)
    local altMaxDiff = (GearSimForeverDB and GearSimForeverDB.altUpgradeMaxLevelDiff ~= nil) and tostring(GearSimForeverDB.altUpgradeMaxLevelDiff) or "8"
    local offSpec = (GSF.GetOffSpecTarget and GSF.GetOffSpecTarget()) or "OFF"
    local evalLink = strip and (GSF.StatExtractor.StripEnchantFromLink(link) or link) or link
    local key = evalLink .. "|" .. mode .. "|" .. specKey .. "|" .. (strip and "S" or "E") .. "|" .. (showCrossModes and "M" or "m") .. "|" .. (showAltUps and ("A" .. altMaxDiff) or "a") .. "|" .. offSpec
    local cached = tipCache[key]
    if cached then
        return cached
    end

    local cmp = GSF.Scorer.CompareItem(link, mode, specKey)
    local otherModes = nil
    if cmp and showCrossModes then
        otherModes = {}
        for _, mKey in ipairs(ALL_MODES_ORDER) do
            if mKey ~= mode then
                local mCmp = GSF.Scorer.CompareItem(link, mKey, specKey)
                if mCmp and mCmp.verdict == "UPGRADE" then
                    table.insert(otherModes, {
                        mode  = mKey,
                        label = MODE_SHORT_LABELS[mKey] or mKey,
                        delta = mCmp.delta,
                        pct   = mCmp.pct,
                    })
                end
            end
        end
    end
    local otherSpecs = cmp and GSF.Scorer.FindOtherSpecUpgrades(link, mode, specKey) or nil
    local offSpecPvP = nil
    if cmp and offSpec == "PVP" and mode ~= "PVP" and GSF.Scorer.CheckOffSpecUpgrade then
        offSpecPvP = GSF.Scorer.CheckOffSpecUpgrade(link, nil, nil, true)
    end
    local partyUps = (GSF.PartySync and GSF.PartySync.FindPartyUpgrades) and GSF.PartySync.FindPartyUpgrades(link) or nil
    local altUps = (showAltUps and GSF.Scorer.FindTooltipAltUpgrades) and GSF.Scorer.FindTooltipAltUpgrades(link) or nil

    cached = {
        cmp        = cmp,
        otherModes = otherModes,
        otherSpecs = otherSpecs,
        offSpecPvP = offSpecPvP,
        partyUps   = partyUps,
        altUps     = altUps,
    }
    tipCache[key] = cached
    return cached
end

local function AppendComparisonToTooltip(tooltip, link)
    if not GearSimForeverDB or not GearSimForeverDB.showTooltip then return end
    if not link or type(link) ~= "string" then return end
    if tooltipInjected[tooltip] then return end

    local mode = GSF.GetActiveMode()
    local isHCMode = GSF.IsHardcoreActive and GSF.IsHardcoreActive() or false
    local modeDisplay = (mode == "ST" and "Single Target")
                     or (mode == "AOE" and "AoE")
                     or (mode == "PVP" and (isHCMode and "Mak'gora / PvP" or "PvP / Twink"))
                     or "Leveling"
    local specKey = GSF.GetActiveSpec()
    local specCfg = GSF.GetSpecConfig(GSF.GetPlayerClass(), specKey)
    local specLabel = (specCfg and specCfg.label) or specKey

    local item = GSF.StatExtractor.Extract(link)
    if not item or not GSF.Scorer.EQUIP_LOC_TO_SLOTS[item.equipLoc] then
        -- Check if hovering an enchant consumable item (Scope, Armor Kit, Libram, etc.)
        if GSF.EnchantDB and GSF.EnchantDB.GetByItemID then
            local iid = GSF.StatExtractor.GetItemIDFromLink(link)
            local ench = iid and GSF.EnchantDB.GetByItemID(iid)
            if ench then
                local weights = GSF.GetWeights(GSF.GetPlayerClass(), specKey, mode)
                local slotHint = (ench.t == 14) and 18 or nil
                local sc = GSF.EnchantDB.ScoreEnchant(ench, weights, specCfg, mode, slotHint)
                if sc and sc > 0.1 then
                    tooltipInjected[tooltip] = true
                    tooltip:AddLine(" ")
                    tooltip:AddDoubleLine(
                        GSF.ColorText("GearSim Enchant", GSF.COLORS.ACCENT_HEX) .. GSF.ColorText(" (" .. specLabel .. " • " .. modeDisplay .. ")", GSF.COLORS.MUTED_HEX),
                        GSF.ColorText(string.format("+%.1f pts", sc), GSF.COLORS.GREEN_HEX)
                    )
                end
            end
        end
        return
    end

    tooltipInjected[tooltip] = true

    -- Check if hovering an already-equipped item
    if IsCurrentlyEquippedLink(tooltip, link, item) then
        tooltip:AddLine(" ")
        tooltip:AddLine(
            GSF.ColorText("GearSim Forever", GSF.COLORS.ACCENT_HEX)
            .. GSF.ColorText(" (" .. specLabel .. " • " .. modeDisplay .. ") ", GSF.COLORS.MUTED_HEX)
            .. GSF.ColorText("Currently Equipped", GSF.COLORS.WHITE_HEX)
        )
        local eqData = GetOrComputeTooltipData(link, mode, specKey)
        local isCompactPref = (GearSimForeverDB and GearSimForeverDB.compactTooltip ~= false)
        AppendPartyUpgradeLines(tooltip, eqData and eqData.partyUps, (not isCompactPref) or IsExpandModifierDown())
        return
    end

    local data = GetOrComputeTooltipData(link, mode, specKey)
    local cmp = data.cmp
    if not cmp then
        local isCompactPref = (GearSimForeverDB and GearSimForeverDB.compactTooltip ~= false)
        AppendPartyUpgradeLines(tooltip, data.partyUps, (not isCompactPref) or IsExpandModifierDown())
        AppendAltUpgradeLines(tooltip, data.altUps)
        return
    end

    tooltip:AddLine(" ")

    local isCompactPref = (GearSimForeverDB and GearSimForeverDB.compactTooltip ~= false)
    local expanded = (not isCompactPref) or IsExpandModifierDown()

    local vHex = VerdictColor(cmp.verdict)
    local pctStr = cmp.pct and (" (" .. GSF.FormatSigned(cmp.pct, 1) .. "%)") or ""
    local verdictWord = (cmp.verdict == "UPGRADE" and "Upgrade")
                     or (cmp.verdict == "DOWNGRADE" and "Downgrade")
                     or "Sidegrade"

    local isHC = (mode ~= "PVP") and GSF.IsHardcoreActive and GSF.IsHardcoreActive()
    local hcTag = isHC and GSF.ColorText(" [HC]", GSF.COLORS.RED_HEX) or ""
    local setBreakTag = cmp.breaksSet and GSF.ColorText(" [breaks set]", GSF.COLORS.YELLOW_HEX) or ""
    tooltip:AddDoubleLine(
        GSF.ColorText("GearSim", GSF.COLORS.ACCENT_HEX) .. GSF.ColorText(" (" .. specLabel .. " • " .. modeDisplay .. ")", GSF.COLORS.MUTED_HEX) .. hcTag,
        GSF.ColorText(verdictWord .. ": " .. GSF.FormatSigned(cmp.delta, 1) .. pctStr, vHex) .. setBreakTag
    )

    -- Plain-English takeaway (always shown in Compact mode; also shown on Trade-offs in Detailed mode)
    local takeawayLine, isTradeoff = BuildTakeawayLine(cmp, specCfg)
    if takeawayLine and ((not expanded) or isTradeoff) then
        tooltip:AddLine("  " .. takeawayLine, 1, 1, 1, true)
    end

    if expanded and cmp.summaryLabel then
        tooltip:AddLine(GSF.ColorText("  " .. cmp.summaryLabel, GSF.COLORS.MUTED_HEX), 1, 1, 1, true)
    end

    if item.itemID and GSF.IsWishlisted(item.itemID) then
        tooltip:AddLine("  " .. GSF.ColorText("* On your GearSim Wishlist", GSF.COLORS.YELLOW_HEX))
    end

    if expanded then
        local maxLines = (GearSimForeverDB and GearSimForeverDB.maxWhyLines) or 4
        local shown = 0
        for _, diff in ipairs(cmp.statDiffs) do
            if shown >= maxLines then break end
            if math.abs(diff.deltaPts) >= 0.1 or math.abs(diff.deltaVal) >= 0.1 then
                local valHex = (diff.deltaPts > 0.05 and GSF.COLORS.GREEN_HEX)
                            or (diff.deltaPts < -0.05 and GSF.COLORS.RED_HEX)
                            or GSF.COLORS.MUTED_HEX
                local ptsStr = (math.abs(diff.deltaPts) >= 0.05)
                    and GSF.ColorText("(" .. GSF.FormatSigned(diff.deltaPts, 1) .. " pts)", valHex)
                    or GSF.ColorText("(0 pts)", GSF.COLORS.MUTED_HEX)

                tooltip:AddDoubleLine(
                    "  " .. GSF.ColorText(GSF.FormatStatDelta(diff), valHex),
                    ptsStr
                )
                shown = shown + 1
            end
        end
    end

    for _, alert in ipairs(cmp.capAlerts or {}) do
        tooltip:AddLine("  " .. GSF.ColorText("! " .. alert, GSF.COLORS.YELLOW_HEX), 1, 1, 1, true)
    end

    -- Hardcore Glass-Cannon Alert: warn when an upgrade/sidegrade drops HP or Armor noticeably
    if isHC and cmp.statDiffs then
        local dSta, dArmor = 0, 0
        for _, diff in ipairs(cmp.statDiffs) do
            if diff.stat == "STA" then dSta = dSta + (diff.deltaVal or 0)
            elseif diff.stat == "ARMOR" then dArmor = dArmor + (diff.deltaVal or 0) end
        end
        local dHP = math.floor(dSta * 10 + 0.5)
        local maxHP = (UnitHealthMax and GSF.SafeNumber and GSF.SafeNumber(UnitHealthMax("player"))) or 0
        local hpDropWarn = (dHP <= -30) or (maxHP > 0 and dHP < 0 and (-dHP / maxHP) >= 0.03)
        local armorDropWarn = (dArmor <= -75)
        if hpDropWarn or armorDropWarn then
            local riskParts = {}
            if dHP < 0 then table.insert(riskParts, string.format("%d HP", dHP)) end
            if dArmor <= -40 then table.insert(riskParts, string.format("%d Armor", math.floor(dArmor + 0.5))) end
            if #riskParts > 0 then
                tooltip:AddLine("  " .. GSF.ColorText("! [HC Risk] Loses " .. table.concat(riskParts, ", "), GSF.COLORS.RED_HEX), 1, 1, 1, true)
            end
        end
    end

    if data.otherModes and #data.otherModes > 0 then
        local mParts = {}
        for _, om in ipairs(data.otherModes) do
            local pStr = om.pct and (" (" .. GSF.FormatSigned(om.pct, 1) .. "%)") or ""
            table.insert(mParts, om.label .. " " .. GSF.FormatSigned(om.delta, 1) .. pStr)
        end
        tooltip:AddLine(
            "  " .. GSF.ColorText("Other modes: ", GSF.COLORS.MUTED_HEX)
            .. GSF.ColorText(table.concat(mParts, ", "), GSF.COLORS.GREEN_HEX),
            1, 1, 1, true
        )
    end

    if data.otherSpecs and #data.otherSpecs > 0 then
        local tracked = (GSF.GetOffSpecTarget and GSF.GetOffSpecTarget()) or "OFF"
        local parts = {}
        for _, os in ipairs(data.otherSpecs) do
            local pStr = os.pct and (" (" .. GSF.FormatSigned(os.pct, 1) .. "%)") or ""
            local star = (tracked == os.specKey or tracked == "ANY") and "*" or ""
            table.insert(parts, star .. os.label .. " " .. GSF.FormatSigned(os.delta, 1) .. pStr)
        end
        tooltip:AddLine(
            "  " .. GSF.ColorText("Other spec upgrade: ", GSF.COLORS.MUTED_HEX)
            .. GSF.ColorText(table.concat(parts, ", "), GSF.COLORS.GREEN_HEX),
            1, 1, 1, true
        )
    end

    if data.offSpecPvP then
        local os = data.offSpecPvP
        local pStr = os.pct and (" (" .. GSF.FormatSigned(os.pct, 1) .. "%)") or ""
        tooltip:AddLine(
            "  " .. GSF.ColorText("Off-Spec (PvP) upgrade: ", GSF.COLORS.MUTED_HEX)
            .. GSF.ColorText(GSF.FormatSigned(os.delta, 1) .. pStr, "b88cff"),
            1, 1, 1, true
        )
    end

    AppendPartyUpgradeLines(tooltip, data.partyUps, expanded)
    AppendAltUpgradeLines(tooltip, data.altUps)

    if expanded and cmp.specialNotes and #cmp.specialNotes > 0 then
        for i = 1, math.min(2, #cmp.specialNotes) do
            tooltip:AddLine(
                "  " .. GSF.ColorText("* " .. cmp.specialNotes[i], GSF.COLORS.ACCENT_HEX),
                1, 1, 1, true
            )
        end
    end

    if not expanded then
        tooltip:AddLine(
            "  " .. GSF.ColorText("Hold [" .. GetExpandKeyLabel() .. "] for stat breakdown", GSF.COLORS.MUTED_HEX)
        )
    end
end

local function ClearTooltipFlag(tooltip)
    tooltipInjected[tooltip] = nil
end

function Tip.Init()
    -- Reset weak-table injection flag cleanly whenever a tooltip clears
    if GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipCleared", ClearTooltipFlag)
    end
    if ItemRefTooltip and ItemRefTooltip.HookScript then
        ItemRefTooltip:HookScript("OnTooltipCleared", ClearTooltipFlag)
    end

    -- Primary: 12.0 / WoW Forever TooltipDataProcessor API
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
            local link = nil
            if tooltip.GetItem then
                local _, tipLink = tooltip:GetItem()
                link = tipLink
            end
            if not link and data then
                link = data.hyperlink or (data.id and select(2, GSF.API.GetItemInfo(data.id)))
            end
            if link then
                AppendComparisonToTooltip(tooltip, link)
            end
        end)
    elseif GameTooltip and GameTooltip.HookScript then
        local function HookTip(tipFrame)
            if tipFrame and tipFrame.HookScript then
                tipFrame:HookScript("OnTooltipSetItem", function(tooltip)
                    if tooltip.GetItem then
                        local _, link = tooltip:GetItem()
                        if link then AppendComparisonToTooltip(tooltip, link) end
                    end
                end)
            end
        end
        HookTip(GameTooltip)
        HookTip(ItemRefTooltip)
    end

    -- Safe ItemRefTooltip:SetHyperlink fallback for chat links (weak-table prevents duplicates!)
    if ItemRefTooltip and hooksecurefunc then
        hooksecurefunc(ItemRefTooltip, "SetHyperlink", function(self, link)
            if link and type(link) == "string" and link:find("item:") and not tooltipInjected[self] then
                AppendComparisonToTooltip(self, link)
                self:Show()
            end
        end)
    end

    -- Live-refresh hovered tooltip when pressing/releasing the expand modifier key (Alt / Shift / Ctrl)
    local modFrame = CreateFrame("Frame")
    modFrame:RegisterEvent("MODIFIER_STATE_CHANGED")
    modFrame:SetScript("OnEvent", function(_, _, modKey)
        if not GearSimForeverDB or GearSimForeverDB.showTooltip == false or GearSimForeverDB.compactTooltip == false then return end
        local cfgKey = GearSimForeverDB.tooltipExpandKey or "ALT"
        if not modKey or not modKey:find(cfgKey, 1, true) then return end
        if InCombatLockdown() then return end
        if not (GameTooltip and GameTooltip:IsShown() and tooltipInjected[GameTooltip]) then return end
        local owner = GameTooltip:GetOwner()
        if owner and owner.GetScript and owner.IsMouseOver and owner:IsMouseOver() then
            local onEnter = owner:GetScript("OnEnter")
            if onEnter then
                pcall(onEnter, owner)
            end
        end
    end)
end

GSF.RegisterCallback("ADDON_READY", function() Tip.Init() end)
GSF.RegisterCallback("GEAR_CHANGED", ClearTipCache)
GSF.RegisterCallback("PROFILE_CHANGED", ClearTipCache)
GSF.RegisterCallback("PARTY_CACHE_UPDATED", ClearTipCache)
GSF.RegisterCallback("SETTINGS_CHANGED", ClearTipCache)
GSF.RegisterCallback("VAULT_UPDATED", ClearTipCache)

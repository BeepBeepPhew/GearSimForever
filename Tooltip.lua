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

local function AppendPartyUpgradeLines(tooltip, partyUps)
    if not partyUps or #partyUps == 0 then return end
    tooltip:AddLine(" ")
    tooltip:AddLine(GSF.ColorText(">> Party Upgrades <<", GSF.COLORS.YELLOW_HEX))
    for i = 1, math.min(4, #partyUps) do
        local p = partyUps[i]
        local cHex = GetClassHex(p.classFile)
        local pctStr = p.pct and (" (" .. GSF.FormatSigned(p.pct, 1) .. "%)") or ""
        local setWarn = p.breaksSet and GSF.ColorText(" [breaks set]", GSF.COLORS.YELLOW_HEX) or ""
        tooltip:AddDoubleLine(
            "  " .. GSF.ColorText(p.name, cHex) .. GSF.ColorText(" (" .. (p.specLabel or "") .. ")", GSF.COLORS.MUTED_HEX),
            GSF.ColorText(GSF.FormatSigned(p.delta, 1) .. " pts" .. pctStr, GSF.COLORS.GREEN_HEX) .. setWarn
        )
    end
end

local function GetOrComputeTooltipData(link, mode, specKey)
    local strip = (not GearSimForeverDB) or (GearSimForeverDB.stripEnchants ~= false)
    local offSpec = (GSF.GetOffSpecTarget and GSF.GetOffSpecTarget()) or "OFF"
    local evalLink = strip and (GSF.StatExtractor.StripEnchantFromLink(link) or link) or link
    local key = evalLink .. "|" .. mode .. "|" .. specKey .. "|" .. (strip and "S" or "E") .. "|" .. offSpec
    local cached = tipCache[key]
    if cached then
        return cached
    end

    local cmp = GSF.Scorer.CompareItem(link, mode, specKey)
    local altCmp = nil
    local altMode = nil
    if cmp and GearSimForeverDB.showBothModesInTooltip and (mode == "ST" or mode == "AOE") then
        altMode = (mode == "ST") and "AOE" or "ST"
        altCmp = GSF.Scorer.CompareItem(link, altMode, specKey)
    end
    local otherSpecs = cmp and GSF.Scorer.FindOtherSpecUpgrades(link, mode, specKey) or nil
    local offSpecPvP = nil
    if cmp and offSpec == "PVP" and mode ~= "PVP" and GSF.Scorer.CheckOffSpecUpgrade then
        offSpecPvP = GSF.Scorer.CheckOffSpecUpgrade(link, nil, nil, true)
    end
    local partyUps = (GSF.PartySync and GSF.PartySync.FindPartyUpgrades) and GSF.PartySync.FindPartyUpgrades(link) or nil

    cached = {
        cmp        = cmp,
        altMode    = altMode,
        altCmp     = altCmp,
        otherSpecs = otherSpecs,
        offSpecPvP = offSpecPvP,
        partyUps   = partyUps,
    }
    tipCache[key] = cached
    return cached
end

local function AppendComparisonToTooltip(tooltip, link)
    if not GearSimForeverDB or not GearSimForeverDB.showTooltip then return end
    if not link or type(link) ~= "string" then return end
    if tooltipInjected[tooltip] then return end

    local mode = GSF.GetActiveMode()
    local modeDisplay = (mode == "ST" and "Single Target")
                     or (mode == "AOE" and "AoE")
                     or (mode == "PVP" and "PvP / Twink")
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
        AppendPartyUpgradeLines(tooltip, eqData and eqData.partyUps)
        return
    end

    local data = GetOrComputeTooltipData(link, mode, specKey)
    local cmp = data.cmp
    if not cmp then
        AppendPartyUpgradeLines(tooltip, data.partyUps)
        return
    end

    local altText = ""
    if data.altCmp and data.altMode then
        local altLabel = (data.altMode == "ST") and "Single Target" or "AoE"
        local altHex = VerdictColor(data.altCmp.verdict)
        altText = GSF.ColorText("  |  " .. altLabel .. ": ", GSF.COLORS.MUTED_HEX)
               .. GSF.ColorText(GSF.FormatSigned(data.altCmp.delta, 1), altHex)
    end

    tooltip:AddLine(" ")

    local vHex = VerdictColor(cmp.verdict)
    local pctStr = cmp.pct and (" (" .. GSF.FormatSigned(cmp.pct, 1) .. "%)") or ""
    local verdictWord = (cmp.verdict == "UPGRADE" and "Upgrade")
                     or (cmp.verdict == "DOWNGRADE" and "Downgrade")
                     or "Sidegrade"

    local setBreakTag = cmp.breaksSet and GSF.ColorText(" [breaks set]", GSF.COLORS.YELLOW_HEX) or ""
    tooltip:AddDoubleLine(
        GSF.ColorText("GearSim", GSF.COLORS.ACCENT_HEX) .. GSF.ColorText(" (" .. specLabel .. " • " .. modeDisplay .. ")", GSF.COLORS.MUTED_HEX),
        GSF.ColorText(verdictWord .. ": " .. GSF.FormatSigned(cmp.delta, 1) .. pctStr, vHex) .. setBreakTag .. altText
    )

    if cmp.summaryLabel then
        tooltip:AddLine(GSF.ColorText("  " .. cmp.summaryLabel, GSF.COLORS.MUTED_HEX), 1, 1, 1, true)
    end

    if item.itemID and GSF.IsWishlisted(item.itemID) then
        tooltip:AddLine("  " .. GSF.ColorText("* On your GearSim Wishlist", GSF.COLORS.YELLOW_HEX))
    end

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

    for _, alert in ipairs(cmp.capAlerts or {}) do
        tooltip:AddLine("  " .. GSF.ColorText("! " .. alert, GSF.COLORS.YELLOW_HEX), 1, 1, 1, true)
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

    AppendPartyUpgradeLines(tooltip, data.partyUps)

    if cmp.specialNotes and #cmp.specialNotes > 0 then
        for i = 1, math.min(2, #cmp.specialNotes) do
            tooltip:AddLine(
                "  " .. GSF.ColorText("* " .. cmp.specialNotes[i], GSF.COLORS.ACCENT_HEX),
                1, 1, 1, true
            )
        end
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
end

GSF.RegisterCallback("ADDON_READY", function() Tip.Init() end)
GSF.RegisterCallback("GEAR_CHANGED", ClearTipCache)
GSF.RegisterCallback("PROFILE_CHANGED", ClearTipCache)
GSF.RegisterCallback("PARTY_CACHE_UPDATED", ClearTipCache)
GSF.RegisterCallback("SETTINGS_CHANGED", ClearTipCache)

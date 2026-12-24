-- GearSimForever: Tab 1 (Paperdoll, Live Stat Strip, "What Changes & Why", Better in Bags)
local _, GSF = ...

GSF.UI = GSF.UI or {}
local UI = GSF.UI

local selectedItem = nil
local selectedIsBag = false
local selectedSource = nil -- "BAG", "BANK", or "ALT"
local selectedOwnerInfo = nil -- { ownerName, ownerClass, locLabel }
local selectedOffSpecInfo = nil -- { label, specKey, mode }
local selectedBag, selectedBagSlot = nil, nil
local selectedSlotID = nil
local activeUpgradeSource = "BAGS" -- "BAGS", "BANK", or "ALTS"
local OFFSPEC_HEX = "B88CFF"

local LEFT_SLOTS = {
    { id = 1,  name = "Head" },
    { id = 2,  name = "Neck" },
    { id = 3,  name = "Shoulder" },
    { id = 15, name = "Back" },
    { id = 5,  name = "Chest" },
    { id = 9,  name = "Wrist" },
}

local RIGHT_SLOTS = {
    { id = 10, name = "Hands" },
    { id = 6,  name = "Waist" },
    { id = 7,  name = "Legs" },
    { id = 8,  name = "Feet" },
    { id = 11, name = "Finger 1" },
    { id = 12, name = "Finger 2" },
    { id = 13, name = "Trinket 1" },
    { id = 14, name = "Trinket 2" },
}

local BOTTOM_SLOTS = {
    { id = 16, name = "Main Hand" },
    { id = 17, name = "Off Hand" },
    { id = 18, name = "Ranged" },
}

-- Safe 1-click equip: uses PickupContainerItem + EquipCursorItem(slot) / AutoEquipCursorItem (NEVER sells at a vendor!)
local function EquipBagSlotSafe(bag, slot, targetSlotID, pairBag, pairSlot, pairTargetSlotID)
    if InCombatLockdown and InCombatLockdown() then
        GSF.Print("Cannot swap gear while in combat.")
        return
    end
    if CursorHasItem and CursorHasItem() then
        GSF.Print("Clear your cursor before equipping an item.")
        return
    end

    local function EquipOne(b, s, destSlot)
        if not b or not s then return end
        local pickup = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
        if pickup then
            pickup(b, s)
            if CursorHasItem and CursorHasItem() then
                if destSlot and EquipCursorItem then
                    EquipCursorItem(destSlot)
                elseif AutoEquipCursorItem then
                    AutoEquipCursorItem()
                end
            end
        end
    end

    EquipOne(bag, slot, targetSlotID)
    if pairBag and pairSlot then
        if C_Timer and C_Timer.After then
            C_Timer.After(0.2, function()
                if not (InCombatLockdown and InCombatLockdown()) and not (CursorHasItem and CursorHasItem()) then
                    EquipOne(pairBag, pairSlot, pairTargetSlotID)
                end
            end)
        else
            EquipOne(pairBag, pairSlot, pairTargetSlotID)
        end
    end
end

-- Build compact spec-relevant live stat & cap summary strip (12.0 secret-value safe; supports alt snapshots!)
local function BuildLiveStatStrip(specKey, mode, snap)
    local classFile = (snap and snap.class) or GSF.GetPlayerClass()
    local specCfg = GSF.GetSpecConfig(classFile, specKey)
    local st = snap and snap.statStrip
    local hit = st and (st.hit or 0) or (GSF.Scorer.GetPlayerHitPercent(specCfg) or 0)
    local hitCap = GSF.Scorer.GetEffectiveHitCap(specCfg, mode)
    local parts = {}

    local function SafeStat(idx)
        if st then
            if idx == 2 then return st.agi or 0
            elseif idx == 3 then return st.sta or 0
            elseif idx == 4 then return st.int or 0
            elseif idx == 5 then return st.spi or 0 end
            return 0
        end
        if not UnitStat then return 0 end
        local ok, _, eff = pcall(UnitStat, "player", idx)
        local n = ok and GSF.SafeNumber(eff) or nil
        return n and math.floor(n) or 0
    end

    local function SafeSpellBonus()
        if st then return st.sp or 0 end
        local maxDmg = 0
        if GetSpellBonusDamage then
            for school = 2, 7 do
                local ok, val = pcall(GetSpellBonusDamage, school)
                local n = ok and GSF.SafeNumber(val) or nil
                if n and n > maxDmg then maxDmg = n end
            end
        end
        return math.floor(maxDmg)
    end

    local function SafeHealBonus()
        if st then return st.heal or 0 end
        if not GetSpellBonusHealing then return 0 end
        local ok, val = pcall(GetSpellBonusHealing)
        local n = ok and GSF.SafeNumber(val) or nil
        return n and math.floor(n) or 0
    end

    local function SafeCrit(isSpell)
        if st then return isSpell and (st.scrit or 0) or (st.crit or 0) end
        if isSpell and GetSpellCritChance then
            local ok, val = pcall(GetSpellCritChance, 2)
            local n = ok and GSF.SafeNumber(val) or nil
            if n then return n end
        end
        if GetCritChance then
            local ok, val = pcall(GetCritChance)
            local n = ok and GSF.SafeNumber(val) or nil
            if n then return n end
        end
        return 0
    end

    local isHealer = (specKey == "HOLY" or specKey == "DISCIPLINE" or specKey == "RESTORATION")
    local role = (specCfg and specCfg.weaponRole) or "CASTER"
    local tipLines = {}

    if isHealer then
        table.insert(parts, GSF.ColorText("Healing: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(SafeHealBonus(), GSF.COLORS.GREEN_HEX))
        table.insert(parts, GSF.ColorText("Spell: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(SafeSpellBonus(), GSF.COLORS.WHITE_HEX))
        table.insert(parts, GSF.ColorText("Int: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(SafeStat(4), GSF.COLORS.WHITE_HEX))
        table.insert(parts, GSF.ColorText("Spirit: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(SafeStat(5), GSF.COLORS.WHITE_HEX))
        table.insert(parts, GSF.ColorText("Crit: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(string.format("%.1f%%", SafeCrit(true)), GSF.COLORS.WHITE_HEX))
        table.insert(tipLines, "Healing / Spell: Live bonus healing and spell damage.")
        table.insert(tipLines, "Int / Spirit: Mana pool, spell crit, and mana regeneration.")
    elseif role == "CASTER" then
        table.insert(parts, GSF.ColorText("Spell Power: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(SafeSpellBonus(), GSF.COLORS.ACCENT_HEX))
        table.insert(parts, GSF.ColorText("Crit: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(string.format("%.1f%%", SafeCrit(true)), GSF.COLORS.WHITE_HEX))
        if hitCap > 0 then
            local hHex = (hit >= hitCap) and GSF.COLORS.GREEN_HEX or GSF.COLORS.YELLOW_HEX
            table.insert(parts, GSF.ColorText("Hit: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(string.format("%.1f%%/%d%%", hit, hitCap), hHex))
        end
        table.insert(parts, GSF.ColorText("Intellect: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(SafeStat(4), GSF.COLORS.WHITE_HEX))
        table.insert(tipLines, "Spell Power: Highest live bonus spell damage across schools.")
        if hitCap > 0 then
            table.insert(tipLines, string.format("Hit Cap (%s): %d%% target for current mode.", mode, hitCap))
        end
    elseif role == "TANK_1H_SHIELD" or role == "FERAL_BEAR" then
        local armor = st and (st.armor or 0) or 0
        if not st and UnitArmor then
            local ok, _, eff = pcall(UnitArmor, "player")
            local n = ok and GSF.SafeNumber(eff) or nil
            if n then armor = math.floor(n) end
        end
        table.insert(parts, GSF.ColorText("Armor: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(armor, GSF.COLORS.WHITE_HEX))
        table.insert(parts, GSF.ColorText("Stamina: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(SafeStat(3), GSF.COLORS.GREEN_HEX))
        if hitCap > 0 then
            local hHex = (hit >= hitCap) and GSF.COLORS.GREEN_HEX or GSF.COLORS.YELLOW_HEX
            table.insert(parts, GSF.ColorText("Hit: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(string.format("%.1f%%/%d%%", hit, hitCap), hHex))
        end
        table.insert(tipLines, "Armor / Stamina: Physical mitigation and effective health pool.")
        if hitCap > 0 then
            table.insert(tipLines, string.format("Hit Cap (%s): %d%% target for reliable threat.", mode, hitCap))
        end
    else
        local ap = 0
        local isRanged = (role == "RANGED_STATSTICK")
        if st then
            ap = isRanged and (st.rap or 0) or (st.ap or 0)
        elseif isRanged and UnitRangedAttackPower then
            local ok, base, pos, neg = pcall(UnitRangedAttackPower, "player")
            local bn = ok and GSF.SafeNumber(base) or nil
            if bn then ap = math.floor(bn + GSF.SafeNumber(pos, 0) + GSF.SafeNumber(neg, 0)) end
        elseif UnitAttackPower then
            local ok, base, pos, neg = pcall(UnitAttackPower, "player")
            local bn = ok and GSF.SafeNumber(base) or nil
            if bn then ap = math.floor(bn + GSF.SafeNumber(pos, 0) + GSF.SafeNumber(neg, 0)) end
        end
        local apLabel = isRanged and "Ranged AP: " or "Melee AP: "
        table.insert(parts, GSF.ColorText(apLabel, GSF.COLORS.MUTED_HEX) .. GSF.ColorText(ap, GSF.COLORS.ACCENT_HEX))
        table.insert(parts, GSF.ColorText("Crit: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(string.format("%.1f%%", SafeCrit(false)), GSF.COLORS.WHITE_HEX))
        if hitCap > 0 then
            local hHex = (hit >= hitCap) and GSF.COLORS.GREEN_HEX or GSF.COLORS.YELLOW_HEX
            table.insert(parts, GSF.ColorText("Hit: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(string.format("%.1f%%/%d%%", hit, hitCap), hHex))
        end
        table.insert(parts, GSF.ColorText("Agility: ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText(SafeStat(2), GSF.COLORS.WHITE_HEX))

        if isRanged then
            table.insert(tipLines, "Ranged AP: Ranged Attack Power (Hunters get 2 RAP per Agility + Aspect of the Hawk).")
        else
            table.insert(tipLines, "Melee AP: Live Melee Attack Power from Strength, Agility (class-dependent), and gear.")
        end
        if hitCap > 0 then
            table.insert(tipLines, string.format("Hit Cap (%s): %d%% target for current mode.", mode, hitCap))
        end
    end

    return table.concat(parts, GSF.ColorText("  •  ", GSF.COLORS.MUTED_HEX)), tipLines
end

-- Populate the right-hand "What Changes & Why" card
function UI.ShowWhyInspection(item, cmp, isBag, bag, bagSlot, slotID, source, ownerInfo, offSpecInfo)
    selectedItem = item
    selectedIsBag = (isBag == true) or (cmp ~= nil)
    selectedSource = source or (selectedIsBag and "BAG" or nil)
    selectedOwnerInfo = ownerInfo
    selectedOffSpecInfo = offSpecInfo
    selectedBag = bag
    selectedBagSlot = bagSlot
    selectedSlotID = slotID

    local f = UI.mainFrame
    if not f or not f.whyPanel then return end
    local panel = f.whyPanel

    if not item then
        panel.title:SetText(GSF.ColorText("What Changes & Why", GSF.COLORS.WHITE_HEX))
        panel.body:SetText(GSF.ColorText("Click any equipped slot or bag upgrade below to see exact stat changes, cap alerts, 1H+OH vs 2H pairing, and why it wins or loses.", GSF.COLORS.MUTED_HEX))
        panel.equipBtn:Hide()
        if panel.enchBtns then
            for _, eb in ipairs(panel.enchBtns) do eb:Hide() end
        end
        panel.scrollChild:SetHeight(120)
        panel.scroll:SetVerticalScroll(0)
        return
    end

    local lines = {}
    panel.title:SetText(item.link or item.name)

    local enchLinkRows = {}
    if cmp then
        local pctStr = cmp.pct and (" (" .. GSF.FormatSigned(cmp.pct, 1) .. "%)") or ""
        if selectedOffSpecInfo then
            local osTitle = "OFF-SPEC UPGRADE (" .. (selectedOffSpecInfo.label or "Off-Spec") .. "): "
            table.insert(lines, GSF.ColorText(osTitle .. GSF.FormatSigned(cmp.delta, 1) .. " pts" .. pctStr, OFFSPEC_HEX))
        else
            local vHex = (cmp.verdict == "UPGRADE" and GSF.COLORS.GREEN_HEX)
                      or (cmp.verdict == "DOWNGRADE" and GSF.COLORS.RED_HEX)
                      or GSF.COLORS.YELLOW_HEX
            table.insert(lines, GSF.ColorText(cmp.verdict .. ": " .. GSF.FormatSigned(cmp.delta, 1) .. " pts" .. pctStr, vHex))
        end

        if cmp.summaryLabel then
            table.insert(lines, GSF.ColorText(cmp.summaryLabel, GSF.COLORS.MUTED_HEX))
        end
        if selectedSource == "BANK" then
            local snap, isAlt = nil, false
            if GSF.Vault and GSF.Vault.GetViewedChar then snap, isAlt = GSF.Vault.GetViewedChar() end
            local bankHint
            if isAlt and snap then
                bankHint = "Location: " .. (snap.name or "Alt") .. "'s Bank"
            else
                bankHint = (GSF.Vault and GSF.Vault.IsBankOpen and GSF.Vault.IsBankOpen())
                    and "Location: Your Bank (open now)"
                    or "Location: Your Bank (visit a banker to withdraw)"
            end
            table.insert(lines, GSF.ColorText(bankHint, GSF.COLORS.ACCENT_HEX))
        elseif selectedSource == "ALT" and selectedOwnerInfo then
            local locStr = string.format(
                "Location: %s (%s) — Unbound BoE",
                selectedOwnerInfo.ownerName or "Alt",
                selectedOwnerInfo.locLabel or "Bank"
            )
            table.insert(lines, GSF.ColorText(locStr, GSF.COLORS.ACCENT_HEX))
        end

        table.insert(lines, " ")
        table.insert(lines, GSF.ColorText("Why:", GSF.COLORS.ACCENT_HEX))
        if #cmp.statDiffs == 0 then
            table.insert(lines, GSF.ColorText("  No stat difference.", GSF.COLORS.MUTED_HEX))
        else
            local shown = 0
            for _, d in ipairs(cmp.statDiffs) do
                if shown >= 6 then break end
                if math.abs(d.deltaPts) >= 0.05 or math.abs(d.deltaVal) >= 0.1 then
                    table.insert(lines, "  " .. UI.FormatStatChangeLine(d))
                    shown = shown + 1
                end
            end
        end

        for _, alert in ipairs(cmp.capAlerts or {}) do
            table.insert(lines, GSF.ColorText("! " .. alert, GSF.COLORS.YELLOW_HEX))
        end
        for i = 1, math.min(2, #(cmp.specialNotes or {})) do
            table.insert(lines, GSF.ColorText("* " .. cmp.specialNotes[i], GSF.COLORS.ACCENT_HEX))
        end
    else
        -- Inspecting an equipped slot: derive exact slotRole from selectedSlotID (fixes MH/OH scoring!)
        local snap, isAlt = nil, false
        if GSF.Vault and GSF.Vault.GetViewedChar then snap, isAlt = GSF.Vault.GetViewedChar() end
        local classFile = (isAlt and snap and snap.class) or GSF.GetPlayerClass()
        local mode = (isAlt and snap and snap.mode) or GSF.GetActiveMode()
        local specKey = (isAlt and snap and snap.spec) or GSF.GetActiveSpec()
        local specCfg = GSF.GetSpecConfig(classFile, specKey)
        local weights = (isAlt and snap)
            and GSF.GetWeights(classFile, specKey, mode, snap.customWeights, true)
            or GSF.GetWeights(classFile, specKey, mode)
        local role = "NORMAL"
        if selectedSlotID == 16 then
            role = (item.equipLoc == "INVTYPE_2HWEAPON") and "TWOHAND" or "MH"
        elseif selectedSlotID == 17 then
            role = "OH"
        end
        local total, pts = GSF.Scorer.ScoreItem(item, weights, specCfg, role, specKey, classFile)

        table.insert(lines, GSF.ColorText("Currently Equipped  •  Value: " .. string.format("%.1f pts", total), GSF.COLORS.WHITE_HEX))
        table.insert(lines, " ")
        table.insert(lines, GSF.ColorText("Stat Breakdown (" .. mode .. "):", GSF.COLORS.ACCENT_HEX))

        local sorted = {}
        for stat, p in pairs(pts) do
            table.insert(sorted, { stat = stat, val = item.stats[stat] or 0, pts = p })
        end
        table.sort(sorted, function(a, b) return math.abs(a.pts) > math.abs(b.pts) end)

        if #sorted == 0 then
            table.insert(lines, GSF.ColorText("  No weighted stats for active profile.", GSF.COLORS.MUTED_HEX))
        else
            for i = 1, math.min(6, #sorted) do
                local s = sorted[i]
                local lbl = GSF.STAT_LABELS[s.stat] or s.stat
                table.insert(lines, string.format("  %s: %.1f  %s", lbl, s.val, GSF.ColorText(string.format("(+%.1f pts)", s.pts), GSF.COLORS.ACCENT_HEX)))
            end
        end

        for _, eff in ipairs(item.specialEffects or {}) do
            table.insert(lines, GSF.ColorText("* " .. eff, GSF.COLORS.YELLOW_HEX))
        end

        if selectedSlotID then
            local slotBags = (isAlt and snap and GSF.Scorer.FindSnapshotItemsForSlot)
                and GSF.Scorer.FindSnapshotItemsForSlot(snap, "bags", selectedSlotID, mode, specKey)
                or (GSF.Scorer.FindBagItemsForSlot and GSF.Scorer.FindBagItemsForSlot(selectedSlotID, mode, specKey))
            if slotBags and #slotBags > 0 then
                table.insert(lines, " ")
                table.insert(lines, GSF.ColorText(isAlt and "Also in bags for this slot:" or "Also in your bags for this slot:", GSF.COLORS.ACCENT_HEX))
                for i = 1, math.min(4, #slotBags) do
                    local sb = slotBags[i]
                    local d = sb.comparison.delta or 0
                    local dHex = (d > 0.25 and GSF.COLORS.GREEN_HEX) or (d < -0.25 and GSF.COLORS.RED_HEX) or GSF.COLORS.YELLOW_HEX
                    table.insert(lines, "  " .. (sb.item.name or "Item") .. " " .. GSF.ColorText("(" .. GSF.FormatSigned(d, 1) .. " pts)", dHex))
                end
            end

            local slotBank = (isAlt and snap and GSF.Scorer.FindSnapshotItemsForSlot)
                and GSF.Scorer.FindSnapshotItemsForSlot(snap, "bank", selectedSlotID, mode, specKey)
                or (GSF.Scorer.FindBankItemsForSlot and GSF.Scorer.FindBankItemsForSlot(selectedSlotID, mode, specKey))
            if slotBank and #slotBank > 0 then
                table.insert(lines, " ")
                table.insert(lines, GSF.ColorText(isAlt and "Also in bank for this slot:" or "Also in your bank for this slot:", GSF.COLORS.ACCENT_HEX))
                for i = 1, math.min(4, #slotBank) do
                    local sb = slotBank[i]
                    local d = sb.comparison.delta or 0
                    local dHex = (d > 0.25 and GSF.COLORS.GREEN_HEX) or (d < -0.25 and GSF.COLORS.RED_HEX) or GSF.COLORS.YELLOW_HEX
                    table.insert(lines, "  " .. (sb.item.name or "Item") .. " " .. GSF.ColorText("(" .. GSF.FormatSigned(d, 1) .. " pts)", dHex))
                end
            end
        end

        -- Recommended Enchant section for this equipped slot (always last in body so Best/Budget buttons sit directly underneath!)
        -- Always read the live unstripped inventory link so Base Stats Only never hides your applied enchant!
        if (not isAlt) and selectedSlotID and GSF.EnchantDB and GSF.EnchantDB.GetRecommendationsForSlot then
            local liveSlotLink = GetInventoryItemLink("player", selectedSlotID) or item.link
            local eRec = GSF.EnchantDB.GetRecommendationsForSlot(selectedSlotID, item.equipLoc, mode, specKey, liveSlotLink)
            if eRec and eRec.best then
                table.insert(lines, " ")
                table.insert(lines, GSF.ColorText("Enchant:", GSF.COLORS.ACCENT_HEX))
                if eRec.currentRec then
                    local curSt = GSF.EnchantDB.FormatStats and GSF.EnchantDB.FormatStats(eRec.currentRec) or ""
                    local stPart = (curSt ~= "") and (" • " .. curSt) or ""
                    table.insert(lines, "  Current: " .. GSF.ColorText(eRec.currentRec.n, GSF.COLORS.WHITE_HEX)
                        .. GSF.ColorText(string.format(" (%.1f pts%s)", eRec.currentScore, stPart), GSF.COLORS.MUTED_HEX))
                elseif eRec.currentID then
                    table.insert(lines, "  Current: " .. GSF.ColorText("Enchanted (#" .. eRec.currentID .. ")", GSF.COLORS.WHITE_HEX))
                else
                    table.insert(lines, "  Current: " .. GSF.ColorText("None", GSF.COLORS.MUTED_HEX))
                end

                if eRec.currentRec and eRec.currentRec.id == eRec.best.id then
                    table.insert(lines, "  " .. GSF.ColorText("Best enchant already applied!", GSF.COLORS.GREEN_HEX))
                else
                    local dStr = (eRec.bestDelta > 0.05) and string.format("+%.1f", eRec.bestDelta) or string.format("%.1f", eRec.bestScore)
                    table.insert(enchLinkRows, { tag = "Best", rec = eRec.best, ptsStr = dStr, hex = GSF.COLORS.GREEN_HEX })
                    if eRec.budget and eRec.budgetDelta > 0.25 then
                        table.insert(enchLinkRows, { tag = "Budget", rec = eRec.budget, ptsStr = string.format("+%.1f", eRec.budgetDelta), hex = GSF.COLORS.YELLOW_HEX })
                    end
                end
            end
        end
    end

    panel.body:SetText(table.concat(lines, "\n"))
    local textH = panel.body:GetStringHeight() or 120
    local extraH = 0
    if panel.enchBtns then
        for i, eb in ipairs(panel.enchBtns) do
            local row = enchLinkRows[i]
            if row and row.rec then
                eb._rec = row.rec
                eb:ClearAllPoints()
                eb:SetPoint("TOPLEFT", panel.scrollChild, "TOPLEFT", 0, -(textH + 6 + ((i - 1) * 34)))
                eb.topLeft:SetText(GSF.ColorText(row.tag .. ": ", GSF.COLORS.MUTED_HEX) .. GSF.ColorText("[" .. row.rec.n .. "]", GSF.COLORS.ACCENT_HEX))
                eb.topRight:SetText(GSF.ColorText(row.ptsStr, row.hex))
                local stTxt = (GSF.EnchantDB and GSF.EnchantDB.FormatStats and GSF.EnchantDB.FormatStats(row.rec)) or ""
                eb.subLine:SetText(GSF.ColorText(stTxt ~= "" and stTxt or "Hover for tooltip • Shift-Click to link", GSF.COLORS.MUTED_HEX))
                eb:Show()
                extraH = extraH + 34
            else
                eb._rec = nil
                eb:Hide()
            end
        end
    end
    panel.scrollChild:SetHeight(math.max(120, textH + extraH + 16))
    panel.scroll:SetVerticalScroll(0)

    -- Show 1-click Equip button ONLY if viewing self & item is still in a player bag slot
    local isViewingAlt = GSF.Vault and GSF.Vault.IsViewingAlt and GSF.Vault.IsViewingAlt()
    local showEquip = false
    if (not isViewingAlt) and selectedIsBag and selectedSource == "BAG" and selectedBag and selectedBagSlot then
        local liveLink = GSF.API.GetContainerItemLink(selectedBag, selectedBagSlot)
        if liveLink and liveLink == item.link then
            local hasPair = cmp and cmp.pairedBag and cmp.pairedSlot
            if selectedOffSpecInfo then
                panel.equipBtn.label:SetText(hasPair and "Equip Pair (Off-Spec)" or "Equip (Off-Spec)")
            else
                panel.equipBtn.label:SetText(hasPair and "Equip Pair" or "Equip Item")
            end
            panel.equipBtn._bag = selectedBag
            panel.equipBtn._slot = selectedBagSlot
            panel.equipBtn._targetSlotID = cmp and cmp.targetSlotID or nil
            panel.equipBtn._pairBag = hasPair and cmp.pairedBag or nil
            panel.equipBtn._pairSlot = hasPair and cmp.pairedSlot or nil
            panel.equipBtn._pairTargetSlotID = hasPair and cmp.pairedTargetSlotID or nil
            panel.equipBtn:Show()
            showEquip = true
        end
    end
    if not showEquip then
        panel.equipBtn:Hide()
    end
    panel.scroll:ClearAllPoints()
    panel.scroll:SetPoint("TOPLEFT", 10, -30)
    panel.scroll:SetPoint("BOTTOMRIGHT", -10, showEquip and 34 or 10)
end

function UI.ClearGearSelection()
    selectedItem = nil
    selectedIsBag = false
    selectedSource = nil
    selectedOwnerInfo = nil
    selectedOffSpecInfo = nil
    selectedBag, selectedBagSlot = nil, nil
    selectedSlotID = nil
end

local SPEC_TALENT_BG = {
    HUNTER_BEAST_MASTERY = "HunterBeastMastery",
    HUNTER_MARKSMANSHIP  = "HunterMarksmanship",
    HUNTER_SURVIVAL      = "HunterSurvival",
    WARRIOR_ARMS         = "WarriorArms",
    WARRIOR_FURY         = "WarriorFury",
    WARRIOR_PROTECTION   = "WarriorProtection",
    MAGE_ARCANE          = "MageArcane",
    MAGE_FIRE            = "MageFire",
    MAGE_FROST           = "MageFrost",
    WARLOCK_AFFLICTION   = "WarlockAffliction",
    WARLOCK_DEMONOLOGY   = "WarlockDemonology",
    WARLOCK_DESTRUCTION  = "WarlockDestruction",
    PRIEST_DISCIPLINE    = "PriestDiscipline",
    PRIEST_HOLY          = "PriestHoly",
    PRIEST_SHADOW        = "PriestShadow",
    ROGUE_ASSASSINATION  = "RogueAssassination",
    ROGUE_COMBAT         = "RogueCombat",
    ROGUE_SUBTLETY       = "RogueSubtlety",
    PALADIN_HOLY         = "PaladinHoly",
    PALADIN_PROTECTION   = "PaladinProtection",
    PALADIN_RETRIBUTION  = "PaladinCombat",
    DRUID_BALANCE        = "DruidBalance",
    DRUID_FERAL          = "DruidFeralCombat",
    DRUID_FERAL_TANK     = "DruidFeralCombat",
    DRUID_RESTORATION    = "DruidRestoration",
    SHAMAN_ELEMENTAL     = "ShamanElementalCombat",
    SHAMAN_ENHANCEMENT   = "ShamanEnhancement",
    SHAMAN_RESTORATION   = "ShamanRestoration",
}

function UI.RefreshModelBackdrop()
    local f = UI.mainFrame
    if not f or not f.modelBackdrop then return end
    local mb = f.modelBackdrop
    local showArt = (not GearSimForeverDB) or (GearSimForeverDB.showTalentArt ~= false)

    if showArt then
        local snap, isAlt = nil, false
        if GSF.Vault and GSF.Vault.GetViewedChar then snap, isAlt = GSF.Vault.GetViewedChar() end
        local cls = (isAlt and snap and snap.class) or GSF.GetPlayerClass() or "WARRIOR"
        local sp = (isAlt and snap and snap.spec) or GSF.GetActiveSpec() or "DEFAULT"
        local key = cls .. "_" .. sp
        local prefix = SPEC_TALENT_BG[key]
        if prefix then
            local base = "Interface\\TalentFrame\\" .. prefix .. "-"
            mb.tl:SetTexture(base .. "TopLeft")
            mb.tr:SetTexture(base .. "TopRight")
            mb.bl:SetTexture(base .. "BottomLeft")
            mb.br:SetTexture(base .. "BottomRight")
            mb.artFrame:Show()
            return
        end
    end
    mb.artFrame:Hide()
end

function UI.RefreshGearTab(f, mode, specKey, updateModel)
    -- Allow safe 1-arg call UI.RefreshGearTab(false) from callbacks/buttons
    if type(f) ~= "table" then
        updateModel = (f == true)
        f = UI.mainFrame
        if not f then return end
    end

    local snap, isAlt = nil, false
    if GSF.Vault and GSF.Vault.GetViewedChar then
        snap, isAlt = GSF.Vault.GetViewedChar()
    end
    mode = mode or (isAlt and snap and snap.mode) or GSF.GetActiveMode()
    specKey = specKey or (isAlt and snap and snap.spec) or GSF.GetActiveSpec()

    if f.model then
        if isAlt then
            f.model:Hide()
        else
            f.model:Show()
            if updateModel or f.model._lastRenderedKey ~= "__SELF__" then
                f.model._lastRenderedKey = "__SELF__"
                f.model:SetUnit("player")
                if f.model.ResetCameraView then
                    f.model:ResetCameraView()
                else
                    f.model:SetFacing(0.15)
                end
            end
        end
    end

    if f.altEmblem then
        if isAlt and snap then
            local cls = snap.class or "WARRIOR"
            local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
            local cHex = (cc and cc.colorStr and cc.colorStr:sub(3)) or GSF.COLORS.WHITE_HEX
            local ct = GSF.CLASS_THEMES and GSF.CLASS_THEMES[cls]
            local spCfg = GSF.GetSpecConfig and GSF.GetSpecConfig(cls, specKey)
            local spLbl = (spCfg and spCfg.label) or specKey or ""
            local age = (GSF.Vault and GSF.Vault.FormatAge and snap.updatedAt) and GSF.Vault.FormatAge(snap.updatedAt) or "recently"

            f.altEmblem.crest:SetTexture((ct and ct.CREST_ICON) or "Interface\\Icons\\INV_Misc_Gear_01")
            f.altEmblem.nameTxt:SetText(GSF.ColorText(snap.name or "Alt", cHex))
            f.altEmblem.specTxt:SetText(GSF.ColorText(string.format("Lvl %d • %s", snap.level or 1, spLbl), GSF.COLORS.WHITE_HEX))
            f.altEmblem.ageTxt:SetText(GSF.ColorText("Cached Snapshot • " .. age, GSF.COLORS.MUTED_HEX))
            f.altEmblem:Show()
        else
            f.altEmblem:Hide()
        end
    end
    UI.RefreshModelBackdrop()

    if f.statStripText then
        local stripText, tipLines = BuildLiveStatStrip(specKey, mode, isAlt and snap or nil)
        f.statStripText:SetText(stripText)
        f._statStripTips = tipLines
    end

    if f.readinessBar and GSF.Readiness and GSF.Readiness.EvaluatePlayer then
        local rd = GSF.Readiness.EvaluatePlayer(mode, specKey, isAlt and snap or nil)
        f._lastReadiness = rd
        local barPct = (rd.isPvP and rd.bgPct) or rd.pct or 0
        local fillFrac = math.max(0.03, math.min(1.0, barPct / 100))
        f.readinessBar.fill:SetWidth(math.max(6, (372 * fillFrac)))
        local rgb = (rd.isPvP and rd.bgTierRGB) or rd.tierRGB or { 0.28, 0.78, 0.96 }
        f.readinessBar.fill:SetColorTexture(rgb[1], rgb[2], rgb[3], 0.28)
        if rd.isPvP and rd.bgPct then
            f.readinessBar.leftText:SetText(
                GSF.ColorText(string.format("World PvP: %d%%", rd.pct), rd.tierHex)
                .. GSF.ColorText("  •  ", GSF.COLORS.MUTED_HEX)
                .. GSF.ColorText(string.format("BG %s: %d%%", rd.bgLabel, rd.bgPct), rd.bgTierHex)
            )
        else
            f.readinessBar.leftText:SetText(
                GSF.ColorText(string.format("Lvl %d Readiness: %d%%", rd.level, rd.pct), rd.tierHex)
                .. GSF.ColorText("  •  " .. rd.tierLabel, GSF.COLORS.WHITE_HEX)
            )
        end
        if f.subtleScoreText then
            f.subtleScoreText:SetText(
                GSF.ColorText("Profile Score: ", GSF.COLORS.MUTED_HEX)
                .. GSF.ColorText(string.format("%.1f", rd.equippedTotal or 0), "C2CBD6")
            )
        end
        if UI.RefreshReadinessModal then UI.RefreshReadinessModal(rd) end
    end

    local upgrades = (isAlt and snap and GSF.Scorer.FindSnapshotUpgrades)
        and GSF.Scorer.FindSnapshotUpgrades(snap, "bags", mode, specKey)
        or GSF.Scorer.FindBagUpgrades(mode, specKey, true)
    local bankUpgrades = (isAlt and snap and GSF.Scorer.FindSnapshotUpgrades)
        and GSF.Scorer.FindSnapshotUpgrades(snap, "bank", mode, specKey)
        or ((GSF.Scorer.FindBankUpgrades and GSF.Scorer.FindBankUpgrades(mode, specKey, true)) or {})
    local isSelfFound = (not isAlt) and GSF.IsSelfFoundActive and GSF.IsSelfFoundActive()
    local altUpgrades = (not isSelfFound and GSF.Scorer.FindAltBoEUpgrades and GSF.Scorer.FindAltBoEUpgrades(isAlt and snap or nil, mode, specKey)) or {}
    local bagCount = isAlt and ((snap and snap.bags and #snap.bags) or 0) or #GSF.Scorer.GetBagItems()
    local bankSnap = isAlt and snap or (GSF.Vault and GSF.Vault.GetSelfSnapshot and GSF.Vault.GetSelfSnapshot())
    local bankScanned = bankSnap and bankSnap.bankScanned == true
    local mainBagCount, offSpecBagCount = 0, 0
    local slotsWithUpgrade = {}
    for _, u in ipairs(upgrades) do
        if u.isOffSpec then
            offSpecBagCount = offSpecBagCount + 1
        else
            mainBagCount = mainBagCount + 1
            local sList = GSF.Scorer.EQUIP_LOC_TO_SLOTS[u.item.equipLoc]
            if sList then
                for _, sid in ipairs(sList) do slotsWithUpgrade[sid] = true end
            end
        end
    end
    local mainBankCount, offSpecBankCount = 0, 0
    for _, u in ipairs(bankUpgrades) do
        if u.isOffSpec then
            offSpecBankCount = offSpecBankCount + 1
        else
            mainBankCount = mainBankCount + 1
        end
    end

    for _, slotBtn in ipairs(f.slotButtons) do
        local link, tex
        if isAlt then
            link = snap and snap.slots and snap.slots[slotBtn.slotID] or nil
            -- Use GetItemInfoInstant for synchronous icon lookup even before full item data is cached!
            tex = link and (select(5, GSF.API.GetItemInfoInstant(link)) or select(10, GSF.API.GetItemInfo(link))) or nil
        else
            link = GetInventoryItemLink("player", slotBtn.slotID)
            tex = GetInventoryItemTexture("player", slotBtn.slotID)
        end
        if tex then
            slotBtn.icon:SetTexture(tex)
            slotBtn.icon:SetDesaturated(false)
            slotBtn.icon:SetAlpha(1)
            local quality = link and select(3, GSF.API.GetItemInfo(link))
            local rgb = quality and UI.QUALITY_RGB[quality]
            if rgb and slotBtn.qualityEdges then
                for _, edge in ipairs(slotBtn.qualityEdges) do
                    edge:SetColorTexture(rgb[1], rgb[2], rgb[3], 0.85)
                    edge:Show()
                end
            elseif slotBtn.qualityEdges then
                for _, edge in ipairs(slotBtn.qualityEdges) do edge:Hide() end
            end
        else
            slotBtn.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
            slotBtn.icon:SetDesaturated(true)
            slotBtn.icon:SetAlpha(0.35)
            if slotBtn.qualityEdges then
                for _, edge in ipairs(slotBtn.qualityEdges) do edge:Hide() end
            end
        end
        if slotBtn.upDot then
            slotBtn.upDot:SetShown(slotsWithUpgrade[slotBtn.slotID] == true)
        end
        if slotBtn.enchDot then
            local showEnch = (not isAlt) and ((not GearSimForeverDB) or (GearSimForeverDB.showEnchantBadges ~= false))
            local shown = false
            if showEnch and link and GSF.EnchantDB and GSF.EnchantDB.GetRecommendationsForSlot then
                local _, _, itemQ, _, _, _, _, _, equipLoc = GSF.API.GetItemInfo(link)
                -- Don't nag with enchant markers on white/grey starter gear (except in PvP/Twink mode)
                local allowMarker = (mode == "PVP") or ((itemQ or 2) >= 2)
                local eRec = allowMarker and equipLoc and GSF.EnchantDB.GetRecommendationsForSlot(slotBtn.slotID, equipLoc, mode, specKey, link)
                if eRec and eRec.best and eRec.bestScore >= 1.0 then
                    if not eRec.currentID then
                        -- Unenchanted slot with a worthwhile recommendation (violet E)
                        slotBtn.enchDot:SetBackdropColor(0.18, 0.08, 0.28, 0.96)
                        slotBtn.enchDot:SetBackdropBorderColor(0.78, 0.44, 1.00, 1.0)
                        slotBtn.enchDot.txt:SetText(GSF.ColorText("E", "D69EFF"))
                        shown = true
                    elseif (not eRec.currentRec or eRec.currentRec.id ~= eRec.best.id) and (eRec.bestDelta or 0) > 0.25 then
                        -- Enchanted, but a stronger enchant is available (amber E)
                        slotBtn.enchDot:SetBackdropColor(0.24, 0.16, 0.04, 0.96)
                        slotBtn.enchDot:SetBackdropBorderColor(0.96, 0.76, 0.24, 1.0)
                        slotBtn.enchDot.txt:SetText(GSF.ColorText("E", GSF.COLORS.YELLOW_HEX))
                        shown = true
                    end
                end
            end
            slotBtn.enchDot:SetShown(shown)
        end
        slotBtn._link = link
    end

    if f.enchMarkerCheck then
        f.enchMarkerCheck:SetChecked((not GearSimForeverDB) or (GearSimForeverDB.showEnchantBadges ~= false))
    end
    if f.talentArtCheck then
        f.talentArtCheck:SetChecked((not GearSimForeverDB) or (GearSimForeverDB.showTalentArt ~= false))
    end

    -- If an equipped slot is currently selected in the Why card, refresh it live (e.g. right after enchanting!)
    if selectedSlotID and not selectedIsBag then
        local liveLink
        if isAlt then
            liveLink = snap and snap.slots and snap.slots[selectedSlotID] or nil
        else
            liveLink = GetInventoryItemLink("player", selectedSlotID)
        end
        if liveLink then
            local liveItem = GSF.StatExtractor.Extract(liveLink)
            if liveItem then
                UI.ShowWhyInspection(liveItem, nil, false, nil, nil, selectedSlotID)
            end
        end
    end

    f.statusPill._upgradeCount = isAlt and 0 or mainBagCount
    local extraNotes = {}
    if offSpecBagCount > 0 then
        table.insert(extraNotes, GSF.ColorText(string.format("%d Off-Spec in Bags", offSpecBagCount), OFFSPEC_HEX))
    end
    if mainBankCount > 0 and offSpecBankCount > 0 then
        table.insert(extraNotes, GSF.ColorText(string.format("%d in Bank", mainBankCount), GSF.COLORS.ACCENT_HEX)
            .. GSF.ColorText(string.format(" (+%d Off-Spec)", offSpecBankCount), OFFSPEC_HEX))
    elseif mainBankCount > 0 then
        table.insert(extraNotes, GSF.ColorText(string.format("%d in Bank", mainBankCount), GSF.COLORS.ACCENT_HEX))
    elseif offSpecBankCount > 0 then
        table.insert(extraNotes, GSF.ColorText(string.format("%d Off-Spec in Bank", offSpecBankCount), OFFSPEC_HEX))
    end
    if #altUpgrades > 0 then
        table.insert(extraNotes, GSF.ColorText(string.format("%d on Alts", #altUpgrades), GSF.COLORS.YELLOW_HEX))
    end
    local extraStr = (#extraNotes > 0) and (GSF.ColorText(" • ", GSF.COLORS.MUTED_HEX) .. table.concat(extraNotes, GSF.ColorText(" • ", GSF.COLORS.MUTED_HEX))) or ""

    if isAlt and snap then
        f.statusPill:Hide()
        local age = (GSF.Vault and GSF.Vault.FormatAge and snap.updatedAt) and GSF.Vault.FormatAge(snap.updatedAt) or "recently"
        local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[snap.class]
        local cHex = (cc and cc.colorStr and cc.colorStr:sub(3)) or GSF.COLORS.WHITE_HEX
        f.summaryText:SetText(
            GSF.ColorText("Viewing Alt: ", GSF.COLORS.YELLOW_HEX)
            .. GSF.ColorText(snap.name or "Alt", cHex)
            .. GSF.ColorText(string.format(" (Lvl %d • %s)", snap.level or 1, age), GSF.COLORS.MUTED_HEX)
            .. extraStr
        )
    elseif mainBagCount == 0 then
        f.statusPill:Hide()
        f.summaryText:SetText(
            GSF.ColorText("You wear the best gear in your bags.", GSF.COLORS.WHITE_HEX)
            .. GSF.ColorText(string.format(" (%d checked)", bagCount), GSF.COLORS.MUTED_HEX)
            .. extraStr
        )
    else
        f.statusPill.label:SetText(GSF.ColorText(mainBagCount .. " UPGRADE" .. (mainBagCount > 1 and "S" or ""), GSF.COLORS.GREEN_HEX))
        f.statusPill:Show()
        f.summaryText:SetText(
            GSF.ColorText(string.format("Found %d upgrade(s) in your bags.", mainBagCount), GSF.COLORS.GREEN_HEX)
            .. extraStr
            .. GSF.ColorText(" Click one below to see why.", GSF.COLORS.MUTED_HEX)
        )
    end
    if UI.RefreshPartyPill then UI.RefreshPartyPill() end

    -- Update sleek underline tabs (Bags / Bank / Alts) with unmistakable active accent bar + emerald/violet upgrade highlight
    if f.bagsTabBtn and f.bankTabBtn and f.altsTabBtn then
        local function StyleUpgradeTab(btn, base, cnt, active, onlyOffSpec)
            local hiHex = onlyOffSpec and OFFSPEC_HEX or GSF.COLORS.GREEN_HEX
            local textHex = active and GSF.COLORS.WHITE_HEX or ((cnt > 0) and hiHex or GSF.COLORS.MUTED_HEX)
            local lbl = (cnt > 0)
                and (GSF.ColorText(base .. " ", textHex) .. GSF.ColorText("(" .. cnt .. ")", hiHex))
                or GSF.ColorText(base, textHex)
            btn.label:SetText(lbl)
            btn._isActive = active
            btn._hasUpgrades = (cnt > 0)

            if active then
                btn.bg:SetColorTexture(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.16)
                btn.bg:Show()
                btn.underline:SetColorTexture(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 1.0)
                btn.underline:SetHeight(2)
                btn.underline:Show()
            elseif cnt > 0 then
                if onlyOffSpec then
                    btn.bg:SetColorTexture(0.54, 0.30, 0.88, 0.14)
                    btn.bg:Show()
                    btn.underline:SetColorTexture(0.72, 0.55, 1.00, 0.80)
                else
                    btn.bg:SetColorTexture(0.14, 0.72, 0.48, 0.12)
                    btn.bg:Show()
                    btn.underline:SetColorTexture(0.22, 0.95, 0.58, 0.75)
                end
                btn.underline:SetHeight(1)
                btn.underline:Show()
            else
                btn.bg:Hide()
                btn.underline:Hide()
            end
        end
        StyleUpgradeTab(f.bagsTabBtn, "Bags", #upgrades, activeUpgradeSource == "BAGS", mainBagCount == 0 and offSpecBagCount > 0)
        StyleUpgradeTab(f.bankTabBtn, "Bank", #bankUpgrades, activeUpgradeSource == "BANK", mainBankCount == 0 and offSpecBankCount > 0)
        StyleUpgradeTab(f.altsTabBtn, "Alts", #altUpgrades, activeUpgradeSource == "ALTS", false)
    end

    local shownList = (activeUpgradeSource == "BANK" and bankUpgrades)
                   or (activeUpgradeSource == "ALTS" and altUpgrades)
                   or upgrades
    for _, row in ipairs(f.bagRows) do row:Hide() end
    if #shownList == 0 then
        if activeUpgradeSource == "BANK" then
            if not bankScanned then
                f.noUpgradesText:SetText(GSF.ColorText(isAlt and "Visit a banker on this alt to scan their bank." or "Visit a banker to scan your bank.", GSF.COLORS.MUTED_HEX))
            else
                local age = (GSF.Vault and GSF.Vault.FormatAge and bankSnap and bankSnap.bankUpdatedAt)
                    and GSF.Vault.FormatAge(bankSnap.bankUpdatedAt) or "recently"
                f.noUpgradesText:SetText(GSF.ColorText("Nothing better in bank.\n(Scanned " .. age .. ")", GSF.COLORS.MUTED_HEX))
            end
        elseif activeUpgradeSource == "ALTS" then
            if isSelfFound then
                f.noUpgradesText:SetText(GSF.ColorText("Alt BoE transfers are disabled in Self-Found mode (no mail or trading).", GSF.COLORS.YELLOW_HEX))
            else
                f.noUpgradesText:SetText(GSF.ColorText("No unbound BoE upgrades found on your other same-faction alts.", GSF.COLORS.MUTED_HEX))
            end
        else
            f.noUpgradesText:SetText(GSF.ColorText(isAlt and "Nothing better in this alt's bags." or "Nothing better in your bags right now.", GSF.COLORS.MUTED_HEX))
        end
        f.noUpgradesText:Show()
        f.bagsScrollChild:SetHeight(60)
    else
        f.noUpgradesText:Hide()
        for i, u in ipairs(shownList) do
            local row = f.bagRows[i]
            if not row then
                row = CreateFrame("Button", nil, f.bagsScrollChild, "BackdropTemplate")
                row:SetSize(236, 26)
                UI.StyleBox(row, nil, nil, "ELEVATED")

                row.icon = row:CreateTexture(nil, "ARTWORK")
                row.icon:SetSize(20, 20)
                row.icon:SetPoint("LEFT", 4, 0)

                row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
                row.name:SetWidth(145)
                row.name:SetJustifyH("LEFT")
                row.name:SetWordWrap(false)

                row.delta = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.delta:SetPoint("RIGHT", -6, 0)

                row:SetScript("OnEnter", function(self)
                    self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
                    if self._item and self._item.link then
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:SetHyperlink(self._item.link)
                        if self._ownerInfo and self._ownerInfo.ownerName then
                            GameTooltip:AddLine(" ")
                            GameTooltip:AddLine(
                                GSF.ColorText("Held by: ", GSF.COLORS.MUTED_HEX)
                                .. GSF.ColorText(self._ownerInfo.ownerName .. " (" .. (self._ownerInfo.locLabel or "Bank") .. ")", GSF.COLORS.ACCENT_HEX)
                            )
                        end
                        GameTooltip:Show()
                    end
                end)
                row:SetScript("OnLeave", function(self)
                    if self._offSpecInfo then
                        self:SetBackdropBorderColor(0.58, 0.38, 0.88, 0.75)
                    else
                        self:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
                    end
                    GameTooltip:Hide()
                end)
                row:SetScript("OnClick", function(self)
                    if self._item then
                        if UI.HandleItemLinkClick(self._item.link) then return end
                        UI.ShowWhyInspection(self._item, self._cmp, true, self._bag, self._slot, nil, self._source, self._ownerInfo, self._offSpecInfo)
                    end
                end)

                f.bagRows[i] = row
            end

            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, -((i - 1) * 30))
            row.icon:SetTexture(u.item.icon)
            if u.source == "ALT" and u.ownerName then
                row.name:SetText(u.item.name .. GSF.ColorText(" (" .. u.ownerName .. ")", GSF.COLORS.MUTED_HEX))
            elseif u.isOffSpec then
                row.name:SetText(GSF.ColorText("[" .. (u.offSpecLabel or "Off-Spec") .. "] ", OFFSPEC_HEX) .. u.item.name)
            else
                row.name:SetText(u.item.name)
            end
            local deltaHex = u.isOffSpec and OFFSPEC_HEX or GSF.COLORS.GREEN_HEX
            row.delta:SetText(GSF.ColorText(GSF.FormatSigned(u.comparison.delta, 1), deltaHex))
            row._item = u.item
            row._cmp = u.comparison
            row._bag = u.bag
            row._slot = u.slot
            row._source = u.source or "BAG"
            row._ownerInfo = u.ownerName and { ownerName = u.ownerName, ownerClass = u.ownerClass, locLabel = u.locLabel } or nil
            row._offSpecInfo = u.isOffSpec and { label = u.offSpecLabel, specKey = u.offSpecKey, mode = u.offSpecMode } or nil
            if row._offSpecInfo then
                row:SetBackdropBorderColor(0.58, 0.38, 0.88, 0.75)
            else
                row:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
            end
            row:Show()
        end
        f.bagsScrollChild:SetHeight(math.max(60, (#shownList * 30) + 6))
        f.bagsScroll:SetVerticalScroll(0)
    end

    -- Re-validate selection so equipped items never show stale "Equip Item" button
    if (not isAlt) and selectedItem and selectedIsBag and selectedSource == "BAG" then
        local liveLink = selectedBag and selectedBagSlot and GSF.API.GetContainerItemLink(selectedBag, selectedBagSlot)
        if not liveLink or liveLink ~= selectedItem.link then
            UI.ClearGearSelection()
        end
    end
    if selectedOffSpecInfo then
        local curOS = GSF.GetOffSpecTarget and GSF.GetOffSpecTarget() or "OFF"
        if curOS == "OFF" or (selectedOffSpecInfo.specKey == "PVP" and mode == "PVP") or (selectedOffSpecInfo.specKey == specKey) then
            UI.ClearGearSelection()
        end
    end

    if selectedItem and selectedItem.link then
        local freshItem = GSF.StatExtractor.Extract(selectedItem.link)
        if freshItem then
            if selectedIsBag then
                local freshCmp
                if isAlt and snap then
                    freshCmp = GSF.Scorer.CompareItemForMember(freshItem.link, {
                        classFile = snap.class, level = snap.level or 60, specKey = specKey,
                        mode = mode, slots = snap.slots or {}, customWeights = snap.customWeights, strictLevel = false,
                    }, mode, true)
                else
                    local isLiveBag = (selectedSource == "BAG")
                    local evalMode = (selectedOffSpecInfo and selectedOffSpecInfo.mode) or mode
                    local evalSpec = specKey
                    if selectedOffSpecInfo and selectedOffSpecInfo.specKey and selectedOffSpecInfo.specKey ~= "PVP" then
                        evalSpec = selectedOffSpecInfo.specKey
                    end
                    freshCmp = GSF.Scorer.CompareItem(freshItem.link, evalMode, evalSpec, true, isLiveBag and selectedBag or nil, isLiveBag and selectedBagSlot or nil)
                end
                UI.ShowWhyInspection(freshItem, freshCmp, true, selectedBag, selectedBagSlot, nil, selectedSource, selectedOwnerInfo, selectedOffSpecInfo)
            else
                UI.ShowWhyInspection(freshItem, nil, false, nil, nil, selectedSlotID, nil, nil, nil)
            end
        else
            UI.ShowWhyInspection(nil)
        end
    elseif #shownList > 0 then
        local first = shownList[1]
        local ownerInf = first.ownerName and { ownerName = first.ownerName, ownerClass = first.ownerClass, locLabel = first.locLabel } or nil
        local offSpecInf = first.isOffSpec and { label = first.offSpecLabel, specKey = first.offSpecKey, mode = first.offSpecMode } or nil
        UI.ShowWhyInspection(first.item, first.comparison, true, first.bag, first.slot, nil, first.source or "BAG", ownerInf, offSpecInf)
    else
        UI.ShowWhyInspection(nil)
    end
end

function UI.BuildGearTab(f, sidebar)
    local gearContainer = CreateFrame("Frame", nil, f)
    gearContainer:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 0, 0)
    gearContainer:SetPoint("BOTTOMRIGHT", 0, 0)
    f.gearContainer = gearContainer

    -- Live Stat & Cap Strip (with hover tooltip explaining every stat & cap)
    local statStrip = CreateFrame("Frame", nil, gearContainer, "BackdropTemplate")
    statStrip:SetPoint("TOPLEFT", 16, -14)
    statStrip:SetSize(376, 26)
    statStrip:EnableMouse(true)
    UI.StyleBox(statStrip, nil, nil, "PANEL")
    statStrip:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Live Character Stats", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        for _, line in ipairs(f._statStripTips or {}) do
            GameTooltip:AddLine(line, 0.86, 0.90, 0.94, true)
        end
        GameTooltip:Show()
    end)
    statStrip:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
        GameTooltip:Hide()
    end)

    f.statStripText = statStrip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.statStripText:SetPoint("CENTER", 0, 0)
    f.statStripText:SetWidth(364)
    f.statStripText:SetWordWrap(false)

    -- Level-Relative Gear Readiness Bar (clickable -> 1-60 Progression Scale modal)
    local rBar = CreateFrame("Button", nil, gearContainer, "BackdropTemplate")
    rBar:SetPoint("TOPLEFT", 16, -44)
    rBar:SetSize(376, 22)
    UI.StyleBox(rBar, nil, nil, "PANEL")

    rBar.fill = rBar:CreateTexture(nil, "ARTWORK")
    rBar.fill:SetPoint("TOPLEFT", 2, -2)
    rBar.fill:SetPoint("BOTTOMLEFT", 2, 2)
    rBar.fill:SetWidth(100)
    rBar.fill:SetColorTexture(0.28, 0.78, 0.96, 0.26)

    rBar.leftText = rBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rBar.leftText:SetPoint("LEFT", 10, 0)
    rBar.leftText:SetText(GSF.ColorText("Readiness: --", GSF.COLORS.MUTED_HEX))

    rBar.rightText = rBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rBar.rightText:SetPoint("RIGHT", -8, 0)
    rBar.rightText:SetText(GSF.ColorText("1-60 Scale >", GSF.COLORS.ACCENT_HEX))

    rBar:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
        local rd = f._lastReadiness
        if rd then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            if rd.isPvP and rd.bgPct then
                GameTooltip:AddLine("Dual PvP Gear Readiness", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
                GameTooltip:AddLine(string.format("Open World PvP (Lvl %d): %d%% — %s", rd.level, rd.pct, rd.tierLabel), 1, 1, 1)
                GameTooltip:AddLine(string.format("BG Bracket (%s vs Lvl %d cap): %d%% — %s", rd.bgLabel, rd.bgMax, rd.bgPct, rd.bgTierLabel), 0.96, 0.84, 0.38)
                if rd.bgLevelGap and rd.bgLevelGap >= 3 then
                    GameTooltip:AddLine(string.format("Note: %d levels below bracket cap — higher-level opponents will dodge/resist more.", rd.bgLevelGap), 0.85, 0.55, 0.42, true)
                end
            else
                GameTooltip:AddLine("Gear Readiness (Level " .. rd.level .. ")", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
                GameTooltip:AddLine(string.format("%d%% — %s", rd.pct, rd.tierLabel), 1, 1, 1)
            end
            GameTooltip:AddLine("Feels like: " .. rd.equivLabel .. " gear", 0.75, 0.80, 0.86)
            GameTooltip:AddLine(string.format("Profile Score: %.1f pts  (private weighted sum for active spec/mode — not comparable across classes)", rd.equippedTotal or 0), 0.58, 0.66, 0.76, true)
            GameTooltip:AddLine(" ")
            if rd.laggingSlots and #rd.laggingSlots > 0 then
                GameTooltip:AddLine("Slots most behind your level:", 0.96, 0.80, 0.34)
                for _, sa in ipairs(rd.laggingSlots) do
                    GameTooltip:AddLine(string.format("  • %s: %d%% (%s)", sa.name, math.floor(sa.pct + 0.5), sa.equippedName or "Empty"), 0.88, 0.90, 0.94)
                end
            else
                GameTooltip:AddLine("All active slots are keeping up with your level!", 0.22, 0.95, 0.58)
            end
            if GSF.EnchantDB and GSF.EnchantDB.GetMissingEnchantSummary then
                local mCnt, mGain = GSF.EnchantDB.GetMissingEnchantSummary(GSF.GetActiveMode(), GSF.GetActiveSpec())
                if mCnt and mCnt > 0 then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine(string.format("Enchants: %d rare/high-lvl slot(s) unenchanted (up to +%.0f pts)", mCnt, mGain), 0.78, 0.65, 0.98)
                end
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Click to inspect the 1-60 Progression Scale & jump to slot upgrades.", 0.55, 0.62, 0.72)
            GameTooltip:Show()
        end
    end)
    rBar:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
        GameTooltip:Hide()
    end)
    rBar:SetScript("OnClick", function()
        if UI.ShowReadinessScaleModal then UI.ShowReadinessScaleModal(f._lastReadiness) end
    end)
    f.readinessBar = rBar

    -- Theme Watermark & Ornamental Endcaps
    local watermark = gearContainer:CreateTexture(nil, "BACKGROUND")
    watermark:SetSize(210, 210)
    watermark:SetPoint("CENTER", gearContainer, "TOPLEFT", 200, -235)
    watermark:Hide()
    f.watermark = watermark

    local ornLeft = gearContainer:CreateTexture(nil, "BORDER")
    ornLeft:SetSize(92, 92)
    ornLeft:SetPoint("BOTTOMLEFT", gearContainer, "BOTTOMLEFT", 6, 6)
    ornLeft:SetAlpha(0.28)
    ornLeft:Hide()
    f.ornLeft = ornLeft

    local ornRight = gearContainer:CreateTexture(nil, "BORDER")
    ornRight:SetSize(92, 92)
    ornRight:SetPoint("BOTTOMLEFT", gearContainer, "BOTTOMLEFT", 306, 6)
    ornRight:SetTexCoord(1, 0, 0, 1)
    ornRight:SetAlpha(0.28)
    ornRight:Hide()
    f.ornRight = ornRight

    -- Framed Paperdoll Card (ties center column cleanly to Left Sidebar & Right Inspector cards!)
    local pdFrame = CreateFrame("Frame", nil, gearContainer, "BackdropTemplate")
    pdFrame:SetPoint("TOPLEFT", 16, -70)
    pdFrame:SetSize(376, 452)
    pdFrame:SetFrameLevel(math.max(1, (gearContainer:GetFrameLevel() or 1)))
    pdFrame:SetClipsChildren(true)
    UI.StyleBox(pdFrame, nil, nil, "PANEL")

    -- Full-bleed Spec Talent Art Backdrop inside the framed Paperdoll Card
    -- Cropped to remove Classic TalentFrame's blank right/bottom padding so there is ZERO seam!
    local artFrame = CreateFrame("Frame", nil, pdFrame)
    artFrame:SetPoint("TOPLEFT", 3, -3)
    artFrame:SetPoint("BOTTOMRIGHT", -3, 3)
    artFrame:SetFrameLevel(pdFrame:GetFrameLevel() + 1)
    artFrame:SetClipsChildren(true)
    local aw, ah = 370, 446
    local lw, rw = math.floor(aw * 0.85), aw - math.floor(aw * 0.85)
    local th, bh = math.floor(ah * 0.77), ah - math.floor(ah * 0.77)
    local tl = artFrame:CreateTexture(nil, "BACKGROUND")
    tl:SetSize(lw, th); tl:SetPoint("TOPLEFT", 0, 0); tl:SetAlpha(0.24)
    local tr = artFrame:CreateTexture(nil, "BACKGROUND")
    tr:SetSize(rw, th); tr:SetPoint("TOPRIGHT", 0, 0); tr:SetTexCoord(0, 0.68, 0, 1); tr:SetAlpha(0.24)
    local bl = artFrame:CreateTexture(nil, "BACKGROUND")
    bl:SetSize(lw, bh); bl:SetPoint("BOTTOMLEFT", 0, 0); bl:SetTexCoord(0, 1, 0, 0.58); bl:SetAlpha(0.24)
    local br = artFrame:CreateTexture(nil, "BACKGROUND")
    br:SetSize(rw, bh); br:SetPoint("BOTTOMRIGHT", 0, 0); br:SetTexCoord(0, 0.68, 0, 0.58); br:SetAlpha(0.24)
    -- Subtle dark edge vignette inside the frame for depth & slot contrast
    if CreateColor then
        local fadeTop = artFrame:CreateTexture(nil, "BORDER")
        fadeTop:SetPoint("TOPLEFT", 0, 0); fadeTop:SetPoint("TOPRIGHT", 0, 0); fadeTop:SetHeight(38)
        fadeTop:SetColorTexture(1, 1, 1, 1)
        fadeTop:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0), CreateColor(0, 0, 0, 0.72))
        local fadeBot = artFrame:CreateTexture(nil, "BORDER")
        fadeBot:SetPoint("BOTTOMLEFT", 0, 0); fadeBot:SetPoint("BOTTOMRIGHT", 0, 0); fadeBot:SetHeight(62)
        fadeBot:SetColorTexture(1, 1, 1, 1)
        fadeBot:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.88), CreateColor(0, 0, 0, 0))
        local fadeL = artFrame:CreateTexture(nil, "BORDER")
        fadeL:SetPoint("TOPLEFT", 0, 0); fadeL:SetPoint("BOTTOMLEFT", 0, 0); fadeL:SetWidth(28)
        fadeL:SetColorTexture(1, 1, 1, 1)
        fadeL:SetGradient("HORIZONTAL", CreateColor(0, 0, 0, 0.65), CreateColor(0, 0, 0, 0))
        local fadeR = artFrame:CreateTexture(nil, "BORDER")
        fadeR:SetPoint("TOPRIGHT", 0, 0); fadeR:SetPoint("BOTTOMRIGHT", 0, 0); fadeR:SetWidth(28)
        fadeR:SetColorTexture(1, 1, 1, 1)
        fadeR:SetGradient("HORIZONTAL", CreateColor(0, 0, 0, 0), CreateColor(0, 0, 0, 0.65))
    end
    artFrame:Hide()
    f.modelBackdrop = { artFrame = artFrame, tl = tl, tr = tr, bl = bl, br = br }

    -- 3D Character Model (live player; hidden in Alt-View where the Alt Identity Emblem + Talent Art shine)
    local model = CreateFrame("PlayerModel", nil, gearContainer)
    model:SetFrameLevel(pdFrame:GetFrameLevel() + 2)
    model:SetSize(268, 364)
    model:SetPoint("TOPLEFT", 70, -72)
    model:EnableMouse(true)
    model:EnableMouseWheel(true)

    local DEFAULT_ZOOM = 0.78
    model._zoom = DEFAULT_ZOOM
    model._panX = 0
    model._panY = -0.04

    local function ApplyModelCamera(self)
        if self.SetCamDistanceScale then
            pcall(self.SetCamDistanceScale, self, self._zoom)
        end
        if self.SetPosition then
            pcall(self.SetPosition, self, 0, self._panX, self._panY)
        end
    end

    function model:ResetCameraView()
        self._zoom = DEFAULT_ZOOM
        self._panX = 0
        self._panY = -0.04
        self:SetFacing(0.15)
        ApplyModelCamera(self)
    end

    local function OnModelDragUpdate(self)
        local x, y = GetCursorPosition()
        local dx = x - (self._lastX or x)
        local dy = y - (self._lastY or y)
        self._lastX, self._lastY = x, y
        if self._dragBtn == "LeftButton" then
            self:SetFacing((self:GetFacing() or 0) + (dx * 0.015))
        elseif self._dragBtn == "RightButton" then
            self._panX = math.max(-0.8, math.min(0.8, (self._panX or 0) + (dx * 0.004)))
            self._panY = math.max(-0.8, math.min(0.8, (self._panY or 0) + (dy * 0.004)))
            ApplyModelCamera(self)
        end
    end

    model:SetScript("OnMouseDown", function(self, btn)
        if btn == "MiddleButton" then
            self:ResetCameraView()
        elseif btn == "LeftButton" or btn == "RightButton" then
            self._dragBtn = btn
            self._lastX, self._lastY = GetCursorPosition()
            self:SetScript("OnUpdate", OnModelDragUpdate)
        end
    end)
    model:SetScript("OnMouseUp", function(self)
        self._dragBtn = nil
        self:SetScript("OnUpdate", nil)
    end)
    model:SetScript("OnMouseWheel", function(self, delta)
        self._zoom = math.max(0.45, math.min(1.50, (self._zoom or DEFAULT_ZOOM) - (delta * 0.08)))
        ApplyModelCamera(self)
    end)
    f.model = model

    -- Centered Alt Identity Emblem (shown cleanly over the alt's Spec Talent Art in Alt-View)
    local altEmblem = CreateFrame("Frame", nil, pdFrame, "BackdropTemplate")
    altEmblem:SetSize(204, 114)
    altEmblem:SetPoint("CENTER", pdFrame, "CENTER", 0, 14)
    altEmblem:SetFrameLevel(pdFrame:GetFrameLevel() + 2)
    UI.StyleBox(altEmblem, nil, nil, "DARK")
    altEmblem:SetBackdropColor(0.05, 0.06, 0.09, 0.80)

    local crestBg = CreateFrame("Frame", nil, altEmblem, "BackdropTemplate")
    crestBg:SetSize(38, 38)
    crestBg:SetPoint("TOP", 0, -12)
    UI.StyleBox(crestBg, nil, nil, "ELEVATED")
    altEmblem.crest = crestBg:CreateTexture(nil, "ARTWORK")
    altEmblem.crest:SetPoint("TOPLEFT", 2, -2)
    altEmblem.crest:SetPoint("BOTTOMRIGHT", -2, 2)
    altEmblem.crest:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    altEmblem.nameTxt = altEmblem:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    altEmblem.nameTxt:SetPoint("TOP", crestBg, "BOTTOM", 0, -6)
    altEmblem.nameTxt:SetWidth(188); altEmblem.nameTxt:SetJustifyH("CENTER"); altEmblem.nameTxt:SetWordWrap(false)

    altEmblem.specTxt = altEmblem:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    altEmblem.specTxt:SetPoint("TOP", altEmblem.nameTxt, "BOTTOM", 0, -2)
    altEmblem.specTxt:SetWidth(188); altEmblem.specTxt:SetJustifyH("CENTER"); altEmblem.specTxt:SetWordWrap(false)

    altEmblem.ageTxt = altEmblem:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    altEmblem.ageTxt:SetPoint("TOP", altEmblem.specTxt, "BOTTOM", 0, -4)
    altEmblem.ageTxt:SetWidth(188); altEmblem.ageTxt:SetJustifyH("CENTER"); altEmblem.ageTxt:SetWordWrap(false)

    altEmblem:Hide()
    f.altEmblem = altEmblem

    -- 18 Paperdoll Slot Buttons
    f.slotButtons = {}
    local function CreateSlotBtn(slotInfo, x, y)
        local b = CreateFrame("Button", nil, gearContainer, "BackdropTemplate")
        b:SetFrameLevel(pdFrame:GetFrameLevel() + 3)
        b:SetSize(38, 38)
        b:SetPoint("TOPLEFT", x, y)
        UI.StyleBox(b, nil, nil, "ELEVATED")
        b.slotID = slotInfo.id

        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 3, -3)
        b.icon:SetPoint("BOTTOMRIGHT", -3, 3)
        b.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

        local qeTop = b:CreateTexture(nil, "OVERLAY", nil, 5)
        qeTop:SetHeight(1.4); qeTop:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3); qeTop:SetPoint("TOPRIGHT", b, "TOPRIGHT", -3, -3)
        local qeBot = b:CreateTexture(nil, "OVERLAY", nil, 5)
        qeBot:SetHeight(1.4); qeBot:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 3, 3); qeBot:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
        local qeLeft = b:CreateTexture(nil, "OVERLAY", nil, 5)
        qeLeft:SetWidth(1.4); qeLeft:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3); qeLeft:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 3, 3)
        local qeRight = b:CreateTexture(nil, "OVERLAY", nil, 5)
        qeRight:SetWidth(1.4); qeRight:SetPoint("TOPRIGHT", b, "TOPRIGHT", -3, -3); qeRight:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
        qeTop:Hide(); qeBot:Hide(); qeLeft:Hide(); qeRight:Hide()
        b.qualityEdges = { qeTop, qeBot, qeLeft, qeRight }

        local upDot = CreateFrame("Frame", nil, b, "BackdropTemplate")
        upDot._skipThemeRegistry = true
        upDot:SetSize(14, 14)
        upDot:SetPoint("TOPRIGHT", b, "TOPRIGHT", 3, 3)
        upDot:SetFrameLevel((b:GetFrameLevel() or 1) + 4)
        upDot:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
        upDot:SetBackdropColor(0.05, 0.22, 0.14, 0.96)
        upDot:SetBackdropBorderColor(0.22, 0.95, 0.58, 1.0)
        local upTxt = upDot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        upTxt:SetPoint("CENTER", 0, 1)
        upTxt:SetText(GSF.ColorText("+", GSF.COLORS.GREEN_HEX))
        upDot:Hide()
        b.upDot = upDot

        -- Bottom-left Enchant Recommendation Marker (violet E = unenchanted, amber E = better enchant available)
        local enchDot = CreateFrame("Frame", nil, b, "BackdropTemplate")
        enchDot._skipThemeRegistry = true
        enchDot:SetSize(14, 14)
        enchDot:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", -3, -3)
        enchDot:SetFrameLevel((b:GetFrameLevel() or 1) + 4)
        enchDot:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
        enchDot:SetBackdropColor(0.18, 0.08, 0.28, 0.96)
        enchDot:SetBackdropBorderColor(0.78, 0.44, 1.00, 1.0)
        local enchTxt = enchDot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        enchTxt:SetPoint("CENTER", 0, 0)
        enchTxt:SetText(GSF.ColorText("E", "D69EFF"))
        enchDot.txt = enchTxt
        enchDot:Hide()
        b.enchDot = enchDot

        b:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
            if self._link then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink(self._link)
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
            GameTooltip:Hide()
        end)
        b:SetScript("OnClick", function(self)
            if self._link then
                if UI.HandleItemLinkClick(self._link) then return end
                local item = GSF.StatExtractor.Extract(self._link)
                UI.ShowWhyInspection(item, nil, false, nil, nil, self.slotID)
            else
                UI.ShowWhyInspection(nil)
            end
        end)

        table.insert(f.slotButtons, b)
    end

    for i, s in ipairs(LEFT_SLOTS) do CreateSlotBtn(s, 26, -78 - ((i - 1) * 50)) end
    for i, s in ipairs(RIGHT_SLOTS) do CreateSlotBtn(s, 344, -78 - ((i - 1) * 44)) end
    for i, s in ipairs(BOTTOM_SLOTS) do CreateSlotBtn(s, 134 + ((i - 1) * 52), -454) end

    -- Subtle non-pressuring Profile Score caption right above the weapon slots (with explanatory tooltip)
    local scoreHit = CreateFrame("Frame", nil, gearContainer)
    scoreHit:SetFrameLevel(pdFrame:GetFrameLevel() + 3)
    scoreHit:SetSize(164, 18)
    scoreHit:SetPoint("TOPLEFT", 122, -430)
    scoreHit:EnableMouse(true)
    local subtleScore = scoreHit:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtleScore:SetPoint("CENTER", 0, 0)
    subtleScore:SetText(GSF.ColorText("Profile Score: --", GSF.COLORS.MUTED_HEX))
    scoreHit:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Active Profile Score", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Private weighted sum of your equipped gear for your active spec & mode.", 0.86, 0.90, 0.94, true)
        GameTooltip:AddLine("Not comparable across classes or specs — use it purely to track your own progress.", 0.68, 0.74, 0.82, true)
        GameTooltip:Show()
    end)
    scoreHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.subtleScoreText = subtleScore

    -- Bottom toggles centered cleanly inside the framed Paperdoll Card below the weapon slots
    local enchCheck = CreateFrame("CheckButton", nil, gearContainer, "UICheckButtonTemplate")
    enchCheck:SetFrameLevel(pdFrame:GetFrameLevel() + 3)
    enchCheck:SetSize(20, 20)
    enchCheck:SetPoint("TOPLEFT", 72, -498)
    enchCheck:SetChecked((not GearSimForeverDB) or (GearSimForeverDB.showEnchantBadges ~= false))
    local enchCheckLbl = enchCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    enchCheckLbl:SetPoint("LEFT", enchCheck, "RIGHT", 2, 0)
    enchCheckLbl:SetText(GSF.ColorText("Enchant Recommendations", GSF.COLORS.MUTED_HEX))
    enchCheck:SetScript("OnClick", function(self)
        GearSimForeverDB.showEnchantBadges = (self:GetChecked() == true)
        UI.Refresh(false)
    end)
    enchCheck:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Enchant Recommendation Markers", 0.78, 0.56, 1.0)
        GameTooltip:AddLine("Violet 'E': Slot is unenchanted and has a recommended enchant.", 0.88, 0.82, 0.98)
        GameTooltip:AddLine("Amber 'E': Slot is enchanted, but a stronger enchant is available.", 0.96, 0.82, 0.36)
        GameTooltip:AddLine("Hidden when you already have the best enchant for your spec.", 0.65, 0.70, 0.78)
        GameTooltip:Show()
    end)
    enchCheck:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.enchMarkerCheck = enchCheck

    local artCheck = CreateFrame("CheckButton", nil, gearContainer, "UICheckButtonTemplate")
    artCheck:SetFrameLevel(pdFrame:GetFrameLevel() + 3)
    artCheck:SetSize(20, 20)
    artCheck:SetPoint("LEFT", enchCheckLbl, "RIGHT", 14, 0)
    artCheck:SetChecked((not GearSimForeverDB) or (GearSimForeverDB.showTalentArt ~= false))
    local artCheckLbl = artCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    artCheckLbl:SetPoint("LEFT", artCheck, "RIGHT", 2, 0)
    artCheckLbl:SetText(GSF.ColorText("Talent Art", GSF.COLORS.MUTED_HEX))
    artCheck:SetScript("OnClick", function(self)
        GearSimForeverDB.showTalentArt = (self:GetChecked() == true)
        UI.RefreshModelBackdrop()
    end)
    artCheck:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Spec Talent Art Backdrop", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Show your active specialization's Blizzard talent artwork behind the paperdoll.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    artCheck:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.talentArtCheck = artCheck

    -- Right Column: Summary Card
    local summaryCard = CreateFrame("Frame", nil, gearContainer, "BackdropTemplate")
    summaryCard:SetPoint("TOPRIGHT", -12, -14)
    summaryCard:SetSize(256, 86)
    UI.StyleBox(summaryCard, nil, nil, "PANEL")

    f.summaryText = summaryCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.summaryText:SetPoint("TOPLEFT", 10, -10)
    f.summaryText:SetWidth(236)
    f.summaryText:SetJustifyH("LEFT")

    local rescanBtn = UI.CreateButton(summaryCard, 96, 24, "Check again", function()
        GSF.Scorer.RefreshBagCache()
        UI.Refresh(true)
    end)
    rescanBtn:SetPoint("BOTTOMLEFT", 10, 10)

    f.stripBtn = UI.CreateButton(summaryCard, 134, 24, "Base Stats Only: ON", function()
        GearSimForeverDB.stripEnchants = not GearSimForeverDB.stripEnchants
        GSF.FireCallback("PROFILE_CHANGED")
    end)
    f.stripBtn:SetPoint("BOTTOMRIGHT", -10, 10)

    -- Right Column: "What Changes & Why" Card
    local whyPanel = CreateFrame("Frame", nil, gearContainer, "BackdropTemplate")
    whyPanel:SetPoint("TOPLEFT", summaryCard, "BOTTOMLEFT", 0, -10)
    whyPanel:SetSize(256, 268)
    whyPanel:SetClipsChildren(true)
    UI.StyleBox(whyPanel, nil, nil, "ACCENT_PANEL")

    whyPanel.title = whyPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    whyPanel.title:SetPoint("TOPLEFT", 10, -10)
    whyPanel.title:SetWidth(236)
    whyPanel.title:SetJustifyH("LEFT")
    whyPanel.title:SetWordWrap(false)

    local whyScroll = CreateFrame("ScrollFrame", nil, whyPanel)
    whyScroll:SetPoint("TOPLEFT", 10, -30)
    whyScroll:SetPoint("BOTTOMRIGHT", -10, 34)
    whyScroll:EnableMouseWheel(true)
    whyScroll:SetClipsChildren(true)

    local equipBtn = UI.CreateButton(whyPanel, 106, 22, "Equip Item", function(self)
        if self._bag and self._slot then
            EquipBagSlotSafe(self._bag, self._slot, self._targetSlotID, self._pairBag, self._pairSlot, self._pairTargetSlotID)
        end
    end)
    equipBtn:SetPoint("BOTTOMRIGHT", -10, 6)
    equipBtn:Hide()
    whyPanel.equipBtn = equipBtn

    local whyChild = CreateFrame("Frame", nil, whyScroll)
    whyChild:SetSize(236, 180)
    whyScroll:SetScrollChild(whyChild)
    whyScroll:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        local maxScroll = math.max(0, (whyChild:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maxScroll, cur - (delta * 24))))
    end)
    UI.AttachScrollbar(whyScroll, whyChild, 6)

    whyPanel.body = whyChild:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    whyPanel.body:SetPoint("TOPLEFT", 0, 0)
    whyPanel.body:SetWidth(234)
    whyPanel.body:SetJustifyH("LEFT")
    whyPanel.body:SetSpacing(3)

    -- Interactive hoverable & Shift-clickable Enchant link rows (Best + Budget)
    whyPanel.enchBtns = {}
    for i = 1, 2 do
        local eb = CreateFrame("Button", nil, whyChild, "BackdropTemplate")
        eb:SetSize(232, 30)
        UI.StyleBox(eb, nil, nil, "ELEVATED")

        eb.topLeft = eb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        eb.topLeft:SetPoint("TOPLEFT", 6, -3)
        eb.topLeft:SetWidth(182); eb.topLeft:SetJustifyH("LEFT"); eb.topLeft:SetWordWrap(false)

        eb.topRight = eb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        eb.topRight:SetPoint("TOPRIGHT", -6, -3)

        eb.subLine = eb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        eb.subLine:SetPoint("BOTTOMLEFT", 6, 3)
        eb.subLine:SetWidth(220); eb.subLine:SetJustifyH("LEFT"); eb.subLine:SetWordWrap(false)

        eb:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
            local rec = self._rec
            if not rec then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            local srcHint = GSF.EnchantDB and GSF.EnchantDB.GetSourceHint and GSF.EnchantDB.GetSourceHint(rec) or "Enchanting"
            -- Real Classic/Forever items (< 240000: Formulas, Librams, ZG Idols, Scopes) use live SetItemByID;
            -- Forever PTR-Only vellum placeholders (>= 240000) use live SetSpellByID instead.
            local isPtrPlaceholder = (not rec.item) or (rec.item <= 0) or (rec.item >= 240000)
            local shown = false
            if (not isPtrPlaceholder) and GameTooltip.SetItemByID then
                shown = pcall(GameTooltip.SetItemByID, GameTooltip, rec.item)
            end
            if (not shown) and rec.sp and rec.sp > 0 and GameTooltip.SetSpellByID then
                shown = pcall(GameTooltip.SetSpellByID, GameTooltip, rec.sp)
            end
            if not shown then
                GameTooltip:SetText(rec.n or "Enchant", 1, 1, 1)
            end
            local stTxt = GSF.EnchantDB and GSF.EnchantDB.FormatStats and GSF.EnchantDB.FormatStats(rec) or ""
            GameTooltip:AddLine(" ")
            if stTxt ~= "" then
                GameTooltip:AddLine("Stats: " .. stTxt, 0.25, 0.92, 0.62)
            end
            GameTooltip:AddLine("Source: " .. srcHint, 0.96, 0.82, 0.36)
            GameTooltip:AddLine(isPtrPlaceholder and "Shift-Click to paste name in Chat / AH" or "Shift-Click to link in Chat / Auction House", 0.62, 0.68, 0.76)
            GameTooltip:Show()
        end)
        eb:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
            GameTooltip:Hide()
        end)
        eb:SetScript("OnClick", function(self)
            local rec = self._rec
            if not rec then return end
            local isPtrPlaceholder = (not rec.item) or (rec.item <= 0) or (rec.item >= 240000)
            if not isPtrPlaceholder then
                local link = select(2, GSF.API.GetItemInfo(rec.item))
                if link then
                    UI.HandleItemLinkClick(link)
                    return
                else
                    GSF.API.RequestLoadItemDataByID(rec.item)
                end
            end
            -- For PTR-placeholder vellums or uncached items, insert clean plain text on Shift-Click (never a broken spell: link!)
            if IsShiftKeyDown and IsShiftKeyDown() and rec.n then
                local editBox = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
                if editBox and editBox:IsShown() then
                    editBox:Insert(rec.n)
                elseif ChatEdit_InsertLink then
                    ChatEdit_InsertLink(rec.n)
                end
            end
        end)
        eb:Hide()
        whyPanel.enchBtns[i] = eb
    end

    whyPanel.scroll = whyScroll
    whyPanel.scrollChild = whyChild
    f.whyPanel = whyPanel

    -- Right Column: Upgrades Card with sleek full-width underline tab bar (Bags | Bank | Alts)
    local bagsPanel = CreateFrame("Frame", nil, gearContainer, "BackdropTemplate")
    bagsPanel:SetPoint("TOPLEFT", whyPanel, "BOTTOMLEFT", 0, -10)
    bagsPanel:SetPoint("BOTTOMRIGHT", -12, 12)
    bagsPanel:SetClipsChildren(true)
    UI.StyleBox(bagsPanel, nil, nil, "PANEL")

    local tabBar = CreateFrame("Frame", nil, bagsPanel)
    tabBar:SetPoint("TOPLEFT", 6, -4)
    tabBar:SetPoint("TOPRIGHT", -6, -4)
    tabBar:SetHeight(24)

    local tabDivider = tabBar:CreateTexture(nil, "ARTWORK")
    tabDivider:SetHeight(1)
    tabDivider:SetPoint("BOTTOMLEFT", 0, 0)
    tabDivider:SetPoint("BOTTOMRIGHT", 0, 0)
    tabDivider:SetColorTexture(1, 1, 1, 0.10)

    local function CreateUpgradeTab(key, label, idx)
        local btn = CreateFrame("Button", nil, tabBar)
        btn:SetSize(80, 24)
        btn:SetPoint("TOPLEFT", (idx - 1) * 82, 0)

        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints()
        btn.bg:Hide()

        btn.underline = btn:CreateTexture(nil, "OVERLAY")
        btn.underline:SetPoint("BOTTOMLEFT", 4, 0)
        btn.underline:SetPoint("BOTTOMRIGHT", -4, 0)
        btn.underline:SetHeight(2)
        btn.underline:Hide()

        btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        btn.label:SetPoint("CENTER", 0, 1)
        btn.label:SetText(label)

        btn:SetScript("OnEnter", function(self)
            if not self._isActive then
                self.bg:SetColorTexture(1, 1, 1, 0.06)
                self.bg:Show()
            end
        end)
        btn:SetScript("OnLeave", function(self)
            if not self._isActive then
                if self._hasUpgrades then
                    self.bg:SetColorTexture(0.14, 0.72, 0.48, 0.12)
                    self.bg:Show()
                else
                    self.bg:Hide()
                end
            end
        end)
        btn:SetScript("OnClick", function()
            if activeUpgradeSource ~= key then
                activeUpgradeSource = key
                UI.ClearGearSelection()
                UI.RefreshGearTab(false)
            end
        end)
        return btn
    end

    f.bagsTabBtn = CreateUpgradeTab("BAGS", "Bags", 1)
    f.bankTabBtn = CreateUpgradeTab("BANK", "Bank", 2)
    f.altsTabBtn = CreateUpgradeTab("ALTS", "Alts", 3)

    f.noUpgradesText = bagsPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.noUpgradesText:SetPoint("TOPLEFT", 10, -34)
    f.noUpgradesText:SetWidth(240)
    f.noUpgradesText:SetJustifyH("LEFT")
    f.noUpgradesText:SetText(GSF.ColorText("Nothing better in your bags right now.", GSF.COLORS.MUTED_HEX))

    local bagsScroll = CreateFrame("ScrollFrame", nil, bagsPanel)
    bagsScroll:SetPoint("TOPLEFT", 10, -32)
    bagsScroll:SetPoint("BOTTOMRIGHT", -10, 8)
    bagsScroll:EnableMouseWheel(true)
    bagsScroll:SetClipsChildren(true)

    local bagsChild = CreateFrame("Frame", nil, bagsScroll)
    bagsChild:SetSize(236, 120)
    bagsScroll:SetScrollChild(bagsChild)
    bagsScroll:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        local maxScroll = math.max(0, (bagsChild:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maxScroll, cur - (delta * 26))))
    end)
    UI.AttachScrollbar(bagsScroll, bagsChild, 6)

    f.bagsPanel = bagsPanel
    f.bagsScroll = bagsScroll
    f.bagsScrollChild = bagsChild
    f.bagRows = {}
end

-- =============================================================================
-- INTERACTIVE 1-60 PROGRESSION SCALE & SLOT AUDIT MODAL
-- =============================================================================
local scaleModal = nil
local selectedMilestoneIdx = nil

local function RenderMilestoneDetails(rd, idx)
    if not scaleModal or not rd or not rd.milestones then return end
    idx = idx or 1
    local m = rd.milestones[idx]
    if not m then return end
    selectedMilestoneIdx = idx

    for i, node in ipairs(scaleModal.nodes) do
        if i == idx then
            UI.StyleBox(node, GSF.COLORS.TAB_ACTIVE_BG, GSF.COLORS.ACCENT, nil, true)
        elseif m and rd.level >= (rd.milestones[i] and rd.milestones[i].lvl or 99) then
            UI.StyleBox(node, GSF.COLORS.BG_ELEVATED, GSF.COLORS.BORDER, nil, true)
        else
            UI.StyleBox(node, GSF.COLORS.BG_PANEL, GSF.COLORS.BORDER, nil, true)
        end
    end

    scaleModal.mTitle:SetText(
        GSF.ColorText(m.label .. " Benchmark", GSF.COLORS.ACCENT_HEX)
        .. GSF.ColorText("  •  Your current gear: ", GSF.COLORS.MUTED_HEX)
        .. GSF.ColorText(m.relPct .. "% of target", (m.relPct >= 80 and GSF.COLORS.GREEN_HEX) or (m.relPct >= 55 and GSF.COLORS.YELLOW_HEX) or GSF.COLORS.WHITE_HEX)
    )
    scaleModal.mDesc:SetText(GSF.ColorText(m.desc, GSF.COLORS.WHITE_HEX))

    local statLine = string.format(
        "Typical Rare Gear:  Chest Stats ~%d  •  1H %.1f DPS  •  2H %.1f DPS  •  Ranged %.1f DPS",
        math.floor(m.primChest + 0.5), m.dps1h, m.dps2h, m.dpsRanged
    )
    if (m.spChest or 0) >= 4 then
        statLine = statLine .. string.format("\nCaster / Healer Major Slot:  ~%d Spell Power  /  ~%d Healing Power", math.floor(m.spChest + 0.5), math.floor(m.healChest + 0.5))
    end
    scaleModal.mStats:SetText(GSF.ColorText(statLine, GSF.COLORS.MUTED_HEX))
end

function UI.RefreshReadinessModal(rd)
    if not scaleModal or not scaleModal:IsShown() or not rd then return end
    scaleModal._rd = rd

    if rd.isPvP and rd.bgPct then
        scaleModal.headerSummary:SetText(
            GSF.ColorText(string.format("Open World (Lvl %d): %d%% (%s)", rd.level, rd.pct, rd.tierLabel), rd.tierHex)
            .. GSF.ColorText("   •   ", GSF.COLORS.MUTED_HEX)
            .. GSF.ColorText(string.format("BG %s: %d%% (%s)", rd.bgLabel, rd.bgPct, rd.bgTierLabel), rd.bgTierHex)
        )
        if scaleModal.subNote then
            if rd.bgLevelGap and rd.bgLevelGap >= 3 then
                scaleModal.subNote:SetText(GSF.ColorText(string.format("BG Note: You are %d levels below the Lvl %d bracket cap (higher-level foes resist/dodge more).", rd.bgLevelGap, rd.bgMax), GSF.COLORS.YELLOW_HEX))
            else
                scaleModal.subNote:SetText(GSF.ColorText("PvP-weighted (Stamina & burst) — click any milestone below to inspect the 1–60 curve.", GSF.COLORS.MUTED_HEX))
            end
        end
    else
        scaleModal.headerSummary:SetText(
            GSF.ColorText(string.format("Level %d  •  %d%% (%s)", rd.level, rd.pct, rd.tierLabel), rd.tierHex)
            .. GSF.ColorText("   •   Feels like: ", GSF.COLORS.MUTED_HEX)
            .. GSF.ColorText(rd.equivLabel .. " gear", GSF.COLORS.WHITE_HEX)
        )
        if scaleModal.subNote then
            scaleModal.subNote:SetText(GSF.ColorText("Private & spec-normalized — click any milestone below to inspect the 1–60 curve.", GSF.COLORS.MUTED_HEX))
        end
    end
    if scaleModal.scorePill then
        scaleModal.scorePill.label:SetText(GSF.ColorText(string.format("Score: %.1f pts", rd.equippedTotal or 0), GSF.COLORS.MUTED_HEX))
    end

    -- Update 1-60 horizontal track fill (1..65 mapped onto 456px)
    local trackFrac = math.max(0.02, math.min(1.0, (rd.level - 1) / 64))
    scaleModal.trackFill:SetWidth(math.max(8, 456 * trackFrac))
    local rgb = rd.tierRGB or { 0.28, 0.78, 0.96 }
    scaleModal.trackFill:SetColorTexture(rgb[1], rgb[2], rgb[3], 0.85)

    -- Pick closest milestone on first open
    if not selectedMilestoneIdx then
        local bestI, bestDist = 1, 999
        for i, m in ipairs(rd.milestones) do
            local d = math.abs(m.lvl - rd.level)
            if d < bestDist then bestDist = d; bestI = i end
        end
        selectedMilestoneIdx = bestI
    end
    RenderMilestoneDetails(rd, selectedMilestoneIdx)

    -- Populate bottom 3 lagging slots
    local lagging = rd.laggingSlots or {}
    scaleModal.noLagText:SetShown(#lagging == 0)
    for i = 1, 3 do
        local row = scaleModal.lagRows[i]
        local sa = lagging[i]
        if sa then
            local pInt = math.floor(sa.pct + 0.5)
            local pHex = (pInt < 45 and GSF.COLORS.RED_HEX) or GSF.COLORS.YELLOW_HEX
            row.nameText:SetText(
                GSF.ColorText(sa.name, GSF.COLORS.WHITE_HEX)
                .. GSF.ColorText("  (" .. (sa.equippedName or "Empty Slot") .. ")", GSF.COLORS.MUTED_HEX)
            )
            row.pctText:SetText(GSF.ColorText(pInt .. "% of Lvl " .. rd.level, pHex))
            row._filterKey = sa.filter
            row:Show()
        else
            row:Hide()
        end
    end

    if scaleModal.enchantNote and GSF.EnchantDB and GSF.EnchantDB.GetMissingEnchantSummary then
        local mCnt, mGain = GSF.EnchantDB.GetMissingEnchantSummary(rd.mode, GSF.GetActiveSpec())
        if mCnt and mCnt > 0 then
            scaleModal.enchantNote:SetText(GSF.ColorText(
                string.format("Tip: %d worthwhile slot(s) have no enchant (up to +%.0f pts — click any slot on Gear tab to see best enchants).", mCnt, mGain),
                GSF.COLORS.ACCENT_HEX
            ))
            scaleModal.enchantNote:Show()
        else
            scaleModal.enchantNote:Hide()
        end
    end
end

function UI.ShowReadinessScaleModal(rd)
    rd = rd or (GSF.Readiness and GSF.Readiness.EvaluatePlayer())
    if not rd then return end

    if not scaleModal then
        local m = CreateFrame("Frame", "GearSimForeverScaleModal", UIParent, "BackdropTemplate")
        m:SetSize(520, 444)
        m:SetPoint("CENTER")
        m:SetFrameStrata("DIALOG")
        m:SetToplevel(true)
        m:SetClampedToScreen(true)
        m:EnableMouse(true)
        m:SetMovable(true)
        m:RegisterForDrag("LeftButton")
        m:SetScript("OnDragStart", m.StartMoving)
        m:SetScript("OnDragStop", m.StopMovingOrSizing)
        UI.StyleBox(m, nil, nil, "DARK")
        tinsert(UISpecialFrames, "GearSimForeverScaleModal")

        local title = m:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -14)
        title:SetText(GSF.ColorText("1–60 Gear Readiness Scale", GSF.COLORS.ACCENT_HEX))

        local closeBtn = UI.CreateButton(m, 26, 22, "X", function() m:Hide() end)
        closeBtn:SetPoint("TOPRIGHT", -12, -12)

        local scorePill = CreateFrame("Frame", nil, m, "BackdropTemplate")
        scorePill:SetSize(116, 22)
        scorePill:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
        scorePill:EnableMouse(true)
        UI.StyleBox(scorePill, nil, nil, "PANEL")
        scorePill.label = scorePill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        scorePill.label:SetPoint("CENTER")
        scorePill.label:SetText(GSF.ColorText("Score: --", GSF.COLORS.MUTED_HEX))
        scorePill:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("Active Profile Score", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
            GameTooltip:AddLine("Sum of your equipped items' weighted stat points for your current spec & mode.", 0.86, 0.90, 0.94, true)
            GameTooltip:AddLine("Different specs use different stat anchors (e.g. Spell Power = 1.0 vs Attack Power = 1.0), so this number is for tracking your own upgrades — not comparing across classes.", 0.68, 0.74, 0.82, true)
            GameTooltip:Show()
        end)
        scorePill:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
            GameTooltip:Hide()
        end)
        m.scorePill = scorePill

        m.headerSummary = m:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        m.headerSummary:SetPoint("TOPLEFT", 16, -38)
        m.headerSummary:SetWidth(488)
        m.headerSummary:SetJustifyH("LEFT")

        local subNote = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        subNote:SetPoint("TOPLEFT", 16, -56)
        subNote:SetWidth(488)
        subNote:SetJustifyH("LEFT")
        subNote:SetText(GSF.ColorText("Private & spec-normalized — click any milestone below to inspect the 1–60 curve.", GSF.COLORS.MUTED_HEX))
        m.subNote = subNote

        -- 1-60 Track Bar
        local trackBg = CreateFrame("Frame", nil, m, "BackdropTemplate")
        trackBg:SetPoint("TOPLEFT", 32, -84)
        trackBg:SetSize(456, 6)
        UI.StyleBox(trackBg, nil, nil, "PANEL")

        m.trackFill = trackBg:CreateTexture(nil, "ARTWORK")
        m.trackFill:SetPoint("TOPLEFT", 1, -1)
        m.trackFill:SetPoint("BOTTOMLEFT", 1, 1)
        m.trackFill:SetWidth(100)
        m.trackFill:SetColorTexture(0.28, 0.78, 0.96, 0.85)

        -- 7 Clickable Milestone Nodes
        m.nodes = {}
        local shorts = { "10", "20", "30", "40", "50", "60", "Raid" }
        for i = 1, 7 do
            local node = CreateFrame("Button", nil, m, "BackdropTemplate")
            node:SetSize(56, 24)
            local x = 20 + ((i - 1) * 70)
            node:SetPoint("TOPLEFT", x, -98)
            UI.StyleBox(node, nil, nil, "PANEL")
            node.label = node:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            node.label:SetPoint("CENTER")
            node.label:SetText(shorts[i])
            node:SetScript("OnClick", function()
                RenderMilestoneDetails(m._rd, i)
            end)
            m.nodes[i] = node
        end

        -- Milestone Inspector Card
        local mCard = CreateFrame("Frame", nil, m, "BackdropTemplate")
        mCard:SetPoint("TOPLEFT", 16, -134)
        mCard:SetPoint("TOPRIGHT", -16, -134)
        mCard:SetHeight(94)
        UI.StyleBox(mCard, nil, nil, "PANEL")

        m.mTitle = mCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        m.mTitle:SetPoint("TOPLEFT", 12, -10)
        m.mTitle:SetWidth(464)
        m.mTitle:SetJustifyH("LEFT")

        m.mDesc = mCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        m.mDesc:SetPoint("TOPLEFT", 12, -30)
        m.mDesc:SetWidth(464)
        m.mDesc:SetJustifyH("LEFT")

        m.mStats = mCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        m.mStats:SetPoint("TOPLEFT", 12, -48)
        m.mStats:SetWidth(464)
        m.mStats:SetJustifyH("LEFT")
        m.mStats:SetSpacing(3)

        -- Lagging Slots Section
        local lagHdr = m:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        lagHdr:SetPoint("TOPLEFT", 16, -242)
        lagHdr:SetText(GSF.ColorText("Slots Most Behind Your Level", GSF.COLORS.WHITE_HEX))

        m.noLagText = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        m.noLagText:SetPoint("TOPLEFT", 16, -268)
        m.noLagText:SetText(GSF.ColorText("All active slots are keeping up nicely with your level!", GSF.COLORS.GREEN_HEX))
        m.noLagText:Hide()

        m.lagRows = {}
        for i = 1, 3 do
            local row = CreateFrame("Frame", nil, m, "BackdropTemplate")
            row:SetPoint("TOPLEFT", 16, -266 - ((i - 1) * 40))
            row:SetPoint("TOPRIGHT", -16, -266 - ((i - 1) * 40))
            row:SetHeight(34)
            UI.StyleBox(row, nil, nil, "PANEL")

            row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.nameText:SetPoint("LEFT", 10, 0)
            row.nameText:SetWidth(275)
            row.nameText:SetJustifyH("LEFT")
            row.nameText:SetWordWrap(false)

            row.pctText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.pctText:SetPoint("RIGHT", -114, 0)

            row.findBtn = UI.CreateButton(row, 96, 22, "Find Upgrades", function()
                m:Hide()
                if UI.JumpToSlotUpgrades then UI.JumpToSlotUpgrades(row._filterKey) end
            end)
            row.findBtn:SetPoint("RIGHT", -8, 0)

            row:Hide()
            m.lagRows[i] = row
        end

        local foot = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        foot:SetPoint("BOTTOMLEFT", 16, 12)
        foot:SetText(GSF.ColorText("Tiers: Catching Up (<45%) • Quest (45%) • Dungeon (65%) • Well-Geared (80%) • Ahead (95%+)", GSF.COLORS.MUTED_HEX))

        local eNote = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        eNote:SetPoint("BOTTOMLEFT", 16, 26)
        eNote:SetWidth(488); eNote:SetJustifyH("LEFT")
        eNote:Hide()
        m.enchantNote = eNote

        scaleModal = m
    end

    selectedMilestoneIdx = nil
    scaleModal:Show()
    UI.RefreshReadinessModal(rd)
end

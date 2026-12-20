-- GearSimForever: Bag Upgrade Arrows, Quest Reward Highlights, Group Loot Roll Badges & Minimap Button
-- Hardened: pure OVERLAY textures (no heavy BackdropTemplate on bag buttons), coalesced refreshes, drag-only OnUpdate.
local _, GSF = ...

GSF.Overlays = {}
local OV = GSF.Overlays

-- Shared helper for 2px OVERLAY edge borders (optionally anchored to a sub-region like btn.Icon)
local function CreateEdgeTextures(parent, inset, thickness, anchorTarget)
    inset = inset or 0
    thickness = thickness or 2
    local target = anchorTarget or parent
    local t = parent:CreateTexture(nil, "OVERLAY", nil, 6)
    t:SetHeight(thickness); t:SetPoint("TOPLEFT", target, "TOPLEFT", inset, -inset); t:SetPoint("TOPRIGHT", target, "TOPRIGHT", -inset, -inset)
    local b = parent:CreateTexture(nil, "OVERLAY", nil, 6)
    b:SetHeight(thickness); b:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", inset, inset); b:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -inset, inset)
    local l = parent:CreateTexture(nil, "OVERLAY", nil, 6)
    l:SetWidth(thickness); l:SetPoint("TOPLEFT", target, "TOPLEFT", inset, -inset); l:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", inset, inset)
    local r = parent:CreateTexture(nil, "OVERLAY", nil, 6)
    r:SetWidth(thickness); r:SetPoint("TOPRIGHT", target, "TOPRIGHT", -inset, -inset); r:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -inset, inset)
    t:Hide(); b:Hide(); l:Hide(); r:Hide()
    return { t, b, l, r }
end

local function SetEdgesColor(edges, r, g, b, a, show)
    for _, e in ipairs(edges) do
        if show then
            e:SetColorTexture(r, g, b, a)
            e:Show()
        else
            e:Hide()
        end
    end
end

-- =============================================================================
-- 1. BAG UPGRADE ARROWS (Coalesced, Lightweight Textures, Reuses FindBagUpgrades)
-- =============================================================================
local bagArrowCache = {} -- [button] = { edges, badgeBg, arrow, warnBg, warnText }
local sellGuardOverlays = {} -- [button] = transparent pre-sell guard overlay Button (only shown at merchants out of combat)
local confirmedSellLinks = {} -- [link] = true for the current merchant visit
local bagRefreshScheduled = false

local function HideAllSellGuardOverlays()
    for _, ov in pairs(sellGuardOverlays) do
        ov:Hide()
    end
end

local function HideSellGuardOverlay(button)
    local ov = sellGuardOverlays[button]
    if ov then ov:Hide() end
end

local function SellBagSlotDirectly(bag, slot)
    if not bag or not slot or InCombatLockdown() then return end
    if C_Container and C_Container.UseContainerItem then
        C_Container.UseContainerItem(bag, slot)
    elseif UseContainerItem then
        UseContainerItem(bag, slot)
    end
end

local function PickupBagSlotDirectly(bag, slot)
    if not bag or not slot or InCombatLockdown() then return end
    if C_Container and C_Container.PickupContainerItem then
        C_Container.PickupContainerItem(bag, slot)
    elseif PickupContainerItem then
        PickupContainerItem(bag, slot)
    end
end

local function GetOrCreateSellGuardOverlay(button)
    local ov = sellGuardOverlays[button]
    if ov then return ov end

    ov = CreateFrame("Button", nil, button)
    ov:SetAllPoints(button)
    ov:SetFrameLevel((button:GetFrameLevel() or 1) + 6)
    ov:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ov:Hide()

    ov:SetScript("OnEnter", function(self)
        if not self._bag or not self._slot then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetBagItem(self._bag, self._slot)
        GameTooltip:Show()
    end)
    ov:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    ov:SetScript("OnClick", function(self, mouseBtn)
        local bag, slot = self._bag, self._slot
        if not bag or not slot then return end
        local link = GSF.API.GetContainerItemLink(bag, slot)
        if not link then
            self:Hide()
            return
        end

        if mouseBtn == "LeftButton" then
            if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
                ChatEdit_InsertLink(link)
            elseif IsModifiedClick and IsModifiedClick("DRESSUP") and DressUpItemLink then
                DressUpItemLink(link)
            else
                PickupBagSlotDirectly(bag, slot)
            end
            return
        end

        -- Right-Click at merchant: allow repair mode or already-confirmed sales, otherwise block & prompt BEFORE selling!
        if (InRepairMode and InRepairMode()) or confirmedSellLinks[link] then
            SellBagSlotDirectly(bag, slot)
            return
        end
        if not (MerchantFrame and MerchantFrame:IsShown()) then
            self:Hide()
            return
        end
        StaticPopup_Show("GSF_SELL_GUARD", link, self._reason or "Upgrade", {
            bag = bag,
            slot = slot,
            link = link,
            overlay = self,
        })
    end)

    sellGuardOverlays[button] = ov
    return ov
end

local function GetOrCreateBagArrow(button)
    local entry = bagArrowCache[button]
    if entry then return entry end

    local edges = CreateEdgeTextures(button, 0, 2)

    local badgeBg = button:CreateTexture(nil, "OVERLAY", nil, 6)
    badgeBg:SetSize(16, 16)
    badgeBg:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    badgeBg:SetColorTexture(0.04, 0.16, 0.10, 0.90)
    badgeBg:Hide()

    local arrow = button:CreateTexture(nil, "OVERLAY", nil, 7)
    arrow:SetSize(15, 15)
    arrow:SetPoint("CENTER", badgeBg, "CENTER", 0, 1)
    arrow:SetTexture("Interface\\Buttons\\Arrow-Up-Up")
    arrow:SetVertexColor(0.25, 1.00, 0.62, 1.0)
    arrow:Hide()

    -- Subtle bottom-right "!" warning badge when equipping would break an active 2pc+ set bonus
    local warnBg = button:CreateTexture(nil, "OVERLAY", nil, 6)
    warnBg:SetSize(13, 13)
    warnBg:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    warnBg:SetColorTexture(0.22, 0.15, 0.02, 0.94)
    warnBg:Hide()

    local warnText = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    warnText:SetPoint("CENTER", warnBg, "CENTER", 0, 0)
    warnText:SetText("|cffffd147!|r")
    warnText:Hide()

    entry = { edges = edges, badgeBg = badgeBg, arrow = arrow, warnBg = warnBg, warnText = warnText }
    bagArrowCache[button] = entry
    return entry
end

local function HideBagArrow(button)
    local entry = bagArrowCache[button]
    if entry then
        SetEdgesColor(entry.edges, 0, 0, 0, 0, false)
        entry.badgeBg:Hide()
        entry.arrow:Hide()
        if entry.warnBg then entry.warnBg:Hide() end
        if entry.warnText then entry.warnText:Hide() end
    end
end

local function IsBagSlotBound(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bag, slot)
        if info and info.isBound ~= nil then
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

local BOE_QUALITY_META = {
    [2] = { label = "Uncommon", hex = "1eff00" },
    [3] = { label = "Rare",     hex = "0070dd" },
    [4] = { label = "Epic",     hex = "a335ee" },
    [5] = { label = "Legendary",hex = "ff8000" },
}

local function DoRefreshBagArrows()
    bagRefreshScheduled = false
    local arrowsEnabled = (not GearSimForeverDB) or (GearSimForeverDB.showBagArrows ~= false)
    local merchantOpen = (MerchantFrame and MerchantFrame:IsShown()) and (not InCombatLockdown())
    local guardUpgrades = merchantOpen and (not GearSimForeverDB or GearSimForeverDB.sellGuard ~= false)
    local boeMinQ = (GearSimForeverDB and tonumber(GearSimForeverDB.sellGuardBoEMinQuality)) or 0
    local guardBoE = merchantOpen and (boeMinQ >= 2)
    local guardActive = guardUpgrades or guardBoE

    if not guardActive then
        HideAllSellGuardOverlays()
    end

    -- Build O(1) upgrade lookup keyed by "bag:slot":
    -- "NOW" = equippable upgrade (emerald green), "FUTURE" = higher-level upgrade (amber/gold),
    -- "OFFSPEC" = tracked off-spec upgrade (violet)
    local upgradeSlots = {}
    local setBreakSlots = {}
    local guardReasons = {}
    if arrowsEnabled or guardUpgrades then
        local mode = GSF.GetActiveMode()
        local specKey = GSF.GetActiveSpec()
        local offSpecTarget = GSF.GetOffSpecTarget and GSF.GetOffSpecTarget() or "OFF"
        local upgrades = GSF.Scorer.FindBagUpgrades(mode, specKey)
        for _, u in ipairs(upgrades) do
            if u.bag and u.slot then
                local k = u.bag .. ":" .. u.slot
                upgradeSlots[k] = "NOW"
                if u.comparison and u.comparison.breaksSet then
                    setBreakSlots[k] = true
                end
                if guardUpgrades and u.comparison then
                    local pctStr = u.comparison.pct and (" (" .. GSF.FormatSigned(u.comparison.pct, 1) .. "%)") or ""
                    guardReasons[k] = string.format("|cff38f294Main-Spec Upgrade (%s pts%s)|r", GSF.FormatSigned(u.comparison.delta, 1), pctStr)
                end
            end
        end
        local pLvl = GSF.GetPlayerLevel()
        for _, bagEntry in ipairs(GSF.Scorer.GetBagItems()) do
            local key = bagEntry.bag and bagEntry.slot and (bagEntry.bag .. ":" .. bagEntry.slot)
            local it = bagEntry.item
            if key and not upgradeSlots[key] and it then
                if it.reqLevel and it.reqLevel > pLvl then
                    if GSF.StatExtractor.CanPlayerEquip(it, true) then
                        local cmp = GSF.Scorer.CompareItem(it.link, mode, specKey, true, bagEntry.bag, bagEntry.slot)
                        if cmp and cmp.verdict == "UPGRADE" then
                            upgradeSlots[key] = "FUTURE"
                            if cmp.breaksSet then setBreakSlots[key] = true end
                            if guardUpgrades then
                                guardReasons[key] = string.format("|cffffcc40Higher-Level Upgrade (Req Lvl %d, %s pts)|r", it.reqLevel, GSF.FormatSigned(cmp.delta, 1))
                            end
                        elseif offSpecTarget ~= "OFF" and GSF.Scorer.CheckOffSpecUpgrade then
                            local osUp = GSF.Scorer.CheckOffSpecUpgrade(it.link, bagEntry.bag, bagEntry.slot, true)
                            if osUp then
                                upgradeSlots[key] = "OFFSPEC"
                                if osUp.breaksSet then setBreakSlots[key] = true end
                                if guardUpgrades then
                                    guardReasons[key] = string.format("|cffb88cffHigher-Level Off-Spec Upgrade (%s, Req Lvl %d, %s pts)|r", osUp.label or "Off-Spec", it.reqLevel, GSF.FormatSigned(osUp.delta, 1))
                                end
                            end
                        end
                    end
                elseif offSpecTarget ~= "OFF" and GSF.Scorer.CheckOffSpecUpgrade then
                    if GSF.StatExtractor.CanPlayerEquip(it, false) then
                        local osUp = GSF.Scorer.CheckOffSpecUpgrade(it.link, bagEntry.bag, bagEntry.slot, false)
                        if osUp then
                            upgradeSlots[key] = "OFFSPEC"
                            if osUp.breaksSet then setBreakSlots[key] = true end
                            if guardUpgrades then
                                guardReasons[key] = string.format("|cffb88cffOff-Spec Upgrade (%s, %s pts)|r", osUp.label or "Off-Spec", GSF.FormatSigned(osUp.delta, 1))
                            end
                        end
                    end
                end
            end
        end

        -- Classic Bank slots (when BankFrame is open)
        if arrowsEnabled and GSF.Vault and GSF.Vault.IsBankOpen and GSF.Vault.IsBankOpen() then
            for _, bankEntry in ipairs(GSF.Vault.GetBankItems()) do
                local key = bankEntry.bag and bankEntry.slot and (bankEntry.bag .. ":" .. bankEntry.slot)
                local it = bankEntry.item
                if key and not upgradeSlots[key] and it then
                    if GSF.StatExtractor.CanPlayerEquip(it, false) then
                        local cmp = GSF.Scorer.CompareItem(it.link, mode, specKey, false, nil, nil)
                        if cmp and cmp.verdict == "UPGRADE" then
                            upgradeSlots[key] = "NOW"
                            if cmp.breaksSet then setBreakSlots[key] = true end
                        elseif offSpecTarget ~= "OFF" and GSF.Scorer.CheckOffSpecUpgrade then
                            local osUp = GSF.Scorer.CheckOffSpecUpgrade(it.link, nil, nil, false)
                            if osUp then
                                upgradeSlots[key] = "OFFSPEC"
                                if osUp.breaksSet then setBreakSlots[key] = true end
                            end
                        end
                    elseif it.reqLevel and it.reqLevel > pLvl and GSF.StatExtractor.CanPlayerEquip(it, true) then
                        local cmp = GSF.Scorer.CompareItem(it.link, mode, specKey, true, nil, nil)
                        if cmp and cmp.verdict == "UPGRADE" then
                            upgradeSlots[key] = "FUTURE"
                            if cmp.breaksSet then setBreakSlots[key] = true end
                        elseif offSpecTarget ~= "OFF" and GSF.Scorer.CheckOffSpecUpgrade then
                            local osUp = GSF.Scorer.CheckOffSpecUpgrade(it.link, nil, nil, true)
                            if osUp then
                                upgradeSlots[key] = "OFFSPEC"
                                if osUp.breaksSet then setBreakSlots[key] = true end
                            end
                        end
                    end
                end
            end
        end
    end

    local function UpdateBtn(button, bag, slot)
        if not button then return end
        local key = (bag and slot) and (bag .. ":" .. slot) or nil
        local kind = key and upgradeSlots[key] or nil
        if arrowsEnabled and kind == "NOW" then
            local entry = GetOrCreateBagArrow(button)
            SetEdgesColor(entry.edges, 0.22, 0.95, 0.58, 0.92, true)
            entry.badgeBg:SetColorTexture(0.04, 0.16, 0.10, 0.90)
            entry.arrow:SetVertexColor(0.25, 1.00, 0.62, 1.0)
            entry.badgeBg:Show()
            entry.arrow:Show()
            local warn = setBreakSlots[key] == true
            entry.warnBg:SetShown(warn)
            entry.warnText:SetShown(warn)
        elseif arrowsEnabled and kind == "FUTURE" then
            local entry = GetOrCreateBagArrow(button)
            SetEdgesColor(entry.edges, 0.96, 0.72, 0.18, 0.92, true)
            entry.badgeBg:SetColorTexture(0.20, 0.13, 0.03, 0.92)
            entry.arrow:SetVertexColor(1.00, 0.80, 0.25, 1.0)
            entry.badgeBg:Show()
            entry.arrow:Show()
            local warn = setBreakSlots[key] == true
            entry.warnBg:SetShown(warn)
            entry.warnText:SetShown(warn)
        elseif arrowsEnabled and kind == "OFFSPEC" then
            local entry = GetOrCreateBagArrow(button)
            SetEdgesColor(entry.edges, 0.72, 0.48, 1.00, 0.90, true)
            entry.badgeBg:SetColorTexture(0.14, 0.07, 0.22, 0.92)
            entry.arrow:SetVertexColor(0.78, 0.56, 1.00, 1.0)
            entry.badgeBg:Show()
            entry.arrow:Show()
            local warn = setBreakSlots[key] == true
            entry.warnBg:SetShown(warn)
            entry.warnText:SetShown(warn)
        else
            HideBagArrow(button)
        end

        -- Pre-sell guard overlay (only for player bags 0..NUM_BAG_SLOTS while MerchantFrame is open & out of combat)
        if guardActive and bag and slot and bag >= 0 and bag <= (NUM_BAG_SLOTS or 4) then
            local reason = key and guardReasons[key] or nil
            local link = GSF.API.GetContainerItemLink(bag, slot)
            if link and not confirmedSellLinks[link] then
                local _, _, quality, _, _, _, _, _, _, _, sellPrice, _, _, bindType = GSF.API.GetItemInfo(link)
                if not reason and guardBoE and bindType == 2 and quality and quality >= boeMinQ and not IsBagSlotBound(bag, slot) then
                    local qMeta = BOE_QUALITY_META[quality] or BOE_QUALITY_META[2]
                    reason = string.format("|cff%sUnbound %s BoE (Auction House)|r", qMeta.hex, qMeta.label)
                end
                if reason and sellPrice and sellPrice > 0 then
                    local ov = GetOrCreateSellGuardOverlay(button)
                    ov._bag = bag
                    ov._slot = slot
                    ov._reason = reason
                    ov:Show()
                else
                    HideSellGuardOverlay(button)
                end
            else
                HideSellGuardOverlay(button)
            end
        else
            HideSellGuardOverlay(button)
        end
    end

    if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() and ContainerFrameCombinedBags.EnumerateValidItems then
        for _, itemButton in ContainerFrameCombinedBags:EnumerateValidItems() do
            if itemButton.GetBagID and itemButton.GetID then
                UpdateBtn(itemButton, itemButton:GetBagID(), itemButton:GetID())
            end
        end
    end

    for i = 1, math.max(NUM_CONTAINER_FRAMES or 13, 13) do
        local frame = _G["ContainerFrame" .. i]
        if frame and frame:IsShown() then
            if frame.EnumerateValidItems then
                for _, itemButton in frame:EnumerateValidItems() do
                    if itemButton.GetBagID and itemButton.GetID then
                        UpdateBtn(itemButton, itemButton:GetBagID(), itemButton:GetID())
                    end
                end
            elseif frame.GetID then
                local bag = frame:GetID()
                local numSlots = GSF.API.GetContainerNumSlots(bag) or 0
                for j = 1, numSlots do
                    local btn = _G["ContainerFrame" .. i .. "Item" .. j]
                    if btn and btn.GetID then
                        UpdateBtn(btn, bag, btn:GetID())
                    end
                end
            end
        end
    end

    -- Classic Bank main slots (BankFrameItem1..28, bag = BANK_CONTAINER / -1)
    if BankFrame and BankFrame:IsShown() then
        local bankBagID = (Enum and Enum.BagIndex and Enum.BagIndex.Bank) or BANK_CONTAINER or -1
        local numBankSlots = GSF.API.GetContainerNumSlots(bankBagID) or 28
        for slot = 1, numBankSlots do
            local btn = _G["BankFrameItem" .. slot]
            if btn then
                UpdateBtn(btn, bankBagID, slot)
            end
        end
    end
end

function OV.RefreshBagArrows()
    if bagRefreshScheduled then return end
    bagRefreshScheduled = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0, DoRefreshBagArrows)
    else
        DoRefreshBagArrows()
    end
end

-- =============================================================================
-- 2. QUEST REWARD HIGHLIGHTS + HIGHEST VENDOR PRICE GOLD BADGE
-- =============================================================================
local questBadges = {}

local function GetOrCreateQuestBadge(btn)
    if questBadges[btn] then return questBadges[btn] end

    -- Minimal, zero-clutter icon-only markers anchored to btn.Icon:
    -- Green/gold border + top-left upgrade arrow + top-right vendor gold coin (no cramped numbers!).
    local iconTarget = btn.Icon or (btn.GetName and btn:GetName() and _G[btn:GetName() .. "IconTexture"]) or btn
    local edges = CreateEdgeTextures(btn, 0, 2, iconTarget)

    -- Top-left upgrade arrow
    local arrowBg = btn:CreateTexture(nil, "OVERLAY", nil, 6)
    arrowBg:SetSize(14, 14)
    arrowBg:SetPoint("TOPLEFT", iconTarget, "TOPLEFT", 1, -1)
    arrowBg:SetColorTexture(0.04, 0.14, 0.08, 0.85)
    arrowBg:Hide()

    local arrow = btn:CreateTexture(nil, "OVERLAY", nil, 7)
    arrow:SetSize(13, 13)
    arrow:SetPoint("CENTER", arrowBg, "CENTER", 0, 1)
    arrow:SetTexture("Interface\\Buttons\\Arrow-Up-Up")
    arrow:SetVertexColor(0.25, 1.00, 0.62, 1.0)
    arrow:Hide()

    -- Top-right gold coin for Highest Vendor Price (anchored to the reward box's top-right, not the icon!)
    local coinIcon = btn:CreateTexture(nil, "OVERLAY", nil, 7)
    coinIcon:SetSize(14, 14)
    coinIcon:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -5, -5)
    coinIcon:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
    coinIcon:Hide()

    questBadges[btn] = {
        edges = edges,
        arrowBg = arrowBg,
        arrow = arrow,
        coinIcon = coinIcon,
    }
    return questBadges[btn]
end

local function HideAllQuestBadges()
    for _, ui in pairs(questBadges) do
        SetEdgesColor(ui.edges, 0, 0, 0, 0, false)
        ui.arrowBg:Hide()
        ui.arrow:Hide()
        ui.coinIcon:Hide()
    end
end

-- Accurately locate the Quest Choice button even when guaranteed rewards/spells are also listed
local function GetQuestChoiceButton(choiceIdx)
    if QuestInfoRewardsFrame and QuestInfoRewardsFrame.RewardButtons then
        for _, btn in ipairs(QuestInfoRewardsFrame.RewardButtons) do
            if btn and btn:IsShown() and btn.type == "choice" and btn:GetID() == choiceIdx then
                return btn
            end
        end
    end
    return _G["QuestInfoRewardsFrameQuestInfoItem" .. choiceIdx] or _G["QuestInfoItem" .. choiceIdx]
end

function OV.RefreshQuestRewards(isRetry)
    HideAllQuestBadges()
    if GearSimForeverDB and GearSimForeverDB.showQuestLootHighlights == false then return end
    if not GetNumQuestChoices or not GetQuestItemLink then return end

    local numChoices = GetNumQuestChoices() or 0
    if numChoices <= 0 then return end

    local mode = GSF.GetActiveMode()
    local specKey = GSF.GetActiveSpec()
    local bestIdx, bestDelta = nil, 0.25
    local bestSellIdx, bestSellPrice = nil, 0
    local choiceResults = {}
    local hadMissingCache = false

    for i = 1, numChoices do
        local link = GetQuestItemLink("choice", i)
        if link then
            local itemName, _, _, _, _, _, _, _, _, _, sellPrice = GSF.API.GetItemInfo(link)
            if not itemName then
                hadMissingCache = true
            end
            sellPrice = sellPrice or 0
            if sellPrice > bestSellPrice then
                bestSellPrice = sellPrice
                bestSellIdx = i
            end

            local cmp = GSF.Scorer.CompareItem(link, mode, specKey, true)
            if cmp and cmp.verdict == "UPGRADE" then
                choiceResults[i] = cmp
                if cmp.delta > bestDelta then
                    bestDelta = cmp.delta
                    bestIdx = i
                end
            end
        else
            hadMissingCache = true
        end
    end

    if hadMissingCache and not isRetry and C_Timer and C_Timer.After then
        C_Timer.After(0.4, function() OV.RefreshQuestRewards(true) end)
    end

    for i, _ in pairs(choiceResults) do
        local btn = GetQuestChoiceButton(i)
        if btn then
            local ui = GetOrCreateQuestBadge(btn)
            if i == bestIdx then
                SetEdgesColor(ui.edges, 0.22, 0.95, 0.58, 1.0, true)
                ui.arrow:SetVertexColor(0.25, 1.00, 0.62, 1.0)
                ui.arrowBg:Show()
                ui.arrow:Show()
            else
                SetEdgesColor(ui.edges, 0.96, 0.79, 0.36, 0.85, true)
                ui.arrow:SetVertexColor(0.96, 0.82, 0.36, 1.0)
                ui.arrowBg:Show()
                ui.arrow:Show()
            end
        end
    end

    if numChoices >= 2 and bestSellIdx and bestSellPrice > 0 then
        local btn = GetQuestChoiceButton(bestSellIdx)
        if btn then
            local ui = GetOrCreateQuestBadge(btn)
            ui.coinIcon:Show()
            if not bestIdx then
                SetEdgesColor(ui.edges, 0.96, 0.78, 0.22, 0.85, true)
            end
        end
    end
end

-- =============================================================================
-- 3. GROUP LOOT ROLL (NEED / GREED) AUTO-SIZED UPGRADE & PARTY BADGES
-- =============================================================================
local lootBadges = {}

local function GetOrCreateLootBadge(frame)
    if lootBadges[frame] then return lootBadges[frame] end

    local pill = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    pill:SetSize(136, 18)
    pill:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 6, 2)
    pill:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
        insets   = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    pill:SetBackdropColor(0.06, 0.08, 0.11, 0.95)
    pill:SetBackdropBorderColor(0.22, 0.90, 0.62, 1.0)

    pill.text = pill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pill.text:SetPoint("CENTER")
    pill:Hide()

    lootBadges[frame] = pill
    return pill
end

local function ShowSizedPill(pill, text, r, g, b)
    pill:SetBackdropBorderColor(r, g, b, 1.0)
    pill.text:SetText(text)
    local w = math.max(96, (pill.text:GetStringWidth() or 100) + 16)
    pill:SetWidth(w)
    pill:Show()
end

function OV.RefreshLootRolls()
    if GearSimForeverDB and GearSimForeverDB.showQuestLootHighlights == false then
        for _, pill in pairs(lootBadges) do pill:Hide() end
        return
    end
    if not GetLootRollItemLink then return end

    for i = 1, (NUM_GROUP_LOOT_FRAMES or 4) do
        local frame = _G["GroupLootFrame" .. i]
        if frame and frame:IsShown() and frame.rollID then
            local link = GetLootRollItemLink(frame.rollID)
            local pill = GetOrCreateLootBadge(frame)
            if link then
                local itemID = GSF.StatExtractor.GetItemIDFromLink(link)
                local wish = GSF.IsWishlisted(itemID)
                local cmp = GSF.Scorer.CompareItem(link, GSF.GetActiveMode(), GSF.GetActiveSpec(), true)
                local partyUps = (GSF.PartySync and GSF.PartySync.FindPartyUpgrades) and GSF.PartySync.FindPartyUpgrades(link) or {}
                local hasParty = #partyUps > 0

                if cmp and cmp.verdict == "UPGRADE" then
                    local prefix = wish and "* WISH " or "UPGRADE "
                    local suffix = hasParty and " (+Party)" or ""
                    local hex = wish and GSF.COLORS.YELLOW_HEX or GSF.COLORS.GREEN_HEX
                    ShowSizedPill(pill, GSF.ColorText(prefix .. GSF.FormatSigned(cmp.delta, 1) .. suffix, hex),
                        wish and 1.0 or 0.22, wish and 0.82 or 0.90, wish and 0.0 or 0.62)
                elseif wish then
                    ShowSizedPill(pill, GSF.ColorText("* WISHLIST", GSF.COLORS.YELLOW_HEX), 1.0, 0.82, 0.0)
                elseif hasParty then
                    ShowSizedPill(pill, GSF.ColorText("Party: " .. partyUps[1].name .. " " .. GSF.FormatSigned(partyUps[1].delta, 1), GSF.COLORS.YELLOW_HEX), 0.96, 0.79, 0.36)
                else
                    pill:Hide()
                end
            else
                pill:Hide()
            end
        elseif frame and lootBadges[frame] then
            lootBadges[frame]:Hide()
        end
    end
end

-- =============================================================================
-- 4. OPTIONAL DRAGGABLE MINIMAP BUTTON (Drag-only OnUpdate — 0 idle CPU!)
-- =============================================================================
local minimapBtn = nil

local function UpdateMinimapPosition(angleDeg)
    if not minimapBtn or not Minimap then return end
    local rad = math.rad(angleDeg or 215)
    local radius = ((Minimap:GetWidth() or 140) / 2) + 8
    local x = math.cos(rad) * radius
    local y = math.sin(rad) * radius
    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function OV.RefreshMinimapButton()
    if not minimapBtn then return end
    local show = (not GearSimForeverDB) or (GearSimForeverDB.showMinimapButton ~= false)
    minimapBtn:SetShown(show)
end

local function OnMinimapDragUpdate()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale() or 1
    cx, cy = cx / scale, cy / scale
    local angle = math.deg(math.atan2(cy - my, cx - mx))
    GearSimForeverDB.minimapAngle = angle
    UpdateMinimapPosition(angle)
end

local function CreateMinimapButton()
    if minimapBtn or not Minimap then return end

    local btn = CreateFrame("Button", "GearSimForeverMinimapBtn", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(22, 22)
    bg:SetPoint("CENTER")
    bg:SetColorTexture(0.06, 0.08, 0.11, 0.92)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(19, 19)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", OnMinimapDragUpdate)
    end)
    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    btn:SetScript("OnClick", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
            local cur = GSF.GetActiveMode()
            local nextMode = (cur == "ST" and "AOE")
                          or (cur == "AOE" and "LEVELING")
                          or (cur == "LEVELING" and "PVP")
                          or "ST"
            GSF.SetActiveMode(nextMode)
            GSF.Print("Mode switched to: " .. nextMode)
        else
            if GSF.UI and GSF.UI.Toggle then GSF.UI.Toggle() end
        end
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(GSF.ColorText("GearSim Forever", GSF.COLORS.ACCENT_HEX))
        GameTooltip:AddLine("Left-Click: Open / Close Window", 0.85, 0.88, 0.93)
        GameTooltip:AddLine("Right-Click: Cycle ST / AoE / Leveling / PvP", 0.85, 0.88, 0.93)
        GameTooltip:AddLine("Drag: Move around Minimap", 0.65, 0.70, 0.78)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    minimapBtn = btn
    UpdateMinimapPosition(GearSimForeverDB and GearSimForeverDB.minimapAngle or 215)
    OV.RefreshMinimapButton()
end

-- =============================================================================
-- 5. ZERO-TAINT UPGRADE SELL GUARD (Pre-Sell Confirmation Popup)
-- =============================================================================
local function FindItemInBagsByLink(targetLink)
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local numSlots = GSF.API.GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
            if GSF.API.GetContainerItemLink(bag, slot) == targetLink then
                return bag, slot
            end
        end
    end
    return nil, nil
end

StaticPopupDialogs["GSF_SELL_GUARD"] = {
    text = "|cff1aa6b7GearSim Forever — Upgrade Sell Guard|r\n\n%s\n\nThis item is a %s.\nAre you sure you want to sell it?",
    button1 = "Keep Item",
    button2 = "Sell Anyway",
    OnAccept = function()
        -- Keep Item: sale was blocked before it ever happened!
    end,
    OnCancel = function(_, data, reason)
        if reason ~= "clicked" then return end
        if not data or not data.link then return end
        if not (MerchantFrame and MerchantFrame:IsShown()) or InCombatLockdown() then return end
        confirmedSellLinks[data.link] = true
        if data.overlay then data.overlay:Hide() end
        local b, s = data.bag, data.slot
        if not (b and s and GSF.API.GetContainerItemLink(b, s) == data.link) then
            b, s = FindItemInBagsByLink(data.link)
        end
        if b and s then
            SellBagSlotDirectly(b, s)
        end
    end,
    timeout = 0,
    whileDead = false,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- =============================================================================
-- EVENT WIRING
-- =============================================================================
local ovFrame = CreateFrame("Frame")
ovFrame:RegisterEvent("QUEST_COMPLETE")
ovFrame:RegisterEvent("QUEST_DETAIL")
ovFrame:RegisterEvent("START_LOOT_ROLL")
ovFrame:RegisterEvent("CANCEL_LOOT_ROLL")
ovFrame:RegisterEvent("MERCHANT_SHOW")
ovFrame:RegisterEvent("MERCHANT_CLOSED")
ovFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
ovFrame:RegisterEvent("BANKFRAME_OPENED")
ovFrame:RegisterEvent("BANKFRAME_CLOSED")
ovFrame:RegisterEvent("PLAYERBANKSLOTS_CHANGED")

ovFrame:SetScript("OnEvent", function(_, event)
    if event == "QUEST_COMPLETE" or event == "QUEST_DETAIL" then
        if C_Timer and C_Timer.After then
            C_Timer.After(0.05, OV.RefreshQuestRewards)
        else
            OV.RefreshQuestRewards()
        end
    elseif event == "START_LOOT_ROLL" or event == "CANCEL_LOOT_ROLL" then
        if C_Timer and C_Timer.After then
            C_Timer.After(0.05, OV.RefreshLootRolls)
        else
            OV.RefreshLootRolls()
        end
    elseif event == "MERCHANT_SHOW" then
        OV.RefreshBagArrows()
    elseif event == "MERCHANT_CLOSED" then
        wipe(confirmedSellLinks)
        HideAllSellGuardOverlays()
    elseif event == "PLAYER_REGEN_DISABLED" then
        HideAllSellGuardOverlays()
    elseif event == "BANKFRAME_OPENED" or event == "PLAYERBANKSLOTS_CHANGED" then
        OV.RefreshBagArrows()
    elseif event == "BANKFRAME_CLOSED" then
        OV.RefreshBagArrows()
    end
end)

GSF.RegisterCallback("ADDON_READY", function()
    CreateMinimapButton()
    if ContainerFrameCombinedBags and ContainerFrameCombinedBags.UpdateItems then
        hooksecurefunc(ContainerFrameCombinedBags, "UpdateItems", function()
            OV.RefreshBagArrows()
        end)
    end
    if ContainerFrame_Update then
        hooksecurefunc("ContainerFrame_Update", function()
            OV.RefreshBagArrows()
        end)
    end
    if BankFrameItemButton_Update then
        hooksecurefunc("BankFrameItemButton_Update", function()
            OV.RefreshBagArrows()
        end)
    end
end)

GSF.RegisterCallback("SETTINGS_CHANGED", function() OV.RefreshBagArrows() end)
GSF.RegisterCallback("VAULT_UPDATED", function() OV.RefreshBagArrows() end)

GSF.RegisterCallback("GEAR_CHANGED", function() OV.RefreshBagArrows() end)
GSF.RegisterCallback("PROFILE_CHANGED", function() OV.RefreshBagArrows(); OV.RefreshLootRolls() end)
GSF.RegisterCallback("WISHLIST_CHANGED", function() OV.RefreshLootRolls() end)
GSF.RegisterCallback("PARTY_CACHE_UPDATED", function() OV.RefreshLootRolls() end)

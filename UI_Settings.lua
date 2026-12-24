-- GearSimForever: Tab 4 (Uniform 6-Theme Gallery + 2-Column Scrollable Settings Cards)
local _, GSF = ...

GSF.UI = GSF.UI or {}
local UI = GSF.UI

function UI.BuildSettingsTab(f, sidebar)
    local settingsPanel = CreateFrame("Frame", nil, f)
    settingsPanel:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 0, 0)
    settingsPanel:SetPoint("BOTTOMRIGHT", 0, 0)
    settingsPanel:Hide()

    local stTitle = settingsPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    stTitle:SetPoint("TOPLEFT", 18, -14)
    stTitle:SetText(GSF.ColorText("Settings & Appearance", GSF.COLORS.WHITE_HEX))

    local stSub = settingsPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    stSub:SetPoint("TOPLEFT", stTitle, "BOTTOMLEFT", 0, -3)
    stSub:SetText(GSF.ColorText("Choose a live UI theme and customize tooltips, overlays, and filters.", GSF.COLORS.MUTED_HEX))

    -- Smooth scrollable body (future-proof against any UI scale or added options)
    local scroll = CreateFrame("ScrollFrame", nil, settingsPanel)
    scroll:SetPoint("TOPLEFT", 18, -52)
    scroll:SetPoint("BOTTOMRIGHT", -16, 12)
    scroll:EnableMouseWheel(true)
    scroll:SetClipsChildren(true)

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(640, 558)
    scroll:SetScrollChild(child)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        local maxS = math.max(0, (child:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 32))))
    end)
    UI.AttachScrollbar(scroll, child, 10)

    local themeHeader = child:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    themeHeader:SetPoint("TOPLEFT", 0, -2)
    themeHeader:SetText(GSF.ColorText("UI Theme", GSF.COLORS.ACCENT_HEX))
    settingsPanel.themeHeader = themeHeader

    -- 6 uniform-bordered visual Theme Picker cards (5 curated + dynamic Class Theme)
    settingsPanel.themeCards = {}
    for idx, tKey in ipairs(GSF.THEME_ORDER) do
        local theme = GSF.ResolveTheme(tKey)
        local card = CreateFrame("Button", nil, child, "BackdropTemplate")
        card._skipThemeRegistry = true
        card:SetSize(100, 94)
        card:SetPoint("TOPLEFT", ((idx - 1) * 106), -22)
        -- Uniform crisp 1px outer frame across ALL 6 cards so the gallery aligns cleanly!
        card:SetBackdrop({
            bgFile   = theme.BG_FILE,
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            tile     = theme.TILE == true,
            tileSize = theme.TILE_SIZE or 0,
            edgeSize = 1,
            insets   = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        card:SetBackdropColor(theme.BG_PANEL[1], theme.BG_PANEL[2], theme.BG_PANEL[3], 0.98)
        card:SetBackdropBorderColor(theme.BORDER[1], theme.BORDER[2], theme.BORDER[3], 0.95)

        local swatch = card:CreateTexture(nil, "ARTWORK")
        swatch:SetSize(84, 3)
        swatch:SetPoint("TOP", 0, -7)
        swatch:SetColorTexture(theme.ACCENT[1], theme.ACCENT[2], theme.ACCENT[3], 1)

        if theme.CREST_ICON then
            local cIcon = card:CreateTexture(nil, "ARTWORK")
            cIcon:SetSize(20, 20)
            cIcon:SetPoint("TOPLEFT", 8, -16)
            cIcon:SetTexture(theme.CREST_ICON)
            if theme.CREST_ICON:find("UI%-PVP%-") then
                cIcon:SetTexCoord(0.05, 0.58, 0.04, 0.58)
            else
                cIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
        end

        local cTitle = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        cTitle:SetPoint("TOPLEFT", 32, -19)
        cTitle:SetWidth(62); cTitle:SetJustifyH("LEFT"); cTitle:SetWordWrap(true)
        cTitle:SetText(GSF.ColorText(theme.label, GSF.COLORS.WHITE_HEX))

        local cDesc = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        cDesc:SetPoint("TOPLEFT", 8, -44)
        cDesc:SetWidth(84); cDesc:SetJustifyH("LEFT")
        cDesc:SetText(GSF.ColorText(theme.desc, GSF.COLORS.MUTED_HEX))

        card.badge = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        card.badge:SetPoint("BOTTOMRIGHT", -7, 6)

        card:SetScript("OnClick", function() GSF.SetTheme(tKey) end)
        settingsPanel.themeCards[tKey] = card
    end

    -- Helper to create a clean 1-to-1 toggle row inside a category card (with rich hover tooltip)
    local function CreateToggleRow(parent, y, label, tipTitle, tipDesc, onClick)
        local row = CreateFrame("Frame", nil, parent)
        row:SetPoint("TOPLEFT", 12, y)
        row:SetPoint("TOPRIGHT", -12, y)
        row:SetHeight(32)
        row:EnableMouse(true)

        local btn = UI.CreateButton(row, 62, 22, "ON", onClick)
        btn:SetPoint("RIGHT", 0, 0)
        row.btn = btn

        local l = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l:SetPoint("LEFT", 2, 0)
        l:SetPoint("RIGHT", btn, "LEFT", -10, 0)
        l:SetJustifyH("LEFT"); l:SetWordWrap(false)
        l:SetText(GSF.ColorText(label, GSF.COLORS.WHITE_HEX))

        local div = row:CreateTexture(nil, "ARTWORK")
        div:SetHeight(1)
        div:SetPoint("BOTTOMLEFT", 0, 0); div:SetPoint("BOTTOMRIGHT", 0, 0)
        div:SetColorTexture(1, 1, 1, 0.06)

        row:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(tipTitle, GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
            GameTooltip:AddLine(tipDesc, 0.86, 0.90, 0.94, true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return row
    end

    -- =========================================================================
    -- LEFT CARD: Tooltips & Scoring (6 dedicated 1-to-1 toggles)
    -- =========================================================================
    local leftCard = CreateFrame("Frame", nil, child, "BackdropTemplate")
    leftCard:SetPoint("TOPLEFT", 0, -130)
    leftCard:SetSize(310, 414)
    UI.StyleBox(leftCard, nil, nil, "PANEL")

    leftCard.hdr = leftCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    leftCard.hdr:SetPoint("TOPLEFT", 12, -12)
    leftCard.hdr:SetText(GSF.ColorText("Tooltips & Scoring", GSF.COLORS.ACCENT_HEX))
    settingsPanel.leftCard = leftCard

    local TOOLTIP_STYLE_OPTIONS = {
        { show = true,  compact = true,  key = "ALT",   label = "Compact (Alt)",   hex = GSF.COLORS.GREEN_HEX },
        { show = true,  compact = true,  key = "SHIFT", label = "Compact (Shift)", hex = GSF.COLORS.GREEN_HEX },
        { show = true,  compact = true,  key = "CTRL",  label = "Compact (Ctrl)",  hex = GSF.COLORS.GREEN_HEX },
        { show = true,  compact = false, key = "ALT",   label = "Detailed",        hex = GSF.COLORS.ACCENT_HEX },
        { show = false, compact = true,  key = "ALT",   label = "Off",             hex = GSF.COLORS.RED_HEX },
    }
    settingsPanel.TOOLTIP_STYLE_OPTIONS = TOOLTIP_STYLE_OPTIONS

    local function GetTooltipStyleIndex()
        if GearSimForeverDB.showTooltip == false then return 5 end
        if GearSimForeverDB.compactTooltip == false then return 4 end
        local k = GearSimForeverDB.tooltipExpandKey or "ALT"
        if k == "SHIFT" then return 2
        elseif k == "CTRL" then return 3
        else return 1 end
    end

    settingsPanel.rowTooltip = CreateToggleRow(leftCard, -38, "Item Tooltip Style",
        "Item Tooltip Style & Expand Key", "Choose Compact mode (shows verdict, plain-English takeaway, and cross-mode upgrades; hold Alt/Shift/Ctrl to expand full stat math), Detailed mode (always expanded), or Off.",
        function()
            local idx = GetTooltipStyleIndex()
            local nxt = TOOLTIP_STYLE_OPTIONS[(idx % #TOOLTIP_STYLE_OPTIONS) + 1]
            GearSimForeverDB.showTooltip = nxt.show
            GearSimForeverDB.compactTooltip = nxt.compact
            if nxt.compact then GearSimForeverDB.tooltipExpandKey = nxt.key end
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)
    settingsPanel.rowTooltip.btn:SetWidth(98)

    settingsPanel.rowBothModes = CreateToggleRow(leftCard, -74, "Cross-Mode Upgrades",
        "Cross-Mode Upgrades in Tooltip", "Shows an 'Other modes:' line whenever an item is an upgrade in another mode (e.g. slightly worse for Leveling, but +14% for Single Target & AoE).",
        function()
            GearSimForeverDB.showBothModesInTooltip = not (GearSimForeverDB.showBothModesInTooltip ~= false)
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowStrip = CreateToggleRow(leftCard, -110, "Base Stats Only (Strip Enchants)",
        "Base Stats Only", "Ignore enchants when comparing items so unenchanted drops evaluate fairly against enchanted gear.",
        function()
            GearSimForeverDB.stripEnchants = not (GearSimForeverDB.stripEnchants ~= false)
            GSF.FireCallback("PROFILE_CHANGED")
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowParty = CreateToggleRow(leftCard, -146, "Party Upgrades in Tooltips",
        "Party Sync Upgrades", "Show '>> Party Upgrades <<' for nearby 5-man teammates on hovered drops, chat links, and loot rolls.",
        function()
            GearSimForeverDB.showPartyUpgrades = not (GearSimForeverDB.showPartyUpgrades ~= false)
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowUnreleasedGear = CreateToggleRow(leftCard, -182, "Hide Unreleased Gear",
        "Hide Future-Phase Gear", "Exclude raid/ZG gear from future phases not yet open on WoW Forever from 'Gear to Get'.",
        function()
            GearSimForeverDB.hideUnreleased = not (GearSimForeverDB.hideUnreleased ~= false)
            UI.InvalidateGearQueryCache()
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowUnreleasedEnch = CreateToggleRow(leftCard, -218, "Hide Unreleased Enchants",
        "Hide Future-Phase Enchants", "Exclude future-phase enchants (ZG Idols, Naxx Scourge shoulder enchants) from slot recommendations.",
        function()
            GearSimForeverDB.hideUnreleasedEnchants = not (GearSimForeverDB.hideUnreleasedEnchants ~= false)
            GSF.FireCallback("SETTINGS_CHANGED")
            if UI.Refresh then UI.Refresh(false) end
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowSellGuard = CreateToggleRow(leftCard, -254, "Upgrade Sell Guard",
        "Upgrade Sell Guard (Zero-Taint)", "Blocks right-click selling of main-spec, higher-level, or tracked off-spec bag upgrades at merchants until you confirm in a popup.",
        function()
            GearSimForeverDB.sellGuard = not (GearSimForeverDB.sellGuard ~= false)
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)

    local BOE_GUARD_OPTIONS = {
        { q = 0, label = "Off",       hex = GSF.COLORS.MUTED_HEX },
        { q = 2, label = "Uncommon+", hex = "1eff00" },
        { q = 3, label = "Rare+",     hex = "0070dd" },
        { q = 4, label = "Epic+",     hex = "a335ee" },
    }
    settingsPanel.rowSellGuardBoE = CreateToggleRow(leftCard, -290, "Protect Unbound BoEs (AH)",
        "Unbound BoE Sell Guard (Rarity Filter)", "Blocks right-click vendoring of unbound Bind-on-Equip items at or above the selected rarity (e.g. Rare+ protects Rare, Epic, and Legendary BoEs) so you don't accidentally vendor Auction House drops.",
        function()
            local curQ = tonumber(GearSimForeverDB.sellGuardBoEMinQuality) or 0
            local nextQ = 0
            for i, opt in ipairs(BOE_GUARD_OPTIONS) do
                if opt.q == curQ then
                    nextQ = BOE_GUARD_OPTIONS[(i % #BOE_GUARD_OPTIONS) + 1].q
                    break
                end
            end
            GearSimForeverDB.sellGuardBoEMinQuality = nextQ
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)
    settingsPanel.rowSellGuardBoE.btn:SetWidth(82)
    settingsPanel.BOE_GUARD_OPTIONS = BOE_GUARD_OPTIONS

    -- Off-Spec / Secondary-Spec Bag Tracking cycler at bottom of Left Card
    local offSpecRow = CreateFrame("Frame", nil, leftCard)
    offSpecRow:SetPoint("TOPLEFT", 12, -332)
    offSpecRow:SetPoint("TOPRIGHT", -12, -332)
    offSpecRow:SetHeight(48)
    offSpecRow:EnableMouse(true)

    local offSpecLbl = offSpecRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    offSpecLbl:SetPoint("TOPLEFT", 2, 0)
    offSpecLbl:SetText(GSF.ColorText("Off-Spec Tracking (This Character)", GSF.COLORS.MUTED_HEX))

    local offSpecBtn = UI.CreateButton(offSpecRow, 178, 24, "Off", function()
        local opts = GSF.GetOffSpecOptions()
        local cur = GSF.GetOffSpecTarget()
        local nextKey = "OFF"
        for i, opt in ipairs(opts) do
            if opt.key == cur then
                nextKey = opts[(i % #opts) + 1].key
                break
            end
        end
        GSF.SetOffSpecTarget(nextKey)
        f.RefreshSettingsTab()
    end)
    offSpecBtn:SetPoint("TOPLEFT", 0, -18)
    offSpecRow:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Off-Spec Tracking (This Character)", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Highlights bag & bank upgrades for a secondary gear set with a violet border & arrow, lists them in Gear -> Bags & Bank, and protects them with Upgrade Sell Guard.\n\n• Specific Spec (e.g. Holy / Protection): Track upgrades for one off-spec.\n• PvP: Flag PvP set upgrades while playing in PvE/Leveling mode.\n• Any Other Spec: Catch-all for hybrids collecting multiple off-spec sets.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    offSpecRow:SetScript("OnLeave", function() GameTooltip:Hide() end)
    settingsPanel.offSpecBtn = offSpecBtn

    -- =========================================================================
    -- RIGHT CARD: Overlays & Gear Browser (5 toggles + Default Level Filter)
    -- =========================================================================
    local rightCard = CreateFrame("Frame", nil, child, "BackdropTemplate")
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 12, 0)
    rightCard:SetSize(310, 414)
    UI.StyleBox(rightCard, nil, nil, "PANEL")

    rightCard.hdr = rightCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    rightCard.hdr:SetPoint("TOPLEFT", 12, -12)
    rightCard.hdr:SetText(GSF.ColorText("Overlays & Gear Browser", GSF.COLORS.ACCENT_HEX))
    settingsPanel.rightCard = rightCard

    settingsPanel.rowCharBtn = CreateToggleRow(rightCard, -38, "Character Sheet Side Tab",
        "Character Sheet Side Tab", "Attach the native GearSim quick-launch tab below your Character Sheet mode tabs.",
        function()
            GearSimForeverDB.showCharButton = not (GearSimForeverDB.showCharButton ~= false)
            if UI.charSheetBtn then UI.charSheetBtn:SetShown(GearSimForeverDB.showCharButton) end
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowMinimap = CreateToggleRow(rightCard, -74, "Minimap Button",
        "Draggable Minimap Button", "Show a draggable GearSim icon around your Minimap (Right-Click cycles modes).",
        function()
            GearSimForeverDB.showMinimapButton = not (GearSimForeverDB.showMinimapButton ~= false)
            if GSF.Overlays and GSF.Overlays.RefreshMinimapButton then GSF.Overlays.RefreshMinimapButton() end
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowBagArrows = CreateToggleRow(rightCard, -110, "Bag Upgrade Arrows",
        "Bag Upgrade Borders & Arrows", "Show emerald borders on equippable bag upgrades and amber/gold borders on higher-level upgrades.",
        function()
            GearSimForeverDB.showBagArrows = not (GearSimForeverDB.showBagArrows ~= false)
            if GSF.Overlays and GSF.Overlays.RefreshBagArrows then GSF.Overlays.RefreshBagArrows() end
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowQuestLoot = CreateToggleRow(rightCard, -146, "Quest & Loot Roll Badges",
        "Quest Rewards & Group Loot", "Highlight the best upgrade + highest vendor sell value on quests, and show Need/Greed upgrade pills.",
        function()
            GearSimForeverDB.showQuestLootHighlights = not (GearSimForeverDB.showQuestLootHighlights ~= false)
            if GSF.Overlays and GSF.Overlays.RefreshLootRolls then GSF.Overlays.RefreshLootRolls() end
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowMyProf = CreateToggleRow(rightCard, -182, "Only My Crafted Professions",
        "Limit Crafted Gear to Learned Professions", "When ON, 'Gear to Get' & 'Where to Go?' only show crafted items from professions you know (BoP items are always gated).",
        function()
            GearSimForeverDB.onlyMyProfessions = not (GearSimForeverDB.onlyMyProfessions == true)
            UI.InvalidateGearQueryCache()
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)

    settingsPanel.rowVendorSync = CreateToggleRow(rightCard, -218, "Background Vendor Price Sync",
        "Passive Vendor Price & BG Mark Sync", "Silently shares discount-normalized vendor gold, Honor, and BG Mark prices with guild/party/raid peers to enrich 'Gear to Get'.",
        function()
            GearSimForeverDB.vendorSync = not (GearSimForeverDB.vendorSync ~= false)
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)

    -- Default Gear-to-Get Level Filter block at bottom of Right Card
    local defLbl = rightCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    defLbl:SetPoint("TOPLEFT", 14, -262)
    defLbl:SetText(GSF.ColorText("Default Gear-to-Get Filter & My Level Range", GSF.COLORS.MUTED_HEX))

    local defPresetBtn = UI.CreateButton(rightCard, 138, 24, "My Level (-/+)", function()
        local cur = GearSimForeverDB.defaultGearPreset or "MYLVL"
        local nextKey = "MYLVL"
        for i, opt in ipairs(UI.DEFAULT_PRESET_OPTIONS) do
            if opt.key == cur then
                nextKey = UI.DEFAULT_PRESET_OPTIONS[(i % #UI.DEFAULT_PRESET_OPTIONS) + 1].key
                break
            end
        end
        GearSimForeverDB.defaultGearPreset = nextKey
        UI.ApplyPresetBounds(nextKey)
        UI.InvalidateGearQueryCache()
        f.RefreshSettingsTab()
    end)
    defPresetBtn:SetPoint("TOPLEFT", 12, -286)
    defPresetBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Default Gear-to-Get Level Filter", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Sets the initial level band when opening Gear to Get. The - / + boxes control your custom My Level offset (default -6 / +6).\n\nNote: Below Level 10, My Level automatically extends up to Level 15 so starter characters still see their first upcoming crafted & dungeon upgrades.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    defPresetBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    settingsPanel.defPresetBtn = defPresetBtn

    -- HC Mode cycler at bottom of Right Card (mirrors Off-Spec row on Left Card)
    local hcRow = CreateFrame("Frame", nil, rightCard)
    hcRow:SetPoint("TOPLEFT", 12, -324)
    hcRow:SetPoint("TOPRIGHT", -12, -324)
    hcRow:SetHeight(48)
    hcRow:EnableMouse(true)

    local hcLbl = hcRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hcLbl:SetPoint("TOPLEFT", 2, 0)
    hcLbl:SetText(GSF.ColorText("HC Mode & Self-Found", GSF.COLORS.MUTED_HEX))

    local hcBtn = UI.CreateButton(hcRow, 144, 24, "Auto", function()
        local cur = GSF.GetHardcoreSetting and GSF.GetHardcoreSetting() or "AUTO"
        local nextVal
        if cur == "AUTO" then
            nextVal = true
        elseif cur == true then
            nextVal = false
        else
            nextVal = "AUTO"
        end
        local wouldDisable = GSF.IsHardcoreActive and GSF.IsHardcoreActive()
            and (nextVal == false or (nextVal == "AUTO" and not (GSF.IsHardcoreRealm and GSF.IsHardcoreRealm())))
        if wouldDisable and GSF.RequestDisableHardcore then
            GSF.RequestDisableHardcore(nextVal, function() f.RefreshSettingsTab() end)
        else
            GSF.SetHardcoreSetting(nextVal)
            f.RefreshSettingsTab()
        end
    end)
    hcBtn:SetPoint("TOPLEFT", 0, -18)
    hcBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("HC Mode (Hardcore Permadeath)", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Auto-detects Hardcore realms (or force ON/OFF per character for testing).\n\nWhen active:\n• Applies Track 3 survival weights (Stamina, Armor, Avoidance & Hit)\n• Shows [HC Risk] Glass-Cannon alerts in item tooltips\n• Hides disabled Battleground / Honor items in Gear to Get\n• Prioritizes guaranteed Dungeon Quests for 24h sub-60 lockouts.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    hcBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    settingsPanel.hcBtn = hcBtn

    local sfBtn = UI.CreateButton(hcRow, 136, 24, "Self-Found: Auto", function()
        local cur = GSF.GetSelfFoundSetting and GSF.GetSelfFoundSetting() or "AUTO"
        if cur == "AUTO" then
            GSF.SetSelfFoundSetting(true)
        elseif cur == true then
            GSF.SetSelfFoundSetting(false)
        else
            GSF.SetSelfFoundSetting("AUTO")
        end
        if UI.InvalidateGearQueryCache then UI.InvalidateGearQueryCache() end
        f.RefreshSettingsTab()
    end)
    sfBtn:SetPoint("LEFT", hcBtn, "RIGHT", 6, 0)
    sfBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Self-Found Mode (No AH / Mail / Trade)", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Auto-detects Self-Found characters (or force ON/OFF for testing).\n\nWhen active:\n• Limits Crafted gear in Gear to Get to your own learned professions\n• Hides AH-only World Drops from recommendations\n• Disables Alt Vault BoE mail transfer suggestions.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    sfBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    settingsPanel.sfBtn = sfBtn

    local setAboveBox = CreateFrame("EditBox", nil, rightCard, "BackdropTemplate")
    setAboveBox:SetSize(30, 24)
    setAboveBox:SetPoint("TOPRIGHT", -12, -286)
    setAboveBox:SetAutoFocus(false); setAboveBox:SetNumeric(true); setAboveBox:SetMaxLetters(2)
    setAboveBox:SetFontObject(GameFontHighlightSmall); setAboveBox:SetJustifyH("CENTER")
    UI.StyleBox(setAboveBox, nil, nil, "DARK")

    local plusLbl = rightCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    plusLbl:SetPoint("RIGHT", setAboveBox, "LEFT", -4, 0)
    plusLbl:SetText(GSF.ColorText("+", GSF.COLORS.YELLOW_HEX))

    local setBelowBox = CreateFrame("EditBox", nil, rightCard, "BackdropTemplate")
    setBelowBox:SetSize(30, 24)
    setBelowBox:SetPoint("RIGHT", plusLbl, "LEFT", -10, 0)
    setBelowBox:SetAutoFocus(false); setBelowBox:SetNumeric(true); setBelowBox:SetMaxLetters(2)
    setBelowBox:SetFontObject(GameFontHighlightSmall); setBelowBox:SetJustifyH("CENTER")
    UI.StyleBox(setBelowBox, nil, nil, "DARK")

    local minusLbl = rightCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    minusLbl:SetPoint("RIGHT", setBelowBox, "LEFT", -4, 0)
    minusLbl:SetText(GSF.ColorText("-", GSF.COLORS.YELLOW_HEX))

    local rangeHint = rightCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rangeHint:SetPoint("TOPLEFT", 14, -384)
    rangeHint:SetWidth(282); rangeHint:SetJustifyH("LEFT")
    rangeHint:SetText(GSF.ColorText("Tip: Hover any option above for details.", GSF.COLORS.MUTED_HEX))

    local function SaveMyLvlOffsets()
        local b = tonumber(setBelowBox:GetText())
        local a = tonumber(setAboveBox:GetText())
        local changed = false
        if b then
            local nb = math.max(0, math.min(59, b))
            if nb ~= GearSimForeverDB.myLvlBelow then GearSimForeverDB.myLvlBelow = nb; changed = true end
        end
        if a then
            local na = math.max(0, math.min(59, a))
            if na ~= GearSimForeverDB.myLvlAbove then GearSimForeverDB.myLvlAbove = na; changed = true end
        end
        if changed and UI.GetGearToGetPreset() == "MYLVL" then
            UI.ApplyPresetBounds("MYLVL")
            UI.InvalidateGearQueryCache()
        end
    end

    setBelowBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    setBelowBox:SetScript("OnEditFocusLost", SaveMyLvlOffsets)
    setBelowBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    setAboveBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    setAboveBox:SetScript("OnEditFocusLost", SaveMyLvlOffsets)
    setAboveBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    settingsPanel.setBelowBox = setBelowBox
    settingsPanel.setAboveBox = setAboveBox

    -- =========================================================================
    -- BOTTOM FULL-WIDTH CARD: Alt Vault & Tooltip Tracking (Opt-in + Per-Alt Filter)
    -- =========================================================================
    local altCard = CreateFrame("Frame", nil, child, "BackdropTemplate")
    altCard:SetPoint("TOPLEFT", 0, -556)
    altCard:SetSize(630, 140)
    UI.StyleBox(altCard, nil, nil, "PANEL")

    altCard.hdr = altCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    altCard.hdr:SetPoint("TOPLEFT", 12, -12)
    altCard.hdr:SetText(GSF.ColorText("Alt Vault & Tooltip Tracking", GSF.COLORS.ACCENT_HEX))
    settingsPanel.altCard = altCard

    settingsPanel.rowAltTooltip = CreateToggleRow(altCard, -36, "Show Alt Upgrades in Tooltips (Unbound BoEs)",
        "Alt Upgrades in Tooltips (Opt-In)", "When enabled, hovering an unbound BoE item adds a compact 'Alt upgrade:' line for the tracked alts checked below. Bank mules you uncheck still share their BoEs in Gear -> Alts!",
        function()
            GearSimForeverDB.showAltUpgradesInTooltip = not (GearSimForeverDB.showAltUpgradesInTooltip == true)
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)
    settingsPanel.rowAltTooltip:SetPoint("TOPRIGHT", -12, -36)

    local ALT_LVL_DIFF_OPTIONS = {
        { diff = 0,  label = "Now (+0)",  hex = GSF.COLORS.GREEN_HEX },
        { diff = 5,  label = "+5 Levels", hex = GSF.COLORS.ACCENT_HEX },
        { diff = 8,  label = "+8 Levels", hex = GSF.COLORS.ACCENT_HEX },
        { diff = 12, label = "+12 Levels", hex = GSF.COLORS.AMBER_HEX },
        { diff = -1, label = "Any Level", hex = GSF.COLORS.MUTED_HEX },
    }
    settingsPanel.ALT_LVL_DIFF_OPTIONS = ALT_LVL_DIFF_OPTIONS
    settingsPanel.rowAltMaxLevel = CreateToggleRow(altCard, -72, "Alt Tooltip Upgrade Level Window",
        "Alt Tooltip Upgrade Level Window", "Limits how many levels above an alt's current level an unbound BoE can be and still trigger an 'Alt upgrade:' tooltip alert. Prevents high-level BoEs from spamming low-level alts that will likely outgear them first.",
        function()
            local cur = (GearSimForeverDB.altUpgradeMaxLevelDiff ~= nil) and tonumber(GearSimForeverDB.altUpgradeMaxLevelDiff) or 8
            local idx = 3
            for i, opt in ipairs(ALT_LVL_DIFF_OPTIONS) do
                if opt.diff == cur then idx = i break end
            end
            local nextOpt = ALT_LVL_DIFF_OPTIONS[(idx % #ALT_LVL_DIFF_OPTIONS) + 1]
            GearSimForeverDB.altUpgradeMaxLevelDiff = nextOpt.diff
            GSF.FireCallback("SETTINGS_CHANGED")
            f.RefreshSettingsTab()
        end)
    settingsPanel.rowAltMaxLevel:SetPoint("TOPRIGHT", -12, -72)
    settingsPanel.rowAltMaxLevel.btn:SetWidth(96)

    settingsPanel.rowCrossFactionAlts = CreateToggleRow(altCard, -108, "Show Opposite-Faction Alts in Switcher & List",
        "Show Opposite-Faction Alts (Opt-In)", "When OFF (default), only characters of your current faction appear in the Character Switcher and the list below. Note: BoE upgrade pulling and tooltip alerts are always same-faction only.",
        function()
            GearSimForeverDB.showCrossFactionAlts = not (GearSimForeverDB.showCrossFactionAlts == true)
            if not GearSimForeverDB.showCrossFactionAlts and GSF.Vault and GSF.Vault.ResetViewedChar then
                GSF.Vault.ResetViewedChar()
            end
            GSF.FireCallback("SETTINGS_CHANGED")
            GSF.FireCallback("VAULT_UPDATED")
            f.RefreshSettingsTab()
        end)
    settingsPanel.rowCrossFactionAlts:SetPoint("TOPRIGHT", -12, -108)

    altCard.note = altCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    altCard.note:SetPoint("TOPLEFT", 14, -146)
    altCard.note:SetWidth(602); altCard.note:SetJustifyH("LEFT")
    altCard.note:SetText(GSF.ColorText("Choose which alts receive tooltip upgrade alerts. Unchecked alts (e.g. bank mules) still supply BoEs to Gear -> Alts.", GSF.COLORS.MUTED_HEX))

    altCard.rows = {}
    altCard.emptyTxt = altCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    altCard.emptyTxt:SetPoint("TOPLEFT", 14, -176)
    altCard.emptyTxt:SetText(GSF.ColorText("Log into your other characters on this realm to populate the Alt Vault.", GSF.COLORS.MUTED_HEX))
    altCard.emptyTxt:Hide()

    function f.RefreshSettingsTab()
        local activeKey = (GearSimForeverDB and GearSimForeverDB.theme) or "SLATE"
        for k, card in pairs(settingsPanel.themeCards) do
            local t = GSF.ResolveTheme(k)
            if k == activeKey then
                card:SetBackdropBorderColor(t.ACCENT[1], t.ACCENT[2], t.ACCENT[3], 1)
                card.badge:SetText(GSF.ColorText("ACTIVE", t.ACCENT_HEX))
            else
                card:SetBackdropBorderColor(t.BORDER[1], t.BORDER[2], t.BORDER[3], 0.85)
                card.badge:SetText("")
            end
        end
        settingsPanel.themeHeader:SetText(GSF.ColorText("UI Theme", GSF.COLORS.ACCENT_HEX))
        settingsPanel.leftCard.hdr:SetText(GSF.ColorText("Tooltips & Scoring", GSF.COLORS.ACCENT_HEX))
        settingsPanel.rightCard.hdr:SetText(GSF.ColorText("Overlays & Gear Browser", GSF.COLORS.ACCENT_HEX))
        if settingsPanel.altCard then
            settingsPanel.altCard.hdr:SetText(GSF.ColorText("Alt Vault & Tooltip Tracking", GSF.COLORS.ACCENT_HEX))
        end

        local function SetToggleLabel(row, on)
            row.btn.label:SetText(on and GSF.ColorText("ON", GSF.COLORS.GREEN_HEX) or GSF.ColorText("OFF", GSF.COLORS.RED_HEX))
        end

        local tsIdx = GetTooltipStyleIndex()
        local tsOpt = settingsPanel.TOOLTIP_STYLE_OPTIONS[tsIdx]
        if tsOpt then
            settingsPanel.rowTooltip.btn.label:SetText(GSF.ColorText(tsOpt.label, tsOpt.hex))
        end
        SetToggleLabel(settingsPanel.rowBothModes,      GearSimForeverDB.showBothModesInTooltip ~= false)
        SetToggleLabel(settingsPanel.rowStrip,          GearSimForeverDB.stripEnchants ~= false)
        SetToggleLabel(settingsPanel.rowParty,          GearSimForeverDB.showPartyUpgrades ~= false)
        SetToggleLabel(settingsPanel.rowUnreleasedGear, GearSimForeverDB.hideUnreleased ~= false)
        SetToggleLabel(settingsPanel.rowUnreleasedEnch, GearSimForeverDB.hideUnreleasedEnchants ~= false)
        SetToggleLabel(settingsPanel.rowSellGuard,      GearSimForeverDB.sellGuard ~= false)
        if settingsPanel.rowSellGuardBoE and settingsPanel.BOE_GUARD_OPTIONS then
            local curQ = tonumber(GearSimForeverDB.sellGuardBoEMinQuality) or 0
            local opt = settingsPanel.BOE_GUARD_OPTIONS[1]
            for _, o in ipairs(settingsPanel.BOE_GUARD_OPTIONS) do
                if o.q == curQ then opt = o break end
            end
            settingsPanel.rowSellGuardBoE.btn.label:SetText(GSF.ColorText(opt.label, opt.hex))
        end

        if settingsPanel.offSpecBtn then
            local curOS = GSF.GetOffSpecTarget()
            local osLabel = "Off"
            for _, opt in ipairs(GSF.GetOffSpecOptions()) do
                if opt.key == curOS then osLabel = opt.label break end
            end
            local osHex = (curOS ~= "OFF") and "b88cff" or GSF.COLORS.MUTED_HEX
            settingsPanel.offSpecBtn.label:SetText(GSF.ColorText(osLabel, osHex))
        end

        if settingsPanel.hcBtn and GSF.GetHardcoreSetting then
            local setting = GSF.GetHardcoreSetting()
            local active = GSF.IsHardcoreActive and GSF.IsHardcoreActive() or false
            if setting == "AUTO" then
                settingsPanel.hcBtn.label:SetText(active
                    and GSF.ColorText("HC: Auto (ON)", GSF.COLORS.RED_HEX)
                    or GSF.ColorText("HC: Auto (OFF)", GSF.COLORS.MUTED_HEX))
            elseif setting == true then
                settingsPanel.hcBtn.label:SetText(GSF.ColorText("HC: Forced ON", GSF.COLORS.RED_HEX))
            else
                settingsPanel.hcBtn.label:SetText(GSF.ColorText("HC: Forced OFF", GSF.COLORS.MUTED_HEX))
            end
        end
        if settingsPanel.sfBtn and GSF.GetSelfFoundSetting then
            local setting = GSF.GetSelfFoundSetting()
            local active = GSF.IsSelfFoundActive and GSF.IsSelfFoundActive() or false
            if setting == "AUTO" then
                settingsPanel.sfBtn.label:SetText(active
                    and GSF.ColorText("SF: Auto (ON)", GSF.COLORS.YELLOW_HEX)
                    or GSF.ColorText("SF: Auto (OFF)", GSF.COLORS.MUTED_HEX))
            elseif setting == true then
                settingsPanel.sfBtn.label:SetText(GSF.ColorText("SF: Forced ON", GSF.COLORS.YELLOW_HEX))
            else
                settingsPanel.sfBtn.label:SetText(GSF.ColorText("SF: Forced OFF", GSF.COLORS.MUTED_HEX))
            end
        end

        SetToggleLabel(settingsPanel.rowCharBtn,        GearSimForeverDB.showCharButton ~= false)
        SetToggleLabel(settingsPanel.rowMinimap,        GearSimForeverDB.showMinimapButton ~= false)
        SetToggleLabel(settingsPanel.rowBagArrows,      GearSimForeverDB.showBagArrows ~= false)
        SetToggleLabel(settingsPanel.rowQuestLoot,      GearSimForeverDB.showQuestLootHighlights ~= false)
        SetToggleLabel(settingsPanel.rowMyProf,         GearSimForeverDB.onlyMyProfessions == true)
        SetToggleLabel(settingsPanel.rowVendorSync,     GearSimForeverDB.vendorSync ~= false)

        if not settingsPanel.setBelowBox:HasFocus() then settingsPanel.setBelowBox:SetText(tostring(GearSimForeverDB.myLvlBelow or 12)) end
        if not settingsPanel.setAboveBox:HasFocus() then settingsPanel.setAboveBox:SetText(tostring(GearSimForeverDB.myLvlAbove or 6)) end

        local curDef = GearSimForeverDB.defaultGearPreset or "MYLVL"
        local defLbl = "My Level (-/+)"
        for _, opt in ipairs(UI.DEFAULT_PRESET_OPTIONS) do
            if opt.key == curDef then defLbl = opt.label break end
        end
        settingsPanel.defPresetBtn.label:SetText(GSF.ColorText(defLbl, GSF.COLORS.ACCENT_HEX))

        -- Refresh Alt Vault & Tracking card
        if settingsPanel.rowAltTooltip then
            SetToggleLabel(settingsPanel.rowAltTooltip, GearSimForeverDB.showAltUpgradesInTooltip == true)
        end
        if settingsPanel.rowAltMaxLevel and settingsPanel.ALT_LVL_DIFF_OPTIONS then
            local curDiff = (GearSimForeverDB.altUpgradeMaxLevelDiff ~= nil) and tonumber(GearSimForeverDB.altUpgradeMaxLevelDiff) or 8
            local opt = settingsPanel.ALT_LVL_DIFF_OPTIONS[3]
            for _, o in ipairs(settingsPanel.ALT_LVL_DIFF_OPTIONS) do
                if o.diff == curDiff then opt = o break end
            end
            settingsPanel.rowAltMaxLevel.btn.label:SetText(GSF.ColorText(opt.label, opt.hex))
        end
        if settingsPanel.rowCrossFactionAlts then
            SetToggleLabel(settingsPanel.rowCrossFactionAlts, GearSimForeverDB.showCrossFactionAlts == true)
        end
        if settingsPanel.altCard and GSF.Vault and GSF.Vault.GetRealmCharacters then
            local chars = GSF.Vault.GetRealmCharacters()
            for _, r in ipairs(settingsPanel.altCard.rows) do r:Hide() end
            if #chars == 0 then
                settingsPanel.altCard.emptyTxt:Show()
                settingsPanel.altCard:SetHeight(206)
                child:SetHeight(776)
            else
                settingsPanel.altCard.emptyTxt:Hide()
                for idx, ch in ipairs(chars) do
                    local row = settingsPanel.altCard.rows[idx]
                    if not row then
                        row = CreateFrame("Frame", nil, settingsPanel.altCard)
                        row:SetSize(606, 28)

                        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                        row.label:SetPoint("LEFT", 2, 0)
                        row.label:SetWidth(420); row.label:SetJustifyH("LEFT"); row.label:SetWordWrap(false)

                        row.delBtn = UI.CreateButton(row, 22, 20, "X", function(self)
                            local p = self:GetParent()
                            if p._charName and GSF.Vault and GSF.Vault.DeleteAlt then
                                GSF.Vault.DeleteAlt(p._charName)
                            end
                        end)
                        row.delBtn:SetPoint("RIGHT", 0, 0)
                        row.delBtn:HookScript("OnEnter", function(self)
                            GameTooltip:SetOwner(self, "ANCHOR_TOP")
                            GameTooltip:AddLine("Remove Cached Alt", GSF.COLORS.RED_HEX and 0.95 or 1, 0.4, 0.4)
                            GameTooltip:AddLine("Removes this character's saved snapshot from the Alt Vault.", 0.86, 0.90, 0.94, true)
                            GameTooltip:Show()
                        end)
                        row.delBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

                        row.trackBtn = UI.CreateButton(row, 96, 20, "Tracked", function(self)
                            local p = self:GetParent()
                            if p._charName and GSF.Vault and GSF.Vault.SetAltTracked then
                                GSF.Vault.SetAltTracked(p._charName, not p._tracked)
                                f.RefreshSettingsTab()
                            end
                        end)
                        row.trackBtn:SetPoint("RIGHT", row.delBtn, "LEFT", -6, 0)

                        local div = row:CreateTexture(nil, "ARTWORK")
                        div:SetHeight(1)
                        div:SetPoint("BOTTOMLEFT", 0, 0); div:SetPoint("BOTTOMRIGHT", 0, 0)
                        div:SetColorTexture(1, 1, 1, 0.05)

                        settingsPanel.altCard.rows[idx] = row
                    end

                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", 12, -172 - ((idx - 1) * 30))
                    row._charName = ch.name
                    row._tracked = ch.trackUpgrades == true

                    local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[ch.class]
                    local cHex = (cc and cc.colorStr and cc.colorStr:sub(3)) or GSF.COLORS.WHITE_HEX
                    local spCfg = GSF.GetSpecConfig and GSF.GetSpecConfig(ch.class, ch.spec)
                    local spLbl = (spCfg and spCfg.label) or ch.spec or ""
                    local bankStr = ch.bankScanned
                        and ("Bank: " .. GSF.Vault.FormatAge(ch.bankUpdatedAt))
                        or "Bank: not scanned"
                    local selfTag = ch.isSelf and GSF.ColorText(" [Current]", GSF.COLORS.ACCENT_HEX) or ""
                    local facTag = ""
                    if not ch.sameFaction and ch.faction and ch.faction ~= "Neutral" then
                        local fHex = (ch.faction == "Alliance") and "4D9BFF" or "F25555"
                        facTag = GSF.ColorText(" [" .. ch.faction .. "]", fHex)
                    end
                    row.label:SetText(
                        GSF.ColorText(ch.name, cHex)
                        .. GSF.ColorText(string.format("  (Lvl %d %s • %s)", ch.level or 1, spLbl, bankStr), GSF.COLORS.MUTED_HEX)
                        .. facTag
                        .. selfTag
                    )
                    if ch.trackUpgrades then
                        row.trackBtn.label:SetText(GSF.ColorText("Track Tips: ON", GSF.COLORS.GREEN_HEX))
                    else
                        row.trackBtn.label:SetText(GSF.ColorText("Track Tips: OFF", GSF.COLORS.MUTED_HEX))
                    end
                    row.delBtn:SetShown(not ch.isSelf)
                    row:Show()
                end
                local cardH = 180 + (#chars * 30)
                settingsPanel.altCard:SetHeight(cardH)
                child:SetHeight(564 + cardH + 16)
            end
        end
    end

    f.settingsPanel = settingsPanel
end

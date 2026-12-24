-- GearSimForever: Main Window Shell, Header Bar, Sidebar Router & Event Wiring
local _, GSF = ...

GSF.UI = GSF.UI or {}
local UI = GSF.UI

UI.mainFrame = nil
local activeTab = "GEAR"
local HideHeaderDropdown

function UI.UpdateNavHighlights()
    local f = UI.mainFrame
    if not f or not f.navButtons then return end
    for k, btn in pairs(f.navButtons) do
        btn._activeHighlight = (k == activeTab)
        if k == activeTab then
            UI.StyleBox(btn, GSF.COLORS.TAB_ACTIVE_BG, GSF.COLORS.ACCENT, nil, true)
        else
            UI.StyleBox(btn, GSF.COLORS.BG_PANEL, GSF.COLORS.BORDER, nil, true)
        end
    end
end

local function SwitchTab(tabKey)
    activeTab = tabKey
    local f = UI.mainFrame
    if not f then return end

    if UI.HideGearToGetPopups then UI.HideGearToGetPopups() end
    HideHeaderDropdown()

    f.gearContainer:SetShown(tabKey == "GEAR")
    f.getGearPanel:SetShown(tabKey == "GETGEAR")
    f.weightsPanel:SetShown(tabKey == "WEIGHTS")
    f.settingsPanel:SetShown(tabKey == "SETTINGS")
    if f.guidePanel then f.guidePanel:SetShown(tabKey == "GUIDE") end

    UI.UpdateNavHighlights()
    UI.Refresh(tabKey == "GEAR")
end
UI.SwitchTab = SwitchTab

local headerMenuFrame = nil
local partyPopoverFrame = nil
local charPopoverFrame = nil

local MODE_ICONS = {
    ST       = "Interface\\Icons\\Ability_Hunter_SniperShot",
    AOE      = "Interface\\Icons\\Spell_Fire_FlameBolt",
    LEVELING = "Interface\\Icons\\INV_Misc_Map_01",
    PVP      = "Interface\\Icons\\INV_BannerPVP_02",
}

local SPEC_ICONS = {
    AUTO          = "Interface\\Icons\\INV_Misc_Gear_01",
    -- Priest
    DISCIPLINE    = "Interface\\Icons\\Spell_Holy_WordFortitude",
    HOLY          = "Interface\\Icons\\Spell_Holy_HolyBolt",
    SHADOW        = "Interface\\Icons\\Spell_Shadow_ShadowWordPain",
    -- Hunter
    BEAST_MASTERY = "Interface\\Icons\\Ability_Hunter_BeastTaming",
    MARKSMANSHIP  = "Interface\\Icons\\Ability_Marksmanship",
    SURVIVAL      = "Interface\\Icons\\Ability_Hunter_SwiftStrike",
    -- Warrior
    ARMS          = "Interface\\Icons\\Ability_Rogue_Eviscerate",
    FURY          = "Interface\\Icons\\Ability_Warrior_InnerRage",
    PROTECTION    = "Interface\\Icons\\Ability_Warrior_DefensiveStance",
    -- Rogue
    ASSASSINATION = "Interface\\Icons\\Ability_Rogue_Eviscerate",
    COMBAT        = "Interface\\Icons\\Ability_BackStab",
    SUBTLETY      = "Interface\\Icons\\Ability_Stealth",
    -- Mage
    ARCANE        = "Interface\\Icons\\Spell_Holy_MagicalSentry",
    FIRE          = "Interface\\Icons\\Spell_Fire_FireBolt02",
    FROST         = "Interface\\Icons\\Spell_Frost_FrostBolt02",
    -- Warlock
    AFFLICTION    = "Interface\\Icons\\Spell_Shadow_DeathCoil",
    DEMONOLOGY    = "Interface\\Icons\\Spell_Shadow_Metamorphosis",
    DESTRUCTION   = "Interface\\Icons\\Spell_Shadow_RainOfFire",
    -- Paladin
    RETRIBUTION   = "Interface\\Icons\\Spell_Holy_AuraOfLight",
    -- Druid
    BALANCE       = "Interface\\Icons\\Spell_Nature_StarFall",
    FERAL         = "Interface\\Icons\\Ability_Druid_CatForm",
    FERAL_TANK    = "Interface\\Icons\\Ability_Racial_BearForm",
    RESTORATION   = "Interface\\Icons\\Spell_Nature_HealingTouch",
    -- Shaman
    ELEMENTAL     = "Interface\\Icons\\Spell_Nature_Lightning",
    ENHANCEMENT   = "Interface\\Icons\\Spell_Nature_LightningShield",
}

local function GetSpecIcon(classFile, specKey)
    if specKey == "AUTO" then return SPEC_ICONS.AUTO end
    local classData = GSF.Profiles[classFile]
    if classData and classData.tabToSpec and GetTalentTabInfo then
        for tabIdx, sk in ipairs(classData.tabToSpec) do
            if sk == specKey then
                local ok, r1, r2, _, r4 = pcall(GetTalentTabInfo, tabIdx)
                if ok then
                    -- 12.0/Forever returns (id, name, desc, icon, pts); Classic returns (name, icon, pts)
                    local tex = (type(r1) == "number") and r4 or r2
                    if type(tex) == "number" or (type(tex) == "string" and (tex:find("\\") or tex:find("/"))) then
                        return tex
                    end
                end
            end
        end
    end
    return SPEC_ICONS[specKey] or "Interface\\Icons\\INV_Misc_QuestionMark"
end

HideHeaderDropdown = function()
    if headerMenuFrame then headerMenuFrame:Hide() end
    if partyPopoverFrame then partyPopoverFrame:Hide() end
    if charPopoverFrame then charPopoverFrame:Hide() end
end

local function ShowHeaderDropdown(anchorBtn, items, activeKey, onPick)
    if headerMenuFrame and headerMenuFrame:IsShown() and headerMenuFrame._anchor == anchorBtn then
        headerMenuFrame:Hide()
        return
    end
    if UI.HideGearToGetPopups then UI.HideGearToGetPopups() end
    if not headerMenuFrame then
        local hm = CreateFrame("Frame", nil, UI.mainFrame, "BackdropTemplate")
        hm:SetFrameStrata("DIALOG")
        UI.StyleBox(hm, nil, nil, "DARK")
        hm.rows = {}
        headerMenuFrame = hm
    end
    headerMenuFrame._anchor = anchorBtn
    for _, r in ipairs(headerMenuFrame.rows) do r:Hide() end

    local width = math.max(168, (anchorBtn:GetWidth() or 150) + 12)
    headerMenuFrame:SetSize(width, (#items * 26) + 8)
    headerMenuFrame:ClearAllPoints()
    headerMenuFrame:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -2)

    for idx, it in ipairs(items) do
        local row = headerMenuFrame.rows[idx]
        if not row then
            row = CreateFrame("Button", nil, headerMenuFrame, "BackdropTemplate")
            row:SetHeight(24)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(16, 16)
            row.icon:SetPoint("LEFT", 6, 0)
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.txt:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            row.txt:SetJustifyH("LEFT")
            row:SetScript("OnEnter", function(self)
                self:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
                self:SetBackdropColor(GSF.COLORS.TAB_ACTIVE_BG[1], GSF.COLORS.TAB_ACTIVE_BG[2], GSF.COLORS.TAB_ACTIVE_BG[3], 0.92)
            end)
            row:SetScript("OnLeave", function(self) self:SetBackdrop(nil) end)
            headerMenuFrame.rows[idx] = row
        end
        row:SetWidth(width - 8)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 4, -4 - ((idx - 1) * 26))
        row.icon:SetTexture(it.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        local hex = (it.key == activeKey) and GSF.COLORS.ACCENT_HEX or GSF.COLORS.WHITE_HEX
        row.txt:SetText(GSF.ColorText(it.label, hex))
        row:SetScript("OnClick", function()
            headerMenuFrame:Hide()
            onPick(it.key)
        end)
        row:Show()
    end
    headerMenuFrame:Show()
end

local function OpenModeDropdown(anchorBtn)
    if GSF.Vault and GSF.Vault.IsViewingAlt and GSF.Vault.IsViewingAlt() then
        GSF.Print("Viewing an alt snapshot (read-only). Switch back to your current character to change Mode.")
        return
    end
    local isHC = GSF.IsHardcoreActive and GSF.IsHardcoreActive() or false
    local items = {}
    for _, m in ipairs(GSF.MODES) do
        local lbl = (m.key == "PVP" and isHC) and "Mak'gora / PvP" or m.label
        table.insert(items, { key = m.key, label = lbl, icon = MODE_ICONS[m.key] })
    end
    ShowHeaderDropdown(anchorBtn, items, GSF.GetActiveMode(), function(key)
        GSF.SetActiveMode(key)
    end)
end

local function OpenSpecDropdown(anchorBtn)
    if GSF.Vault and GSF.Vault.IsViewingAlt and GSF.Vault.IsViewingAlt() then
        GSF.Print("Viewing an alt snapshot (read-only). Switch back to your current character to change Spec.")
        return
    end
    local classFile = GSF.GetPlayerClass()
    local classData = GSF.Profiles[classFile]
    if not classData or not classData.specs then return end

    local detected = GSF.DetectPlayerSpec()
    local detCfg = classData.specs[detected]
    local items = {
        { key = "AUTO", label = "Auto (" .. ((detCfg and detCfg.label) or detected) .. ")", icon = SPEC_ICONS.AUTO },
    }
    local seen = {}
    for _, spKey in ipairs(classData.tabToSpec or {}) do
        if not seen[spKey] and classData.specs[spKey] then
            seen[spKey] = true
            table.insert(items, { key = spKey, label = classData.specs[spKey].label, icon = GetSpecIcon(classFile, spKey) })
        end
    end
    -- Include any extra specs not in tabToSpec (e.g. FERAL_TANK for Druid)
    for spKey, spCfg in pairs(classData.specs) do
        if not seen[spKey] then
            seen[spKey] = true
            table.insert(items, { key = spKey, label = spCfg.label, icon = GetSpecIcon(classFile, spKey) })
        end
    end

    local current = (GearSimForeverCharDB and GearSimForeverCharDB.specOverride) or "AUTO"
    ShowHeaderDropdown(anchorBtn, items, current, function(key)
        GSF.SetActiveSpec(key)
    end)
end

local function RefreshPartyPopover()
    if not partyPopoverFrame or not partyPopoverFrame:IsShown() then return end
    local list = GSF.PartySync and GSF.PartySync.GetPartySnapshot and GSF.PartySync.GetPartySnapshot() or {}
    if #list == 0 then
        partyPopoverFrame:Hide()
        return
    end
    partyPopoverFrame:SetHeight((#list * 46) + 56)
    for i = 1, 4 do
        local row = partyPopoverFrame.rows[i]
        local m = list[i]
        if m and row then
            local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.classFile]
            local cHex = (cc and cc.colorStr and cc.colorStr:sub(3)) or GSF.COLORS.WHITE_HEX
            local cacheStr = m.cached and (m.slotCount .. " slots") or (m.inRange and "scanning..." or "out of range")
            row.nameTxt:SetText(
                GSF.ColorText(m.name, cHex)
                .. GSF.ColorText(string.format(" (Lvl %d) • %s", m.level, cacheStr), GSF.COLORS.MUTED_HEX)
            )
            local srcHex = (m.specSource == "Default" and GSF.COLORS.YELLOW_HEX)
                        or (m.specSource == "Manual" and GSF.COLORS.ACCENT_HEX)
                        or GSF.COLORS.GREEN_HEX
            row.specTxt:SetText(
                GSF.ColorText(m.specLabel, GSF.COLORS.WHITE_HEX)
                .. GSF.ColorText("  [" .. m.specSource .. "]", srcHex)
            )
            row.specBtn._guid = m.guid
            row.specBtn._classFile = m.classFile
            row.specBtn:SetShown(m.cached and m.guid ~= nil)
            row:Show()
        elseif row then
            row:Hide()
        end
    end
end

local function TogglePartyPopover(anchorBtn)
    if partyPopoverFrame and partyPopoverFrame:IsShown() then
        partyPopoverFrame:Hide()
        return
    end
    if headerMenuFrame then headerMenuFrame:Hide() end
    if UI.HideGearToGetPopups then UI.HideGearToGetPopups() end

    if not partyPopoverFrame then
        local pop = CreateFrame("Frame", nil, UI.mainFrame, "BackdropTemplate")
        pop:SetFrameStrata("DIALOG")
        pop:SetWidth(338)
        UI.StyleBox(pop, nil, nil, "DARK")

        local hdr = pop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        hdr:SetPoint("TOPLEFT", 12, -10)
        hdr:SetText(GSF.ColorText("Party Gear & Spec Detection", GSF.COLORS.ACCENT_HEX))

        local rescanBtn = UI.CreateButton(pop, 76, 20, "Rescan", function()
            if GSF.PartySync and GSF.PartySync.ForceRescan then GSF.PartySync.ForceRescan() end
        end)
        rescanBtn:SetPoint("TOPRIGHT", -10, -8)

        pop.rows = {}
        for i = 1, 4 do
            local row = CreateFrame("Frame", nil, pop, "BackdropTemplate")
            row:SetPoint("TOPLEFT", 10, -36 - ((i - 1) * 46))
            row:SetPoint("TOPRIGHT", -10, -36 - ((i - 1) * 46))
            row:SetHeight(40)
            UI.StyleBox(row, nil, nil, "PANEL")

            row.nameTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.nameTxt:SetPoint("TOPLEFT", 8, -5)
            row.nameTxt:SetWidth(220); row.nameTxt:SetJustifyH("LEFT"); row.nameTxt:SetWordWrap(false)

            row.specTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.specTxt:SetPoint("BOTTOMLEFT", 8, 5)
            row.specTxt:SetWidth(220); row.specTxt:SetJustifyH("LEFT"); row.specTxt:SetWordWrap(false)

            row.specBtn = UI.CreateButton(row, 74, 22, "Set Spec", function(self)
                if GSF.PartySync and GSF.PartySync.CycleMemberSpec then
                    GSF.PartySync.CycleMemberSpec(self._guid, self._classFile)
                end
            end)
            row.specBtn:SetPoint("RIGHT", -6, 0)
            row:Hide()
            pop.rows[i] = row
        end
        partyPopoverFrame = pop
    end

    partyPopoverFrame:ClearAllPoints()
    partyPopoverFrame:SetPoint("TOPRIGHT", anchorBtn, "BOTTOMRIGHT", 0, -4)
    partyPopoverFrame:Show()
    RefreshPartyPopover()
end

function UI.RefreshPartyPill()
    local f = UI.mainFrame
    if not f or not f.partyBtn then return end
    f.partyBtn:ClearAllPoints()
    if f.statusPill and f.statusPill:IsShown() then
        f.partyBtn:SetPoint("RIGHT", f.statusPill, "LEFT", -8, 0)
    elseif f.closeBtn then
        f.partyBtn:SetPoint("RIGHT", f.closeBtn, "LEFT", -10, 0)
    end
    local list = GSF.PartySync and GSF.PartySync.GetPartySnapshot and GSF.PartySync.GetPartySnapshot() or {}
    if #list > 0 then
        f.partyBtn.label:SetText("Party (" .. #list .. ")")
        f.partyBtn:Show()
        RefreshPartyPopover()
    else
        f.partyBtn:Hide()
        if partyPopoverFrame then partyPopoverFrame:Hide() end
    end
end

function UI.Refresh(updateModel)
    local f = UI.mainFrame
    if not f or not f:IsShown() then return end

    local snap, isAlt = nil, false
    if GSF.Vault and GSF.Vault.GetViewedChar then
        snap, isAlt = GSF.Vault.GetViewedChar()
    end
    local classFile = (isAlt and snap and snap.class) or GSF.GetPlayerClass()
    local mode = (isAlt and snap and snap.mode) or GSF.GetActiveMode()
    local specKey = (isAlt and snap and snap.spec) or GSF.GetActiveSpec()
    local specCfg = GSF.GetSpecConfig(classFile, specKey)
    local isAuto = (not isAlt) and (GearSimForeverCharDB and GearSimForeverCharDB.specOverride == "AUTO")

    local modeLabel = mode
    local isHCActive = (not isAlt) and GSF.IsHardcoreActive and GSF.IsHardcoreActive() or false
    for _, m in ipairs(GSF.MODES) do
        if m.key == mode then
            modeLabel = (m.key == "PVP" and isHCActive) and "Mak'gora / PvP" or m.label
            break
        end
    end
    f.modeBtn.label:SetText(isAlt and GSF.ColorText(modeLabel, GSF.COLORS.MUTED_HEX) or modeLabel)
    if f.hcTitleBadge then
        local showHC = (not isAlt) and GSF.IsHardcoreActive and GSF.IsHardcoreActive()
        f.hcTitleBadge:SetShown(showHC)
    end
    if f.modeBtn.icon then f.modeBtn.icon:SetTexture(MODE_ICONS[mode] or SPEC_ICONS.AUTO) end
    if f.modeNudgeBadge then
        local lvl = GSF.GetPlayerLevel()
        local showNudge = (not isAlt)
            and lvl >= 50 and lvl < 60
            and mode == "LEVELING"
            and not (GearSimForeverCharDB and GearSimForeverCharDB.preBisModeNudgeDismissed)
        f.modeNudgeBadge:SetShown(showNudge)
    end
    local specText = (isAuto and "Auto: " or "") .. ((specCfg and specCfg.label) or specKey)
    f.specBtn.label:SetText(isAlt and GSF.ColorText(specText, GSF.COLORS.MUTED_HEX) or specText)
    if f.specBtn.icon then f.specBtn.icon:SetTexture(GetSpecIcon(classFile, specKey)) end

    local stripOn = (GearSimForeverDB and GearSimForeverDB.stripEnchants ~= false)
    f.stripBtn.label:SetText("Base Stats Only: " .. (stripOn and "ON" or "OFF"))
    UI.RefreshPartyPill()
    if UI.RefreshCharSwitcher then UI.RefreshCharSwitcher() end
    if UI.RefreshWhatsNewButton then UI.RefreshWhatsNewButton() end

    if activeTab == "GEAR" then
        UI.RefreshGearTab(f, mode, specKey, updateModel)
    elseif activeTab == "GETGEAR" then
        UI.RefreshGearToGetTab(false)
    elseif activeTab == "WEIGHTS" then
        UI.RefreshWeightsTab()
    elseif activeTab == "SETTINGS" and f.RefreshSettingsTab then
        f.RefreshSettingsTab()
    elseif activeTab == "GUIDE" and f.RefreshGuideTab then
        f.RefreshGuideTab()
    end
end

local function CreateMainFrame()
    local f = CreateFrame("Frame", "GearSimForeverMainFrame", UIParent, "BackdropTemplate")
    f:SetSize(860, 580)
    f:SetPoint("CENTER")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    UI.StyleBox(f, nil, nil, "DARK")
    tinsert(UISpecialFrames, "GearSimForeverMainFrame")

    -- Top Header Bar
    local topBar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    topBar:SetPoint("TOPLEFT", 0, 0)
    topBar:SetPoint("TOPRIGHT", 0, 0)
    topBar:SetHeight(46)
    UI.StyleBox(topBar, nil, nil, "PANEL")

    local topAccent = topBar:CreateTexture(nil, "OVERLAY")
    topAccent:SetHeight(2)
    topAccent:SetPoint("TOPLEFT", 2, -1)
    topAccent:SetPoint("TOPRIGHT", -2, -1)
    topAccent:SetColorTexture(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.95)
    f.topAccentLine = topAccent

    local botAccent = topBar:CreateTexture(nil, "OVERLAY")
    botAccent:SetHeight(1)
    botAccent:SetPoint("BOTTOMLEFT", 2, 1)
    botAccent:SetPoint("BOTTOMRIGHT", -2, 1)
    botAccent:SetColorTexture(GSF.COLORS.BORDER[1], GSF.COLORS.BORDER[2], GSF.COLORS.BORDER[3], 0.85)
    f.bottomAccentLine = botAccent

    local crest = topBar:CreateTexture(nil, "ARTWORK")
    crest:SetSize(28, 28)
    crest:SetPoint("LEFT", 12, 0)
    f.headerCrest = crest

    local title = topBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", crest, "RIGHT", 8, 5)
    title:SetWidth(160); title:SetJustifyH("LEFT"); title:SetWordWrap(false)
    title:SetText(GSF.ColorText("GEARSIM", GSF.COLORS.WHITE_HEX) .. " " .. GSF.ColorText("FOREVER", GSF.COLORS.ACCENT_HEX))
    f.titleText = title

    local subtitle = topBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -1)
    subtitle:SetWidth(164); subtitle:SetJustifyH("LEFT"); subtitle:SetWordWrap(false)
    subtitle:SetText(GSF.ColorText("TRANSPARENT GEAR ADVISOR", GSF.COLORS.MUTED_HEX))
    f.subtitleText = subtitle

    local function CreateHeaderDropdownBtn(width, initText, onClick)
        local btn = UI.CreateButton(topBar, width, 28, initText, onClick)
        -- Framed icon socket on the left
        local iconBg = btn:CreateTexture(nil, "BORDER")
        iconBg:SetSize(20, 20)
        iconBg:SetPoint("LEFT", 5, 0)
        iconBg:SetColorTexture(0, 0, 0, 0.72)

        btn.icon = btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetSize(18, 18)
        btn.icon:SetPoint("CENTER", iconBg, "CENTER", 0, 0)
        btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        -- Subtle vertical separator + right-aligned native chevron arrow
        local sep = btn:CreateTexture(nil, "ARTWORK")
        sep:SetSize(1, 14)
        sep:SetPoint("RIGHT", -23, 0)
        sep:SetColorTexture(GSF.COLORS.BORDER[1], GSF.COLORS.BORDER[2], GSF.COLORS.BORDER[3], 0.55)
        btn.sep = sep

        local arrow = btn:CreateTexture(nil, "OVERLAY")
        arrow:SetSize(13, 13)
        arrow:SetPoint("RIGHT", -6, -1)
        arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
        arrow:SetVertexColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.95)
        btn.arrow = arrow

        btn.label:ClearAllPoints()
        btn.label:SetPoint("LEFT", iconBg, "RIGHT", 7, 0)
        btn.label:SetPoint("RIGHT", sep, "LEFT", -6, 0)
        btn.label:SetJustifyH("LEFT")
        btn.label:SetWordWrap(false)
        return btn
    end

    -- Hardcore Permadeath badge (compact skull icon) cleanly between "GEARSIM FOREVER" and "Mode"
    local hcTitleBadge = CreateFrame("Button", nil, topBar, "BackdropTemplate")
    hcTitleBadge:SetSize(22, 22)
    hcTitleBadge:SetPoint("LEFT", 212, 0)
    hcTitleBadge:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    hcTitleBadge:SetBackdropColor(0.32, 0.06, 0.06, 0.92)
    hcTitleBadge:SetBackdropBorderColor(0.92, 0.28, 0.24, 0.95)

    local hcIcon = hcTitleBadge:CreateTexture(nil, "ARTWORK")
    hcIcon:SetSize(16, 16)
    hcIcon:SetPoint("CENTER", 0, 0)
    hcIcon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")

    hcTitleBadge:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    hcTitleBadge:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then
            if GSF.RequestDisableHardcore then
                GSF.RequestDisableHardcore(false)
            elseif GSF.SetHardcoreSetting then
                GSF.SetHardcoreSetting(false)
            end
        else
            if UI.SwitchTab then UI.SwitchTab("SETTINGS") end
        end
    end)
    hcTitleBadge:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.45, 0.09, 0.09, 1)
        local setting = GSF.GetHardcoreSetting and GSF.GetHardcoreSetting() or "AUTO"
        local srcTxt = (setting == "AUTO") and "Auto-detected Hardcore realm" or "Manually enabled in Settings"
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Hardcore Permadeath Ruleset (Active)", 1.0, 0.35, 0.32)
        GameTooltip:AddLine(srcTxt, 0.68, 0.74, 0.82)
        GameTooltip:AddLine(
            "\nActive across Leveling, Single Target & AoE:\n"
            .. "• Boosts Stamina, Armor, Avoidance & Hit reliability (Track 3 EHP curve)\n"
            .. "• Shows [HC Risk] Glass-Cannon alerts in item tooltips\n"
            .. "• Stores Hardcore custom weights separately from standard weights\n\n"
            .. "|cff44dd66Left-Click:|r Open Settings   |cff9aa5b1Right-Click:|r Turn OFF",
            0.86, 0.90, 0.94, true
        )
        GameTooltip:Show()
    end)
    hcTitleBadge:SetScript("OnLeave", function(self)
        self:SetBackdropColor(0.32, 0.06, 0.06, 0.92)
        GameTooltip:Hide()
    end)
    hcTitleBadge:Hide()
    f.hcTitleBadge = hcTitleBadge

    local modeHit = CreateFrame("Frame", nil, topBar)
    modeHit:SetSize(34, 24)
    modeHit:SetPoint("LEFT", 240, 0)
    modeHit:EnableMouse(true)
    local modeLbl = modeHit:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    modeLbl:SetPoint("CENTER")
    modeLbl:SetText(GSF.ColorText("Mode", GSF.COLORS.MUTED_HEX))
    modeHit:SetScript("OnEnter", function(self)
        modeLbl:SetText(GSF.ColorText("Mode", GSF.COLORS.ACCENT_HEX))
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Fight Mode — What You're Doing", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Changes 4 things automatically:\n• Stat Weights (e.g. Leveling sustain vs Boss DPS vs PvP burst)\n• Hit Cap (5% Leveling/PvP, 8% Boss Melee, 17% Boss Spell)\n• Readiness Bar (1-60 Leveling vs Dual PvP)\n• Gear to Get (auto-enables PvP/Twink BiS in PvP mode)\n\nEach Mode stores its own custom weights & presets independently.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    modeHit:SetScript("OnLeave", function()
        modeLbl:SetText(GSF.ColorText("Mode", GSF.COLORS.MUTED_HEX))
        GameTooltip:Hide()
    end)

    f.modeBtn = CreateHeaderDropdownBtn(134, "Single Target", function(self) OpenModeDropdown(self) end)
    f.modeBtn:SetPoint("LEFT", modeHit, "RIGHT", 4, 0)

    -- Compact amber '!' badge on Mode dropdown for Level 50-59 players still in Leveling mode
    local nudge = CreateFrame("Button", nil, topBar, "BackdropTemplate")
    nudge:SetSize(16, 16)
    nudge:SetPoint("TOPRIGHT", f.modeBtn, "TOPRIGHT", 6, 6)
    nudge:SetFrameLevel(f.modeBtn:GetFrameLevel() + 5)
    nudge:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    nudge:SetBackdropColor(0.95, 0.68, 0.14, 0.98)
    nudge:SetBackdropBorderColor(0.10, 0.08, 0.04, 1)
    nudge.txt = nudge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    nudge.txt:SetPoint("CENTER", 0, 0)
    nudge.txt:SetText("|cff12100a!|r")
    nudge:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    nudge:SetScript("OnClick", function(self, btn)
        if GearSimForeverCharDB then
            GearSimForeverCharDB.preBisModeNudgeDismissed = true
        end
        GameTooltip:Hide()
        if btn == "RightButton" then
            self:Hide()
        else
            GSF.SetActiveMode("ST")
        end
    end)
    nudge:SetScript("OnEnter", function(self)
        self:SetBackdropColor(1.0, 0.80, 0.24, 1)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Level 50+ Pre-BiS Tip", 1.0, 0.82, 0.25)
        GameTooltip:AddLine(
            "You're Level 50+ — most players start collecting Pre-BiS & pre-raid gear around now.\n\n"
            .. "|cff44dd66Left-Click:|r Switch to Single Target (ST) mode\n"
            .. "|cff9aa5b1Right-Click:|r Dismiss (stay in Leveling)",
            0.86, 0.90, 0.94, true
        )
        GameTooltip:Show()
    end)
    nudge:SetScript("OnLeave", function(self)
        self:SetBackdropColor(0.95, 0.68, 0.14, 0.98)
        GameTooltip:Hide()
    end)
    nudge:Hide()
    f.modeNudgeBadge = nudge

    local specHit = CreateFrame("Frame", nil, topBar)
    specHit:SetSize(32, 24)
    specHit:SetPoint("LEFT", f.modeBtn, "RIGHT", 10, 0)
    specHit:EnableMouse(true)
    local specLbl = specHit:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    specLbl:SetPoint("CENTER")
    specLbl:SetText(GSF.ColorText("Spec", GSF.COLORS.MUTED_HEX))
    specHit:SetScript("OnEnter", function(self)
        specLbl:SetText(GSF.ColorText("Spec", GSF.COLORS.ACCENT_HEX))
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Class Specialization — Your Role", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Auto-detected from your talent tree (or override manually here).\n\nControls your base stat weights, weapon pairing rules (2H vs Dual-Wield vs Shield vs Caster), and Readiness benchmark.\n\nTip: Looking for an alternate build (like 2H Fury, Shockadin, Survival Weave, or Fury-Prot)? Apply it under Stat Weights -> Presets!", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    specHit:SetScript("OnLeave", function()
        specLbl:SetText(GSF.ColorText("Spec", GSF.COLORS.MUTED_HEX))
        GameTooltip:Hide()
    end)

    f.specBtn = CreateHeaderDropdownBtn(168, "Auto: Spec", function(self) OpenSpecDropdown(self) end)
    f.specBtn:SetPoint("LEFT", specHit, "RIGHT", 4, 0)

    local closeBtn = UI.CreateButton(topBar, 28, 26, "X", function() f:Hide() end)
    closeBtn:SetPoint("RIGHT", -10, 0)
    f.closeBtn = closeBtn

    f.statusPill = CreateFrame("Frame", nil, topBar, "BackdropTemplate")
    f.statusPill:SetSize(96, 24)
    f.statusPill:SetPoint("RIGHT", closeBtn, "LEFT", -10, 0)
    f.statusPill:EnableMouse(true)
    UI.StyleBox(f.statusPill, nil, nil, "PILL")
    f.statusPill.label = f.statusPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.statusPill.label:SetPoint("CENTER")
    f.statusPill.label:SetText("")
    f.statusPill:Hide()
    f.statusPill:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        local cnt = self._upgradeCount or 0
        GameTooltip:AddLine("Bag Upgrade Alert", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine(string.format("You have %d upgrade(s) sitting in your bags right now!", cnt), 0.22, 0.95, 0.58, true)
        GameTooltip:AddLine("Open the Gear tab -> 'Better in your bags' to inspect or 1-click equip them.", 0.68, 0.74, 0.82, true)
        GameTooltip:Show()
    end)
    f.statusPill:SetScript("OnLeave", function() GameTooltip:Hide() end)

    f.partyBtn = UI.CreateButton(topBar, 74, 24, "Party (0)", function(self) TogglePartyPopover(self) end)
    f.partyBtn:SetPoint("RIGHT", f.statusPill, "LEFT", -8, 0)
    f.partyBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Party Sync Inspector", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Click to verify each teammate's detected spec, override it, or rescan.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    f.partyBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    f.partyBtn:Hide()

    -- Left Navigation Sidebar
    local sidebar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    sidebar:SetPoint("TOPLEFT", topBar, "BOTTOMLEFT", 0, 0)
    sidebar:SetPoint("BOTTOMLEFT", 0, 0)
    sidebar:SetWidth(168)
    UI.StyleBox(sidebar, nil, nil, "PANEL")

    f.navButtons = {}
    f.navOrder = {}
    local navItems = {
        { key = "GEAR",     title = "Gear",         sub = "Worn gear & Why",     icon = "Interface\\Icons\\INV_Chest_Plate06" },
        { key = "GETGEAR",  title = "Gear to Get",  sub = "Upgrade sources",     icon = "Interface\\Icons\\INV_Misc_Map_01" },
        { key = "WEIGHTS",  title = "Stat Weights", sub = "ST / AoE / Lvl / PvP", icon = "Interface\\Icons\\INV_Misc_Coin_02" },
        { key = "SETTINGS", title = "Settings",     sub = "Theme & options",     icon = "Interface\\Icons\\Trade_Engineering" },
        { key = "GUIDE",    title = "Guide",        sub = "How scoring works",   icon = "Interface\\Icons\\INV_Misc_Book_09" },
    }
    for i, item in ipairs(navItems) do
        local btn = CreateFrame("Button", nil, sidebar, "BackdropTemplate")
        btn:SetSize(148, 46)
        btn:SetPoint("TOPLEFT", 10, -14 - ((i - 1) * 54))
        UI.StyleBox(btn, GSF.COLORS.BG_PANEL, GSF.COLORS.BORDER, nil, true)

        local ic = btn:CreateTexture(nil, "ARTWORK")
        ic:SetSize(22, 22); ic:SetPoint("LEFT", 8, 0)
        ic:SetTexture(item.icon); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        local t = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        t:SetPoint("TOPLEFT", ic, "TOPRIGHT", 8, 4)
        t:SetText(GSF.ColorText(item.title, GSF.COLORS.WHITE_HEX))

        local s = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -2)
        s:SetText(GSF.ColorText(item.sub, GSF.COLORS.MUTED_HEX))

        btn:SetScript("OnClick", function() SwitchTab(item.key) end)
        f.navButtons[item.key] = btn
        table.insert(f.navOrder, btn)
    end

    -- Top-of-Sidebar Character Switcher (auto-hidden for 1-character accounts; resets on window close!)
    local charBtn = CreateFrame("Button", nil, sidebar, "BackdropTemplate")
    charBtn:SetSize(148, 40)
    charBtn:SetPoint("TOPLEFT", 10, -12)
    charBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    UI.StyleBox(charBtn, GSF.COLORS.BG_PANEL, GSF.COLORS.BORDER, nil, true)

    local charIc = charBtn:CreateTexture(nil, "ARTWORK")
    charIc:SetSize(22, 22); charIc:SetPoint("LEFT", 8, 0)
    charIc:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    charBtn.icon = charIc

    local charNameTxt = charBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    charNameTxt:SetPoint("TOPLEFT", charIc, "TOPRIGHT", 7, 4)
    charNameTxt:SetWidth(92); charNameTxt:SetJustifyH("LEFT"); charNameTxt:SetWordWrap(false)
    charBtn.nameTxt = charNameTxt

    local charSubTxt = charBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    charSubTxt:SetPoint("TOPLEFT", charNameTxt, "BOTTOMLEFT", 0, -1)
    charSubTxt:SetWidth(92); charSubTxt:SetJustifyH("LEFT"); charSubTxt:SetWordWrap(false)
    charBtn.subTxt = charSubTxt

    local charChev = charBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    charChev:SetPoint("RIGHT", -7, 0)
    charChev:SetText(GSF.ColorText(">", GSF.COLORS.MUTED_HEX))

    local charDivider = sidebar:CreateTexture(nil, "ARTWORK")
    charDivider:SetHeight(1)
    charDivider:SetPoint("TOPLEFT", 12, -59)
    charDivider:SetPoint("TOPRIGHT", -12, -59)
    charDivider:SetColorTexture(1, 1, 1, 0.10)
    charDivider:Hide()
    f.charSwitchDivider = charDivider

    local function OpenCharSwitcherPopover(anchorBtn)
        if charPopoverFrame and charPopoverFrame:IsShown() then
            charPopoverFrame:Hide()
            return
        end
        HideHeaderDropdown()
        if UI.HideGearToGetPopups then UI.HideGearToGetPopups() end
        if not (GSF.Vault and GSF.Vault.GetRealmCharacters) then return end
        local chars = GSF.Vault.GetRealmCharacters()
        if #chars <= 1 then return end

        if not charPopoverFrame then
            local pop = CreateFrame("Frame", nil, UI.mainFrame, "BackdropTemplate")
            pop:SetFrameStrata("DIALOG")
            pop:SetWidth(262)
            pop:EnableMouse(true)
            UI.StyleBox(pop, nil, nil, "DARK")

            pop.hdr = pop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            pop.hdr:SetPoint("TOPLEFT", 12, -10)
            pop.hdr:SetText(GSF.ColorText("Switch Character", GSF.COLORS.ACCENT_HEX))

            pop.hint = pop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            pop.hint:SetPoint("TOPRIGHT", -12, -12)
            pop.hint:SetText(GSF.ColorText("Right-click: You", GSF.COLORS.MUTED_HEX))

            local hDiv = pop:CreateTexture(nil, "ARTWORK")
            hDiv:SetHeight(1)
            hDiv:SetPoint("TOPLEFT", 8, -30)
            hDiv:SetPoint("TOPRIGHT", -8, -30)
            hDiv:SetColorTexture(1, 1, 1, 0.10)

            local scroll = CreateFrame("ScrollFrame", nil, pop)
            scroll:SetPoint("TOPLEFT", 8, -36)
            scroll:SetPoint("BOTTOMRIGHT", -8, 8)
            scroll:EnableMouseWheel(true)
            scroll:SetClipsChildren(true)

            local child = CreateFrame("Frame", nil, scroll)
            child:SetSize(242, 100)
            scroll:SetScrollChild(child)
            scroll:SetScript("OnMouseWheel", function(self, delta)
                local cur = self:GetVerticalScroll()
                local maxS = math.max(0, (child:GetHeight() or 0) - self:GetHeight())
                self:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 34))))
            end)
            UI.AttachScrollbar(scroll, child, 4)

            pop.scroll = scroll
            pop.scrollChild = child
            pop.rows = {}
            charPopoverFrame = pop
        end

        charPopoverFrame.hdr:SetText(GSF.ColorText("Switch Character", GSF.COLORS.ACCENT_HEX))
        local snap, isAlt = GSF.Vault.GetViewedChar()
        local activeName = (isAlt and snap and snap.name) or (UnitName and UnitName("player"))

        for _, r in ipairs(charPopoverFrame.rows) do r:Hide() end
        local rowH, gap = 38, 4
        for idx, ch in ipairs(chars) do
            local row = charPopoverFrame.rows[idx]
            if not row then
                row = CreateFrame("Button", nil, charPopoverFrame.scrollChild, "BackdropTemplate")
                row:SetSize(242, rowH)

                row.icon = row:CreateTexture(nil, "ARTWORK")
                row.icon:SetSize(24, 24)
                row.icon:SetPoint("LEFT", 7, 0)
                row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

                row.lvlTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.lvlTxt:SetPoint("TOPRIGHT", -8, -6)

                row.nameTxt = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                row.nameTxt:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 2)
                row.nameTxt:SetPoint("RIGHT", row.lvlTxt, "LEFT", -6, 0)
                row.nameTxt:SetJustifyH("LEFT"); row.nameTxt:SetWordWrap(false)

                row.subTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.subTxt:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 8, -2)
                row.subTxt:SetPoint("RIGHT", -8, 0)
                row.subTxt:SetJustifyH("LEFT"); row.subTxt:SetWordWrap(false)

                row:SetScript("OnEnter", function(self)
                    self:SetBackdropBorderColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 1)
                end)
                row:SetScript("OnLeave", function(self)
                    if self._isSelected then
                        self:SetBackdropBorderColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 1)
                    else
                        self:SetBackdropBorderColor(GSF.COLORS.BORDER[1], GSF.COLORS.BORDER[2], GSF.COLORS.BORDER[3], 0.85)
                    end
                end)
                row:SetScript("OnClick", function(self)
                    charPopoverFrame:Hide()
                    if self._charName then
                        GSF.Vault.SetViewedChar(self._charName)
                    end
                end)
                charPopoverFrame.rows[idx] = row
            end

            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, -((idx - 1) * (rowH + gap)))
            row._charName = ch.name
            row._isSelected = (ch.name == activeName)

            local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[ch.class]
            local cHex = (cc and cc.colorStr and cc.colorStr:sub(3)) or GSF.COLORS.WHITE_HEX
            local ct = GSF.CLASS_THEMES and GSF.CLASS_THEMES[ch.class]
            local spCfg = GSF.GetSpecConfig and GSF.GetSpecConfig(ch.class, ch.spec)
            local spLbl = (spCfg and spCfg.label) or ch.spec or ""
            local bankStr = ch.bankScanned
                and ("Bank: " .. GSF.Vault.FormatAge(ch.bankUpdatedAt))
                or "Bank: not scanned"

            row.icon:SetTexture((ct and ct.CREST_ICON) or SPEC_ICONS.AUTO)
            local youTag = ch.isSelf and GSF.ColorText(" [You]", GSF.COLORS.GREEN_HEX) or ""
            local facTag = ""
            if not ch.sameFaction and ch.faction and ch.faction ~= "Neutral" then
                local fHex = (ch.faction == "Alliance") and "4D9BFF" or "F25555"
                facTag = GSF.ColorText(" [" .. ch.faction:sub(1, 1) .. "]", fHex)
            end
            row.nameTxt:SetText(GSF.ColorText(ch.name, cHex) .. facTag .. youTag)
            row.lvlTxt:SetText(GSF.ColorText("Lvl " .. (ch.level or 1), GSF.COLORS.WHITE_HEX))
            row.subTxt:SetText(GSF.ColorText(spLbl .. " • " .. bankStr, GSF.COLORS.MUTED_HEX))

            if row._isSelected then
                UI.StyleBox(row, GSF.COLORS.TAB_ACTIVE_BG, GSF.COLORS.ACCENT, nil, true)
            else
                UI.StyleBox(row, GSF.COLORS.BG_PANEL, GSF.COLORS.BORDER, nil, true)
            end
            row:Show()
        end

        local totalContentH = (#chars * (rowH + gap)) - gap
        local visibleH = math.min(300, totalContentH)
        charPopoverFrame.scrollChild:SetHeight(math.max(40, totalContentH))
        charPopoverFrame.scroll:SetVerticalScroll(0)
        charPopoverFrame:SetHeight(visibleH + 46)
        charPopoverFrame:ClearAllPoints()
        charPopoverFrame:SetPoint("TOPLEFT", anchorBtn, "TOPRIGHT", 8, 2)
        charPopoverFrame:Show()
    end

    charBtn:SetScript("OnClick", function(self, mouseBtn)
        if mouseBtn == "RightButton" then
            if charPopoverFrame then charPopoverFrame:Hide() end
            if GSF.Vault and GSF.Vault.ResetViewedChar then GSF.Vault.ResetViewedChar() end
            return
        end
        OpenCharSwitcherPopover(self)
    end)
    charBtn:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Switch Character Snapshot", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Inspect any cached alt's gear, bank, bags, and Gear to Get.\nRight-click to jump back to your current character.\nAutomatically resets to your current character when you close GearSim.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    charBtn:SetScript("OnLeave", function()
        GameTooltip:Hide()
        if UI.RefreshCharSwitcher then UI.RefreshCharSwitcher() end
    end)
    charBtn:Hide()
    f.charSwitchBtn = charBtn

    function UI.RefreshCharSwitcher()
        if not f.charSwitchBtn or not (GSF.Vault and GSF.Vault.GetRealmCharacters) then return end
        local chars = GSF.Vault.GetRealmCharacters()
        local showSwitcher = (#chars > 1)

        -- Position the 5 nav tabs cleanly below the switcher when shown, or at the top for 1-char accounts
        local startY = showSwitcher and -68 or -14
        local stepY = showSwitcher and 50 or 54
        for idx, btn in ipairs(f.navOrder or {}) do
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", 10, startY - ((idx - 1) * stepY))
        end
        if f.charSwitchDivider then f.charSwitchDivider:SetShown(showSwitcher) end

        if not showSwitcher then
            f.charSwitchBtn:Hide()
            if charPopoverFrame then charPopoverFrame:Hide() end
            return
        end

        local snap, isAlt = GSF.Vault.GetViewedChar()
        local dispName = (snap and snap.name) or (UnitName and UnitName("player")) or "Player"
        local dispClass = (snap and snap.class) or GSF.GetPlayerClass()
        local dispLvl = (snap and snap.level) or GSF.GetPlayerLevel()
        local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[dispClass]
        local cHex = (cc and cc.colorStr and cc.colorStr:sub(3)) or GSF.COLORS.WHITE_HEX
        local ct = GSF.CLASS_THEMES and GSF.CLASS_THEMES[dispClass]

        f.charSwitchBtn.icon:SetTexture((ct and ct.CREST_ICON) or SPEC_ICONS.AUTO)
        f.charSwitchBtn.nameTxt:SetText(GSF.ColorText(dispName, cHex))
        if isAlt then
            f.charSwitchBtn.subTxt:SetText(GSF.ColorText("ALT • Lvl " .. dispLvl, GSF.COLORS.YELLOW_HEX))
            f.charSwitchBtn._activeHighlight = true
            UI.StyleBox(f.charSwitchBtn, GSF.COLORS.TAB_ACTIVE_BG, GSF.COLORS.ACCENT, nil, true)
        else
            f.charSwitchBtn.subTxt:SetText(GSF.ColorText("Current (" .. #chars .. " chars)", GSF.COLORS.MUTED_HEX))
            f.charSwitchBtn._activeHighlight = false
            UI.StyleBox(f.charSwitchBtn, GSF.COLORS.BG_PANEL, GSF.COLORS.BORDER, nil, true)
        end
        f.charSwitchBtn:Show()
    end

    -- Sidebar Footer: Non-invasive "What's New" version pill (shows subtle NEW badge until viewed)
    local wnBtn = CreateFrame("Button", nil, sidebar, "BackdropTemplate")
    wnBtn:SetSize(148, 34)
    wnBtn:SetPoint("BOTTOMLEFT", 10, 12)
    UI.StyleBox(wnBtn, GSF.COLORS.BG_PANEL, GSF.COLORS.BORDER, nil, true)

    local wnIc = wnBtn:CreateTexture(nil, "ARTWORK")
    wnIc:SetSize(18, 18); wnIc:SetPoint("LEFT", 8, 0)
    wnIc:SetTexture("Interface\\Icons\\INV_Scroll_03"); wnIc:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local wnTxt = wnBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    wnTxt:SetPoint("LEFT", wnIc, "RIGHT", 7, 4)
    wnTxt:SetText(GSF.ColorText("What's New", GSF.COLORS.WHITE_HEX))

    local wnVer = wnBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    wnVer:SetPoint("TOPLEFT", wnTxt, "BOTTOMLEFT", 0, -1)
    wnVer:SetText(GSF.ColorText("v" .. GSF.VERSION, GSF.COLORS.MUTED_HEX))
    wnBtn.verText = wnVer

    local wnBadge = wnBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    wnBadge:SetPoint("RIGHT", -8, 0)
    wnBadge:SetText(GSF.ColorText("NEW", GSF.COLORS.YELLOW_HEX))
    wnBtn.newBadge = wnBadge

    wnBtn:SetScript("OnClick", function()
        if UI.ShowWhatsNew then UI.ShowWhatsNew() end
    end)
    wnBtn:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("What's New in GearSim Forever", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("View release notes and version history (/gsf whatsnew).", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    wnBtn:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        if UI.RefreshWhatsNewButton then UI.RefreshWhatsNewButton() end
    end)
    f.whatsNewBtn = wnBtn

    function UI.RefreshWhatsNewButton()
        if not f.whatsNewBtn then return end
        local unread = UI.HasUnreadWhatsNew and UI.HasUnreadWhatsNew()
        f.whatsNewBtn.newBadge:SetShown(unread == true)
        f.whatsNewBtn.verText:SetText(GSF.ColorText("v" .. GSF.VERSION, unread and GSF.COLORS.ACCENT_HEX or GSF.COLORS.MUTED_HEX))
        if unread then
            f.whatsNewBtn:SetBackdropBorderColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.90)
        else
            f.whatsNewBtn:SetBackdropBorderColor(GSF.COLORS.BORDER[1], GSF.COLORS.BORDER[2], GSF.COLORS.BORDER[3], 0.70)
        end
    end
    UI.RefreshWhatsNewButton()

    -- Build all 5 modular tabs
    UI.BuildGearTab(f, sidebar)
    UI.BuildGearToGetTab(f, sidebar)
    UI.BuildWeightsTab(f, sidebar)
    UI.BuildSettingsTab(f, sidebar)
    UI.BuildGuideTab(f, sidebar)

    f:SetScript("OnShow", function()
        if UI.UpdateCharSheetTabSelected then UI.UpdateCharSheetTabSelected() end
    end)
    f:SetScript("OnHide", function()
        HideHeaderDropdown()
        if GSF.Vault and GSF.Vault.ResetViewedChar then
            GSF.Vault.ResetViewedChar()
        end
        if UI.UpdateCharSheetTabSelected then UI.UpdateCharSheetTabSelected() end
    end)

    f:Hide()
    return f
end

function UI.Toggle()
    if not UI.mainFrame then
        UI.mainFrame = CreateMainFrame()
        UI.ApplyTheme()
        SwitchTab("GEAR")
    end
    if UI.mainFrame:IsShown() then
        UI.mainFrame:Hide()
    else
        UI.mainFrame:Show()
        UI.Refresh(true)
    end
end

-- Incremental auto-merge for Gear to Get when uncached items arrive (never rescans already-scored items!)
local itemInfoFrame = CreateFrame("Frame")
itemInfoFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local refreshPending = false
itemInfoFrame:SetScript("OnEvent", function(_, _, itemID)
    if GSF.GearDB and GSF.GearDB.OnItemInfoReceived and itemID then
        GSF.GearDB.OnItemInfoReceived(itemID)
    end
    if not UI.mainFrame or not UI.mainFrame:IsShown() or activeTab ~= "GETGEAR" then return end
    if not UI.HasPendingGearItems() then return end
    if refreshPending then return end
    refreshPending = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0.25, function()
            refreshPending = false
            if UI.mainFrame and UI.mainFrame:IsShown() and activeTab == "GETGEAR" then
                UI.RefreshGearToGetTab(true)
            end
        end)
    else
        refreshPending = false
    end
end)

GSF.RegisterCallback("ADDON_READY", function()
    UI.AttachCharacterSheetButton()
end)

GSF.RegisterCallback("THEME_CHANGED", function()
    UI.ApplyTheme()
end)

GSF.RegisterCallback("WISHLIST_CHANGED", function()
    if UI.mainFrame and UI.mainFrame:IsShown() and activeTab == "GETGEAR" then
        UI.RefreshGearToGetTab(true)
    end
end)

GSF.RegisterCallback("VENDOR_PRICES_UPDATED", function()
    if UI.mainFrame and UI.mainFrame:IsShown() and activeTab == "GETGEAR" then
        UI.RefreshGearToGetTab(true)
    end
end)

GSF.RegisterCallback("PROFILE_CHANGED", function()
    UI.InvalidateGearQueryCache()
    UI.Refresh(false)
end)

GSF.RegisterCallback("GEAR_CHANGED", function(equipChanged)
    UI.InvalidateGearQueryCache()
    UI.Refresh(equipChanged == true)
end)

GSF.RegisterCallback("PARTY_CACHE_UPDATED", function()
    UI.RefreshPartyPill()
end)

GSF.RegisterCallback("VAULT_UPDATED", function()
    if UI.RefreshCharSwitcher then UI.RefreshCharSwitcher() end
    if UI.mainFrame and UI.mainFrame:IsShown() then
        if activeTab == "GEAR" then
            UI.RefreshGearTab(false)
        elseif activeTab == "GETGEAR" then
            UI.RefreshGearToGetTab(true)
        elseif activeTab == "SETTINGS" and UI.mainFrame.RefreshSettingsTab then
            UI.mainFrame.RefreshSettingsTab()
        end
    end
end)

GSF.RegisterCallback("VIEWED_CHAR_CHANGED", function()
    if UI.ClearGearSelection then UI.ClearGearSelection() end
    if UI.InvalidateGearQueryCache then UI.InvalidateGearQueryCache() end
    if UI.mainFrame and UI.mainFrame:IsShown() then
        UI.Refresh(true)
    end
end)

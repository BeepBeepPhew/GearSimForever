-- GearSimForever: Tab 3 (2-Column Stat Weights Editor with Stepper Controls, Raid Resists & WoWSims Bridge)
local _, GSF = ...

GSF.UI = GSF.UI or {}
local UI = GSF.UI

local ROLE_LABELS = {
    CASTER           = "Caster / Healer",
    RANGED_STATSTICK = "Ranged + Stat-Stick",
    MELEE_DW         = "Dual-Wield Melee",
    MELEE_2H         = "Two-Handed Melee",
    MELEE_SLOW_MH    = "Melee (Slow MH)",
    TANK_1H_SHIELD   = "1H + Shield Tank",
    FERAL_CAT        = "Feral Cat (Paw DPS)",
    FERAL_BEAR       = "Feral Bear Tank",
}

local MODE_LABELS = {
    ST       = "Single Target",
    AOE      = "AoE / Cleave",
    LEVELING = "Leveling",
    PVP      = "PvP / Twink",
}

local function BuildTopStatsSummary(weights, hitCap)
    local list = {}
    for stat, w in pairs(weights or {}) do
        if type(w) == "number" and w > 0.0001 then
            table.insert(list, { stat = stat, w = w, label = GSF.STAT_LABELS[stat] or stat })
        end
    end
    table.sort(list, function(a, b)
        if a.w ~= b.w then return a.w > b.w end
        return a.label < b.label
    end)
    local names = {}
    for i = 1, math.min(4, #list) do
        table.insert(names, list[i].label)
    end
    local focusStr = (#names > 0) and table.concat(names, ", ") or "None"
    local capStr = (hitCap and hitCap > 0) and (hitCap .. "%") or "None"
    return GSF.ColorText("Top Focus: ", GSF.COLORS.MUTED_HEX)
        .. GSF.ColorText(focusStr, GSF.COLORS.WHITE_HEX)
        .. GSF.ColorText("  •  Hit Cap: ", GSF.COLORS.MUTED_HEX)
        .. GSF.ColorText(capStr, GSF.COLORS.ACCENT_HEX)
end

local function GetModeRationale(mode, specCfg, weights, hitCap)
    local roleKey = (specCfg and specCfg.weaponRole) or "CASTER"
    local isHealer = weights and ((weights.HEAL or 0) > (weights.SP or 0))
    local isTank = (roleKey == "TANK_1H_SHIELD" or roleKey == "FERAL_BEAR")
    local isCaster = (roleKey == "CASTER" and not isHealer)
    local isRanged = (roleKey == "RANGED_STATSTICK")
    local capTxt = (hitCap and hitCap > 0) and (hitCap .. "% Hit Cap") or nil

    if mode == "ST" then
        if isHealer then
            return "Tuned for raid & dungeon boss healing throughput and mana longevity — prioritizes Healing Power, MP5, Intellect, and Crit for sustained fights."
        elseif isTank then
            return "Balances boss survival (Stamina, Armor, Defense/Avoidance) with single-target threat (" .. (capTxt or "no Hit Cap") .. ", Strength/SP/Crit) calibrated via WoWSims Forever."
        else
            return "Calibrated against WoWSims Forever Level 60 boss sims (" .. (capTxt or "no Hit Cap") .. "). Focuses purely on sustained boss DPS so throughput stats aren't diluted by survival stats."
        end
    elseif mode == "AOE" then
        if isHealer then
            return "Weighted for heavy party/raid splash healing — emphasizes Healing Power, MP5, and Intellect to sustain AoE heals across multi-target pulls."
        elseif isTank then
            return "Shifts toward multi-target snap threat (AoE/Spell Power & Block Value) alongside Armor and Stamina so you hold dungeon & raid packs cleanly."
        else
            return "Calibrated against WoWSims Forever multi-target sims (" .. (capTxt or "no Hit Cap") .. "). Shifts weights toward stats that scale cleave, AoE spells, and procs across packs."
        end
    elseif mode == "LEVELING" then
        if isHealer then
            return "Built for solo questing + dungeon healing — boosts Spirit, MP5, Stamina, and Wand/Ranged DPS so you drink less between pulls while staying dungeon-ready."
        elseif isTank then
            return "Blends Stamina, Armor, and weapon/attack power for fast solo kills and safe dungeon tanking, using a relaxed " .. (capTxt or "5% Hit Cap") .. " for same-level mobs."
        elseif isCaster then
            return "Uses a relaxed " .. (capTxt or "5% Hit Cap") .. " (same-level mobs) and adds Stamina, Spirit, and Wand DPS so you kill fast with less drinking and fewer deaths."
        elseif isRanged then
            return "Uses a relaxed " .. (capTxt or "5% Hit Cap") .. " (same-level mobs) and blends Stamina/Intellect sustain with strong Ranged DPS & Agility for smooth chain-pulling."
        else
            return "Uses a relaxed " .. (capTxt or "5% Hit Cap") .. " (same-level mobs) and blends Stamina/sustain with strong weapon DPS so you chain-pull safely with minimal downtime."
        end
    else -- PVP
        if isHealer then
            return "Built for PvP healing: heavily prioritizes Stamina for burst survival alongside Healing Power, Crit, and MP5 to keep teammates alive under pressure."
        else
            return "Built for player-vs-player combat (" .. (capTxt or "5% Hit Cap") .. "): heavily prioritizes Stamina for burst survival alongside Crit and Power for quick kills over long-fight sustain."
        end
    end
end

-- Complete list of all scorable stat keys exposed when "Show 0-weight stats" is enabled
local ALL_WEIGHT_STATS = {
    "STR", "AGI", "STA", "INT", "SPI",
    "AP", "RAP", "SP", "HEAL",
    "HIT", "CRIT", "HASTE", "MP5",
    "WEAPON_DPS", "WEAPON_SPEED", "RANGED_DPS", "RANGED_SPEED",
    "ARMOR", "DEFENSE", "DODGE", "PARRY", "BLOCK_CHANCE", "BLOCK_VALUE",
    "FIRE_RES", "NATURE_RES", "FROST_RES", "SHADOW_RES", "ARCANE_RES",
}

local showAllStats = false

local function GetWeightStep(val)
    if val >= 5 then return 0.50 end
    if val >= 1 then return 0.25 end
    return 0.10
end

local function HasCustomWeightsForActive(classFile, specKey, mode)
    local cw = GearSimForeverCharDB and GearSimForeverCharDB.customWeights
    if not cw then return false end
    local key = GSF.GetProfileKey(classFile, specKey, mode)
    local bucket = cw[key]
    if not bucket then return false end
    local specCfg = GSF.GetSpecConfig(classFile, specKey)
    local base = (specCfg and specCfg.modes and (specCfg.modes[mode] or specCfg.modes.ST)) or {}
    for stat, val in pairs(bucket) do
        if math.abs((val or 0) - (base[stat] or 0)) > 0.001 then
            return true
        end
    end
    return false
end

local presetMenuFrame = nil
local savePresetModal = nil
local activePresetName = nil
local activePresetDesc = nil
local activePresetProfileKey = nil

local function OpenSavePresetModal(defaultName, defaultDesc)
    if not savePresetModal then
        local m = CreateFrame("Frame", "GearSimForeverSavePresetModal", UIParent, "BackdropTemplate")
        m:SetSize(360, 232)
        m:SetPoint("CENTER")
        m:SetFrameStrata("DIALOG")
        m:SetToplevel(true)
        m:EnableMouse(true)
        m:SetMovable(true)
        m:RegisterForDrag("LeftButton")
        m:SetScript("OnDragStart", m.StartMoving)
        m:SetScript("OnDragStop", m.StopMovingOrSizing)
        m:SetClampedToScreen(true)
        UI.StyleBox(m, nil, nil, "DARK")
        if UISpecialFrames then
            tinsert(UISpecialFrames, "GearSimForeverSavePresetModal")
        end

        local hdr = m:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        hdr:SetPoint("TOPLEFT", 14, -12)
        hdr:SetText(GSF.ColorText("Save Weight Preset", GSF.COLORS.ACCENT_HEX))
        m.hdr = hdr

        local closeX = UI.CreateButton(m, 22, 20, "x", function() m:Hide() end)
        closeX:SetPoint("TOPRIGHT", -10, -9)

        local nameLbl = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        nameLbl:SetPoint("TOPLEFT", 14, -36)
        nameLbl:SetText(GSF.ColorText("Preset Name (existing name overwrites):", GSF.COLORS.MUTED_HEX))

        local nameBox = CreateFrame("EditBox", nil, m, "BackdropTemplate")
        nameBox:SetSize(332, 24)
        nameBox:SetPoint("TOPLEFT", 14, -52)
        nameBox:SetAutoFocus(false)
        nameBox:SetMaxLetters(28)
        nameBox:SetFontObject(GameFontHighlightSmall)
        nameBox:SetTextInsets(8, 8, 0, 0)
        UI.StyleBox(nameBox, nil, nil, "PANEL")
        m.nameBox = nameBox

        local descLbl = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        descLbl:SetPoint("TOPLEFT", 14, -84)
        descLbl:SetText(GSF.ColorText("Description (shown on hover & in Why Weights card):", GSF.COLORS.MUTED_HEX))

        local descBg = CreateFrame("Frame", nil, m, "BackdropTemplate")
        descBg:SetSize(332, 82)
        descBg:SetPoint("TOPLEFT", 14, -100)
        UI.StyleBox(descBg, nil, nil, "PANEL")

        local descScroll = CreateFrame("ScrollFrame", nil, descBg)
        descScroll:SetPoint("TOPLEFT", 6, -6)
        descScroll:SetPoint("BOTTOMRIGHT", -6, 6)
        descScroll:EnableMouseWheel(true)

        local descBox = CreateFrame("EditBox", nil, descScroll)
        descBox:SetWidth(316)
        descBox:SetMultiLine(true)
        descBox:SetAutoFocus(false)
        descBox:SetMaxLetters(260)
        descBox:SetFontObject(GameFontHighlightSmall)
        descBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        descScroll:SetScrollChild(descBox)
        descBg:EnableMouse(true)
        descBg:SetScript("OnMouseDown", function() descBox:SetFocus() end)
        m.descBox = descBox

        local function DoSave()
            local nm = (nameBox:GetText() or ""):match("^%s*(.-)%s*$")
            if nm == "" then
                GSF.Print("Please enter a preset name.")
                nameBox:SetFocus()
                return
            end
            local ds = (descBox:GetText() or ""):match("^%s*(.-)%s*$")
            activePresetName = nm
            activePresetDesc = (ds ~= "") and ds or nil
            activePresetProfileKey = GSF.GetProfileKey()
            GSF.SaveWeightPreset(nm, ds)
            m:Hide()
        end

        nameBox:SetScript("OnEnterPressed", function() descBox:SetFocus() end)
        nameBox:SetScript("OnEscapePressed", function() m:Hide() end)

        local saveBtn = UI.CreateButton(m, 110, 24, "Save Preset", DoSave)
        saveBtn:SetPoint("BOTTOMRIGHT", -14, 12)

        local cancelBtn = UI.CreateButton(m, 80, 24, "Cancel", function() m:Hide() end)
        cancelBtn:SetPoint("RIGHT", saveBtn, "LEFT", -8, 0)

        savePresetModal = m
    end

    UI.StyleBox(savePresetModal, nil, nil, "DARK")
    savePresetModal.hdr:SetText(GSF.ColorText("Save Weight Preset", GSF.COLORS.ACCENT_HEX))
    savePresetModal.nameBox:SetText(defaultName or "")
    savePresetModal.descBox:SetText(defaultDesc or "")
    savePresetModal:Show()
    savePresetModal.nameBox:SetFocus()
    savePresetModal.nameBox:HighlightText()
end

function UI.RefreshWeightsTab()
    local f = UI.mainFrame
    if not f or not f.weightsPanel then return end
    local panel = f.weightsPanel

    for _, row in ipairs(panel.rows) do row:Hide() end

    local snap, isAlt = nil, false
    if GSF.Vault and GSF.Vault.GetViewedChar then
        snap, isAlt = GSF.Vault.GetViewedChar()
    end
    local classFile = (isAlt and snap and snap.class) or GSF.GetPlayerClass()
    local specKey = (isAlt and snap and snap.spec) or GSF.GetActiveSpec()
    local mode = (isAlt and snap and snap.mode) or GSF.GetActiveMode()
    local weights = (isAlt and snap)
        and GSF.GetWeights(classFile, specKey, mode, snap.customWeights, true)
        or GSF.GetWeights(classFile, specKey, mode)
    local specCfg = GSF.GetSpecConfig(classFile, specKey)

    local isHCActive = (not isAlt) and GSF.IsHardcoreActive and GSF.IsHardcoreActive() or false
    local isHC = isHCActive and mode ~= "PVP"
    local specLabel = (specCfg and specCfg.label) or specKey
    local baseModeLabel = (mode == "PVP" and isHCActive) and "Mak'gora / PvP" or (MODE_LABELS[mode] or mode)
    local modeLabel = baseModeLabel .. (isHC and " [HC]" or "")
    local roleKey = (specCfg and specCfg.weaponRole) or "CASTER"
    local roleLabel = ROLE_LABELS[roleKey] or roleKey
    local hitCap = GSF.Scorer.GetEffectiveHitCap(specCfg, mode)
    local isCustom = isAlt and (snap and snap.customWeights ~= nil) or HasCustomWeightsForActive(classFile, specKey, mode)

    if isAlt and snap then
        panel.subTitle:SetText(GSF.ColorText(
            string.format("Viewing %s (%s • %s)  —  Frozen Snapshot (Read-Only)", snap.name or "Alt", specLabel, modeLabel),
            GSF.COLORS.YELLOW_HEX
        ))
    else
        panel.subTitle:SetText(GSF.ColorText(
            string.format("%s • %s  —  Use - / + or type an exact value to customize", specLabel, modeLabel),
            GSF.COLORS.MUTED_HEX
        ))
    end

    -- Update Right Column Card 1: Active Profile
    if panel.profileCard then
        panel.profileCard.hdr:SetText(GSF.ColorText("Active Profile", GSF.COLORS.ACCENT_HEX))
        panel.profileCard.customTag:SetShown(isCustom)
        panel.profileCard.specVal:SetText(GSF.ColorText(specLabel, GSF.COLORS.WHITE_HEX))
        panel.profileCard.modeVal:SetText(GSF.ColorText(modeLabel, GSF.COLORS.WHITE_HEX))
        panel.profileCard.roleVal:SetText(GSF.ColorText(roleLabel, GSF.COLORS.WHITE_HEX))
        panel.profileCard.capVal:SetText(GSF.ColorText(hitCap > 0 and (tostring(hitCap) .. "%") or "None", GSF.COLORS.ACCENT_HEX))
        if isCustom then
            panel.profileCard.resetBtn.label:SetText(GSF.ColorText("Reset to Defaults", GSF.COLORS.YELLOW_HEX))
        else
            panel.profileCard.resetBtn.label:SetText(GSF.ColorText("Reset to Defaults", GSF.COLORS.MUTED_HEX))
        end
        if panel.profileCard.presetBtn then
            local curKey = GSF.GetProfileKey()
            if activePresetProfileKey and activePresetProfileKey ~= curKey then
                activePresetName = nil
                activePresetDesc = nil
                activePresetProfileKey = nil
            end
            local presets = GearSimForeverCharDB and GearSimForeverCharDB.savedWeightPresets or {}
            local buildList = GSF.BUILD_PRESETS and GSF.BUILD_PRESETS[GSF.GetPlayerClass()] or {}
            local cnt = #buildList
            for _ in pairs(presets) do cnt = cnt + 1 end
            local isBuildActive = false
            for _, bp in ipairs(buildList) do
                if activePresetName == bp.label then isBuildActive = true break end
            end
            if activePresetName and not presets[activePresetName] and not isBuildActive then
                activePresetName = nil
                activePresetDesc = nil
            end
            local lbl = activePresetName or (cnt > 0 and ("Presets (" .. cnt .. ")") or "Saved Presets")
            panel.profileCard.presetBtn.label:SetText(lbl)
        end
    end

    -- Update Right Column Card 2: Raid Resist Preset active highlights
    if panel.resistCard then
        panel.resistCard.hdr:SetText(GSF.ColorText("Raid Resist Presets", GSF.COLORS.ACCENT_HEX))
        for _, rb in ipairs(panel.resistBtns or {}) do
            local active = rb._stat and ((weights[rb._stat] or 0) > 0.05)
            rb._activeHighlight = active
            if active then
                UI.StyleBox(rb, GSF.COLORS.TAB_ACTIVE_BG, GSF.COLORS.ACCENT, nil, true)
            else
                UI.StyleBox(rb, GSF.COLORS.BG_ELEVATED, GSF.COLORS.BORDER, nil, true)
            end
        end
    end
    if panel.bridgeCard then
        panel.bridgeCard.hdr:SetText(GSF.ColorText("WoWSims & Sharing", GSF.COLORS.ACCENT_HEX))
    end
    if panel.whyModeCard then
        local hdrTitle = (activePresetName and not isAlt)
            and ("Preset: " .. activePresetName)
            or ("Why " .. modeLabel .. " Weights?")
        local bodyTxt = (activePresetName and activePresetDesc and activePresetDesc ~= "" and not isAlt)
            and activePresetDesc
            or GetModeRationale(mode, specCfg, weights, hitCap)
        if isHC and not activePresetName then
            bodyTxt = "Hardcore Ruleset Active: " .. bodyTxt .. " (Track 3 EHP layer boosts Stamina, Armor, Avoidance & Hit reliability to minimize death risk.)"
        end
        panel.whyModeCard.hdr:SetText(GSF.ColorText(hdrTitle, GSF.COLORS.ACCENT_HEX))
        panel.whyModeCard.focus:SetText(BuildTopStatsSummary(weights, hitCap))
        panel.whyModeCard.body:SetText(GSF.ColorText(bodyTxt, "C8D2DE"))
    end

    -- Build sorted weight list & compute max weight for proportional visual bar
    local list = {}
    local seen = {}
    local maxW = 0.01
    for stat, w in pairs(weights) do
        seen[stat] = true
        if w > maxW then maxW = w end
        table.insert(list, { stat = stat, weight = w, label = GSF.STAT_LABELS[stat] or stat })
    end
    if showAllStats then
        for _, stat in ipairs(ALL_WEIGHT_STATS) do
            if not seen[stat] then
                seen[stat] = true
                table.insert(list, { stat = stat, weight = 0, label = GSF.STAT_LABELS[stat] or stat })
            end
        end
    end
    table.sort(list, function(a, b)
        if math.abs(a.weight - b.weight) > 0.001 then return a.weight > b.weight end
        return a.label < b.label
    end)

    local acc = GSF.COLORS.ACCENT
    local yOffset = 0
    for idx, entry in ipairs(list) do
        local row = panel.rows[idx]
        if not row then
            row = CreateFrame("Frame", nil, panel.scrollChild, "BackdropTemplate")
            row:SetSize(394, 28)
            UI.StyleBox(row, nil, nil, "ELEVATED")

            row.bar = row:CreateTexture(nil, "ARTWORK")
            row.bar:SetPoint("TOPLEFT", 2, -2)
            row.bar:SetPoint("BOTTOMLEFT", 2, 2)
            row.bar:SetWidth(10)

            row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.name:SetPoint("LEFT", 10, 0)
            row.name:SetWidth(250); row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)

            -- Inline stepper controls: [-] [ 16.00 ] [+]
            row.plusBtn = UI.CreateButton(row, 20, 20, "+", function(self)
                local p = self:GetParent()
                if p._stat then
                    activePresetName = nil
                    local cur = p._val or 0
                    local nextVal = math.max(0, cur + GetWeightStep(cur))
                    GSF.SetCustomWeight(p._stat, math.floor(nextVal * 100 + 0.5) / 100)
                end
            end)
            row.plusBtn:SetPoint("RIGHT", -6, 0)

            row.edit = CreateFrame("EditBox", nil, row, "BackdropTemplate")
            row.edit:SetSize(56, 20)
            row.edit:SetPoint("RIGHT", row.plusBtn, "LEFT", -3, 0)
            row.edit:SetAutoFocus(false)
            row.edit:SetFontObject(GameFontHighlightSmall)
            row.edit:SetJustifyH("CENTER")
            UI.StyleBox(row.edit, nil, nil, "DARK")

            local function CommitEdit(self)
                local num = tonumber(self:GetText())
                if num and num >= 0 and self._stat and math.abs(num - (self._lastCommitted or -1)) > 0.001 then
                    activePresetName = nil
                    self._lastCommitted = num
                    GSF.SetCustomWeight(self._stat, num)
                end
            end
            row.edit:SetScript("OnEnterPressed", function(self) CommitEdit(self); self:ClearFocus() end)
            row.edit:SetScript("OnEditFocusLost", CommitEdit)
            row.edit:SetScript("OnEscapePressed", function(self)
                self:SetText(string.format("%.2f", self._lastCommitted or 0))
                self:ClearFocus()
            end)

            row.minusBtn = UI.CreateButton(row, 20, 20, "-", function(self)
                local p = self:GetParent()
                if p._stat then
                    activePresetName = nil
                    local cur = p._val or 0
                    local nextVal = math.max(0, cur - GetWeightStep(cur))
                    GSF.SetCustomWeight(p._stat, math.floor(nextVal * 100 + 0.5) / 100)
                end
            end)
            row.minusBtn:SetPoint("RIGHT", row.edit, "LEFT", -3, 0)

            panel.rows[idx] = row
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -yOffset)
        row._stat = entry.stat
        row._val = entry.weight
        local isZero = (entry.weight or 0) <= 0.0001
        local nameHex = isZero and GSF.COLORS.MUTED_HEX or GSF.COLORS.WHITE_HEX
        row.name:SetText(GSF.ColorText(entry.label, nameHex) .. GSF.ColorText("  " .. entry.stat, GSF.COLORS.MUTED_HEX))

        if isZero then
            row.bar:Hide()
        else
            local frac = math.max(0.02, math.min(1.0, entry.weight / maxW))
            row.bar:SetWidth(math.max(4, math.floor(268 * frac)))
            row.bar:SetColorTexture(acc[1], acc[2], acc[3], 0.16)
            row.bar:Show()
        end

        row.edit._stat = entry.stat
        row.edit._lastCommitted = entry.weight
        if panel.profileCard.resetBtn then
            panel.profileCard.resetBtn:SetEnabled(not isAlt)
            panel.profileCard.resetBtn:SetAlpha(isAlt and 0.45 or 1)
        end
        if panel.profileCard.presetBtn then
            panel.profileCard.presetBtn:SetEnabled(not isAlt)
            panel.profileCard.presetBtn:SetAlpha(isAlt and 0.45 or 1)
        end
        if panel.resistBtns then
            for _, rb in ipairs(panel.resistBtns) do
                rb:SetEnabled(not isAlt)
                rb:SetAlpha(isAlt and 0.45 or 1)
            end
        end
        if not row.edit:HasFocus() then
            row.edit:SetText(string.format("%.2f", entry.weight))
        end
        row.edit:EnableMouse(not isAlt)
        row.plusBtn:SetShown(not isAlt)
        row.minusBtn:SetShown(not isAlt)
        row:Show()
        yOffset = yOffset + 32
    end

    local prevScroll = panel.scroll:GetVerticalScroll() or 0
    local contentH = math.max(120, yOffset + 6)
    panel.scrollChild:SetHeight(contentH)
    local maxScroll = math.max(0, contentH - (panel.scroll:GetHeight() or 0))
    panel.scroll:SetVerticalScroll(math.max(0, math.min(maxScroll, prevScroll)))
end

function UI.BuildWeightsTab(f, sidebar)
    local weightsPanel = CreateFrame("Frame", nil, f)
    weightsPanel:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 0, 0)
    weightsPanel:SetPoint("BOTTOMRIGHT", 0, 0)
    weightsPanel:Hide()

    local title = weightsPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText(GSF.ColorText("Stat Weights", GSF.COLORS.WHITE_HEX))

    local subTitle = weightsPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subTitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    weightsPanel.subTitle = subTitle

    -- Toggle switch: expose all 0.00 stats (Block Value, Spell Power, Armor, Resists, etc.)
    local showAllChk = CreateFrame("CheckButton", nil, weightsPanel, "UICheckButtonTemplate")
    showAllChk:SetSize(22, 22)
    showAllChk:SetPoint("TOPRIGHT", -138, -16)
    showAllChk:SetChecked(showAllStats)
    local showAllLbl = showAllChk:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    showAllLbl:SetPoint("LEFT", showAllChk, "RIGHT", 2, 0)
    showAllLbl:SetText(GSF.ColorText("Show 0-weight stats", GSF.COLORS.MUTED_HEX))
    showAllChk:SetScript("OnClick", function(self)
        showAllStats = self:GetChecked() and true or false
        showAllLbl:SetText(GSF.ColorText("Show 0-weight stats", showAllStats and GSF.COLORS.WHITE_HEX or GSF.COLORS.MUTED_HEX))
        UI.RefreshWeightsTab()
    end)
    showAllChk:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine("Show All Stats (incl. 0.00)", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Unhide every scorable stat (Spell Power, Block Value, Armor, Resists, etc.) so you can assign custom weights even to stats that default to 0 for your spec.", 0.85, 0.85, 0.85, true)
        GameTooltip:Show()
    end)
    showAllChk:SetScript("OnLeave", function() GameTooltip:Hide() end)
    weightsPanel.showAllChk = showAllChk

    -- Left Column: Framed Scrollable Stat Weights Card (leaves room at bottom for live Mode Rationale card)
    local listCard = CreateFrame("Frame", nil, weightsPanel, "BackdropTemplate")
    listCard:SetPoint("TOPLEFT", 16, -54)
    listCard:SetPoint("BOTTOMLEFT", 16, 118)
    listCard:SetWidth(416)
    listCard:SetClipsChildren(true)
    UI.StyleBox(listCard, nil, nil, "PANEL")

    -- Bottom-Left Card: Live Active Mode Rationale + Top Focus Summary (updates live with Mode dropdown)
    local whyModeCard = CreateFrame("Frame", nil, weightsPanel, "BackdropTemplate")
    whyModeCard:SetPoint("BOTTOMLEFT", 16, 14)
    whyModeCard:SetSize(416, 96)
    UI.StyleBox(whyModeCard, nil, nil, "PANEL")

    whyModeCard.hdr = whyModeCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    whyModeCard.hdr:SetPoint("TOPLEFT", 12, -9)
    whyModeCard.hdr:SetText(GSF.ColorText("Why These Weights?", GSF.COLORS.ACCENT_HEX))

    local modeGuideBtn = UI.CreateButton(whyModeCard, 86, 18, "Mode Guide >", function()
        if UI.SwitchTab then UI.SwitchTab("GUIDE") end
    end)
    modeGuideBtn:SetPoint("TOPRIGHT", -10, -7)

    whyModeCard.focus = whyModeCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    whyModeCard.focus:SetPoint("TOPLEFT", 12, -28)
    whyModeCard.focus:SetPoint("TOPRIGHT", -12, -28)
    whyModeCard.focus:SetJustifyH("LEFT")
    whyModeCard.focus:SetWordWrap(false)

    whyModeCard.body = whyModeCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    whyModeCard.body:SetPoint("TOPLEFT", 12, -45)
    whyModeCard.body:SetPoint("BOTTOMRIGHT", -12, 8)
    whyModeCard.body:SetJustifyH("LEFT")
    whyModeCard.body:SetJustifyV("TOP")
    whyModeCard.body:SetWordWrap(true)
    weightsPanel.whyModeCard = whyModeCard

    local scroll = CreateFrame("ScrollFrame", nil, listCard)
    scroll:SetPoint("TOPLEFT", 10, -10)
    scroll:SetPoint("BOTTOMRIGHT", -10, 10)
    scroll:EnableMouseWheel(true)
    scroll:SetClipsChildren(true)

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(396, 360)
    scroll:SetScrollChild(child)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        local maxS = math.max(0, (child:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 32))))
    end)
    UI.AttachScrollbar(scroll, child, 6)
    weightsPanel.scroll = scroll
    weightsPanel.scrollChild = child
    weightsPanel.rows = {}

    -- Right Column Card 1: Active Profile Summary, Saved Presets & Reset
    local profileCard = CreateFrame("Frame", nil, weightsPanel, "BackdropTemplate")
    profileCard:SetPoint("TOPRIGHT", -16, -54)
    profileCard:SetSize(236, 174)
    UI.StyleBox(profileCard, nil, nil, "PANEL")

    profileCard.hdr = profileCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    profileCard.hdr:SetPoint("TOPLEFT", 12, -10)
    profileCard.hdr:SetText(GSF.ColorText("Active Profile", GSF.COLORS.ACCENT_HEX))

    profileCard.customTag = profileCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    profileCard.customTag:SetPoint("TOPRIGHT", -12, -11)
    profileCard.customTag:SetText(GSF.ColorText("Customized", GSF.COLORS.YELLOW_HEX))
    profileCard.customTag:Hide()

    local function AddInfoLine(y, label)
        local l = profileCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l:SetPoint("TOPLEFT", 12, y)
        l:SetText(GSF.ColorText(label, GSF.COLORS.MUTED_HEX))
        local v = profileCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        v:SetPoint("TOPRIGHT", -12, y)
        return v
    end
    profileCard.specVal = AddInfoLine(-32, "Spec:")
    profileCard.modeVal = AddInfoLine(-50, "Mode:")
    profileCard.roleVal = AddInfoLine(-68, "Role:")
    profileCard.capVal  = AddInfoLine(-86, "Hit Cap:")

    -- Named Custom Presets row: [Saved Presets v] [Save]
    local function TogglePresetMenu(anchorBtn)
        if presetMenuFrame and presetMenuFrame:IsShown() then
            presetMenuFrame:Hide()
            return
        end
        local presets = GearSimForeverCharDB and GearSimForeverCharDB.savedWeightPresets or {}
        local names = {}
        for k in pairs(presets) do table.insert(names, k) end
        table.sort(names)
        local buildList = GSF.BUILD_PRESETS and GSF.BUILD_PRESETS[GSF.GetPlayerClass()] or {}

        if not presetMenuFrame then
            local pm = CreateFrame("Frame", nil, weightsPanel, "BackdropTemplate")
            pm:SetFrameStrata("DIALOG")
            pm:SetWidth(226)
            UI.StyleBox(pm, nil, nil, "DARK")
            pm.rows = {}
            local er = CreateFrame("Button", nil, pm)
            er:SetSize(218, 22)
            er:SetPoint("TOPLEFT", 4, -4)
            er.txt = er:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            er.txt:SetPoint("LEFT", 8, 0)
            er.txt:SetText(GSF.ColorText("No saved presets yet — click Save!", GSF.COLORS.MUTED_HEX))
            er:SetScript("OnClick", function() pm:Hide() end)
            er:Hide()
            pm.emptyRow = er
            presetMenuFrame = pm
        end
        for _, r in ipairs(presetMenuFrame.rows) do r:Hide() end
        presetMenuFrame.emptyRow:Hide()

        local totalRows = #names + #buildList
        if totalRows == 0 then
            presetMenuFrame.emptyRow:Show()
            presetMenuFrame:SetHeight(30)
        else
            local function GetOrCreateRow(idx)
                local row = presetMenuFrame.rows[idx]
                if not row then
                    row = CreateFrame("Button", nil, presetMenuFrame, "BackdropTemplate")
                    row:SetSize(218, 22)
                    row.txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    row.txt:SetPoint("LEFT", 8, 0); row.txt:SetWidth(182); row.txt:SetJustifyH("LEFT"); row.txt:SetWordWrap(false)
                    row.delBtn = CreateFrame("Button", nil, row)
                    row.delBtn:SetSize(20, 20); row.delBtn:SetPoint("RIGHT", -2, 0)
                    local dTxt = row.delBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                    dTxt:SetPoint("CENTER"); dTxt:SetText(GSF.ColorText("x", GSF.COLORS.RED_HEX))
                    row:SetScript("OnEnter", function(self)
                        self:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
                        self:SetBackdropColor(GSF.COLORS.TAB_ACTIVE_BG[1], GSF.COLORS.TAB_ACTIVE_BG[2], GSF.COLORS.TAB_ACTIVE_BG[3], 0.9)
                        if self._tipDesc then
                            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                            GameTooltip:AddLine(self._tipTitle or "Built-In Build Preset", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
                            GameTooltip:AddLine(self._tipDesc, 0.86, 0.90, 0.94, true)
                            GameTooltip:AddLine(self._tipHint or "Click to apply onto your active mode (Reset anytime).", 0.65, 0.72, 0.80, true)
                            GameTooltip:Show()
                        end
                    end)
                    row:SetScript("OnLeave", function(self)
                        self:SetBackdrop(nil)
                        if self._tipDesc then GameTooltip:Hide() end
                    end)
                    presetMenuFrame.rows[idx] = row
                end
                row._tipTitle = nil
                row._tipDesc = nil
                row._tipHint = nil
                return row
            end

            local rowIdx = 0
            for _, pName in ipairs(names) do
                rowIdx = rowIdx + 1
                local row = GetOrCreateRow(rowIdx)
                row:ClearAllPoints(); row:SetPoint("TOPLEFT", 4, -4 - ((rowIdx - 1) * 24))
                local hex = (pName == activePresetName) and GSF.COLORS.ACCENT_HEX or GSF.COLORS.WHITE_HEX
                row.txt:SetText(GSF.ColorText(pName, hex))
                local _, pDesc = GSF.GetSavedPresetData(pName)
                row._tipTitle = pName .. " (Saved Preset)"
                row._tipDesc = (pDesc and pDesc ~= "") and pDesc or "Custom saved weight preset."
                row._tipHint = "Click to load onto your active mode (click Save to edit name/description)."
                row:SetScript("OnClick", function()
                    activePresetName = pName
                    activePresetDesc = (pDesc and pDesc ~= "") and pDesc or nil
                    activePresetProfileKey = GSF.GetProfileKey()
                    presetMenuFrame:Hide()
                    GSF.LoadWeightPreset(pName)
                end)
                row.delBtn:SetScript("OnClick", function()
                    if activePresetName == pName then
                        activePresetName = nil
                        activePresetDesc = nil
                    end
                    GSF.DeleteWeightPreset(pName)
                    presetMenuFrame:Hide()
                end)
                row.delBtn:Show()
                row:Show()
            end

            for _, bp in ipairs(buildList) do
                rowIdx = rowIdx + 1
                local row = GetOrCreateRow(rowIdx)
                row:ClearAllPoints(); row:SetPoint("TOPLEFT", 4, -4 - ((rowIdx - 1) * 24))
                local hex = (bp.label == activePresetName) and GSF.COLORS.ACCENT_HEX or "c8a6ff"
                row.txt:SetText(GSF.ColorText(bp.label, hex))
                row._tipTitle = bp.label .. " (Built-In Preset)"
                row._tipDesc = bp.desc
                if bp.targetMode then
                    local mLbl = (bp.targetMode == "PVP" and "PvP / Twink") or (bp.targetMode == "AOE" and "AoE") or bp.targetMode
                    row._tipHint = "Auto-switches to " .. mLbl .. " mode & applies weights (click Save to clone & edit)."
                else
                    row._tipHint = "Applies weights to your currently active mode (click Save to clone & edit)."
                end
                row:SetScript("OnClick", function()
                    activePresetName = bp.label
                    activePresetDesc = bp.desc
                    activePresetProfileKey = GSF.GetProfileKey(nil, nil, bp.targetMode or GSF.GetActiveMode())
                    presetMenuFrame:Hide()
                    GSF.ApplyBuildPreset(bp.key)
                end)
                row.delBtn:Hide()
                row:Show()
            end

            presetMenuFrame:SetHeight((rowIdx * 24) + 8)
        end
        presetMenuFrame:ClearAllPoints()
        presetMenuFrame:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -2)
        presetMenuFrame:Show()
    end

    local presetBtn = UI.CreateButton(profileCard, 152, 22, "Saved Presets", function(self) TogglePresetMenu(self) end)
    presetBtn:SetPoint("TOPLEFT", 12, -110)
    presetBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Weight Presets (Saved & Built-In Builds)", GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3])
        GameTooltip:AddLine("Load your own saved weight profiles or 1-click apply an additional built-in build preset onto your active Spec + Mode.\n\nPvP/AoE presets automatically switch to their matching Mode so your other modes stay untouched. Hit 'Reset to Defaults' anytime.", 0.86, 0.90, 0.94, true)
        GameTooltip:Show()
    end)
    presetBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local pArrow = presetBtn:CreateTexture(nil, "OVERLAY")
    pArrow:SetSize(11, 11); pArrow:SetPoint("RIGHT", -5, -1)
    pArrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    pArrow:SetVertexColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.95)
    presetBtn.label:ClearAllPoints()
    presetBtn.label:SetPoint("LEFT", 8, 0); presetBtn.label:SetPoint("RIGHT", -18, 0)
    presetBtn.label:SetJustifyH("LEFT"); presetBtn.label:SetWordWrap(false)
    profileCard.presetBtn = presetBtn

    local savePresetBtn = UI.CreateButton(profileCard, 54, 22, "Save", function()
        if presetMenuFrame then presetMenuFrame:Hide() end
        local mode = GSF.GetActiveMode()
        local specCfg = GSF.GetSpecConfig(GSF.GetPlayerClass(), GSF.GetActiveSpec())
        local curW = GSF.GetWeights(GSF.GetPlayerClass(), GSF.GetActiveSpec(), mode)
        local hitCap = GSF.Scorer.GetEffectiveHitCap(specCfg, mode)
        local defaultDesc = (activePresetDesc and activePresetDesc ~= "")
            and activePresetDesc
            or GetModeRationale(mode, specCfg, curW, hitCap)
        OpenSavePresetModal(activePresetName or "", defaultDesc)
    end)
    savePresetBtn:SetPoint("LEFT", presetBtn, "RIGHT", 6, 0)

    profileCard.resetBtn = UI.CreateButton(profileCard, 212, 22, "Reset to Defaults", function()
        activePresetName = nil
        activePresetDesc = nil
        GSF.ResetCustomWeights()
    end)
    profileCard.resetBtn:SetPoint("BOTTOM", 0, 10)
    weightsPanel.profileCard = profileCard

    -- Right Column Card 2: Raid Resist Presets (2x2 Grid + Clear)
    local resistCard = CreateFrame("Frame", nil, weightsPanel, "BackdropTemplate")
    resistCard:SetPoint("TOPLEFT", profileCard, "BOTTOMLEFT", 0, -8)
    resistCard:SetSize(236, 138)
    UI.StyleBox(resistCard, nil, nil, "PANEL")

    resistCard.hdr = resistCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    resistCard.hdr:SetPoint("TOPLEFT", 12, -10)
    resistCard.hdr:SetText(GSF.ColorText("Raid Resist Presets", GSF.COLORS.ACCENT_HEX))

    local resSub = resistCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    resSub:SetPoint("TOPLEFT", 12, -28)
    resSub:SetText(GSF.ColorText("1-click resist boost for boss fights", GSF.COLORS.MUTED_HEX))

    local ALL_RES = { "FIRE_RES", "NATURE_RES", "FROST_RES", "SHADOW_RES", "ARCANE_RES" }
    local function ApplyResistPreset(statKey, weightVal, label)
        activePresetName = nil
        local updates = statKey and { [statKey] = weightVal } or nil
        GSF.SetCustomWeightsBatch(updates, ALL_RES)
        GSF.Print(statKey and ("Applied " .. label .. " preset (" .. statKey .. "=" .. weightVal .. ").") or "Cleared raid resistance weights.")
    end

    local resPresets = {
        { label = "MC Fire",    stat = "FIRE_RES",   w = 2.8, col = 0, row = 0 },
        { label = "AQ Nature",  stat = "NATURE_RES", w = 2.8, col = 1, row = 0 },
        { label = "Naxx Frost", stat = "FROST_RES",  w = 2.8, col = 0, row = 1 },
        { label = "Shadow",     stat = "SHADOW_RES", w = 2.5, col = 1, row = 1 },
    }
    weightsPanel.resistBtns = {}
    for _, rp in ipairs(resPresets) do
        local rb = UI.CreateButton(resistCard, 102, 24, rp.label, function()
            ApplyResistPreset(rp.stat, rp.w, rp.label)
        end, true)
        rb._stat = rp.stat
        rb:SetPoint("TOPLEFT", 12 + (rp.col * 110), -48 - (rp.row * 30))
        table.insert(weightsPanel.resistBtns, rb)
    end

    local clearResBtn = UI.CreateButton(resistCard, 212, 22, "Clear Resists", function()
        ApplyResistPreset(nil, 0, "Clear")
    end)
    clearResBtn:SetPoint("BOTTOM", 0, 10)
    weightsPanel.resistCard = resistCard

    -- Right Column Card 3: WoWSims & Sharing
    local bridgeCard = CreateFrame("Frame", nil, weightsPanel, "BackdropTemplate")
    bridgeCard:SetPoint("TOPLEFT", resistCard, "BOTTOMLEFT", 0, -8)
    bridgeCard:SetPoint("BOTTOMRIGHT", -16, 14)
    UI.StyleBox(bridgeCard, nil, nil, "PANEL")

    bridgeCard.hdr = bridgeCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    bridgeCard.hdr:SetPoint("TOPLEFT", 12, -10)
    bridgeCard.hdr:SetText(GSF.ColorText("WoWSims & Sharing", GSF.COLORS.ACCENT_HEX))

    local importBtn = UI.CreateButton(bridgeCard, 212, 24, "Import Weights (Pawn / Sim)", function()
        UI.ShowTextModal(
            "Import Stat Weights (WoWSims / Pawn)",
            "Paste a Pawn string or key=value weights (e.g. SP=1.0, HIT=14.0, CRIT=9.5) to apply to your active Spec & Mode.",
            "",
            true
        )
    end)
    importBtn:SetPoint("TOPLEFT", 12, -32)

    local exportWeightsBtn = UI.CreateButton(bridgeCard, 212, 24, "Copy Active Weights", function()
        UI.ShowTextModal(
            "Share / Backup Stat Weights",
            "Press Ctrl+C to copy your active Spec & Mode weights.",
            GSF.SimBridge.ExportWeightsString(),
            false
        )
    end)
    exportWeightsBtn:SetPoint("TOPLEFT", 12, -62)

    local exportSimBtn = UI.CreateButton(bridgeCard, 212, 24, "Export Character to WoWSims", function()
        UI.ShowTextModal(
            "Export Character to WoWSims Forever",
            "Press Ctrl+C to copy your live character gear JSON for wowsims.com/forever or tools/calibrate_wowsim.py.",
            GSF.SimBridge.ExportCharacterJSON(),
            false
        )
    end)
    exportSimBtn:SetPoint("TOPLEFT", 12, -92)
    weightsPanel.bridgeCard = bridgeCard

    f.weightsPanel = weightsPanel
end

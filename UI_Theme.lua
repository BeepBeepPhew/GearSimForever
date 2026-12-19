-- GearSimForever: Shared UI Theme Engine, Widgets, Modal & Character Sheet Button
local _, GSF = ...

GSF.UI = GSF.UI or {}
local UI = GSF.UI

UI.QUALITY_RGB = {
    [2] = { 0.12, 1.00, 0.00 }, -- Uncommon
    [3] = { 0.00, 0.52, 1.00 }, -- Rare
    [4] = { 0.72, 0.30, 1.00 }, -- Epic
    [5] = { 1.00, 0.50, 0.00 }, -- Legendary
}

local themedFrames = {} -- [frame] = role
local themedScrollbars = {} -- list of scrollbar track frames
local modalFrame = nil
UI.charSheetBtn = nil

local function BuildThemeBackdrop(isSmallControl)
    local t = GSF.GetActiveTheme()
    if isSmallControl and (t.EDGE_SIZE or 1) > 4 then
        return {
            bgFile   = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile     = false,
            edgeSize = 10,
            insets   = { left = 2, right = 2, top = 2, bottom = 2 },
        }
    end
    return {
        bgFile   = t.BG_FILE,
        edgeFile = t.EDGE_FILE,
        tile     = t.TILE == true,
        tileSize = t.TILE_SIZE or 0,
        edgeSize = t.EDGE_SIZE or 1,
        insets   = { left = t.INSET or 1, right = t.INSET or 1, top = t.INSET or 1, bottom = t.INSET or 1 },
    }
end

function UI.ApplyRoleStyle(frame, role)
    local isSmall = (role == "BTN" or role == "ELEVATED" or role == "PILL")
    frame:SetBackdrop(BuildThemeBackdrop(isSmall))
    local bg = GSF.COLORS.BG_PANEL
    local border = GSF.COLORS.BORDER
    if role == "DARK" then
        bg = GSF.COLORS.BG_DARK
    elseif role == "ELEVATED" or role == "BTN" then
        bg = GSF.COLORS.BG_ELEVATED
    elseif role == "ACCENT_PANEL" then
        bg = GSF.COLORS.BG_PANEL
        border = GSF.COLORS.ACCENT
    elseif role == "PILL" then
        bg = GSF.COLORS.BG_DARK
        border = GSF.COLORS.ACCENT
    end
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
end

function UI.StyleBox(frame, bg, border, role, skipRegistry)
    if skipRegistry then
        frame._skipThemeRegistry = true
        themedFrames[frame] = nil
    end
    if role then
        if not frame._skipThemeRegistry then
            themedFrames[frame] = role
        end
        UI.ApplyRoleStyle(frame, role)
        return
    end
    local inferred = "PANEL"
    if bg == GSF.COLORS.BG_DARK and border == GSF.COLORS.ACCENT then
        inferred = "PILL"
    elseif bg == GSF.COLORS.BG_DARK then
        inferred = "DARK"
    elseif bg == GSF.COLORS.BG_ELEVATED then
        inferred = "ELEVATED"
    elseif border == GSF.COLORS.ACCENT then
        inferred = "ACCENT_PANEL"
    end
    if not frame._skipThemeRegistry then
        themedFrames[frame] = inferred
    end
    frame:SetBackdrop(BuildThemeBackdrop(inferred == "ELEVATED" or inferred == "PILL"))
    bg = bg or GSF.COLORS.BG_PANEL
    border = border or GSF.COLORS.BORDER
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
end

function UI.CreateButton(parent, width, height, text, onClick, skipRegistry)
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width, height)
    UI.StyleBox(btn, nil, nil, "BTN", skipRegistry)

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER")
    fs:SetText(text)
    btn.label = fs

    btn:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(unpack(GSF.COLORS.ACCENT))
    end)
    btn:SetScript("OnLeave", function(self)
        if not self._activeHighlight then
            self:SetBackdropBorderColor(unpack(GSF.COLORS.BORDER))
        end
    end)
    if onClick then
        btn:SetScript("OnClick", onClick)
    end
    return btn
end

-- Subtle, theme-aware, auto-hiding scrollbar with drag & track-click support
function UI.AttachScrollbar(scroll, child, rightOffset)
    if not scroll or not child then return nil end
    local parent = scroll:GetParent() or scroll
    local xOff = rightOffset or 6

    local track = CreateFrame("Frame", nil, parent)
    track:SetWidth(8) -- generous 8px click/drag target around a sleek 4px visual bar
    track:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", xOff, 0)
    track:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", xOff, 0)
    track:SetFrameLevel((scroll:GetFrameLevel() or 1) + 4)
    track:EnableMouse(true)

    local bg = track:CreateTexture(nil, "BACKGROUND")
    bg:SetWidth(4)
    bg:SetPoint("TOP", track, "TOP", 0, 0)
    bg:SetPoint("BOTTOM", track, "BOTTOM", 0, 0)
    track.bg = bg

    local thumb = CreateFrame("Frame", nil, track)
    thumb:SetWidth(8)
    thumb:SetHeight(24)
    thumb:SetPoint("TOP", track, "TOP", 0, 0)
    thumb:EnableMouse(true)

    local thumbTex = thumb:CreateTexture(nil, "ARTWORK")
    thumbTex:SetWidth(4)
    thumbTex:SetPoint("TOP", thumb, "TOP", 0, 0)
    thumbTex:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 0)
    thumb.tex = thumbTex
    track.thumb = thumb

    local hovered = false
    local dragging = false
    local dragStartY = 0
    local dragStartScroll = 0

    local function ApplyColors()
        local b = GSF.COLORS.BORDER
        local a = GSF.COLORS.ACCENT
        bg:SetColorTexture(b[1], b[2], b[3], 0.18)
        local alpha = dragging and 0.92 or (hovered and 0.72 or 0.42)
        thumbTex:SetColorTexture(a[1], a[2], a[3], alpha)
    end
    track.ApplyColors = ApplyColors

    local function Update()
        local viewH = scroll:GetHeight() or 0
        local contentH = child:GetHeight() or 0
        local maxScroll = contentH - viewH
        if viewH <= 4 or maxScroll <= 2 then
            track:Hide()
            return
        end
        track:Show()
        local trackH = track:GetHeight() or viewH
        if trackH <= 4 then trackH = viewH end
        local thumbH = math.max(20, math.min(trackH, math.floor(trackH * (viewH / contentH) + 0.5)))
        local cur = math.max(0, math.min(maxScroll, scroll:GetVerticalScroll() or 0))
        local avail = math.max(0, trackH - thumbH)
        local yOff = (maxScroll > 0) and math.floor(avail * (cur / maxScroll) + 0.5) or 0
        thumb:SetHeight(thumbH)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP", track, "TOP", 0, -yOff)
    end

    thumb:SetScript("OnEnter", function() hovered = true; ApplyColors() end)
    thumb:SetScript("OnLeave", function() hovered = false; ApplyColors() end)
    thumb:SetScript("OnMouseDown", function(self, btn)
        if btn ~= "LeftButton" then return end
        dragging = true
        ApplyColors()
        local _, cy = GetCursorPosition()
        dragStartY = cy / (track:GetEffectiveScale() or 1)
        dragStartScroll = scroll:GetVerticalScroll() or 0
        self:SetScript("OnUpdate", function()
            local viewH = scroll:GetHeight() or 0
            local contentH = child:GetHeight() or 0
            local maxScroll = math.max(0, contentH - viewH)
            local trackH = track:GetHeight() or viewH
            local avail = math.max(1, trackH - (thumb:GetHeight() or 20))
            local _, curY = GetCursorPosition()
            curY = curY / (track:GetEffectiveScale() or 1)
            local dy = dragStartY - curY -- dragging down increases scroll
            local nextScroll = dragStartScroll + (dy / avail) * maxScroll
            scroll:SetVerticalScroll(math.max(0, math.min(maxScroll, nextScroll)))
        end)
    end)
    thumb:SetScript("OnMouseUp", function(self)
        dragging = false
        self:SetScript("OnUpdate", nil)
        ApplyColors()
    end)

    track:SetScript("OnMouseDown", function(self, btn)
        if btn ~= "LeftButton" then return end
        local viewH = scroll:GetHeight() or 0
        local contentH = child:GetHeight() or 0
        local maxScroll = math.max(0, contentH - viewH)
        if maxScroll <= 0 then return end
        local top = self:GetTop()
        local trackH = self:GetHeight() or viewH
        if not top or trackH <= 0 then return end
        local _, cy = GetCursorPosition()
        cy = cy / (self:GetEffectiveScale() or 1)
        local relY = top - cy
        local thumbH = thumb:GetHeight() or 20
        local avail = math.max(1, trackH - thumbH)
        local frac = math.max(0, math.min(1, (relY - thumbH * 0.5) / avail))
        scroll:SetVerticalScroll(frac * maxScroll)
    end)

    scroll:HookScript("OnVerticalScroll", Update)
    scroll:HookScript("OnScrollRangeChanged", Update)
    scroll:HookScript("OnSizeChanged", Update)
    scroll:HookScript("OnShow", Update)
    child:HookScript("OnSizeChanged", Update)

    scroll.scrollbar = track
    scroll.UpdateScrollbar = Update
    ApplyColors()
    table.insert(themedScrollbars, track)
    Update()
    return track
end

-- Unified stat change line formatter (reuses GSF.FormatStatDelta)
function UI.FormatStatChangeLine(diff)
    local valText = GSF.FormatStatDelta(diff)
    local hex = (diff.deltaPts > 0.05 and GSF.COLORS.GREEN_HEX)
             or (diff.deltaPts < -0.05 and GSF.COLORS.RED_HEX)
             or GSF.COLORS.MUTED_HEX
    return GSF.ColorText(valText, hex) .. GSF.ColorText("  (" .. GSF.FormatSigned(diff.deltaPts, 1) .. " pts)", hex)
end

-- Standard WoW modified click handler (supports Shift+Click chat link AND Ctrl+Click Dressing Room!)
function UI.HandleItemLinkClick(link)
    if not link then return false end
    if IsModifiedClick and IsModifiedClick() and HandleModifiedItemClick then
        if HandleModifiedItemClick(link) then return true end
    end
    if IsShiftKeyDown and IsShiftKeyDown() and ChatEdit_InsertLink then
        if ChatEdit_InsertLink(link) then return true end
    end
    return false
end

-- Clean copy/paste modal for WoWSims Export or Weight Import
function UI.ShowTextModal(titleText, subtitleText, initialText, isImport)
    if not modalFrame then
        local m = CreateFrame("Frame", "GearSimForeverModal", UIParent, "BackdropTemplate")
        m:SetSize(480, 220)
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
        tinsert(UISpecialFrames, "GearSimForeverModal")

        m.title = m:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        m.title:SetPoint("TOPLEFT", 14, -12)

        m.sub = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        m.sub:SetPoint("TOPLEFT", m.title, "BOTTOMLEFT", 0, -4)
        m.sub:SetWidth(440)
        m.sub:SetJustifyH("LEFT")

        local boxBg = CreateFrame("Frame", nil, m, "BackdropTemplate")
        boxBg:SetPoint("TOPLEFT", 14, -54)
        boxBg:SetPoint("BOTTOMRIGHT", -14, 44)
        UI.StyleBox(boxBg, nil, nil, "PANEL")

        local scroll = CreateFrame("ScrollFrame", nil, boxBg)
        scroll:SetPoint("TOPLEFT", 6, -6)
        scroll:SetPoint("BOTTOMRIGHT", -6, 6)

        local eb = CreateFrame("EditBox", nil, scroll)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(true)
        eb:SetFontObject(GameFontHighlightSmall)
        eb:SetWidth(430)
        eb:SetScript("OnEscapePressed", function() m:Hide() end)
        scroll:SetScrollChild(eb)
        m.editBox = eb

        m.closeBtn = UI.CreateButton(m, 90, 26, "Close", function() m:Hide() end)
        m.closeBtn:SetPoint("BOTTOMRIGHT", -14, 10)

        m.applyBtn = UI.CreateButton(m, 120, 26, "Apply Weights", function()
            local text = m.editBox:GetText()
            local cnt, msg = GSF.SimBridge.ImportWeightsString(text)
            GSF.Print(msg)
            if cnt > 0 then m:Hide() end
        end)
        m.applyBtn:SetPoint("RIGHT", m.closeBtn, "LEFT", -8, 0)

        modalFrame = m
    end

    modalFrame.title:SetText(GSF.ColorText(titleText, GSF.COLORS.WHITE_HEX))
    modalFrame.sub:SetText(GSF.ColorText(subtitleText, GSF.COLORS.MUTED_HEX))
    modalFrame.editBox:SetText(initialText or "")
    modalFrame.applyBtn:SetShown(isImport == true)
    modalFrame:Show()
    modalFrame.editBox:SetFocus()
    if not isImport then
        modalFrame.editBox:HighlightText()
    end
end

-- Attach native-styled side tab button to Blizzard Character Sheet (WoW Forever CharacterFrameModeTabs)
local function AnchorBelowModeTabs(btn)
    if not btn then return end
    local lastTab = nil
    for i = 1, 10 do
        local tab = _G["CharacterFrameModeTab" .. i]
        if tab and tab:IsShown() then
            lastTab = tab
        end
    end
    btn:ClearAllPoints()
    if lastTab then
        btn:SetSize(lastTab:GetWidth() or 55, lastTab:GetHeight() or 55)
        btn:SetPoint("TOPLEFT", lastTab, "BOTTOMLEFT", 0, -2)
    elseif CharacterFrame then
        btn:SetSize(55, 55)
        btn:SetPoint("BOTTOMLEFT", CharacterFrame, "BOTTOMRIGHT", -1, 10)
    end
end

function UI.UpdateCharSheetTabSelected()
    if not UI.charSheetBtn or not UI.charSheetBtn.selectedTex then return end
    local isOpen = UI.mainFrame and UI.mainFrame:IsShown()
    UI.charSheetBtn.selectedTex:SetShown(isOpen == true)
end

function UI.AttachCharacterSheetButton()
    if UI.charSheetBtn or not CharacterFrame then return end

    local parentFrame = _G["CharacterFrameModeTabs"] or CharacterFrame
    local btn = CreateFrame("Button", "GearSimForeverCharTabBtn", parentFrame)
    btn:SetSize(55, 55)

    -- Exact native WoW Forever side-tab atlases
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(btn)
    if bg.SetAtlas then
        bg:SetAtlas("common-sidetab", false)
    end

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 6, -6)
    icon:SetPoint("BOTTOMRIGHT", -6, 6)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
    icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    btn.icon = icon

    if btn.CreateMaskTexture then
        local mask = btn:CreateMaskTexture()
        mask:SetAllPoints(btn)
        if mask.SetAtlas then
            mask:SetAtlas("common-sidetab-mask", false)
            icon:AddMaskTexture(mask)
        end
    end

    local selectedTex = btn:CreateTexture(nil, "OVERLAY")
    selectedTex:SetAllPoints(btn)
    if selectedTex.SetAtlas then
        selectedTex:SetAtlas("common-sidetab-selected", false)
    end
    selectedTex:Hide()
    btn.selectedTex = selectedTex

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(btn)
    if hl.SetAtlas then
        hl:SetAtlas("common-sidetab-hover", false)
    else
        hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
        hl:SetBlendMode("ADD")
    end

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(GSF.ColorText("GearSim Forever", GSF.COLORS.ACCENT_HEX))
        GameTooltip:AddLine("Click to open the transparent gear advisor (/gsf)", 0.85, 0.88, 0.93)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    btn:SetScript("OnClick", function()
        if UI.Toggle then UI.Toggle() end
        UI.UpdateCharSheetTabSelected()
    end)

    AnchorBelowModeTabs(btn)
    CharacterFrame:HookScript("OnShow", function()
        if UI.charSheetBtn then
            AnchorBelowModeTabs(UI.charSheetBtn)
            UI.UpdateCharSheetTabSelected()
        end
    end)

    btn:SetShown(not GearSimForeverDB or GearSimForeverDB.showCharButton ~= false)
    UI.charSheetBtn = btn
end

-- Live re-skin all registered frames when user switches themes
function UI.ApplyTheme()
    for frame, role in pairs(themedFrames) do
        if frame and frame.SetBackdrop then
            UI.ApplyRoleStyle(frame, role)
        end
    end
    for _, sb in ipairs(themedScrollbars) do
        if sb and sb.ApplyColors then sb.ApplyColors() end
    end
    local f = UI.mainFrame
    if f then
        local t = GSF.GetActiveTheme()
        if f.headerCrest and t.CREST_ICON then
            f.headerCrest:SetTexture(t.CREST_ICON)
            if t.CREST_ICON:find("UI%-PVP%-") then
                f.headerCrest:SetTexCoord(0.05, 0.58, 0.04, 0.58)
                f.headerCrest:SetSize(28, 28)
            else
                f.headerCrest:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                f.headerCrest:SetSize(26, 26)
            end
        end
        if f.topAccentLine then
            f.topAccentLine:SetColorTexture(t.ACCENT[1], t.ACCENT[2], t.ACCENT[3], 0.95)
        end
        if f.bottomAccentLine then
            local c2 = t.ACCENT2 or t.BORDER
            f.bottomAccentLine:SetColorTexture(c2[1], c2[2], c2[3], c2[4] or 0.85)
        end
        if f.subtitleText then
            f.subtitleText:SetText(GSF.ColorText(t.SUBTITLE or "TRANSPARENT GEAR ADVISOR", GSF.COLORS.MUTED_HEX))
        end
        for _, dd in ipairs({ f.modeBtn, f.specBtn }) do
            if dd then
                if dd.sep then dd.sep:SetColorTexture(t.BORDER[1], t.BORDER[2], t.BORDER[3], 0.55) end
                if dd.arrow then dd.arrow:SetVertexColor(t.ACCENT[1], t.ACCENT[2], t.ACCENT[3], 0.95) end
            end
        end
        if f.watermark then
            if t.WATERMARK then
                f.watermark:SetTexture(t.WATERMARK)
                f.watermark:SetAlpha(t.WATERMARK_A or 0.14)
                f.watermark:Show()
            else
                f.watermark:Hide()
            end
        end
        if f.ornLeft and f.ornRight then
            if t.ORNAMENT then
                f.ornLeft:SetTexture(t.ORNAMENT)
                f.ornRight:SetTexture(t.ORNAMENT)
                f.ornLeft:Show()
                f.ornRight:Show()
            else
                f.ornLeft:Hide()
                f.ornRight:Hide()
            end
        end
        if f.titleText then
            f.titleText:SetText(GSF.ColorText("GEARSIM", GSF.COLORS.WHITE_HEX) .. " " .. GSF.ColorText("FOREVER", GSF.COLORS.ACCENT_HEX))
        end
        if UI.UpdateNavHighlights then UI.UpdateNavHighlights() end
        if UI.UpdateSlotStripTheme then UI.UpdateSlotStripTheme() end
        if UI.RefreshModelBackdrop then UI.RefreshModelBackdrop() end
        if f.RefreshSettingsTab then f.RefreshSettingsTab() end
        if UI.Refresh then UI.Refresh(false) end
    end
    -- Character Sheet quick button uses native Blizzard tab chrome (no theme overwrite)
end

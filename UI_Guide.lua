-- GearSimForever: Tab 5 ("Guide" — Transparent How-It-Works & Shortcuts Reference)
local _, GSF = ...

GSF.UI = GSF.UI or {}
local UI = GSF.UI

local GUIDE_SECTIONS = {
    {
        title = "1. How Scoring Works (No Black Box)",
        body  =
            "GearSim Forever scores every item using a transparent weighted sum of its stats for your active Spec & Mode. "
            .. "Level 60 ST & AoE weights are calibrated against WoWSims Forever, and every tooltip shows exact stat diffs & point contributions.\n\n"
            .. "• Mode (Single Target / AoE / Leveling / PvP): What you're doing right now — changes Stat Weights, Hit Caps (5% Lvl/PvP vs 8%/17% Boss), Readiness Bar, and Gear to Get.\n"
            .. "• Spec (Auto or Override): Your Blizzard class specialization — controls base weights, weapon rules (2H / DW / Shield / Caster), and Readiness curves.\n"
            .. "• Weight Presets (Stat Weights tab): Custom or 33 built-in build presets (including Dungeon Unbuffed, 5-min Progression, Tank EHP & PvP builds) with editable descriptions stored per Spec + Mode (Reset to Defaults anytime).\n"
            .. "• Base Stats Only & Dynamic Set-Bonus Scoring: Strips enchants for fair comparisons, scores gained/lost passive (N) Set: stat bonuses across thresholds, and warns [breaks set] on proc/ability sets."
    },
    {
        title = "2. Modes & Why Stat Weights Change",
        body  =
            "Switch Mode in the top bar anytime — both the stat bars and the live explanation card on the Stat Weights tab update immediately:\n\n"
            .. "• Single Target (Boss DPS / Healing / Tanking): Calibrated against WoWSims Forever Level 60 boss sims (8% melee / 17% caster Hit Cap; 0% for healers). Pure boss throughput for DPS, so survival stats stay 0.\n"
            .. "• AoE / Cleave (Dungeon & Raid Packs): Calibrated against WoWSims Forever multi-target sims — shifts weight toward stats that scale cleave, AoE spells, and procs (such as Crit, Spell Power, Haste, or Block Value for tanks).\n"
            .. "• Leveling (Questing & Dungeons 1–60): Relaxes Hit Cap to 5% (same-level mobs) and adds Stamina, Spirit/MP5, and Wand/Weapon DPS so you kill fast with less drinking and fewer deaths.\n"
            .. "• PvP / Twink (Battlegrounds & World PvP): Uses the 3% spell / 5% melee player Hit Cap and EHP/TTK-calibrated Stamina, Armor, Crit, and Haste weights for burst fights. Automatically switches to Mak'gora / PvP (no BG/Twink gear) when HC Mode is active.\n"
            .. "• HC Mode & Self-Found (Settings -> HC Mode & Self-Found): Auto-detects Hardcore realms & Self-Found characters (or toggle manually). HC Mode shows a compact Skull icon in the header, applies survival weights across PvE modes, adds [HC Risk] Glass-Cannon tooltip warnings, hides disabled Battleground/Twink items, and prioritizes guaranteed Dungeon Quests for 24h sub-60 lockouts. Self-Found limits crafting to your own professions and hides AH-only World Drops & Alt BoE mail transfers."
    },
    {
        title = "3. Smart Weapon Pairing & Dynamic Enchants",
        body  =
            "GearSim automatically pairs any 1H, Off-Hand, or Shield with the best matching partner equipped or in your bags "
            .. "(respecting Unique-Equipped and Main/Off Hand rules) and equips pairs directly into their exact slots.\n\n"
            .. "• Role-Aware Weapons: Casters ignore white weapon DPS; Feral Druids scale with Main-Hand weapon DPS (WoW Forever Feral AP); Ranged Hunters evaluate melee weapons as stat-sticks; "
            .. "Melee specs weight DPS, slow MH/2H swing speed, and fast OH speed.\n"
            .. "• Enchants & Markers: Click any equipped slot on the Gear tab to see your current enchant plus hoverable/Shift-clickable Best & Budget "
            .. "recommendations (with inline stat previews and source hints). Toggle 'Enchant Recommendations' below the paperdoll for violet/amber 'E' slot badges."
    },
    {
        title = "4. Gear Readiness Scale & PvP / Twink Brackets",
        body  =
            "• 1–60 Readiness Bar (Gear tab): Compares your gear privately against a spec-normalized Rare benchmark for your level. "
            .. "Click it to open the 7-milestone 1–60 Scale, see your subtle Profile Score, and jump straight to your 3 lagging slots.\n"
            .. "• Dual PvP Readiness: In PvP / Twink mode, Readiness shows both Open-World PvP and your current BG Bracket (10–19 through 60).\n"
            .. "• Twink & BiS View: Pick any BG bracket (19/29/39/49/59/60) in Gear to Get to view full Bracket BiS targets and Top PvP Enchants."
    },
    {
        title = "5. Gear to Get, Where to Go & Map Pins",
        body  =
            "• Where to Go?: Ranks your best Dungeons (drops + dungeon quests merged), Outdoor Quest Zones, and Crafting/AH options by total slot-deduplicated gain.\n"
            .. "• Exact Quest Levels & Chains: Shows exact pickup levels, chain lengths, live quest status (Completed / In Quest Log / Prereq needed), "
            .. "and clickable source pins that place a native Blizzard Map Pin + 3D SuperTrack arrow directly on the quest giver or dungeon entrance.\n"
            .. "• Bag & Quest Markers: Green bag border/arrow = equip now; Amber/Gold bag border/arrow = upgrade saved for a higher level; "
            .. "Quest rewards mark the best upgrade (top-left arrow) and highest vendor sell value (top-right gold coin)."
    },
    {
        title = "6. Procs, Party Sync & Party Inspector",
        body  =
            "• Timed On-Use & Iconic Procs [Est. Proc]: Averages timed On-Use bursts and scores iconic Classic/Forever procs transparently.\n"
            .. "• Party Upgrades: In 5-man parties, GearSim politely inspects nearby teammates out of combat (~28 yd) and automatically refreshes "
            .. "when a teammate swaps gear in a dungeon. Click the 'Party (N)' header pill to check cached slots, Rescan, or override a teammate's spec."
    },
    {
        title = "7. Classic Bank Tracking, Alt Vault & Character Switcher",
        body  =
            "• Bank Scanning & Live Overlays: Open any banker once per character to snapshot your Classic bank (main slots + bank bags). "
            .. "Open bank slots show the same emerald (now), amber (higher-level), violet (off-spec), and set-break indicators as your bags.\n"
            .. "• Bags | Bank | Alts Tabs (Gear tab): Switch between your Bags, your Bank, and unbound BoE upgrades sitting on your other same-realm, same-faction alts (including bank mules). When Off-Spec Tracking is enabled in Settings, tracked off-spec upgrades also appear in Bags & Bank with violet [Spec] tags.\n"
            .. "• Character Switcher (Top of Sidebar): Once 2+ characters are cached, click the switcher to inspect any alt's Paperdoll, Readiness, Bags/Bank, Gear to Get, and frozen Stat Weights. "
            .. "Right-click the switcher (or close GearSim) to return to your current character.\n"
            .. "• Opt-In Alt Tooltip Alerts (Settings): Enable 'Show Alt Upgrades in Tooltips', choose a Level Window (default +8 Levels), and pick which alts to track — unchecked bank mules stay quiet in tooltips while still sharing BoEs to Gear -> Alts."
    },
    {
        title = "8. Shortcuts, Themes & Slash Commands",
        body  =
            "• Shift + Click any item in Gear, Upgrades (Bags/Bank/Alts), or Gear to Get -> Link item into chat or AH.\n"
            .. "• Ctrl + Click any item -> Preview in Dressing Room.\n"
            .. "• 6 Live UI Themes (Settings): Midnight Slate, Classic Warcraft, Dalaran, Horde, Alliance, and a dynamic Class Theme (custom Warcraft aesthetics for all 9 classes).\n"
            .. "• Minimap Icon: Left-Click toggles window • Right-Click cycles ST / AoE / Leveling / PvP • Drag to move.\n"
            .. "• Slash Commands: /gsf (open), /gsf st | aoe | lvl | pvp, /gsf hc | sf, /gsf enchants, /gsf party, /gsf whatsnew, /gsf debug."
    },
}

function UI.BuildGuideTab(f, sidebar)
    local guidePanel = CreateFrame("Frame", nil, f)
    guidePanel:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 0, 0)
    guidePanel:SetPoint("BOTTOMRIGHT", 0, 0)
    guidePanel:Hide()

    local gTitle = guidePanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    gTitle:SetPoint("TOPLEFT", 18, -16)
    gTitle:SetText(GSF.ColorText("GearSim Forever — User Guide", GSF.COLORS.WHITE_HEX))

    local gSub = guidePanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    gSub:SetPoint("TOPLEFT", gTitle, "BOTTOMLEFT", 0, -4)
    gSub:SetText(GSF.ColorText("Transparent math, smart weapon pairing, and quick tips for WoW Forever.", GSF.COLORS.MUTED_HEX))

    local wnGuideBtn = UI.CreateButton(guidePanel, 112, 24, "What's New", function()
        if UI.ShowWhatsNew then UI.ShowWhatsNew() end
    end)
    wnGuideBtn:SetPoint("TOPRIGHT", -18, -16)

    local scroll = CreateFrame("ScrollFrame", nil, guidePanel)
    scroll:SetPoint("TOPLEFT", 16, -54)
    scroll:SetPoint("BOTTOMRIGHT", -16, 14)
    scroll:EnableMouseWheel(true)
    scroll:SetClipsChildren(true)

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(640, 600)
    scroll:SetScrollChild(child)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        local maxS = math.max(0, (child:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 34))))
    end)
    UI.AttachScrollbar(scroll, child, 10)

    local yOffset = 0
    guidePanel.headers = {}
    for _, sec in ipairs(GUIDE_SECTIONS) do
        local card = CreateFrame("Frame", nil, child, "BackdropTemplate")
        card:SetWidth(636)
        card:SetPoint("TOPLEFT", 0, -yOffset)
        UI.StyleBox(card, nil, nil, "PANEL")

        local h = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        h:SetPoint("TOPLEFT", 12, -10)
        h:SetWidth(612); h:SetJustifyH("LEFT")
        h:SetText(GSF.ColorText(sec.title, GSF.COLORS.ACCENT_HEX))
        h._rawTitle = sec.title
        table.insert(guidePanel.headers, h)

        local b = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
        b:SetWidth(612); b:SetJustifyH("LEFT"); b:SetSpacing(3)
        b:SetText(GSF.ColorText(sec.body, GSF.COLORS.WHITE_HEX))

        local bodyH = b:GetStringHeight() or 80
        local cardH = math.max(88, bodyH + 42)
        card:SetHeight(cardH)
        yOffset = yOffset + cardH + 10
    end

    child:SetHeight(math.max(400, yOffset + 12))
    guidePanel.scroll = scroll

    function f.RefreshGuideTab()
        for _, h in ipairs(guidePanel.headers) do
            h:SetText(GSF.ColorText(h._rawTitle, GSF.COLORS.ACCENT_HEX))
        end
    end

    f.guidePanel = guidePanel
end

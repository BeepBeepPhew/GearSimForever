-- GearSimForever: Core namespace, SavedVariables, event bus, and spec detection
local ADDON_NAME, GSF = ...
_G.GearSimForever = GSF

GSF.VERSION = "1.3.0"
GSF.ADDON_NAME = ADDON_NAME

-- 5 selectable UI themes with crests & ornamental art (live-swappable in Settings)
GSF.THEMES = {
    SLATE = {
        key           = "SLATE",
        label         = "Midnight Slate",
        desc          = "Clean dark slate & cyan",
        CREST_ICON    = "Interface\\Icons\\INV_Misc_Gear_01",
        WATERMARK     = nil,
        ORNAMENT      = nil,
        BG_DARK       = { 0.067, 0.082, 0.110, 0.96 }, -- #11151C
        BG_PANEL      = { 0.098, 0.122, 0.165, 0.95 }, -- #191F2A
        BG_ELEVATED   = { 0.133, 0.165, 0.224, 1.00 }, -- #222A39
        BORDER        = { 0.200, 0.255, 0.345, 0.90 }, -- #334158
        ACCENT        = { 0.102, 0.651, 0.718, 1.00 }, -- #1AA6B7
        TAB_ACTIVE_BG = { 0.080, 0.250, 0.300, 0.95 },
        ACCENT_HEX    = "1AA6B7",
        BG_FILE       = "Interface\\Buttons\\WHITE8x8",
        EDGE_FILE     = "Interface\\Buttons\\WHITE8x8",
        EDGE_SIZE     = 1,
        INSET         = 1,
    },
    WARCRAFT = {
        key           = "WARCRAFT",
        label         = "Classic Warcraft",
        desc          = "Bronze stone & gryphons",
        CREST_ICON    = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
        WATERMARK     = nil,
        ORNAMENT      = "Interface\\MainMenuBar\\UI-MainMenuBar-EndCap-Human",
        BG_DARK       = { 0.145, 0.105, 0.075, 0.97 }, -- Warm dark umber stone
        BG_PANEL      = { 0.195, 0.140, 0.100, 0.95 }, -- Warm dark mahogany panel
        BG_ELEVATED   = { 0.380, 0.115, 0.085, 0.96 }, -- Classic WoW crimson button
        BORDER        = { 0.620, 0.455, 0.220, 1.00 }, -- Beveled WoW bronze trim
        ACCENT        = { 0.960, 0.780, 0.240, 1.00 }, -- Antique Warcraft Gold
        TAB_ACTIVE_BG = { 0.450, 0.140, 0.090, 0.98 }, -- Highlighted crimson tab
        ACCENT_HEX    = "F5C842",
        BG_FILE       = "Interface\\FrameGeneral\\UI-Background-Rock",
        EDGE_FILE     = "Interface\\Tooltips\\UI-Tooltip-Border",
        EDGE_SIZE     = 14,
        INSET         = 3,
        TILE          = true,
        TILE_SIZE     = 256,
    },
    ARCANE = {
        key           = "ARCANE",
        label         = "Dalaran",
        desc          = "Obsidian indigo & amethyst",
        CREST_ICON    = "Interface\\Icons\\Spell_Arcane_PortalDalaran",
        WATERMARK     = nil,
        ORNAMENT      = nil,
        BG_DARK       = { 0.055, 0.043, 0.102, 0.96 }, -- #0E0B1A
        BG_PANEL      = { 0.086, 0.071, 0.161, 0.95 }, -- #161229
        BG_ELEVATED   = { 0.129, 0.106, 0.239, 1.00 }, -- #211B3D
        BORDER        = { 0.320, 0.245, 0.510, 0.95 }, -- #523E82
        ACCENT        = { 0.659, 0.333, 0.969, 1.00 }, -- #A855F7
        TAB_ACTIVE_BG = { 0.230, 0.120, 0.380, 0.95 },
        ACCENT_HEX    = "C084FC",
        BG_FILE       = "Interface\\Buttons\\WHITE8x8",
        EDGE_FILE     = "Interface\\Buttons\\WHITE8x8",
        EDGE_SIZE     = 1,
        INSET         = 1,
    },
    HORDE = {
        key           = "HORDE",
        label         = "Horde",
        desc          = "Orgrimmar iron & crimson",
        SUBTITLE      = "FOR THE HORDE",
        CREST_ICON    = "Interface\\TargetingFrame\\UI-PVP-Horde",
        WATERMARK     = nil,
        ORNAMENT      = "Interface\\MainMenuBar\\UI-MainMenuBar-EndCap-Dwarf",
        BG_DARK       = { 0.095, 0.035, 0.038, 0.97 }, -- Dark Orgrimmar forged iron
        BG_PANEL      = { 0.145, 0.052, 0.050, 0.95 }, -- Forged bloodstone
        BG_ELEVATED   = { 0.310, 0.070, 0.065, 0.98 }, -- Warfront crimson
        BORDER        = { 0.720, 0.220, 0.180, 1.00 }, -- Iron-scarlet trim
        ACCENT        = { 0.960, 0.280, 0.240, 1.00 }, -- Horde Scarlet #F5483D
        ACCENT2       = { 0.840, 0.560, 0.220, 0.85 }, -- Forged bronze secondary
        TAB_ACTIVE_BG = { 0.440, 0.085, 0.075, 0.98 },
        ACCENT_HEX    = "F5483D",
        BG_FILE       = "Interface\\FrameGeneral\\UI-Background-Rock",
        EDGE_FILE     = "Interface\\Tooltips\\UI-Tooltip-Border",
        EDGE_SIZE     = 14,
        INSET         = 3,
        TILE          = true,
        TILE_SIZE     = 256,
    },
    ALLIANCE = {
        key           = "ALLIANCE",
        label         = "Alliance",
        desc          = "Stormwind navy & royal gold",
        SUBTITLE      = "FOR THE ALLIANCE",
        CREST_ICON    = "Interface\\TargetingFrame\\UI-PVP-Alliance",
        WATERMARK     = nil,
        ORNAMENT      = "Interface\\MainMenuBar\\UI-MainMenuBar-EndCap-Human",
        BG_DARK       = { 0.042, 0.072, 0.145, 0.97 }, -- Deep Stormwind navy
        BG_PANEL      = { 0.068, 0.115, 0.220, 0.95 }, -- Royal blue marble
        BG_ELEVATED   = { 0.115, 0.195, 0.355, 0.98 }, -- Alliance cobalt button
        BORDER        = { 0.820, 0.660, 0.240, 1.00 }, -- Lion-gold trim
        ACCENT        = { 0.980, 0.820, 0.240, 1.00 }, -- Stormwind Gold #FAD13D
        ACCENT2       = { 0.280, 0.540, 0.960, 0.90 }, -- Royal sapphire secondary
        TAB_ACTIVE_BG = { 0.145, 0.265, 0.490, 0.98 },
        ACCENT_HEX    = "FAD13D",
        BG_FILE       = "Interface\\FrameGeneral\\UI-Background-Marble",
        EDGE_FILE     = "Interface\\Tooltips\\UI-Tooltip-Border",
        EDGE_SIZE     = 14,
        INSET         = 3,
        TILE          = true,
        TILE_SIZE     = 256,
    },
}

-- Dynamic per-class Warcraft aesthetic palettes (textures, dual-tone trims, crests & class order subtitles)
GSF.CLASS_THEMES = {
    HUNTER = {
        label = "Hunter", desc = "Wild pine stone & bronze",
        SUBTITLE = "HUNTER • UNSEEN PATH",
        CREST_ICON = "Interface\\Icons\\INV_Weapon_Bow_07",
        ORNAMENT = nil,
        BG_FILE = "Interface\\FrameGeneral\\UI-Background-Rock",
        EDGE_FILE = "Interface\\Tooltips\\UI-Tooltip-Border", EDGE_SIZE = 14, INSET = 3, TILE = true, TILE_SIZE = 256,
        BG_DARK = { 0.055, 0.085, 0.052, 0.97 }, BG_PANEL = { 0.088, 0.132, 0.080, 0.95 },
        BG_ELEVATED = { 0.140, 0.205, 0.115, 0.98 }, BORDER = { 0.520, 0.430, 0.220, 1.00 },
        ACCENT = { 0.620, 0.878, 0.392, 1.00 }, ACCENT2 = { 0.780, 0.540, 0.220, 0.90 },
        TAB_ACTIVE_BG = { 0.165, 0.265, 0.135, 0.98 }, ACCENT_HEX = "9EE064",
    },
    WARRIOR = {
        label = "Warrior", desc = "Forged iron & battleplate",
        SUBTITLE = "WARRIOR • HALL OF ARMS",
        CREST_ICON = "Interface\\Icons\\INV_Sword_27",
        ORNAMENT = "Interface\\MainMenuBar\\UI-MainMenuBar-EndCap-Dwarf",
        BG_FILE = "Interface\\FrameGeneral\\UI-Background-Rock",
        EDGE_FILE = "Interface\\Tooltips\\UI-Tooltip-Border", EDGE_SIZE = 14, INSET = 3, TILE = true, TILE_SIZE = 256,
        BG_DARK = { 0.095, 0.075, 0.062, 0.97 }, BG_PANEL = { 0.145, 0.115, 0.092, 0.95 },
        BG_ELEVATED = { 0.250, 0.140, 0.105, 0.98 }, BORDER = { 0.620, 0.480, 0.340, 1.00 },
        ACCENT = { 0.839, 0.647, 0.431, 1.00 }, ACCENT2 = { 0.840, 0.240, 0.200, 0.90 },
        TAB_ACTIVE_BG = { 0.310, 0.165, 0.115, 0.98 }, ACCENT_HEX = "D6A56E",
    },
    MAGE = {
        label = "Mage", desc = "Astral marble & frost",
        SUBTITLE = "MAGE • KIRIN TOR",
        CREST_ICON = "Interface\\Icons\\Spell_Frost_FrostBolt02",
        ORNAMENT = nil,
        BG_FILE = "Interface\\FrameGeneral\\UI-Background-Marble",
        EDGE_FILE = "Interface\\Tooltips\\UI-Tooltip-Border", EDGE_SIZE = 14, INSET = 3, TILE = true, TILE_SIZE = 256,
        BG_DARK = { 0.042, 0.070, 0.125, 0.97 }, BG_PANEL = { 0.068, 0.112, 0.195, 0.95 },
        BG_ELEVATED = { 0.105, 0.180, 0.310, 0.98 }, BORDER = { 0.340, 0.620, 0.820, 1.00 },
        ACCENT = { 0.361, 0.882, 1.000, 1.00 }, ACCENT2 = { 0.650, 0.380, 0.960, 0.90 },
        TAB_ACTIVE_BG = { 0.130, 0.255, 0.420, 0.98 }, ACCENT_HEX = "5CE1FF",
    },
    WARLOCK = {
        label = "Warlock", desc = "Abyssal stone & fel-void",
        SUBTITLE = "WARLOCK • FEL & VOID",
        CREST_ICON = "Interface\\Icons\\Spell_Shadow_Twilight",
        ORNAMENT = nil,
        BG_FILE = "Interface\\FrameGeneral\\UI-Background-Rock",
        EDGE_FILE = "Interface\\Tooltips\\UI-Tooltip-Border", EDGE_SIZE = 14, INSET = 3, TILE = true, TILE_SIZE = 256,
        BG_DARK = { 0.065, 0.042, 0.102, 0.97 }, BG_PANEL = { 0.102, 0.065, 0.162, 0.95 },
        BG_ELEVATED = { 0.165, 0.105, 0.260, 0.98 }, BORDER = { 0.500, 0.340, 0.720, 1.00 },
        ACCENT = { 0.690, 0.486, 1.000, 1.00 }, ACCENT2 = { 0.300, 0.920, 0.420, 0.90 },
        TAB_ACTIVE_BG = { 0.220, 0.135, 0.360, 0.98 }, ACCENT_HEX = "B07CFF",
    },
    PRIEST = {
        label = "Priest", desc = "Cathedral marble & gold",
        SUBTITLE = "PRIEST • LIGHT & SHADOW",
        CREST_ICON = "Interface\\Icons\\Spell_Holy_PowerWordShield",
        ORNAMENT = nil,
        BG_FILE = "Interface\\FrameGeneral\\UI-Background-Marble",
        EDGE_FILE = "Interface\\Tooltips\\UI-Tooltip-Border", EDGE_SIZE = 14, INSET = 3, TILE = true, TILE_SIZE = 256,
        BG_DARK = { 0.088, 0.072, 0.122, 0.97 }, BG_PANEL = { 0.132, 0.108, 0.178, 0.95 },
        BG_ELEVATED = { 0.205, 0.170, 0.265, 0.98 }, BORDER = { 0.840, 0.755, 0.520, 1.00 },
        ACCENT = { 0.965, 0.886, 0.627, 1.00 }, ACCENT2 = { 0.580, 0.360, 0.860, 0.92 },
        TAB_ACTIVE_BG = { 0.260, 0.215, 0.330, 0.98 }, ACCENT_HEX = "F6E2A0",
    },
    ROGUE = {
        label = "Rogue", desc = "Stealth obsidian & venom",
        SUBTITLE = "ROGUE • RAVENHOLDT",
        CREST_ICON = "Interface\\Icons\\Ability_Stealth",
        ORNAMENT = nil,
        BG_FILE = "Interface\\Buttons\\WHITE8x8",
        EDGE_FILE = "Interface\\Buttons\\WHITE8x8", EDGE_SIZE = 1, INSET = 1, TILE = false, TILE_SIZE = 0,
        BG_DARK = { 0.052, 0.050, 0.044, 0.97 }, BG_PANEL = { 0.085, 0.082, 0.066, 0.96 },
        BG_ELEVATED = { 0.145, 0.136, 0.092, 1.00 }, BORDER = { 0.520, 0.455, 0.180, 0.95 },
        ACCENT = { 0.961, 0.878, 0.259, 1.00 }, ACCENT2 = { 0.780, 0.180, 0.220, 0.92 },
        TAB_ACTIVE_BG = { 0.215, 0.195, 0.095, 0.96 }, ACCENT_HEX = "F5E042",
    },
    PALADIN = {
        label = "Paladin", desc = "Sanctuary marble & gold",
        SUBTITLE = "PALADIN • SILVER HAND",
        CREST_ICON = "Interface\\Icons\\Spell_Holy_SealOfMight",
        ORNAMENT = "Interface\\MainMenuBar\\UI-MainMenuBar-EndCap-Human",
        BG_FILE = "Interface\\FrameGeneral\\UI-Background-Marble",
        EDGE_FILE = "Interface\\Tooltips\\UI-Tooltip-Border", EDGE_SIZE = 14, INSET = 3, TILE = true, TILE_SIZE = 256,
        BG_DARK = { 0.105, 0.062, 0.088, 0.97 }, BG_PANEL = { 0.158, 0.095, 0.132, 0.95 },
        BG_ELEVATED = { 0.245, 0.142, 0.198, 0.98 }, BORDER = { 0.860, 0.700, 0.300, 1.00 },
        ACCENT = { 0.969, 0.773, 0.408, 1.00 }, ACCENT2 = { 0.960, 0.550, 0.730, 0.92 },
        TAB_ACTIVE_BG = { 0.320, 0.180, 0.255, 0.98 }, ACCENT_HEX = "F7C568",
    },
    DRUID = {
        label = "Druid", desc = "Ancient bark & solar amber",
        SUBTITLE = "DRUID • CENARION",
        CREST_ICON = "Interface\\Icons\\Ability_Druid_CatForm",
        ORNAMENT = nil,
        BG_FILE = "Interface\\FrameGeneral\\UI-Background-Rock",
        EDGE_FILE = "Interface\\Tooltips\\UI-Tooltip-Border", EDGE_SIZE = 14, INSET = 3, TILE = true, TILE_SIZE = 256,
        BG_DARK = { 0.092, 0.060, 0.038, 0.97 }, BG_PANEL = { 0.140, 0.092, 0.056, 0.95 },
        BG_ELEVATED = { 0.220, 0.138, 0.078, 0.98 }, BORDER = { 0.560, 0.440, 0.200, 1.00 },
        ACCENT = { 1.000, 0.573, 0.169, 1.00 }, ACCENT2 = { 0.280, 0.840, 0.460, 0.90 },
        TAB_ACTIVE_BG = { 0.300, 0.175, 0.075, 0.98 }, ACCENT_HEX = "FF922B",
    },
    SHAMAN = {
        label = "Shaman", desc = "Storm stone & lightning",
        SUBTITLE = "SHAMAN • EARTHEN RING",
        CREST_ICON = "Interface\\Icons\\Spell_Nature_Lightning",
        ORNAMENT = nil,
        BG_FILE = "Interface\\FrameGeneral\\UI-Background-Rock",
        EDGE_FILE = "Interface\\Tooltips\\UI-Tooltip-Border", EDGE_SIZE = 14, INSET = 3, TILE = true, TILE_SIZE = 256,
        BG_DARK = { 0.042, 0.068, 0.125, 0.97 }, BG_PANEL = { 0.068, 0.108, 0.195, 0.95 },
        BG_ELEVATED = { 0.105, 0.168, 0.310, 0.98 }, BORDER = { 0.240, 0.500, 0.820, 1.00 },
        ACCENT = { 0.220, 0.631, 1.000, 1.00 }, ACCENT2 = { 0.920, 0.560, 0.220, 0.90 },
        TAB_ACTIVE_BG = { 0.125, 0.240, 0.445, 0.98 }, ACCENT_HEX = "38A1FF",
    },
}

GSF.THEME_ORDER = { "SLATE", "WARCRAFT", "ARCANE", "HORDE", "ALLIANCE", "CLASS" }

function GSF.ResolveTheme(themeKey)
    if themeKey == "CLASS" then
        local cls = (GSF.GetPlayerClass and GSF.GetPlayerClass()) or "WARRIOR"
        local ct = GSF.CLASS_THEMES[cls] or GSF.CLASS_THEMES.WARRIOR
        return {
            key           = "CLASS",
            label         = ct.label,
            desc          = ct.desc,
            SUBTITLE      = ct.SUBTITLE,
            CREST_ICON    = ct.CREST_ICON,
            WATERMARK     = nil,
            ORNAMENT      = ct.ORNAMENT,
            BG_DARK       = ct.BG_DARK,
            BG_PANEL      = ct.BG_PANEL,
            BG_ELEVATED   = ct.BG_ELEVATED,
            BORDER        = ct.BORDER,
            ACCENT        = ct.ACCENT,
            ACCENT2       = ct.ACCENT2,
            TAB_ACTIVE_BG = ct.TAB_ACTIVE_BG,
            ACCENT_HEX    = ct.ACCENT_HEX,
            BG_FILE       = ct.BG_FILE or "Interface\\Buttons\\WHITE8x8",
            EDGE_FILE     = ct.EDGE_FILE or "Interface\\Buttons\\WHITE8x8",
            EDGE_SIZE     = ct.EDGE_SIZE or 1,
            INSET         = ct.INSET or 1,
            TILE          = ct.TILE == true,
            TILE_SIZE     = ct.TILE_SIZE or 0,
        }
    end
    return GSF.THEMES[themeKey] or GSF.THEMES.SLATE
end

-- Active palette (updated dynamically when switching themes)
GSF.COLORS = {
    BG_DARK       = GSF.THEMES.SLATE.BG_DARK,
    BG_PANEL      = GSF.THEMES.SLATE.BG_PANEL,
    BG_ELEVATED   = GSF.THEMES.SLATE.BG_ELEVATED,
    BORDER        = GSF.THEMES.SLATE.BORDER,
    ACCENT        = GSF.THEMES.SLATE.ACCENT,
    TAB_ACTIVE_BG = GSF.THEMES.SLATE.TAB_ACTIVE_BG,
    ACCENT_HEX    = GSF.THEMES.SLATE.ACCENT_HEX,
    GREEN_HEX     = "38D39F",
    RED_HEX       = "F26464",
    YELLOW_HEX    = "F4C95D",
    MUTED_HEX     = "8B9BB4",
    WHITE_HEX     = "E8EEF7",
}

function GSF.GetActiveTheme()
    local key = (GearSimForeverDB and GearSimForeverDB.theme) or "SLATE"
    return GSF.ResolveTheme(key)
end

function GSF.ApplyThemeColors(themeKey)
    local t = GSF.ResolveTheme(themeKey)
    GSF.COLORS.BG_DARK       = t.BG_DARK
    GSF.COLORS.BG_PANEL      = t.BG_PANEL
    GSF.COLORS.BG_ELEVATED   = t.BG_ELEVATED
    GSF.COLORS.BORDER        = t.BORDER
    GSF.COLORS.ACCENT        = t.ACCENT
    GSF.COLORS.TAB_ACTIVE_BG = t.TAB_ACTIVE_BG
    GSF.COLORS.ACCENT_HEX    = t.ACCENT_HEX
    return t
end

function GSF.SetTheme(themeKey)
    if themeKey ~= "CLASS" and not GSF.THEMES[themeKey] then return end
    GearSimForeverDB.theme = themeKey
    GSF.ApplyThemeColors(themeKey)
    GSF.FireCallback("THEME_CHANGED")
end

-- Safe 12.0 / Forever API wrappers
GSF.API = {}

function GSF.API.GetItemInfo(item)
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(item)
    elseif GetItemInfo then
        return GetItemInfo(item)
    end
end

function GSF.API.GetItemInfoInstant(item)
    if C_Item and C_Item.GetItemInfoInstant then
        return C_Item.GetItemInfoInstant(item)
    elseif GetItemInfoInstant then
        return GetItemInfoInstant(item)
    end
end

function GSF.API.GetItemStats(link)
    if C_Item and C_Item.GetItemStats then
        return C_Item.GetItemStats(link)
    elseif GetItemStats then
        return GetItemStats(link)
    end
end

function GSF.API.GetContainerNumSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag)
    elseif GetContainerNumSlots then
        return GetContainerNumSlots(bag)
    end
    return 0
end

function GSF.API.GetContainerItemLink(bag, slot)
    if C_Container and C_Container.GetContainerItemLink then
        return C_Container.GetContainerItemLink(bag, slot)
    elseif GetContainerItemLink then
        return GetContainerItemLink(bag, slot)
    end
end

function GSF.API.RequestLoadItemDataByID(itemID)
    if C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(itemID)
    end
end

-- Safe 12.0 secret-value guard (prevents combat taint errors on stat APIs)
function GSF.SafeNumber(val, fallback)
    if val == nil then return fallback end
    if issecretvalue and issecretvalue(val) then
        return fallback
    end
    if type(val) ~= "number" then return fallback end
    local ok, num = pcall(function() return val + 0 end)
    return (ok and num) or fallback
end

-- Formatting helpers
function GSF.ColorText(text, hex)
    return "|cff" .. (hex or GSF.COLORS.WHITE_HEX) .. tostring(text) .. "|r"
end

function GSF.FormatSigned(num, decimals)
    decimals = decimals or 1
    local fmt = "%." .. decimals .. "f"
    if num > 0 then
        return "+" .. string.format(fmt, num)
    elseif num < 0 then
        return string.format(fmt, num)
    else
        return string.format(fmt, 0)
    end
end

-- Shared stat delta formatter used by both Tooltip and UI
function GSF.FormatStatDelta(diff)
    local stat = diff.stat
    local val = diff.deltaVal
    local lbl = diff.label or stat
    if stat == "HIT" or stat == "CRIT" or stat == "SPELL_HIT" or stat == "SPELL_CRIT" or stat == "HASTE" or stat == "DODGE" or stat == "PARRY" or stat == "BLOCK_CHANCE" then
        return GSF.FormatSigned(val, 1) .. "% " .. lbl:gsub(" %%", "")
    elseif stat == "WEAPON_SPEED" or stat == "RANGED_SPEED" then
        return GSF.FormatSigned(val, 2) .. "s " .. lbl
    elseif stat == "WEAPON_DPS" or stat == "RANGED_DPS" then
        return GSF.FormatSigned(val, 1) .. " " .. lbl
    else
        return GSF.FormatSigned(val, 0) .. " " .. lbl
    end
end

function GSF.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(GSF.ColorText("[GearSim Forever] ", GSF.COLORS.ACCENT_HEX) .. tostring(msg))
end

-- Defaults
local ACCOUNT_DEFAULTS = {
    theme = "SLATE",
    showTalentArt = true,
    showTooltip = true,
    compactTooltip = true,
    tooltipExpandKey = "ALT", -- "ALT", "SHIFT", or "CTRL"
    showBothModesInTooltip = true,
    showPartyUpgrades = true,
    showAltUpgradesInTooltip = false, -- Opt-in: show unbound BoE upgrades for tracked alts in tooltips
    altUpgradeMaxLevelDiff = 8,       -- Max levels above alt's current level for tooltip BoE alerts (0 = now, -1 = any)
    showCrossFactionAlts = false,     -- Opt-in: show opposite-faction alts in Character Switcher & Alt Vault list
    stripEnchants = true,
    showCharButton = true,
    showMinimapButton = true,
    minimapAngle = 215,
    showBagArrows = true,
    sellGuard = true,
    sellGuardBoEMinQuality = 0, -- 0 = Off, 2 = Uncommon+, 3 = Rare+, 4 = Epic+
    vendorSync = true,
    vendorPrices = {}, -- [itemID] = { g = baseCopper, a = {{id/c, n}}, npc, t, s }
    vault = {},        -- [realm][charName] = { class, level, faction, spec, mode, slots, bags, bank, ... }
    showEnchantBadges = true,
    showQuestLootHighlights = true,
    hideUnreleased = true,
    hideUnreleasedEnchants = true,
    onlyMyProfessions = false,
    defaultGearPreset = "MYLVL", -- "MYLVL", "UPCOMING", "PREBIS", "BIS60"
    myLvlBelow = 12,
    myLvlAbove = 6,
    maxWhyLines = 4,
    lastSeenVersion = "",
}

local CHAR_DEFAULTS = {
    mode = nil, -- nil => auto ("LEVELING" if <60, else "ST")
    specOverride = "AUTO",
    offSpec = "OFF",         -- "OFF", "ANY", "PVP", or a specKey (e.g. "HOLY", "PROTECTION")
    customWeights = {},      -- [profileKey] = { STAT = weight, ... }
    savedWeightPresets = {}, -- [presetName] = { STAT = weight, ... }
    wishlist = {},           -- [itemID] = true
    preBisModeNudgeDismissed = false, -- One-time Level 50-59 '!' badge on Mode dropdown suggesting ST for Pre-BiS prep
}

local function ApplyDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if target[k] == nil then
            if type(v) == "table" then
                target[k] = {}
                ApplyDefaults(target[k], v)
            else
                target[k] = v
            end
        end
    end
end

-- Player info & auto spec detection
function GSF.GetPlayerClass()
    local _, classFile = UnitClass("player")
    return classFile or "WARRIOR"
end

function GSF.IsRelicClass(classFile)
    classFile = classFile or GSF.GetPlayerClass()
    return classFile == "SHAMAN" or classFile == "PALADIN" or classFile == "DRUID"
end

function GSF.GetRangedSlotLabel(classFile)
    classFile = classFile or GSF.GetPlayerClass()
    if classFile == "SHAMAN" then return "Totem"
    elseif classFile == "PALADIN" then return "Libram"
    elseif classFile == "DRUID" then return "Idol"
    elseif classFile == "MAGE" or classFile == "PRIEST" or classFile == "WARLOCK" then return "Wand"
    else return "Ranged" end
end

function GSF.GetPlayerLevel()
    return UnitLevel("player") or 1
end

local CRAFTING_PROFS = {
    ["alchemy"] = "Alchemy",
    ["blacksmithing"] = "Blacksmithing",
    ["enchanting"] = "Enchanting",
    ["engineering"] = "Engineering",
    ["leatherworking"] = "Leatherworking",
    ["tailoring"] = "Tailoring",
}

-- Detect the player's learned crafting professions (works on both 12.0 and Classic skill APIs)
function GSF.GetPlayerProfessions()
    local profs = {}
    if GetProfessions and GetProfessionInfo then
        local ok, p1, p2 = pcall(GetProfessions)
        if ok then
            for _, idx in ipairs({ p1, p2 }) do
                if idx then
                    local ok2, name = pcall(GetProfessionInfo, idx)
                    if ok2 and type(name) == "string" then
                        local norm = CRAFTING_PROFS[name:lower()]
                        if norm then profs[norm] = true end
                    end
                end
            end
        end
    end
    if not next(profs) and GetNumSkillLines and GetSkillLineInfo then
        local okN, num = pcall(GetNumSkillLines)
        if okN and type(num) == "number" then
            for i = 1, num do
                local okS, name, isHeader = pcall(GetSkillLineInfo, i)
                if okS and not isHeader and type(name) == "string" then
                    local norm = CRAFTING_PROFS[name:lower()]
                    if norm then profs[norm] = true end
                end
            end
        end
    end
    return profs
end

function GSF.GetActiveMode()
    if GearSimForeverCharDB and GearSimForeverCharDB.mode then
        return GearSimForeverCharDB.mode
    end
    if GSF.GetPlayerLevel() < 60 then
        return "LEVELING"
    end
    return "ST"
end

function GSF.SetActiveMode(mode)
    GearSimForeverCharDB.mode = mode
    GSF.FireCallback("PROFILE_CHANGED")
end

-- Hardcore Permadeath Ruleset (auto-detects Hardcore realms via C_GameRules, with per-character override)
function GSF.IsHardcoreRealm()
    if C_GameRules and C_GameRules.IsHardcoreActive then
        local ok, val = pcall(C_GameRules.IsHardcoreActive)
        if ok and val then return true end
    end
    return false
end

function GSF.GetHardcoreSetting()
    local v = GearSimForeverCharDB and GearSimForeverCharDB.hardcoreMode
    if v == true or v == false then return v end
    return "AUTO"
end

function GSF.IsHardcoreActive()
    local v = GSF.GetHardcoreSetting()
    if v == true then return true end
    if v == false then return false end
    return GSF.IsHardcoreRealm()
end

function GSF.SetHardcoreSetting(val)
    if val == true or val == false then
        GearSimForeverCharDB.hardcoreMode = val
    else
        GearSimForeverCharDB.hardcoreMode = nil -- AUTO
    end
    GSF.FireCallback("PROFILE_CHANGED")
end

-- Confirm before deactivating HC Mode when it is currently active
local pendingHCDisable = nil
if StaticPopupDialogs and not StaticPopupDialogs["GEARSIMFOREVER_CONFIRM_DISABLE_HC"] then
    StaticPopupDialogs["GEARSIMFOREVER_CONFIRM_DISABLE_HC"] = {
        text = "|cffff5a52Warning: Deactivate HC Mode?|r\n\nTurning off HC Mode will disable Hardcore survival weights (Stamina, Armor, Avoidance & Hit) and turn off [HC Risk] Glass-Cannon alerts in tooltips.\n\nAre you sure you want to deactivate HC Mode?",
        button1 = "Deactivate HC",
        button2 = "Keep HC Mode",
        OnAccept = function()
            if pendingHCDisable then
                local nextVal, cb = pendingHCDisable.val, pendingHCDisable.cb
                pendingHCDisable = nil
                GSF.SetHardcoreSetting(nextVal)
                if cb then cb() end
            end
        end,
        OnCancel = function()
            pendingHCDisable = nil
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

function GSF.RequestDisableHardcore(nextVal, onConfirmed)
    if GSF.IsHardcoreActive() and StaticPopup_Show then
        pendingHCDisable = { val = nextVal, cb = onConfirmed }
        StaticPopup_Show("GEARSIMFOREVER_CONFIRM_DISABLE_HC")
        return
    end
    GSF.SetHardcoreSetting(nextVal)
    if onConfirmed then onConfirmed() end
end

-- Self-Found Mode (Feb 4, 2027 HC rule: no AH, mail, or player trading; auto-detects game rule/buff or manual override)
function GSF.IsSelfFoundDetected()
    if C_GameRules and C_GameRules.IsSelfFoundActive then
        local ok, val = pcall(C_GameRules.IsSelfFoundActive)
        if ok and val then return true end
    end
    -- Classic Hardcore Self-Found Adventurer aura (431567) fallback
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, 431567)
        if ok and aura then return true end
    end
    return false
end

function GSF.GetSelfFoundSetting()
    local v = GearSimForeverCharDB and GearSimForeverCharDB.selfFoundMode
    if v == true or v == false then return v end
    return "AUTO"
end

function GSF.IsSelfFoundActive()
    local v = GSF.GetSelfFoundSetting()
    if v == true then return true end
    if v == false then return false end
    return GSF.IsSelfFoundDetected()
end

function GSF.SetSelfFoundSetting(val)
    if val == true or val == false then
        GearSimForeverCharDB.selfFoundMode = val
    else
        GearSimForeverCharDB.selfFoundMode = nil -- AUTO
    end
    GSF.FireCallback("PROFILE_CHANGED")
end

-- Read 3-tree talent point totals from WoW Forever's unified C_Traits canvas (works for BOTH player & inspect!)
-- Automatically finds the 2 largest horizontal posX gaps between the 3 talent trees so no magic coordinates are needed.
function GSF.ReadTraitTreePoints(configID)
    if not (C_Traits and C_Traits.GetConfigInfo and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo) then
        return nil
    end
    if not configID then return nil end

    local okCfg, cfg = pcall(C_Traits.GetConfigInfo, configID)
    if not okCfg or not cfg or not cfg.treeIDs or #cfg.treeIDs == 0 then
        return nil
    end

    local treeID = cfg.treeIDs[1]
    local okNodes, nodeIDs = pcall(C_Traits.GetTreeNodes, treeID)
    if not okNodes or not nodeIDs or #nodeIDs == 0 then
        return nil
    end

    local nodes = {}
    local uniqueX = {}
    local xSeen = {}
    for _, nid in ipairs(nodeIDs) do
        local okN, info = pcall(C_Traits.GetNodeInfo, configID, nid)
        if okN and info and type(info.posX) == "number" and info.posX > 0 then
            local ranks = info.ranksPurchased or 0
            table.insert(nodes, { x = info.posX, ranks = ranks })
            if not xSeen[info.posX] then
                xSeen[info.posX] = true
                table.insert(uniqueX, info.posX)
            end
        end
    end

    if #uniqueX < 3 then return nil end
    table.sort(uniqueX)

    -- Find the 2 largest horizontal gaps separating Tree 1 | Tree 2 | Tree 3
    local gaps = {}
    for i = 1, #uniqueX - 1 do
        local g = uniqueX[i + 1] - uniqueX[i]
        table.insert(gaps, { gap = g, mid = (uniqueX[i] + uniqueX[i + 1]) * 0.5 })
    end
    table.sort(gaps, function(a, b) return a.gap > b.gap end)

    local cut1, cut2
    if #gaps >= 2 then
        cut1 = math.min(gaps[1].mid, gaps[2].mid)
        cut2 = math.max(gaps[1].mid, gaps[2].mid)
    else
        local span = uniqueX[#uniqueX] - uniqueX[1]
        cut1 = uniqueX[1] + (span / 3)
        cut2 = uniqueX[1] + (2 * span / 3)
    end

    local pts = { 0, 0, 0 }
    local total = 0
    for _, nd in ipairs(nodes) do
        if nd.ranks > 0 then
            local idx = (nd.x < cut1) and 1 or ((nd.x < cut2) and 2 or 3)
            pts[idx] = pts[idx] + nd.ranks
            total = total + nd.ranks
        end
    end
    if total <= 0 then return nil end

    local bestIdx, bestPts = 1, pts[1]
    for i = 2, 3 do
        if pts[i] > bestPts then
            bestPts = pts[i]
            bestIdx = i
        end
    end
    return bestIdx, pts
end

-- Detect talent tree / specialization safely on WoW Forever (16001 / 12.0 engine)
function GSF.DetectPlayerSpec()
    local classFile = GSF.GetPlayerClass()
    local classProfiles = GSF.Profiles and GSF.Profiles[classFile]
    if not classProfiles then
        return "DEFAULT"
    end

    -- 0. Primary on WoW Forever (12.0 engine): C_Traits unified 3-tree talent canvas
    if C_ClassTalents and C_ClassTalents.GetActiveConfigID then
        local okId, activeCfgID = pcall(C_ClassTalents.GetActiveConfigID)
        if okId and activeCfgID then
            local bestIdx = GSF.ReadTraitTreePoints(activeCfgID)
            if bestIdx and classProfiles.tabToSpec and classProfiles.tabToSpec[bestIdx] then
                return classProfiles.tabToSpec[bestIdx]
            end
        end
    end

    -- 1. Try Classic+ 3-tree talent tabs fallback
    local getNumTabs = GetNumTalentTabs or (C_SpecializationInfo and C_SpecializationInfo.GetNumTalentTabs)
    local getTabInfo = GetTalentTabInfo or (C_SpecializationInfo and C_SpecializationInfo.GetTalentTabInfo)
    if getNumTabs and getTabInfo then
        local ok, numTabs = pcall(getNumTabs)
        if ok and type(numTabs) == "number" and numTabs > 0 then
            local bestIdx, bestPoints = nil, 0
            for i = 1, numTabs do
                local okTab, a, b, c, d, e = pcall(getTabInfo, i)
                if okTab then
                    local pts = 0
                    if type(a) == "number" and type(e) == "number" and e <= 100 then
                        pts = e
                    elseif type(a) == "string" and type(c) == "number" and c <= 100 then
                        pts = c
                    elseif type(e) == "number" and e <= 100 then
                        pts = e
                    elseif type(c) == "number" and c <= 100 then
                        pts = c
                    end
                    if pts > bestPoints then
                        bestPoints = pts
                        bestIdx = i
                    end
                end
            end
            if bestIdx and bestPoints > 0 and classProfiles.tabToSpec and classProfiles.tabToSpec[bestIdx] then
                return classProfiles.tabToSpec[bestIdx]
            end
        end
    end

    -- 2. Fallback to Retail / 12.0 C_SpecializationInfo.GetSpecialization or GetSpecialization
    local specIdx = nil
    if C_SpecializationInfo and C_SpecializationInfo.GetSpecialization then
        local ok, idx = pcall(C_SpecializationInfo.GetSpecialization)
        if ok and type(idx) == "number" and idx >= 1 and idx <= 4 then
            specIdx = idx
        end
    elseif GetSpecialization then
        local ok, idx = pcall(GetSpecialization)
        if ok and type(idx) == "number" and idx >= 1 and idx <= 4 then
            specIdx = idx
        end
    end
    if specIdx and classProfiles.tabToSpec and classProfiles.tabToSpec[specIdx] then
        return classProfiles.tabToSpec[specIdx]
    end

    -- 3. Default spec for low-level / untalented characters
    return classProfiles.defaultSpec or "DEFAULT"
end

function GSF.GetActiveSpec()
    local override = GearSimForeverCharDB and GearSimForeverCharDB.specOverride
    if override and override ~= "AUTO" then
        local classData = GSF.Profiles and GSF.Profiles[GSF.GetPlayerClass()]
        if classData and classData.specs and classData.specs[override] then
            return override
        end
        GearSimForeverCharDB.specOverride = "AUTO"
    end
    return GSF.DetectPlayerSpec()
end

function GSF.SetActiveSpec(specKey)
    GearSimForeverCharDB.specOverride = specKey or "AUTO"
    GSF.FireCallback("PROFILE_CHANGED")
end

function GSF.GetOffSpecTarget()
    local val = GearSimForeverCharDB and GearSimForeverCharDB.offSpec
    if not val or val == "" then return "OFF" end
    return val
end

function GSF.SetOffSpecTarget(offSpecKey)
    GearSimForeverCharDB.offSpec = offSpecKey or "OFF"
    GSF.FireCallback("PROFILE_CHANGED")
end

function GSF.GetOffSpecOptions()
    local opts = { { key = "OFF", label = "Off" } }
    local classData = GSF.Profiles and GSF.Profiles[GSF.GetPlayerClass()]
    if classData and classData.specs then
        local seen = {}
        for _, spKey in ipairs(classData.tabToSpec or {}) do
            local sp = classData.specs[spKey]
            if sp and not seen[spKey] then
                seen[spKey] = true
                table.insert(opts, { key = spKey, label = sp.label or spKey })
            end
        end
        -- Include extra standard specs (e.g. Druid FERAL_TANK)
        local extras = {}
        for spKey, sp in pairs(classData.specs) do
            if not seen[spKey] and not sp.niche then
                seen[spKey] = true
                table.insert(extras, { key = spKey, label = sp.label or spKey })
            end
        end
        table.sort(extras, function(a, b) return a.label < b.label end)
        for _, e in ipairs(extras) do table.insert(opts, e) end
    end
    table.insert(opts, { key = "PVP", label = "PvP" })
    table.insert(opts, { key = "ANY", label = "Any Other Spec" })
    return opts
end

-- Saved Weight Presets (supports both modern { weights, desc } and legacy flat weight tables)
function GSF.GetSavedPresetData(name)
    local presets = GearSimForeverCharDB and GearSimForeverCharDB.savedWeightPresets
    local p = presets and presets[name]
    if not p then return nil, nil end
    if type(p.weights) == "table" then
        return p.weights, (type(p.desc) == "string" and p.desc or "")
    end
    -- Legacy format: flat stat -> weight map
    return p, ""
end

function GSF.SaveWeightPreset(name, desc)
    name = name and name:match("^%s*(.-)%s*$")
    if not name or name == "" then return false end
    desc = (type(desc) == "string") and desc:match("^%s*(.-)%s*$") or ""
    GearSimForeverCharDB.savedWeightPresets = GearSimForeverCharDB.savedWeightPresets or {}
    local cur = GSF.GetWeights(GSF.GetPlayerClass(), GSF.GetActiveSpec(), GSF.GetActiveMode())
    local copy = {}
    for k, v in pairs(cur) do copy[k] = v end
    GearSimForeverCharDB.savedWeightPresets[name] = {
        weights = copy,
        desc    = desc,
    }
    GSF.Print("Saved weight preset: " .. GSF.ColorText(name, GSF.COLORS.ACCENT_HEX))
    GSF.FireCallback("PROFILE_CHANGED")
    return true
end

function GSF.LoadWeightPreset(name)
    local wTable = GSF.GetSavedPresetData(name)
    if not wTable then return false end
    -- Replace active custom weights cleanly with the saved preset using canonical GSF.GetProfileKey()!
    local key = GSF.GetProfileKey()
    GearSimForeverCharDB.customWeights = GearSimForeverCharDB.customWeights or {}
    local copy = {}
    for k, v in pairs(wTable) do copy[k] = v end
    GearSimForeverCharDB.customWeights[key] = copy
    GSF.Print("Loaded weight preset: " .. GSF.ColorText(name, GSF.COLORS.ACCENT_HEX))
    GSF.FireCallback("PROFILE_CHANGED")
    return true
end

function GSF.DeleteWeightPreset(name)
    local presets = GearSimForeverCharDB and GearSimForeverCharDB.savedWeightPresets
    if presets and presets[name] then
        presets[name] = nil
        GSF.Print("Deleted weight preset: " .. name)
        GSF.FireCallback("PROFILE_CHANGED")
        return true
    end
    return false
end

function GSF.IsWishlisted(itemID)
    if not itemID or not GearSimForeverCharDB or not GearSimForeverCharDB.wishlist then
        return false
    end
    return GearSimForeverCharDB.wishlist[itemID] == true
end

function GSF.ToggleWishlist(itemID)
    if not itemID then return false end
    GearSimForeverCharDB.wishlist = GearSimForeverCharDB.wishlist or {}
    if GearSimForeverCharDB.wishlist[itemID] then
        GearSimForeverCharDB.wishlist[itemID] = nil
        GSF.FireCallback("WISHLIST_CHANGED")
        return false
    else
        GearSimForeverCharDB.wishlist[itemID] = true
        GSF.FireCallback("WISHLIST_CHANGED")
        return true
    end
end

-- Dual Wield detection (includes Warrior/Rogue/Hunter 674 AND Shaman 30798)
function GSF.CanDualWield()
    local classFile = GSF.GetPlayerClass()
    if IsSpellKnown and (IsSpellKnown(674) or IsSpellKnown(30798)) then
        return true
    end
    -- Fallback: if already wearing an off-hand weapon, obviously can DW
    local ohLink = GetInventoryItemLink("player", INVSLOT_OFFHAND or 17)
    if ohLink then
        local _, _, _, equipLoc = GSF.API.GetItemInfoInstant(ohLink)
        if equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_WEAPONOFFHAND" then
            return true
        end
    end
    -- Level-based fallback for DW classes
    local lvl = GSF.GetPlayerLevel()
    if classFile == "ROGUE" and lvl >= 10 then return true end
    if (classFile == "WARRIOR" or classFile == "HUNTER") and lvl >= 20 then return true end
    if classFile == "SHAMAN" and lvl >= 40 and GSF.GetActiveSpec() == "ENHANCEMENT" then return true end
    return false
end

-- Simple callback bus
GSF.callbacks = {}

function GSF.RegisterCallback(event, fn)
    if not GSF.callbacks[event] then
        GSF.callbacks[event] = {}
    end
    table.insert(GSF.callbacks[event], fn)
end

function GSF.FireCallback(event, ...)
    local list = GSF.callbacks[event]
    if not list then return end
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, ...)
        if not ok then
            GSF.Print("Callback error (" .. tostring(event) .. "): " .. tostring(err))
        end
    end
end

-- Main event frame
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")
eventFrame:RegisterEvent("CHARACTER_POINTS_CHANGED")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_TALENT_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame, "ACTIVE_TALENT_GROUP_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame, "TRAIT_CONFIG_UPDATED")
pcall(eventFrame.RegisterEvent, eventFrame, "TRAIT_CONFIG_CREATED")
pcall(eventFrame.RegisterEvent, eventFrame, "ACTIVE_COMBAT_CONFIG_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_SPECIALIZATION_CHANGED")

local talentRefreshPending = false
local function QueueTalentRefresh()
    if talentRefreshPending then return end
    talentRefreshPending = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0.15, function()
            talentRefreshPending = false
            GSF.FireCallback("PROFILE_CHANGED")
        end)
    else
        talentRefreshPending = false
        GSF.FireCallback("PROFILE_CHANGED")
    end
end

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        GearSimForeverDB = GearSimForeverDB or {}
        GearSimForeverCharDB = GearSimForeverCharDB or {}
        ApplyDefaults(GearSimForeverDB, ACCOUNT_DEFAULTS)
        ApplyDefaults(GearSimForeverCharDB, CHAR_DEFAULTS)
        GSF.ApplyThemeColors(GearSimForeverDB.theme)

        GSF.FireCallback("ADDON_READY")
        if GearSimForeverDB.lastSeenVersion and GearSimForeverDB.lastSeenVersion ~= "" and GearSimForeverDB.lastSeenVersion ~= GSF.VERSION then
            GSF.Print("Updated to " .. GSF.ColorText("v" .. GSF.VERSION, GSF.COLORS.ACCENT_HEX)
                .. "! Type " .. GSF.ColorText("/gsf whatsnew", GSF.COLORS.YELLOW_HEX) .. " or click What's New in the sidebar.")
        else
            GSF.Print("v" .. GSF.VERSION .. " loaded. Type " .. GSF.ColorText("/gsf", GSF.COLORS.ACCENT_HEX) .. " to open.")
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        GSF.FireCallback("GEAR_CHANGED", true)
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        GSF.FireCallback("GEAR_CHANGED", true)
    elseif event == "BAG_UPDATE_DELAYED" then
        GSF.FireCallback("GEAR_CHANGED", false)
    elseif event == "UNIT_INVENTORY_CHANGED" and arg1 == "player" then
        GSF.FireCallback("GEAR_CHANGED", false)
    elseif event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_LEVEL_UP"
        or event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED"
        or event == "TRAIT_CONFIG_UPDATED" or event == "TRAIT_CONFIG_CREATED"
        or event == "ACTIVE_COMBAT_CONFIG_CHANGED"
        or (event == "PLAYER_SPECIALIZATION_CHANGED" and (arg1 == "player" or arg1 == nil)) then
        QueueTalentRefresh()
    end
end)

-- Slash commands
SLASH_GEARSIMFOREVER1 = "/gsf"
SLASH_GEARSIMFOREVER2 = "/gearsim"
SlashCmdList["GEARSIMFOREVER"] = function(rawMsg)
    local trimmed = (rawMsg or ""):match("^%s*(.-)%s*$")
    local msg = trimmed:lower()
    if msg == "enchants" then
        GearSimForeverDB.stripEnchants = not GearSimForeverDB.stripEnchants
        GSF.Print("Strip enchants for fair comparison: " .. (GearSimForeverDB.stripEnchants and "ON" or "OFF"))
        GSF.FireCallback("PROFILE_CHANGED")
    elseif msg == "tooltip" then
        GearSimForeverDB.showTooltip = not GearSimForeverDB.showTooltip
        GSF.Print("Tooltip evaluation: " .. (GearSimForeverDB.showTooltip and "ON" or "OFF"))
    elseif msg == "st" then
        GSF.SetActiveMode("ST")
        GSF.Print("Mode set to Single Target.")
    elseif msg == "aoe" then
        GSF.SetActiveMode("AOE")
        GSF.Print("Mode set to AoE.")
    elseif msg == "lvl" or msg == "leveling" then
        GSF.SetActiveMode("LEVELING")
        GSF.Print("Mode set to Leveling.")
    elseif msg == "pvp" or msg == "twink" then
        GSF.SetActiveMode("PVP")
        GSF.Print("Mode set to PvP / Twink (Stamina & burst weighted, PvP Hit Cap).")
    elseif msg == "hc" or msg == "hardcore" then
        if GSF.IsHardcoreActive() then
            GSF.RequestDisableHardcore(false, function()
                GSF.Print("HC Mode: " .. GSF.ColorText("OFF", GSF.COLORS.MUTED_HEX))
            end)
        else
            GSF.SetHardcoreSetting(true)
            GSF.Print("HC Mode: " .. GSF.ColorText("ON (Track 3 EHP/Hit survival layer + Glass-Cannon alerts)", GSF.COLORS.RED_HEX))
        end
    elseif msg == "sf" or msg == "selffound" then
        local nextOn = not GSF.IsSelfFoundActive()
        GSF.SetSelfFoundSetting(nextOn)
        GSF.Print("Self-Found Mode: " .. (nextOn and GSF.ColorText("ON (No AH / Mail / Trade — own professions & solo sources)", GSF.COLORS.YELLOW_HEX) or GSF.ColorText("OFF", GSF.COLORS.MUTED_HEX)))
    elseif msg == "whatsnew" or msg == "changelog" or msg == "news" then
        if GSF.UI and GSF.UI.ShowWhatsNew then
            GSF.UI.ShowWhatsNew()
        end
    elseif msg == "party" or msg:find("^party%s+") then
        if GSF.PartySync and GSF.PartySync.PrintStatus then
            local argLink = trimmed:match("^[Pp][Aa][Rr][Tt][Yy]%s+(.+)$")
            GSF.PartySync.PrintStatus(argLink)
        end
    elseif msg == "debug" then
        local dbgSpecCfg = GSF.GetSpecConfig(GSF.GetPlayerClass(), GSF.GetActiveSpec())
        GSF.Print(string.format(
            "Class=%s Lvl=%d ActiveSpec=%s (Detected=%s) Mode=%s HC=%s SF=%s Hit=%.1f%%",
            GSF.GetPlayerClass(), GSF.GetPlayerLevel(), GSF.GetActiveSpec(),
            GSF.DetectPlayerSpec(), GSF.GetActiveMode(), tostring(GSF.IsHardcoreActive()), tostring(GSF.IsSelfFoundActive()), GSF.Scorer.GetPlayerHitPercent(dbgSpecCfg)
        ))
        GSF.Print(string.format(
            "APIs: GetSpec=%s C_Spec=%s GetTalentTab=%s",
            tostring(GetSpecialization ~= nil),
            tostring(C_SpecializationInfo ~= nil and C_SpecializationInfo.GetSpecialization ~= nil),
            tostring(GetTalentTabInfo ~= nil)
        ))
    else
        if GSF.UI and GSF.UI.Toggle then
            GSF.UI.Toggle()
        end
    end
end

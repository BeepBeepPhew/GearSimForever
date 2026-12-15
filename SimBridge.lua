-- GearSimForever: WoWSims Forever / Pawn Stat Weight Importer & Character JSON Exporter
local _, GSF = ...

GSF.SimBridge = {}
local Bridge = GSF.SimBridge

-- Map Pawn / WoWSims / shorthand stat names -> canonical GSF stat keys
local IMPORT_KEY_MAP = {
    -- Canonical GSF keys (case-insensitive)
    str                 = "STR",
    strength            = "STR",
    agi                 = "AGI",
    agility             = "AGI",
    sta                 = "STA",
    stamina             = "STA",
    int                 = "INT",
    intellect           = "INT",
    spi                 = "SPI",
    spirit              = "SPI",
    armor               = "ARMOR",
    ap                  = "AP",
    attackpower         = "AP",
    rap                 = "RAP",
    rangedattackpower   = "RAP",
    sp                  = "SP",
    spellpower          = "SP",
    spelldamage         = "SP",
    damageandhealing    = "SP",
    heal                = "HEAL",
    healing             = "HEAL",
    healingpower        = "HEAL",
    hit                 = "HIT",
    hitrating           = "HIT",
    spellhitrating      = "HIT",
    meleehit            = "HIT",
    spellhit            = "HIT",
    crit                = "CRIT",
    critrating          = "CRIT",
    spellcritrating     = "CRIT",
    meleecrit           = "CRIT",
    spellcrit           = "CRIT",
    haste               = "HASTE",
    hasterating         = "HASTE",
    spellhasterating    = "HASTE",
    mp5                 = "MP5",
    manaper5            = "MP5",
    defense             = "DEFENSE",
    defenserating       = "DEFENSE",
    dodge               = "DODGE",
    dodgerating         = "DODGE",
    parry               = "PARRY",
    parryrating         = "PARRY",
    blockvalue          = "BLOCK_VALUE",
    weapon_dps          = "WEAPON_DPS",
    dps                 = "WEAPON_DPS",
    meleedps            = "WEAPON_DPS",
    weapon_speed        = "WEAPON_SPEED",
    speed               = "WEAPON_SPEED",
    ranged_dps          = "RANGED_DPS",
    rangeddps           = "RANGED_DPS",
    ranged_speed        = "RANGED_SPEED",
}

-- Parse Pawn string OR WoWSims/GSF key=value string and apply to active Spec + Mode
function Bridge.ImportWeightsString(rawText)
    if not rawText or type(rawText) ~= "string" then
        return 0, "Empty input"
    end

    local parsed = {}
    local count = 0

    for k, v in rawText:gmatch("([%a_]+)%s*=%s*(%-?%d+%.?%d*)") do
        local canon = IMPORT_KEY_MAP[k:lower()]
        local num = tonumber(v)
        if canon and num then
            parsed[canon] = num
        end
    end

    for _ in pairs(parsed) do
        count = count + 1
    end

    if count == 0 then
        return 0, "No recognized stat weights found. Example: SP=1.0, HIT=14.0, CRIT=9.5 or a Pawn string."
    end

    GSF.SetCustomWeightsBatch(parsed)
    return count, string.format("Imported %d stat weight(s) into %s (%s).", count, GSF.GetActiveSpec(), GSF.GetActiveMode())
end

-- Export current weights as a compact shareable string
function Bridge.ExportWeightsString()
    local weights = GSF.GetWeights()
    local parts = {}
    for stat, val in pairs(weights) do
        table.insert(parts, string.format("%s=%.2f", stat, val))
    end
    table.sort(parts)
    return table.concat(parts, ", ")
end

-- Extract itemID and enchantID from an inventory link
local function ParseSlotIds(link)
    if not link then return nil end
    local itemID, enchantID = link:match("item:(%d+):(%d*)")
    itemID = tonumber(itemID)
    enchantID = tonumber(enchantID) or 0
    if not itemID then return nil end
    return itemID, enchantID
end

-- Export current character gear & metadata as JSON (compatible with wowsims.com/forever & calibrate_wowsim.py)
function Bridge.ExportCharacterJSON()
    local _, classFile = UnitClass("player")
    local _, raceFile  = UnitRace("player")
    local level        = UnitLevel("player") or 60
    local name         = UnitName("player") or "Player"
    local spec         = GSF.GetActiveSpec()
    local mode         = GSF.GetActiveMode()

    local slotOrder = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
    local itemEntries = {}
    for _, slotID in ipairs(slotOrder) do
        local link = GetInventoryItemLink("player", slotID)
        local itemID, enchantID = ParseSlotIds(link)
        if itemID then
            if enchantID > 0 then
                table.insert(itemEntries, string.format('{"id":%d,"enchant":%d}', itemID, enchantID))
            else
                table.insert(itemEntries, string.format('{"id":%d}', itemID))
            end
        else
            table.insert(itemEntries, "{}")
        end
    end

    return string.format(
        '{"name":"%s","class":"%s","race":"%s","level":%d,"spec":"%s","mode":"%s","gear":{"items":[%s]}}',
        name:gsub('"', ''),
        classFile or "UNKNOWN",
        raceFile or "UNKNOWN",
        level,
        spec or "DEFAULT",
        mode or "ST",
        table.concat(itemEntries, ",")
    )
end

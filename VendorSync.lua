-- GearSimForever: Passive Vendor Price / Honor / BG Mark Scanner & Background Sync
-- Automatically records real merchant costs (normalized for Reputation & PvP Rank discounts)
-- and silently shares discoveries with guild/party/raid peers over a throttled addon channel.
local _, GSF = ...

GSF.VendorSync = {}
local VS = GSF.VendorSync

local ADDON_PREFIX = "GSFVP1"
local MAX_MSG_LEN  = 220
local SEND_INTERVAL = 2.5
local HELLO_COOLDOWN = 300 -- 5 minutes between peer hello pings per channel

-- Well-known Classic / WoW Forever PvP & token item IDs -> crisp short labels
local SHORT_TOKEN_NAMES = {
    [20558] = "WSG",
    [20559] = "AB",
    [20560] = "AV",
    [29024] = "EotS",
    [22525] = "Crypt Fiend",
    [22526] = "Bone Frag",
    [22527] = "Core of Elem",
    [22528] = "Dark Iron",
    [22529] = "Savage Frond",
    [20725] = "Nexus",
}

local sendQueue = {}
local sendTickerActive = false
local lastHelloTime = {}
local lastPeerShareTime = {}
local myNameFull = nil

local function GetMySenderKey()
    if myNameFull then return myNameFull end
    local name, realm = UnitFullName and UnitFullName("player") or UnitName("player")
    if name then
        myNameFull = realm and realm ~= "" and (name .. "-" .. realm) or name
    end
    return myNameFull or ""
end

local function IsSamePlayer(sender)
    if not sender then return false end
    local me = GetMySenderKey()
    if sender == me then return true end
    local shortSender = sender:match("^([^%-]+)")
    local shortMe = me:match("^([^%-]+)")
    return shortSender and shortMe and shortSender == shortMe
end

-- Estimate active Classic/Forever vendor gold discount (0.00 to 0.20)
-- Honored+ with merchant faction = 10%; PvP Rank 3+ (UnitPVPRank >= 7) = 10%
local function EstimateMerchantGoldDiscount()
    local disc = 0
    if UnitExists("npc") and UnitReaction then
        local reaction = UnitReaction("npc", "player")
        if type(reaction) == "number" and reaction >= 6 then
            disc = disc + 0.10
        end
    end
    if UnitPVPRank then
        local rank = UnitPVPRank("player")
        -- UnitPVPRank: 0 = none, 5 = Rank 1, 6 = Rank 2, 7 = Rank 3 (Sergeant -> 10% discount)
        if type(rank) == "number" and rank >= 7 then
            disc = disc + 0.10
        end
    end
    if disc > 0.25 then disc = 0.25 end
    return disc
end

local function NormalizeCopperToBase(copper, disc)
    if not copper or copper <= 0 then return 0 end
    local mult = 1 - (disc or 0)
    if mult <= 0.5 then mult = 1 end
    local base = math.floor((copper / mult) + 0.5)
    -- Snap tiny floating-point rounding drift (e.g. 9999 -> 10000)
    if base >= 100 and (base % 10 == 9) then
        base = base + 1
    elseif base >= 100 and (base % 10 == 1) then
        base = base - 1
    end
    return base
end

-- Serialize alternate currency list into compact ASCII: "i20558:20,cHonor:1250"
local function SerializeAltCosts(alts)
    if not alts or #alts == 0 then return "-" end
    local parts = {}
    for _, a in ipairs(alts) do
        if a.id and a.n and a.n > 0 then
            table.insert(parts, "i" .. tostring(a.id) .. ":" .. tostring(a.n))
        elseif a.c and a.n and a.n > 0 then
            local cleanC = tostring(a.c):gsub("[|,:%c]", ""):sub(1, 18)
            table.insert(parts, "c" .. cleanC .. ":" .. tostring(a.n))
        end
    end
    return (#parts > 0) and table.concat(parts, ",") or "-"
end

local function ParseAltCosts(str)
    if not str or str == "" or str == "-" then return nil end
    local out = {}
    for token in str:gmatch("[^,]+") do
        local kind, key, cnt = token:match("^([ic])([^:]+):(%d+)$")
        local n = tonumber(cnt)
        if kind and key and n and n > 0 and n <= 1000000 then
            if kind == "i" then
                local iid = tonumber(key)
                if iid and iid > 0 then
                    table.insert(out, { id = iid, n = n })
                end
            elseif kind == "c" then
                table.insert(out, { c = key:sub(1, 18), n = n })
            end
        end
    end
    return (#out > 0) and out or nil
end

local function FormatCopper(copper)
    if not copper or copper <= 0 then return nil end
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    if g > 0 then
        if s > 0 then
            return string.format("%dg %ds", g, s)
        end
        return string.format("%dg", g)
    elseif s > 0 then
        if c > 0 then
            return string.format("%ds %dc", s, c)
        end
        return string.format("%ds", s)
    else
        return string.format("%dc", c)
    end
end

function VS.GetEntry(itemID)
    if not itemID or not GearSimForeverDB or not GearSimForeverDB.vendorPrices then return nil end
    return GearSimForeverDB.vendorPrices[itemID]
end

-- Human-readable cost string for Gear to Get rows & detail cards
function VS.FormatCost(itemID, isDetailed)
    local rec = VS.GetEntry(itemID)
    if not rec then return nil end

    local parts = {}
    if rec.g and rec.g > 0 then
        local baseStr = FormatCopper(rec.g)
        if baseStr then
            if isDetailed then
                -- Also show estimated discounted price if player has PvP Rank 3+
                local pvpDisc = (UnitPVPRank and (UnitPVPRank("player") or 0) >= 7) and 0.10 or 0
                if pvpDisc > 0 then
                    local estStr = FormatCopper(math.floor(rec.g * (1 - pvpDisc) + 0.5))
                    table.insert(parts, baseStr .. " (base; ~" .. estStr .. " w/ Rank disc.)")
                else
                    table.insert(parts, baseStr .. " (base)")
                end
            else
                table.insert(parts, baseStr)
            end
        end
    end

    if rec.a then
        for _, alt in ipairs(rec.a) do
            if alt.id then
                local lbl = SHORT_TOKEN_NAMES[alt.id]
                if not lbl and GSF.API and GSF.API.GetItemInfo then
                    local nm = GSF.API.GetItemInfo(alt.id)
                    lbl = nm and nm:sub(1, 14) or ("Item#" .. alt.id)
                end
                table.insert(parts, string.format("%d %s", alt.n, lbl or "Mark"))
            elseif alt.c then
                table.insert(parts, string.format("%d %s", alt.n, alt.c))
            end
        end
    end

    if #parts == 0 then return nil end
    return table.concat(parts, " + ")
end

function VS.GetCount()
    if not GearSimForeverDB or not GearSimForeverDB.vendorPrices then return 0 end
    local n = 0
    for _ in pairs(GearSimForeverDB.vendorPrices) do n = n + 1 end
    return n
end

-- =============================================================================
-- THROTTLED ADDON SYNC QUEUE
-- =============================================================================
local function GetSyncChannel()
    if IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        return "INSTANCE_CHAT"
    elseif IsInRaid and IsInRaid() then
        return "RAID"
    elseif IsInGroup and IsInGroup() then
        return "PARTY"
    elseif IsInGuild and IsInGuild() then
        return "GUILD"
    end
    return nil
end

local function PumpSendQueue()
    if #sendQueue == 0 then
        sendTickerActive = false
        return
    end
    if not GearSimForeverDB or GearSimForeverDB.vendorSync == false then
        wipe(sendQueue)
        sendTickerActive = false
        return
    end
    local job = table.remove(sendQueue, 1)
    if job and job.msg and job.channel and C_ChatInfo and C_ChatInfo.SendAddonMessage then
        pcall(C_ChatInfo.SendAddonMessage, ADDON_PREFIX, job.msg, job.channel)
    end
    if #sendQueue > 0 and C_Timer and C_Timer.After then
        C_Timer.After(SEND_INTERVAL, PumpSendQueue)
    else
        sendTickerActive = false
    end
end

local function EnqueueSyncMessage(msg, channel)
    if not msg or not channel or #msg > MAX_MSG_LEN then return end
    if not GearSimForeverDB or GearSimForeverDB.vendorSync == false then return end
    if #sendQueue >= 24 then return end -- hard cap so we never flood
    table.insert(sendQueue, { msg = msg, channel = channel })
    if not sendTickerActive and C_Timer and C_Timer.After then
        sendTickerActive = true
        C_Timer.After(SEND_INTERVAL, PumpSendQueue)
    end
end

local function BuildUpdatePayload(itemID, rec)
    local npc = (rec.npc or ""):gsub("[|%c]", ""):sub(1, 28)
    local altStr = SerializeAltCosts(rec.a)
    return string.format("U|%d|%d|%s|%s", itemID, rec.g or 0, altStr, npc)
end

local function BroadcastHello(channel)
    if not channel then return end
    if not GearSimForeverDB or GearSimForeverDB.vendorSync == false then return end
    local now = GetTime()
    if (now - (lastHelloTime[channel] or 0)) < HELLO_COOLDOWN then return end
    lastHelloTime[channel] = now
    EnqueueSyncMessage("H|" .. tostring(VS.GetCount()), channel)
end

local function FetchMerchantItemInfo(index)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = C_MerchantFrame.GetItemInfo(index)
        if info then
            return info.price or 0, info.stackCount or 1, info.hasExtendedCost == true
        end
    elseif GetMerchantItemInfo then
        local _, _, price, quantity, _, _, extendedCost = GetMerchantItemInfo(index)
        return price or 0, quantity or 1, extendedCost == true
    end
    return 0, 1, false
end

-- =============================================================================
-- PASSIVE MERCHANT SCANNER
-- =============================================================================
function VS.ScanMerchant()
    if not GearSimForeverDB then return end
    GearSimForeverDB.vendorPrices = GearSimForeverDB.vendorPrices or {}

    local numItems = GetMerchantNumItems and GetMerchantNumItems() or 0
    if numItems <= 0 then return end

    local npcName = UnitName and UnitName("npc") or ""
    local disc = EstimateMerchantGoldDiscount()
    local now = time and time() or 0
    local changedIDs = {}

    for i = 1, numItems do
        local link = GetMerchantItemLink and GetMerchantItemLink(i)
        local itemID = link and GSF.StatExtractor and GSF.StatExtractor.GetItemIDFromLink(link)
        if itemID and itemID > 0 then
            local price, quantity, extendedCost = FetchMerchantItemInfo(i)
            -- Only store equippable gear (avoid cluttering DB with food/reagents)
            local isEquip = false
            if GSF.API and GSF.API.GetItemInfoInstant then
                local _, _, _, equipLoc = GSF.API.GetItemInfoInstant(itemID)
                if equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_BAG" then
                    isEquip = true
                end
            end

            if isEquip and (quantity or 1) == 1 then
                local baseCopper = NormalizeCopperToBase(price or 0, disc)
                local alts = nil
                if extendedCost and GetMerchantItemCostInfo and GetMerchantItemCostItem then
                    local okC, costCount = pcall(GetMerchantItemCostInfo, i)
                    costCount = (okC and type(costCount) == "number") and costCount or 0
                    if costCount > 0 then
                        alts = {}
                        for j = 1, costCount do
                            local okI, tex, itemValue, itemLink, currencyName = pcall(GetMerchantItemCostItem, i, j)
                            if okI and type(itemValue) == "number" and itemValue > 0 then
                                local costItemID = itemLink and GSF.StatExtractor.GetItemIDFromLink(itemLink)
                                if costItemID and costItemID > 0 then
                                    table.insert(alts, { id = costItemID, n = itemValue })
                                else
                                    local cName = currencyName
                                    if (not cName or cName == "") and type(tex) == "string" then
                                        if tex:lower():find("honor") or tex:lower():find("pvp") then
                                            cName = "Honor"
                                        elseif tex:lower():find("arena") then
                                            cName = "Arena"
                                        else
                                            cName = "Currency"
                                        end
                                    end
                                    table.insert(alts, { c = (cName or "Honor"):sub(1, 18), n = itemValue })
                                end
                            end
                        end
                        if #alts == 0 then alts = nil end
                    end
                end

                if baseCopper > 0 or alts then
                    local prev = GearSimForeverDB.vendorPrices[itemID]
                    local newAltStr = SerializeAltCosts(alts)
                    local prevAltStr = prev and SerializeAltCosts(prev.a) or nil
                    local changed = (not prev) or (prev.g ~= baseCopper) or (prevAltStr ~= newAltStr)

                    GearSimForeverDB.vendorPrices[itemID] = {
                        g   = baseCopper,
                        a   = alts,
                        npc = npcName ~= "" and npcName or (prev and prev.npc) or nil,
                        t   = now,
                        s   = false, -- locally verified
                    }
                    if changed then
                        table.insert(changedIDs, itemID)
                    end
                end
            end
        end
    end

    if #changedIDs > 0 then
        local ch = GetSyncChannel()
        if ch then
            for idx = 1, math.min(12, #changedIDs) do
                local iid = changedIDs[idx]
                EnqueueSyncMessage(BuildUpdatePayload(iid, GearSimForeverDB.vendorPrices[iid]), ch)
            end
        end
        GSF.FireCallback("VENDOR_PRICES_UPDATED", #changedIDs)
    end
end

-- =============================================================================
-- INCOMING ADDON MESSAGE HANDLER
-- =============================================================================
local function OnAddonMessage(prefix, message, channel, sender)
    if prefix ~= ADDON_PREFIX then return end
    if not GearSimForeverDB or GearSimForeverDB.vendorSync == false then return end
    if not message or type(message) ~= "string" or IsSamePlayer(sender) then return end

    GearSimForeverDB.vendorPrices = GearSimForeverDB.vendorPrices or {}

    local cmd = message:sub(1, 2)
    if cmd == "U|" then
        if channel then lastPeerShareTime[channel] = GetTime() end
        local idStr, gStr, altStr, npc = message:match("^U|(%d+)|(%d+)|([^|]+)|(.*)$")
        local itemID = tonumber(idStr)
        local baseCopper = tonumber(gStr)
        if not itemID or itemID <= 0 or not baseCopper or baseCopper < 0 or baseCopper > 1000000000 then
            return
        end
        local alts = ParseAltCosts(altStr)
        if baseCopper == 0 and not alts then return end

        local existing = GearSimForeverDB.vendorPrices[itemID]
        -- Never overwrite locally-verified prices with older synced ones; fill missing entries cleanly
        if not existing then
            GearSimForeverDB.vendorPrices[itemID] = {
                g   = baseCopper,
                a   = alts,
                npc = (npc and npc ~= "") and npc:sub(1, 28) or nil,
                t   = time and time() or 0,
                s   = true, -- synced from peer
            }
            GSF.FireCallback("VENDOR_PRICES_UPDATED", 1)
        end
    elseif cmd == "H|" then
        local peerCount = tonumber(message:match("^H|(%d+)$")) or 0
        local myCount = VS.GetCount()
        if myCount > peerCount and channel and C_Timer and C_Timer.After then
            -- Random jitter + peer-share suppression prevents guild broadcast storms
            local delay = 1.5 + (math.random() * 5.0)
            local reqTime = GetTime()
            C_Timer.After(delay, function()
                if not GearSimForeverDB or GearSimForeverDB.vendorSync == false then return end
                if (lastPeerShareTime[channel] or 0) >= reqTime - 25 then return end
                lastPeerShareTime[channel] = GetTime()
                local sent = 0
                for itemID, rec in pairs(GearSimForeverDB.vendorPrices or {}) do
                    if sent >= 8 then break end
                    EnqueueSyncMessage(BuildUpdatePayload(itemID, rec), channel)
                    sent = sent + 1
                end
            end)
        end
    end
end

-- =============================================================================
-- EVENT WIRING
-- =============================================================================
local vsFrame = CreateFrame("Frame")
vsFrame:RegisterEvent("MERCHANT_SHOW")
vsFrame:RegisterEvent("CHAT_MSG_ADDON")
vsFrame:RegisterEvent("GROUP_ROSTER_UPDATE")

vsFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "MERCHANT_SHOW" then
        if C_Timer and C_Timer.After then
            C_Timer.After(0.15, VS.ScanMerchant)
        else
            VS.ScanMerchant()
        end
    elseif event == "CHAT_MSG_ADDON" then
        OnAddonMessage(...)
    elseif event == "GROUP_ROSTER_UPDATE" then
        local ch = GetSyncChannel()
        if ch and ch ~= "GUILD" then
            BroadcastHello(ch)
        end
    end
end)

GSF.RegisterCallback("ADDON_READY", function()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, ADDON_PREFIX)
    elseif RegisterAddonMessagePrefix then
        pcall(RegisterAddonMessagePrefix, ADDON_PREFIX)
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(8, function()
            local ch = GetSyncChannel()
            if ch then BroadcastHello(ch) end
        end)
    end
end)

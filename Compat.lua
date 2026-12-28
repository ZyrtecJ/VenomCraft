-- Venomcraft: WoW Forever (Interface 16001) Compatibility & Safe API Layer
local ADDON_NAME, VC = ...

VC.Compat = {}
local C = VC.Compat

-- Backdrop template helper for modern retail/Forever clients
C.BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

-- Secret-value guard (modern 12.0+ / WoW Forever combat restriction safety)
function C.IsSecret(val)
    if issecretvalue then
        return issecretvalue(val)
    end
    return false
end

function C.SafeString(val)
    if val == nil or C.IsSecret(val) then
        return nil
    end
    local ok, str = pcall(tostring, val)
    return ok and str or nil
end

function C.SafeNumber(val)
    if val == nil or C.IsSecret(val) then
        return nil
    end
    local ok, num = pcall(tonumber, val)
    return ok and num or nil
end

-- Item APIs (C_Item with Classic fallbacks)
function C.GetItemCount(itemID, includeBank, includeUses)
    if C_Item and C_Item.GetItemCount then
        return C_Item.GetItemCount(itemID, includeBank, includeUses) or 0
    elseif GetItemCount then
        return GetItemCount(itemID, includeBank, includeUses) or 0
    end
    return 0
end

function C.GetItemIconByID(itemID)
    if C_Item and C_Item.GetItemIconByID then
        return C_Item.GetItemIconByID(itemID)
    elseif GetItemIcon then
        return GetItemIcon(itemID)
    end
    return 134400 -- Question mark icon fallback
end

function C.GetItemInfoInstant(itemID)
    if C_Item and C_Item.GetItemInfoInstant then
        return C_Item.GetItemInfoInstant(itemID)
    elseif GetItemInfoInstant then
        return GetItemInfoInstant(itemID)
    end
    return nil
end

function C.GetItemName(itemID)
    if C_Item and C_Item.GetItemNameByID then
        local name = C_Item.GetItemNameByID(itemID)
        if name then return name end
    end
    if C_Item and C_Item.GetItemInfo then
        local name = C_Item.GetItemInfo(itemID)
        if name then return name end
    elseif GetItemInfo then
        local name = GetItemInfo(itemID)
        if name then return name end
    end
    return nil
end

-- Container APIs (C_Container with Classic fallbacks)
function C.GetContainerNumSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag) or 0
    elseif GetContainerNumSlots then
        return GetContainerNumSlots(bag) or 0
    end
    return 0
end

function C.GetContainerItemID(bag, slot)
    if C_Container and C_Container.GetContainerItemID then
        return C_Container.GetContainerItemID(bag, slot)
    elseif GetContainerItemID then
        return GetContainerItemID(bag, slot)
    end
    return nil
end

function C.GetContainerItemStackCount(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bag, slot)
        return info and (info.stackCount or 1) or 0
    elseif GetContainerItemInfo then
        local _, count = GetContainerItemInfo(bag, slot)
        return count or 0
    end
    return 0
end

-- Spell APIs (C_Spell / C_SpellBook with Classic fallbacks)
function C.IsSpellKnown(spellID)
    if not spellID then return false end
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
        if ok and known then return true end
    end
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, spellID)
        if ok and known then return true end
    end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, spellID)
        if ok and known then return true end
    end
    return false
end

function C.GetSpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spellID)
    elseif C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellID)
        return info and info.name or nil
    elseif GetSpellInfo then
        return (GetSpellInfo(spellID))
    end
    return nil
end

-- Quest APIs
function C.IsQuestCompleted(questID)
    if not questID then return false end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
        return ok and done == true
    elseif IsQuestFlaggedCompleted then
        local ok, done = pcall(IsQuestFlaggedCompleted, questID)
        return ok and done == true
    end
    return false
end

function C.IsOnQuest(questID)
    if not questID then return false end
    if C_QuestLog and C_QuestLog.IsOnQuest then
        local ok, onQuest = pcall(C_QuestLog.IsOnQuest, questID)
        if ok then return onQuest == true end
    end
    if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
        local ok, idx = pcall(C_QuestLog.GetLogIndexForQuestID, questID)
        if ok and idx and idx > 0 then return true end
    end
    if GetNumQuestLogEntries and GetQuestLogTitle then
        local num = GetNumQuestLogEntries()
        for i = 1, num do
            local _, _, _, isHeader, _, _, _, qid = GetQuestLogTitle(i)
            if not isHeader and qid == questID then
                return true
            end
        end
    end
    return false
end

-- Weapon Enchant Parsing (handles both 8-return modern and 6-return legacy signatures)
function C.GetWeaponEnchantState()
    local r1, r2, r3, r4, r5, r6, r7, r8 = GetWeaponEnchantInfo()
    -- Modern / Retail / Forever returns booleans + enchantIDs:
    -- hasMH, expMH, chargesMH, enchantIDMH, hasOH, expOH, chargesOH, enchantIDOH
    -- Legacy 1.12 returns 1/nil without enchantIDs:
    -- hasMH, expMH, chargesMH, hasOH, expOH, chargesOH
    local isModern = (type(r1) == "boolean") or (type(r5) == "boolean") or (r7 ~= nil) or (r8 ~= nil) or (type(r4) == "number" and r4 > 1)
    if isModern then
        return {
            mh = {
                has = r1 and true or false,
                expirationMs = C.SafeNumber(r2) or 0,
                charges = C.SafeNumber(r3) or 0,
                enchantID = C.SafeNumber(r4),
            },
            oh = {
                has = r5 and true or false,
                expirationMs = C.SafeNumber(r6) or 0,
                charges = C.SafeNumber(r7) or 0,
                enchantID = C.SafeNumber(r8),
            },
        }
    else
        return {
            mh = {
                has = r1 and true or false,
                expirationMs = C.SafeNumber(r2) or 0,
                charges = C.SafeNumber(r3) or 0,
                enchantID = nil,
            },
            oh = {
                has = r4 and true or false,
                expirationMs = C.SafeNumber(r5) or 0,
                charges = C.SafeNumber(r6) or 0,
                enchantID = nil,
            },
        }
    end
end

-- Hidden scanning tooltip to inspect exact poison lines on equipped weapons
-- (Important for WoW Forever where sharpening stones & poisons can coexist!)
local scanTooltip
local function GetScanTooltip()
    if not scanTooltip then
        scanTooltip = CreateFrame("GameTooltip", "VenomcraftScanTooltip", UIParent, "GameTooltipTemplate")
        scanTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    end
    return scanTooltip
end

-- Verify a tooltip line is an actual temporary weapon poison buff
-- (e.g. "Instant Poison III (28 min)" or "Deadly Poison II (45 sec)")
-- and NOT a weapon's own name, "Chance on hit: Poisons...", "Equip:", or "Use:" text!
local function IsTemporaryPoisonLine(text)
    if not text or not text:find("Poison") then
        return false
    end
    -- Reject proc, equip, use, requirement, set bonus, and flavor-quote lines
    if text:match("^Chance on hit:")
        or text:match("^Equip:")
        or text:match("^Use:")
        or text:match("^Set:")
        or text:match("^Requires ")
        or text:match("^\"") then
        return false
    end
    -- Temporary weapon poisons always appear as "<Poison Name> (<duration/charges>)"
    -- e.g. "Instant Poison III (24 min)", "Deadly Poison (52 sec)", "Crippling Poison (80 charges)"
    if text:match("^[^:]+Poison[^:]*%(%d+") then
        return true
    end
    return false
end

-- Returns matched temporary poison line (e.g., "Instant Poison IV (24 min)") or nil
function C.ScanWeaponTooltipForPoison(slotID)
    -- Preferred modern API: C_TooltipInfo.GetInventoryItem
    if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
        local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slotID)
        if ok and data and data.lines then
            for i = 2, #data.lines do
                local line = data.lines[i]
                local text = line and C.SafeString(line.leftText)
                if IsTemporaryPoisonLine(text) then
                    return text
                end
            end
        end
    end

    -- Fallback: private scanning GameTooltip
    local tip = GetScanTooltip()
    tip:ClearLines()
    local ok = pcall(tip.SetInventoryItem, tip, "player", slotID)
    if not ok then return nil end

    local numLines = tip:NumLines() or 0
    for i = 2, numLines do
        local fs = _G["VenomcraftScanTooltipTextLeft" .. i]
        if fs then
            local text = C.SafeString(fs:GetText())
            if IsTemporaryPoisonLine(text) then
                return text
            end
        end
    end
    return nil
end

-- Weapon subclasses that can actually be coated with Rogue poisons
-- (Excludes Fishing Poles [20], Miscellaneous/Tools [14], Bows/Guns/Crossbows/Thrown/Wands, Shields & Off-Hand Frills)
local POISONABLE_WEAPON_SUBCLASSES = {
    [0]  = true, -- One-Handed Axes
    [1]  = true, -- Two-Handed Axes
    [4]  = true, -- One-Handed Maces
    [5]  = true, -- Two-Handed Maces
    [6]  = true, -- Polearms
    [7]  = true, -- One-Handed Swords
    [8]  = true, -- Two-Handed Swords
    [9]  = true, -- Warglaives
    [10] = true, -- Staves
    [13] = true, -- Fist Weapons
    [15] = true, -- Daggers
}

-- Check whether an equipped slot holds a poisonable melee weapon
-- Returns: isPoisonable, hasItem, itemID, icon, itemSubType
function C.IsWeaponEquipped(slotID)
    local itemID = GetInventoryItemID("player", slotID)
    if not itemID then
        return false, false, nil, nil, nil
    end
    local _, _, itemSubType, _, icon, classID, subClassID = C.GetItemInfoInstant(itemID)
    local weaponClassID = (Enum and Enum.ItemClass and Enum.ItemClass.Weapon) or 2

    if classID ~= nil then
        if classID ~= weaponClassID then
            return false, true, itemID, icon, itemSubType
        end
        if subClassID ~= nil then
            return (POISONABLE_WEAPON_SUBCLASSES[subClassID] == true), true, itemID, icon, itemSubType
        end
    end

    if itemSubType then
        local lower = itemSubType:lower()
        if lower:find("fishing") or lower:find("misc") then
            return false, true, itemID, icon, itemSubType
        end
    end

    return true, true, itemID, icon, itemSubType
end

-- Check whether the player is currently riding a flight path (taxi)
function C.IsOnFlightPath()
    if UnitOnTaxi then
        return UnitOnTaxi("player") and true or false
    end
    return false
end

-- Map Waypoint Helper (uses native user waypoint when supported, plus chat coordinates)
function C.SetMapPin(mapID, x, y, label)
    local pinSet = false
    if mapID and x and y and C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
        local ok = pcall(function()
            local point = UiMapPoint.CreateFromCoordinates(mapID, x / 100, y / 100)
            if point then
                C_Map.SetUserWaypoint(point)
                if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                    C_SuperTrack.SetSuperTrackedUserWaypoint(true)
                end
                pinSet = true
            end
        end)
        if not ok then pinSet = false end
    end

    local coordStr = (x and y) and string.format("%.1f, %.1f", x, y) or ""
    if pinSet then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff4ade80[Venomcraft]|r Map pin set: |cfffff569%s|r (%s)", label or "Objective", coordStr))
    else
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff4ade80[Venomcraft]|r Coordinates for |cfffff569%s|r: |cffffffff%s|r", label or "Objective", coordStr))
    end
    return pinSet
end

-- Sound Helper
function C.PlayAlertSound()
    if PlaySound then
        local soundID = (SOUNDKIT and (SOUNDKIT.RAID_WARNING or SOUNDKIT.IG_QUEST_LIST_OPEN)) or 8959
        pcall(PlaySound, soundID, "Master")
    end
end

-- Time formatting helper (milliseconds -> concise readable string)
function C.FormatTimeMs(ms)
    if not ms or ms <= 0 then
        return "0s"
    end
    local totalSec = math.floor(ms / 1000)
    if totalSec >= 3600 then
        local h = math.floor(totalSec / 3600)
        local m = math.floor((totalSec % 3600) / 60)
        return string.format("%dh %dm", h, m)
    elseif totalSec >= 60 then
        local m = math.floor(totalSec / 60)
        local s = totalSec % 60
        if m >= 10 then
            return string.format("%dm", m)
        end
        return string.format("%d:%02d", m, s)
    else
        return string.format("%ds", totalSec)
    end
end

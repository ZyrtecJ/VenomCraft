-- Venomcraft: Core Tracking, Unlock Detection & Event Engine
local ADDON_NAME, VC = ...

local C = VC.Compat
local D = VC.Data

local function GetAddonVersion()
    local ver
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        ver = C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version")
    elseif GetAddOnMetadata then
        ver = GetAddOnMetadata(ADDON_NAME, "Version")
    end
    if not ver or ver == "" or ver:find("@project%-version@") then
        return "1.0.0-dev"
    end
    return ver
end

VC.VERSION = GetAddonVersion()
VC.isRogue = false
VC.listeners = {}

-- Default account-wide & per-character settings
local DEFAULT_DB = {
    hudLocked = false,
    hudVisible = true,
    hudScale = 1.0,
    hudPoint = { "CENTER", "UIParent", "CENTER", 0, -170 },
    alertVisible = true,
    alertPoint = { "TOP", "UIParent", "TOP", 0, -140 },
    alertSound = true,
    suppressInRested = false,
    onlyShowHudWhenMissing = false,
    autoUpgradeRank = true,
    lowTimeMinutes = 5,
    lowCharges = 15,
    minimapAngle = 215,
    minimapHidden = false,
}

local CHAR_SCHEMA_VERSION = 2

local DEFAULT_CHAR_DB = {
    schemaVersion = CHAR_SCHEMA_VERSION,
    selectedMH = nil, -- itemID
    selectedOH = nil, -- itemID
    learnedPoisons = {}, -- [itemID] = true
    discoveredUnlocks = false,
}

-- Runtime state snapshot
VC.state = {
    playerName = "",
    level = 1,
    faction = "Alliance",
    factionLocalized = "Alliance",
    raceFile = "Human",
    raceDisplay = "Human",
    raceInfo = nil,
    factionInfo = nil,
    poisonsUnlocked = false,
    poisonsSkill = 0,
    poisonsMaxSkill = 0,
    lockpickingUnlocked = false,
    lockpickingSkill = 0,
    lockpickingMaxSkill = 0,
    bagCounts = {},        -- [canonicalItemID] = count
    resolvedItemIDs = {},  -- [canonicalItemID] = actual bag itemID (handles custom Forever IDs)
    bestByFamily = {},     -- [familyKey] = rankEntry (highest rank currently in bags)
    totalPoisonsInBags = 0,
    weapons = {
        mh = { slot = 16, label = "Main Hand", short = "MH", equipped = false, status = "NO_WEAPON" },
        oh = { slot = 17, label = "Off Hand",  short = "OH", equipped = false, status = "NO_WEAPON" },
    },
    missingCount = 0,
    lowCount = 0,
    inCombat = false,
    testAlertUntil = 0,
}

-- Simple observer pattern so UI modules stay cleanly decoupled
function VC:RegisterCallback(event, fn)
    if not self.listeners[event] then
        self.listeners[event] = {}
    end
    table.insert(self.listeners[event], fn)
end

function VC:FireCallback(event, ...)
    local list = self.listeners[event]
    if not list then return end
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, ...)
        if not ok then
            DEFAULT_CHAT_FRAME:AddMessage("|cffed4545[Venomcraft Error]|r " .. tostring(err))
        end
    end
end

function VC:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff4ade80[Venomcraft]|r " .. tostring(msg))
end

local function CopyDefaults(target, defaults)
    if type(target) ~= "table" then target = {} end
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = {}
                for tk, tv in pairs(v) do
                    target[k][tk] = tv
                end
            end
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end

-- Update character race, faction, level, and profession/secondary skills
function VC:ScanPlayerProfile()
    local s = self.state
    s.playerName = UnitName("player") or "Rogue"
    s.level = UnitLevel("player") or 1

    local faction, factionLoc = UnitFactionGroup("player")
    s.faction = (faction == "Horde" or faction == "Alliance") and faction or "Alliance"
    s.factionLocalized = factionLoc or s.faction
    s.factionInfo = D.FACTIONS[s.faction] or D.FACTIONS.Alliance

    local raceDisplay, raceFile = UnitRace("player")
    s.raceDisplay = raceDisplay or "Rogue"
    s.raceFile = raceFile or "Human"
    s.raceInfo = D.GetRaceInfo(s.raceFile, s.raceDisplay, s.faction)

    -- Scan Classic/Forever skill lines for Poisons & Lockpicking
    local foundPoisonsSkill = false
    local foundLockpickingSkill = false

    if GetNumSkillLines and GetSkillLineInfo then
        local numSkills = GetNumSkillLines() or 0
        for i = 1, numSkills do
            local name, isHeader, _, rank, _, _, maxRank = GetSkillLineInfo(i)
            if name and not isHeader then
                local lower = name:lower()
                if lower == "poisons" then
                    s.poisonsSkill = rank or 0
                    s.poisonsMaxSkill = maxRank or 0
                    foundPoisonsSkill = true
                elseif lower == "lockpicking" then
                    s.lockpickingSkill = rank or 0
                    s.lockpickingMaxSkill = maxRank or 0
                    foundLockpickingSkill = true
                end
            end
        end
    end

    -- Secondary check via spellbook & quest completion flags
    local hasPoisonSpell = C.IsSpellKnown(D.POISONS_SKILL_SPELL_ID)
    local hasLockpickSpell = C.IsSpellKnown(D.LOCKPICKING_SKILL_SPELL_ID)

    local questDone = false
    if s.factionInfo and s.factionInfo.completionQuestIDs then
        for _, qid in ipairs(s.factionInfo.completionQuestIDs) do
            if C.IsQuestCompleted(qid) then
                questDone = true
                break
            end
        end
    end

    s.lockpickingUnlocked = foundLockpickingSkill or hasLockpickSpell
    s.poisonsUnlocked = foundPoisonsSkill or hasPoisonSpell or questDone or (VenomcraftCharDB and VenomcraftCharDB.discoveredUnlocks)

    if s.poisonsUnlocked and VenomcraftCharDB then
        VenomcraftCharDB.discoveredUnlocks = true
    end
end

-- Mark a specific poison rank as learned in per-character SavedVariables
function VC:MarkPoisonLearned(rankEntry)
    if not rankEntry or not VenomcraftCharDB then return end
    VenomcraftCharDB.learnedPoisons[rankEntry.itemID] = true
    VenomcraftCharDB.discoveredUnlocks = true
    self.state.poisonsUnlocked = true
end

-- Multi-layer scan to determine which poison ranks the player has unlocked
function VC:ScanUnlockedPoisons()
    if not VenomcraftCharDB then return end
    local learned = VenomcraftCharDB.learnedPoisons

    -- Layer 1: Spellbook checks for every poison craft/recipe spell ID
    for _, fam in ipairs(D.POISON_FAMILIES) do
        for _, r in ipairs(fam.ranks) do
            local known = false
            if r.spellIDs then
                for _, sid in ipairs(r.spellIDs) do
                    if C.IsSpellKnown(sid) then
                        known = true
                        break
                    end
                end
            elseif r.spellID and C.IsSpellKnown(r.spellID) then
                known = true
            end
            if known then
                learned[r.itemID] = true
                self.state.poisonsUnlocked = true
            end
        end
    end

    -- Layer 2: Modern C_TradeSkillUI recipe checks (if active / cached)
    if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetRecipeInfo then
        local ok, recipeIDs = pcall(C_TradeSkillUI.GetAllRecipeIDs)
        if ok and type(recipeIDs) == "table" then
            for _, recipeID in ipairs(recipeIDs) do
                local okInfo, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
                if okInfo and info and info.learned and info.name then
                    local entry = D.BY_SPELL_ID[recipeID] or D.BY_NAME[info.name:lower()]
                    if entry then
                        self:MarkPoisonLearned(entry)
                    end
                end
            end
        end
    end
end

-- Scan currently open Classic TradeSkill / Craft / Trainer windows for exact learned recipes
function VC:ScanTradeSkillWindow()
    if GetNumTradeSkills and GetTradeSkillInfo then
        local num = GetNumTradeSkills() or 0
        for i = 1, num do
            local name, skillType = GetTradeSkillInfo(i)
            if name and skillType ~= "header" then
                local entry = D.BY_NAME[name:lower()]
                if entry then
                    self:MarkPoisonLearned(entry)
                end
            end
        end
    end
    if GetNumCrafts and GetCraftInfo then
        local num = GetNumCrafts() or 0
        for i = 1, num do
            local name, _, craftType = GetCraftInfo(i)
            if name and craftType ~= "header" then
                local entry = D.BY_NAME[name:lower()]
                if entry then
                    self:MarkPoisonLearned(entry)
                end
            end
        end
    end
end

function VC:ScanTrainerWindow()
    if not (GetNumTrainerServices and GetTrainerServiceInfo) then return end
    local num = GetNumTrainerServices() or 0
    for i = 1, num do
        local name, rankText, category = GetTrainerServiceInfo(i)
        if name then
            local fullName = name
            if rankText and rankText ~= "" and not name:find(rankText, 1, true) then
                -- Trainers sometimes list "Instant Poison" + "Rank 2" vs "Instant Poison II"
                local entry = D.BY_NAME[name:lower()]
                if not entry then
                    local numRank = tonumber(rankText:match("(%d+)"))
                    if numRank then
                        for _, fam in ipairs(D.POISON_FAMILIES) do
                            if fam.name:lower() == name:lower() and fam.ranks[numRank] then
                                entry = fam.ranks[numRank]
                                break
                            end
                        end
                    end
                end
                if entry and category == "used" then
                    self:MarkPoisonLearned(entry)
                end
            else
                local entry = D.BY_NAME[fullName:lower()]
                if entry and category == "used" then
                    self:MarkPoisonLearned(entry)
                end
            end
        end
    end
end

-- Helper: Is a specific poison rank unlocked? Returns status: "UNLOCKED", "TRAINABLE", "QUEST", "LOCKED"
function VC:GetRankUnlockStatus(rankEntry)
    local s = self.state
    local learned = VenomcraftCharDB and VenomcraftCharDB.learnedPoisons or {}

    if learned[rankEntry.itemID] then
        return "UNLOCKED"
    end

    -- Also check if player has it in bags or applied on a weapon right now
    local inBags = (s.bagCounts[rankEntry.itemID] or 0) > 0
    if inBags and s.poisonsUnlocked and s.level >= rankEntry.reqLevel then
        return "UNLOCKED"
    end

    if not s.poisonsUnlocked then
        if s.level >= D.POISON_UNLOCK_LEVEL then
            return "QUEST"
        else
            return "LOCKED"
        end
    end

    -- Poisons skill IS unlocked — check if player meets level (and skill if known)
    if s.level >= rankEntry.reqLevel then
        if s.poisonsSkill > 0 and rankEntry.reqSkill > s.poisonsSkill then
            return "SKILL_LOW"
        end
        return "TRAINABLE"
    end

    return "LOCKED"
end

-- Count how many poison ranks are unlocked vs total
function VC:GetUnlockCounts()
    local unlocked, trainable, total = 0, 0, 0
    for _, fam in ipairs(D.POISON_FAMILIES) do
        for _, r in ipairs(fam.ranks) do
            total = total + 1
            local st = self:GetRankUnlockStatus(r)
            if st == "UNLOCKED" then
                unlocked = unlocked + 1
            elseif st == "TRAINABLE" then
                trainable = trainable + 1
            end
        end
    end
    return unlocked, trainable, total
end

-- Return the actual in-bag itemID to use in /use macros (supports custom Forever itemID variants)
function VC:GetUsableItemID(canonicalItemID)
    if not canonicalItemID then return nil end
    return (self.state.resolvedItemIDs and self.state.resolvedItemIDs[canonicalItemID]) or canonicalItemID
end

-- Scan player bags for all Rogue poisons (by exact itemID AND by item name fallback)
function VC:ScanBags()
    local s = self.state
    local counts = {}
    local resolved = {}
    local bestByFamily = {}
    local total = 0

    local maxBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
    for bag = 0, maxBag do
        local numSlots = C.GetContainerNumSlots(bag)
        for slot = 1, numSlots do
            local bagItemID = C.GetContainerItemID(bag, slot)
            if bagItemID then
                local entry = D.BY_ITEM_ID[bagItemID]
                if not entry then
                    local itemName = C.GetItemName(bagItemID)
                    if itemName then
                        entry = D.BY_NAME[itemName:lower()]
                    end
                end
                if entry then
                    local stack = C.GetContainerItemStackCount(bag, slot)
                    if stack <= 0 then stack = 1 end
                    counts[entry.itemID] = (counts[entry.itemID] or 0) + stack
                    resolved[entry.itemID] = bagItemID
                end
            end
        end
    end

    -- Fallback check via GetItemCount in case any canonical item was missed
    for _, fam in ipairs(D.POISON_FAMILIES) do
        for _, r in ipairs(fam.ranks) do
            if not counts[r.itemID] then
                local c = C.GetItemCount(r.itemID, false, false)
                if c > 0 then
                    counts[r.itemID] = c
                    resolved[r.itemID] = r.itemID
                end
            end
            local count = counts[r.itemID] or 0
            if count > 0 then
                total = total + count
                local currentBest = bestByFamily[fam.key]
                if not currentBest or r.rank > currentBest.rank then
                    bestByFamily[fam.key] = r
                end
                -- If player has unlocked Poisons and owns this poison at their level, mark it unlocked
                if s.poisonsUnlocked and s.level >= r.reqLevel then
                    self:MarkPoisonLearned(r)
                end
            end
        end
    end

    s.bagCounts = counts
    s.resolvedItemIDs = resolved
    s.bestByFamily = bestByFamily
    s.totalPoisonsInBags = total

    -- Auto-select / auto-upgrade preferred MH and OH poison selections if desired
    self:EnsureSelectedPoisons()
end

function VC:GetBestAvailablePoison(preferredFamilyKey)
    local best = self.state.bestByFamily
    if preferredFamilyKey and best[preferredFamilyKey] then
        return best[preferredFamilyKey]
    end
    -- Priority order: Instant -> Deadly -> Crippling -> Wound -> Mind-numbing
    local order = { "INSTANT", "DEADLY", "CRIPPLING", "WOUND", "MINDNUMBING" }
    for _, key in ipairs(order) do
        if best[key] then
            return best[key]
        end
    end
    return nil
end

function VC:EnsureSelectedPoisons()
    if not VenomcraftCharDB then return end
    local db = VenomcraftDB

    for _, field in ipairs({ "selectedMH", "selectedOH" }) do
        local currentID = VenomcraftCharDB[field]
        local currentEntry = currentID and D.BY_ITEM_ID[currentID]
        local currentCount = currentID and (self.state.bagCounts[currentID] or 0) or 0

        if not currentEntry then
            local pick = self:GetBestAvailablePoison(field == "selectedMH" and "INSTANT" or "DEADLY")
                or self:GetBestAvailablePoison()
            if pick then
                VenomcraftCharDB[field] = pick.itemID
            end
        elseif db.autoUpgradeRank then
            local famBest = self.state.bestByFamily[currentEntry.familyKey]
            if famBest and (famBest.rank > currentEntry.rank or (currentCount == 0 and famBest.itemID ~= currentEntry.itemID)) then
                VenomcraftCharDB[field] = famBest.itemID
            end
        end
    end
end

function VC:SetSelectedPoison(hand, itemID)
    if not VenomcraftCharDB then return end
    if hand == "mh" then
        VenomcraftCharDB.selectedMH = itemID
    elseif hand == "oh" then
        VenomcraftCharDB.selectedOH = itemID
    end
    self:FireCallback("SELECTION_CHANGED", hand, itemID)
    self:FireCallback("STATE_UPDATED")
end

-- Identify which poison is on a weapon using enchantID first, then tooltip text fallback
local function IdentifyPoisonOnSlot(slotID, enchantInfo)
    if enchantInfo.enchantID and D.BY_ENCHANT_ID[enchantInfo.enchantID] then
        return D.BY_ENCHANT_ID[enchantInfo.enchantID], nil
    end

    -- Tooltip scan fallback (critical for WoW Forever where stones & poisons coexist,
    -- or if an enchantID differs from standard Classic)
    local line = C.ScanWeaponTooltipForPoison(slotID)
    if line then
        local lower = line:lower()
        -- Match highest-rank names first so "Instant Poison VI" matches before "Instant Poison"
        for _, fam in ipairs(D.POISON_FAMILIES) do
            for idx = #fam.ranks, 1, -1 do
                local r = fam.ranks[idx]
                if lower:find(r.name:lower(), 1, true) then
                    return r, line
                end
            end
        end
        return nil, line
    end

    return nil, nil
end

local lastAlertMissingCount = 0

-- Inspect MH (16) and OH (17) weapon enchant status
function VC:ScanWeapons()
    local s = self.state
    local db = VenomcraftDB or DEFAULT_DB
    local enc = C.GetWeaponEnchantState()

    local slots = {
        { key = "mh", slot = 16, label = "Main Hand", short = "MH", enc = enc.mh },
        { key = "oh", slot = 17, label = "Off Hand",  short = "OH", enc = enc.oh },
    }

    local missingCount = 0
    local lowCount = 0
    local canUsePoisons = s.poisonsUnlocked or s.totalPoisonsInBags > 0

    for _, def in ipairs(slots) do
        local isPoisonable, hasItem, weaponItemID, weaponIcon, itemSubType = C.IsWeaponEquipped(def.slot)
        local w = s.weapons[def.key]
        w.slot = def.slot
        w.label = def.label
        w.short = def.short
        w.equipped = isPoisonable
        w.hasItem = hasItem
        w.weaponItemID = weaponItemID
        w.weaponIcon = weaponIcon
        w.subType = itemSubType
        w.poison = nil
        w.rawPoisonText = nil
        w.expirationMs = 0
        w.charges = 0
        w.isOtherEnchant = false

        if not hasItem then
            w.status = "NO_WEAPON"
        elseif not isPoisonable then
            w.status = "NON_POISONABLE"
        elseif not canUsePoisons then
            w.status = "LOCKED"
        else
            local identifiedPoison, rawLine = IdentifyPoisonOnSlot(def.slot, def.enc)
            if identifiedPoison or rawLine then
                w.poison = identifiedPoison
                w.rawPoisonText = rawLine
                w.expirationMs = def.enc.expirationMs or 0
                w.charges = def.enc.charges or 0

                -- If we see a poison active, we definitely have poisons unlocked
                if identifiedPoison and VenomcraftCharDB then
                    if s.poisonsUnlocked then
                        VenomcraftCharDB.discoveredUnlocks = true
                    end
                end

                local lowMs = (db.lowTimeMinutes or 5) * 60 * 1000
                local isLowTime = (w.expirationMs > 0 and w.expirationMs <= lowMs)
                local isLowCharges = (w.charges > 0 and w.charges <= (db.lowCharges or 15))
                if isLowTime or isLowCharges then
                    w.status = "LOW"
                    lowCount = lowCount + 1
                else
                    w.status = "OK"
                end
            elseif def.enc.has then
                -- Has a temporary enchant (e.g., Sharpening Stone / Weightstone / Windfury)
                -- Wait: If tooltip scan didn't find "Poison", check if it's a non-poison enchant
                -- In WoW Forever, sharpening stones can coexist with poisons, so missing a poison still matters!
                w.isOtherEnchant = true
                w.status = "MISSING"
                missingCount = missingCount + 1
            else
                w.status = "MISSING"
                missingCount = missingCount + 1
            end
        end
    end

    s.missingCount = missingCount
    s.lowCount = lowCount

    -- Play a single non-spammy audio cue when a poison transitions from present -> missing
    if missingCount > lastAlertMissingCount and db.alertSound and db.alertVisible then
        local suppressed = (db.suppressInRested and IsResting and IsResting()) or C.IsOnFlightPath()
        if not suppressed and not UnitIsDeadOrGhost("player") then
            C.PlayAlertSound()
        end
    end
    lastAlertMissingCount = missingCount
end

-- Evaluate live Faction-Specific Poison Unlock Quest Chain progress
function VC:GetQuestChainProgress()
    local s = self.state
    local chain = D.QUEST_CHAINS[s.faction] or D.QUEST_CHAINS.Alliance
    local results = {}
    local foundNext = false

    for _, step in ipairs(chain) do
        local isDone = false
        local isActive = false

        if step.isLockpickingStep then
            -- Complete if Lockpicking >= 70 OR Poisons already unlocked OR quest done with sufficient skill
            if s.poisonsUnlocked or (s.lockpickingUnlocked and s.lockpickingSkill >= D.LOCKPICKING_RECOMMENDED_SKILL) then
                isDone = true
            else
                for _, qid in ipairs(step.questIDs) do
                    if C.IsOnQuest(qid) then
                        isActive = true
                    end
                end
                if s.lockpickingUnlocked and s.lockpickingSkill < D.LOCKPICKING_RECOMMENDED_SKILL then
                    isActive = true
                end
            end
        else
            for _, qid in ipairs(step.questIDs) do
                if C.IsQuestCompleted(qid) then
                    isDone = true
                    break
                end
                if C.IsOnQuest(qid) then
                    isActive = true
                end
            end
            if s.poisonsUnlocked then
                isDone = true
            end
        end

        local status
        if isDone then
            status = "DONE"
        elseif isActive then
            status = "ACTIVE"
            foundNext = true
        elseif not foundNext then
            status = "NEXT"
            foundNext = true
        else
            status = "UPCOMING"
        end

        table.insert(results, {
            data = step,
            status = status,
        })
    end

    return results
end

-- Full refresh helper
function VC:FullRefresh()
    if not self.isRogue then return end
    self:ScanPlayerProfile()
    self:ScanUnlockedPoisons()
    self:ScanBags()
    self:ScanWeapons()
    self:FireCallback("STATE_UPDATED")
end

-- Slash command handler
function VC:HandleSlashCommand(msg)
    local cmd = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")

    if not self.isRogue then
        self:Print("Venomcraft is designed exclusively for the |cfffff569Rogue|r class and stays dormant on other classes.")
        return
    end

    if cmd == "" or cmd == "show" or cmd == "codex" then
        self:FireCallback("TOGGLE_CODEX")
    elseif cmd == "arsenal" then
        self:FireCallback("OPEN_CODEX_TAB", 1)
    elseif cmd == "guide" or cmd == "unlock" then
        self:FireCallback("OPEN_CODEX_TAB", 2)
    elseif cmd == "config" or cmd == "settings" or cmd == "options" then
        self:FireCallback("OPEN_CODEX_TAB", 3)
    elseif cmd == "hud" then
        VenomcraftDB.hudVisible = not VenomcraftDB.hudVisible
        self:Print("Quick-HUD " .. (VenomcraftDB.hudVisible and "|cff4ade80shown|r." or "|cffed4545hidden|r."))
        self:FireCallback("SETTINGS_CHANGED")
    elseif cmd == "lock" then
        VenomcraftDB.hudLocked = not VenomcraftDB.hudLocked
        self:Print("Quick-HUD position " .. (VenomcraftDB.hudLocked and "|cfffff569locked|r." or "|cff4ade80unlocked|r (drag to move)."))
        self:FireCallback("SETTINGS_CHANGED")
    elseif cmd == "reset" then
        VenomcraftDB.hudPoint = { "CENTER", "UIParent", "CENTER", 0, -170 }
        VenomcraftDB.alertPoint = { "TOP", "UIParent", "TOP", 0, -140 }
        VenomcraftDB.hudScale = 1.0
        VenomcraftDB.hudVisible = true
        self:Print("HUD and Alert positions reset to default.")
        self:FireCallback("RESET_POSITIONS")
        self:FireCallback("SETTINGS_CHANGED")
    elseif cmd == "test" then
        self.state.testAlertUntil = GetTime() + 6
        self:Print("Previewing Dry Blade alert banner for 6 seconds...")
        self:FireCallback("STATE_UPDATED")
    elseif cmd == "debug" then
        local enc = C.GetWeaponEnchantState()
        self:Print("Weapon Debug:")
        for _, info in ipairs({ { key = "mh", slot = 16, e = enc.mh }, { key = "oh", slot = 17, e = enc.oh } }) do
            local isP, hasI, itemID, _, subType = C.IsWeaponEquipped(info.slot)
            local classID, subClassID
            if itemID then
                local _, _, _, _, _, cID, scID = C.GetItemInfoInstant(itemID)
                classID, subClassID = cID, scID
            end
            local tipLine = C.ScanWeaponTooltipForPoison(info.slot)
            local w = self.state.weapons[info.key]
            self:Print(string.format("  %s: item=%s class=%s/%s (%s) poisonable=%s | encHas=%s encID=%s exp=%d | tip=%s | status=%s",
                info.key:upper(), tostring(itemID), tostring(classID), tostring(subClassID), tostring(subType),
                tostring(isP), tostring(info.e.has), tostring(info.e.enchantID), info.e.expirationMs or 0,
                tostring(tipLine), tostring(w.status)))
        end
    elseif cmd == "status" then
        local s = self.state
        local unlocked, trainable, total = self:GetUnlockCounts()
        self:Print(string.format("%s%s|r %s Rogue (Lv %d) | Poisons: %s (%d/%d) | Unlocked Ranks: %d/%d (%d trainable)",
            s.factionInfo.hex, s.faction, s.raceDisplay, s.level,
            s.poisonsUnlocked and "|cff4ade80Unlocked|r" or "|cffed4545Locked|r",
            s.poisonsSkill, s.poisonsMaxSkill, unlocked, total, trainable))
        for _, key in ipairs({ "mh", "oh" }) do
            local w = s.weapons[key]
            local desc = w.status
            if w.poison then
                desc = string.format("%s%s|r (%s, %d charges)", w.poison.hex, w.poison.name, C.FormatTimeMs(w.expirationMs), w.charges)
            elseif w.status == "MISSING" then
                desc = "|cffed4545MISSING POISON|r"
            elseif w.status == "NO_WEAPON" then
                desc = "|cff888888No weapon equipped|r"
            elseif w.status == "NON_POISONABLE" then
                desc = "|cff888888Non-poisonable (" .. (w.subType or "Item") .. ")|r"
            end
            self:Print("  " .. w.label .. ": " .. desc)
        end
    else
        self:Print("Commands:")
        self:Print("  |cfffff569/vc|r - Open Venomcraft Codex")
        self:Print("  |cfffff569/vc guide|r - Open Faction/Race Poison Unlock Guide")
        self:Print("  |cfffff569/vc hud|r - Toggle Quick-HUD bar")
        self:Print("  |cfffff569/vc lock|r - Lock/Unlock HUD dragging")
        self:Print("  |cfffff569/vc test|r - Preview Missing Poison alert")
        self:Print("  |cfffff569/vc status|r - Print character & weapon poison report")
        self:Print("  |cfffff569/vc reset|r - Reset HUD & Alert positions")
    end
end

-- Master event frame
local eventFrame = CreateFrame("Frame", "VenomcraftEventFrame", UIParent)
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")

local tickAccum = 0
local function OnUpdateTick(_, elapsed)
    tickAccum = tickAccum + elapsed
    if tickAccum < 0.5 then return end
    tickAccum = 0

    if not VC.isRogue then return end
    VC:ScanWeapons()
    VC:FireCallback("TICK_UPDATED")
end

eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        VenomcraftDB = CopyDefaults(VenomcraftDB, DEFAULT_DB)
        local prevSchema = type(VenomcraftCharDB) == "table" and (VenomcraftCharDB.schemaVersion or 1) or CHAR_SCHEMA_VERSION
        VenomcraftCharDB = CopyDefaults(VenomcraftCharDB, DEFAULT_CHAR_DB)

        -- Migrate pre-v1.0.1 character data after fixing shifted Instant/Deadly/Mind-numbing item IDs
        if prevSchema < CHAR_SCHEMA_VERSION then
            VenomcraftCharDB.learnedPoisons = {}
            VenomcraftCharDB.selectedMH = nil
            VenomcraftCharDB.selectedOH = nil
            VenomcraftCharDB.schemaVersion = CHAR_SCHEMA_VERSION
        end

        SLASH_VENOMCRAFT1 = "/vc"
        SLASH_VENOMCRAFT2 = "/venomcraft"
        SlashCmdList["VENOMCRAFT"] = function(msg)
            VC:HandleSlashCommand(msg)
        end

    elseif event == "PLAYER_LOGIN" then
        local _, classFile = UnitClass("player")
        VC.isRogue = (classFile == "ROGUE")

        if not VC.isRogue then
            return
        end

        -- Register live Rogue tracking events
        local events = {
            "PLAYER_ENTERING_WORLD",
            "BAG_UPDATE_DELAYED",
            "UNIT_INVENTORY_CHANGED",
            "PLAYER_EQUIPMENT_CHANGED",
            "PLAYER_LEVEL_UP",
            "SKILL_LINES_CHANGED",
            "SPELLS_CHANGED",
            "QUEST_LOG_UPDATE",
            "QUEST_TURNED_IN",
            "PLAYER_REGEN_DISABLED",
            "PLAYER_REGEN_ENABLED",
            "PLAYER_UPDATE_RESTING",
            "PLAYER_CONTROL_LOST",
            "PLAYER_CONTROL_GAINED",
            "TRADE_SKILL_SHOW",
            "TRADE_SKILL_UPDATE",
            "TRADE_SKILL_LIST_UPDATE",
            "NEW_RECIPE_LEARNED",
            "CRAFT_SHOW",
            "CRAFT_UPDATE",
            "TRAINER_SHOW",
            "TRAINER_UPDATE",
        }
        for _, ev in ipairs(events) do
            pcall(self.RegisterEvent, self, ev)
        end

        VC:FullRefresh()
        VC:FireCallback("INITIALIZE_UI")
        self:SetScript("OnUpdate", OnUpdateTick)

        local s = VC.state
        VC:Print(string.format("Loaded v%s for %s%s|r %s Rogue. Type |cfffff569/vc|r to open the Codex.",
            VC.VERSION, s.factionInfo.hex, s.faction, s.raceDisplay))

    elseif not VC.isRogue then
        return

    elseif event == "PLAYER_REGEN_DISABLED" then
        VC.state.inCombat = true
        VC:FireCallback("COMBAT_CHANGED", true)

    elseif event == "PLAYER_REGEN_ENABLED" then
        VC.state.inCombat = false
        VC:FireCallback("COMBAT_CHANGED", false)
        VC:ScanWeapons()
        VC:FireCallback("STATE_UPDATED")

    elseif event == "BAG_UPDATE_DELAYED" then
        VC:ScanBags()
        VC:ScanWeapons()
        VC:FireCallback("STATE_UPDATED")

    elseif event == "UNIT_INVENTORY_CHANGED" then
        if arg1 == "player" then
            VC:ScanWeapons()
            VC:FireCallback("STATE_UPDATED")
        end

    elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_UPDATE_RESTING"
        or event == "PLAYER_CONTROL_LOST" or event == "PLAYER_CONTROL_GAINED" then
        VC:ScanWeapons()
        VC:FireCallback("STATE_UPDATED")

    elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_UPDATE"
        or event == "TRADE_SKILL_LIST_UPDATE" or event == "NEW_RECIPE_LEARNED"
        or event == "CRAFT_SHOW" or event == "CRAFT_UPDATE" then
        VC:ScanTradeSkillWindow()
        VC:ScanUnlockedPoisons()
        VC:FireCallback("STATE_UPDATED")

    elseif event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
        VC:ScanTrainerWindow()
        VC:ScanUnlockedPoisons()
        VC:FireCallback("STATE_UPDATED")

    else
        -- Level up, skills, spells, quests, entering world
        VC:FullRefresh()
    end
end)

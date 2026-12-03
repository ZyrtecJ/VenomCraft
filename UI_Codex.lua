-- Venomcraft: Standard Blizzard-Styled Codex Window (Arsenal, Unlock Guide & Settings)
local ADDON_NAME, VC = ...

local C = VC.Compat
local D = VC.Data
local T = D.THEME

VC.Codex = {}
local X = VC.Codex

local codexFrame
local activeTab = 1
local tabButtons = {}
local tabPanels = {}
local usePanelTabs = false

local function TemplateExists(name)
    if C_XMLUtil and C_XMLUtil.GetTemplateInfo then
        local ok, info = pcall(C_XMLUtil.GetTemplateInfo, name)
        return ok and info ~= nil
    end
    if DoesTemplateExist then
        local ok, exists = pcall(DoesTemplateExist, name)
        return ok and exists
    end
    return false
end

-- Helper: standard Blizzard crimson-gold button
local function CreateBlizzButton(parent, width, height, text)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, height)
    btn:SetText(text or "")
    return btn
end

-- Helper: subtle recessed Blizzard card inside the Inset frame
local function CreateInsetCard(parent, width, height, borderColor)
    local card = CreateFrame("Frame", nil, parent, C.BACKDROP_TEMPLATE)
    card:SetSize(width, height)
    VC.ApplyBlizzardBackdrop(card, 0.55, borderColor or { 0.45, 0.43, 0.40, 0.85 }, false)
    return card
end

-- Helper: standard Blizzard scroll area (UIPanelScrollFrameTemplate with mousewheel)
local function CreateScrollArea(parent, name, topOffset, bottomOffset)
    local scrollFrame = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 6, topOffset or -6)
    scrollFrame:SetPoint("BOTTOMRIGHT", -28, bottomOffset or 6)

    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(564, 10)
    scrollFrame:SetScrollChild(content)

    return scrollFrame, content
end

-- Helper: safely clear dynamic widgets (Frames and FontStrings)
local function ClearDynamicFrames(pool)
    for i = #pool, 1, -1 do
        local obj = pool[i]
        obj:Hide()
        obj:ClearAllPoints()
        pool[i] = nil
    end
end

-- ============================================================================
-- TAB 1: POISON ARSENAL (Unlocked, Trainable, Quest-Gated & Locked Poisons)
-- ============================================================================
local arsenalPool = {}

local function PopulateArsenalTab()
    local panel = tabPanels[1]
    if not panel or not panel.content then return end
    ClearDynamicFrames(arsenalPool)

    local content = panel.content
    local s = VC.state
    local y = -4
    local cardWidth = 562

    -- Live Weapon Summary box
    local summary = CreateInsetCard(content, cardWidth, 48, s.missingCount > 0 and { 0.72, 0.28, 0.25, 0.9 } or { 0.55, 0.50, 0.42, 0.85 })
    summary:SetPoint("TOPLEFT", 0, y)
    table.insert(arsenalPool, summary)

    local mh = s.weapons.mh
    local oh = s.weapons.oh
    local function DescribeHand(w)
        if w.status == "NO_WEAPON" then return "|cff888888None Equipped|r" end
        if w.status == "NON_POISONABLE" then return "|cff888888Non-Poisonable (" .. (w.subType or "Item") .. ")|r" end
        if w.status == "LOCKED" then return "|cffffd100Poisons Locked|r" end
        if w.status == "MISSING" then return "|cffff4040Missing Poison|r" end
        if w.poison then
            return string.format("|cff40bf40%s|r |cffcccccc(%s, x%d)|r", w.poison.name, C.FormatTimeMs(w.expirationMs), w.charges or 0)
        end
        return "|cff40bf40Active|r"
    end

    local mhLine = summary:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mhLine:SetPoint("TOPLEFT", 12, -9)
    mhLine:SetText("|cffffd100Main Hand:|r " .. DescribeHand(mh))

    local ohLine = summary:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ohLine:SetPoint("TOPLEFT", 12, -26)
    ohLine:SetText("|cffffd100Off Hand:|r " .. DescribeHand(oh))

    local tipNote = summary:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tipNote:SetPoint("RIGHT", -12, 0)
    tipNote:SetWidth(205)
    tipNote:SetJustifyH("RIGHT")
    tipNote:SetText("Open your Poisons window (P) anytime to sync learned recipes.")

    y = y - 56

    -- Render each of the 5 Rogue Poison Families
    for _, fam in ipairs(D.POISON_FAMILIES) do
        local rowCount = #fam.ranks

        local card = CreateInsetCard(content, cardWidth, 120)
        card:SetPoint("TOPLEFT", 0, y)
        table.insert(arsenalPool, card)

        -- Family icon
        local icon = card:CreateTexture(nil, "ARTWORK")
        icon:SetSize(30, 30)
        icon:SetPoint("TOPLEFT", 12, -11)
        icon:SetTexture(fam.icon)
        icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

        local iconRing = card:CreateTexture(nil, "OVERLAY")
        iconRing:SetTexture("Interface\\Buttons\\UI-Quickslot2")
        iconRing:SetPoint("CENTER", icon, "CENTER", 0, -1)
        iconRing:SetSize(50, 50)

        -- Family name & role
        local title = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, 1)
        title:SetText(fam.name)

        local role = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        role:SetPoint("LEFT", title, "RIGHT", 8, 0)
        role:SetText("— " .. fam.role)

        local desc = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
        desc:SetWidth(cardWidth - 66)
        desc:SetJustifyH("LEFT")
        desc:SetWordWrap(true)
        desc:SetTextColor(0.82, 0.82, 0.80)
        desc:SetText(fam.description)

        local headerH = math.max(50, 10 + (title:GetStringHeight() or 14) + 3 + (desc:GetStringHeight() or 24) + 8)

        -- Subtle divider beneath header
        local div = card:CreateTexture(nil, "ARTWORK")
        div:SetPoint("TOPLEFT", 10, -headerH)
        div:SetPoint("TOPRIGHT", -10, -headerH)
        div:SetHeight(1)
        div:SetColorTexture(0.45, 0.42, 0.35, 0.35)

        -- Rank rows inside family card
        local ry = -(headerH + 5)
        local cardHeight = headerH + 5 + (rowCount * 24) + 8
        card:SetHeight(cardHeight)
        for idx, r in ipairs(fam.ranks) do
            local status = VC:GetRankUnlockStatus(r)
            local bagCount = s.bagCounts[r.itemID] or 0
            local isMH = (VenomcraftCharDB.selectedMH == r.itemID)
            local isOH = (VenomcraftCharDB.selectedOH == r.itemID)

            local row = CreateFrame("Frame", nil, card)
            row:SetPoint("TOPLEFT", 10, ry)
            row:SetSize(cardWidth - 20, 22)

            local rowBg = row:CreateTexture(nil, "BACKGROUND")
            rowBg:SetAllPoints()
            if idx % 2 == 0 then
                rowBg:SetColorTexture(1, 1, 1, 0.03)
            else
                rowBg:SetColorTexture(0, 0, 0, 0.14)
            end

            local rankName = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rankName:SetPoint("LEFT", 6, 0)
            rankName:SetWidth(142)
            rankName:SetJustifyH("LEFT")
            if status == "UNLOCKED" then
                rankName:SetText("|cffffffff" .. r.name .. "|r")
            else
                rankName:SetText("|cff9a9a9a" .. r.name .. "|r")
            end

            local reqText = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            reqText:SetPoint("LEFT", rankName, "RIGHT", 4, 0)
            reqText:SetWidth(94)
            reqText:SetJustifyH("LEFT")
            reqText:SetText(string.format("Lv %d  |  Skill %d", r.reqLevel, r.reqSkill))

            local badge = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            badge:SetPoint("LEFT", reqText, "RIGHT", 4, 0)
            badge:SetWidth(104)
            badge:SetJustifyH("LEFT")
            if status == "UNLOCKED" then
                badge:SetText("|cff40bf40Unlocked|r")
            elseif status == "TRAINABLE" then
                badge:SetText("|cffffd100Trainable Now|r")
            elseif status == "QUEST" then
                badge:SetText("|cffffae19Unlock Quest|r")
            elseif status == "SKILL_LOW" then
                badge:SetText("|cffffae19Need Skill " .. r.reqSkill .. "|r")
            else
                badge:SetText("|cff888888Locked (Lv " .. r.reqLevel .. ")|r")
            end

            local stockText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            stockText:SetPoint("LEFT", badge, "RIGHT", 4, 0)
            stockText:SetWidth(56)
            stockText:SetJustifyH("LEFT")
            if bagCount > 0 then
                stockText:SetText(string.format("|cffffffffBags: %d|r", bagCount))
            else
                stockText:SetText("|cff777777Bags: 0|r")
            end

            if bagCount > 0 or status == "UNLOCKED" then
                local ohBtn = CreateBlizzButton(row, 48, 19, isOH and "OH *" or "Set OH")
                ohBtn:SetPoint("RIGHT", -2, 0)
                ohBtn:SetNormalFontObject("GameFontNormalSmall")
                ohBtn:SetScript("OnClick", function()
                    VC:SetSelectedPoison("oh", r.itemID)
                    VC:Print("Off Hand quick-apply set to " .. r.name .. ".")
                end)

                local mhBtn = CreateBlizzButton(row, 48, 19, isMH and "MH *" or "Set MH")
                mhBtn:SetPoint("RIGHT", ohBtn, "LEFT", -4, 0)
                mhBtn:SetNormalFontObject("GameFontNormalSmall")
                mhBtn:SetScript("OnClick", function()
                    VC:SetSelectedPoison("mh", r.itemID)
                    VC:Print("Main Hand quick-apply set to " .. r.name .. ".")
                end)
            elseif status == "QUEST" or status == "TRAINABLE" then
                local guideBtn = CreateBlizzButton(row, 96, 19, status == "QUEST" and "Unlock Guide" or "Pin Trainer")
                guideBtn:SetPoint("RIGHT", -2, 0)
                guideBtn:SetNormalFontObject("GameFontNormalSmall")
                guideBtn:SetScript("OnClick", function()
                    if status == "QUEST" then
                        X:SelectTab(2)
                    else
                        local tr = s.raceInfo and s.raceInfo.trainer
                        if tr then
                            C.SetMapPin(tr.mapID, tr.x, tr.y, tr.name .. " (" .. tr.zone .. ")")
                        end
                    end
                end)
            end

            row:EnableMouse(true)
            row:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(r.name, 1, 0.82, 0)
                GameTooltip:AddDoubleLine("Required Level:", tostring(r.reqLevel), 0.75, 0.75, 0.75, 1, 1, 1)
                GameTooltip:AddDoubleLine("Poisons Skill:", tostring(r.reqSkill), 0.75, 0.75, 0.75, 1, 1, 1)
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Crafting Reagents:", 1, 0.82, 0)
                GameTooltip:AddLine(r.reagents, 1, 1, 1, true)
                if status == "TRAINABLE" and s.raceInfo and s.raceInfo.trainer then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("Visit " .. s.raceInfo.trainer.name .. " in " .. s.raceInfo.trainer.zone .. " to train.", 0.25, 0.90, 0.35, true)
                end
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave", function() GameTooltip:Hide() end)

            ry = ry - 24
        end

        y = y - cardHeight - 8
    end

    content:SetHeight(math.max(360, math.abs(y) + 12))
end

-- ============================================================================
-- TAB 2: FACTION & RACE-AWARE UNLOCK GUIDE
-- ============================================================================
local guidePool = {}

local function PopulateGuideTab()
    local panel = tabPanels[2]
    if not panel or not panel.content then return end
    ClearDynamicFrames(guidePool)

    local content = panel.content
    local s = VC.state
    local faction = s.factionInfo
    local race = s.raceInfo
    local y = -4
    local cardWidth = 562

    -- 1. Race & Faction Logistics Card
    local profileCard = CreateInsetCard(content, cardWidth, 122, { 0.65, 0.58, 0.42, 0.90 })
    profileCard:SetPoint("TOPLEFT", 0, y)
    table.insert(guidePool, profileCard)

    local crest = profileCard:CreateTexture(nil, "ARTWORK")
    crest:SetSize(44, 44)
    crest:SetPoint("TOPLEFT", 12, -12)
    crest:SetTexture(faction.crest)

    local headerText = profileCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    headerText:SetPoint("TOPLEFT", crest, "TOPRIGHT", 10, -2)
    headerText:SetText(string.format("%s  •  %s Rogue  (%s)", faction.name, race.displayName, race.homeCity))

    local trainerLine = profileCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    trainerLine:SetPoint("TOPLEFT", headerText, "BOTTOMLEFT", 0, -6)
    trainerLine:SetText(string.format("|cffffd100Home Trainer:|r %s — %s (%.1f, %.1f)", race.trainer.name, race.trainer.zone, race.trainer.x, race.trainer.y))

    local vendorLine = profileCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    vendorLine:SetPoint("TOPLEFT", trainerLine, "BOTTOMLEFT", 0, -4)
    vendorLine:SetText(string.format("|cffffd100Poison Supplies:|r %s — %s (%.1f, %.1f)", race.vendor.name, race.vendor.zone, race.vendor.x, race.vendor.y))

    local pinTrainerBtn = CreateBlizzButton(profileCard, 86, 20, "Pin Trainer")
    pinTrainerBtn:SetPoint("TOPRIGHT", -12, -12)
    pinTrainerBtn:SetNormalFontObject("GameFontNormalSmall")
    pinTrainerBtn:SetScript("OnClick", function()
        C.SetMapPin(race.trainer.mapID, race.trainer.x, race.trainer.y, race.trainer.name .. " (" .. race.trainer.zone .. ")")
    end)

    local pinVendorBtn = CreateBlizzButton(profileCard, 86, 20, "Pin Vendor")
    pinVendorBtn:SetPoint("TOP", pinTrainerBtn, "BOTTOM", 0, -4)
    pinVendorBtn:SetNormalFontObject("GameFontNormalSmall")
    pinVendorBtn:SetScript("OnClick", function()
        C.SetMapPin(race.vendor.mapID, race.vendor.x, race.vendor.y, race.vendor.name .. " (" .. race.vendor.zone .. ")")
    end)

    local racialTip = profileCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    racialTip:SetPoint("TOPLEFT", 14, -68)
    racialTip:SetWidth(cardWidth - 28)
    racialTip:SetJustifyH("LEFT")
    racialTip:SetWordWrap(true)
    racialTip:SetTextColor(0.85, 0.85, 0.82)
    racialTip:SetText("|cffffd100" .. race.displayName .. " Tip:|r " .. race.tip)

    local profileH = math.max(106, 68 + (racialTip:GetStringHeight() or 28) + 14)
    profileCard:SetHeight(profileH)
    y = y - profileH - 10

    -- 2. Section Header: Faction Poison Unlock Quest Chain
    local chainHeader = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    chainHeader:SetPoint("TOPLEFT", 4, y)
    if s.poisonsUnlocked then
        chainHeader:SetText("|cff40bf40Poisons Skill Unlocked|r  — " .. faction.name .. " Class Quest Chain")
    else
        chainHeader:SetText(faction.name .. " Poison Unlock Quest Chain  (Level 20 & Lockpicking 70+)")
    end
    table.insert(guidePool, chainHeader)
    y = y - 20

    local progress = VC:GetQuestChainProgress()
    for _, item in ipairs(progress) do
        local st = item.data
        local state = item.status

        local borderCol = (state == "DONE") and { 0.35, 0.58, 0.38, 0.85 }
            or (state == "ACTIVE" or state == "NEXT") and { 0.82, 0.70, 0.36, 0.95 }
            or { 0.42, 0.42, 0.42, 0.80 }

        local stepCard = CreateInsetCard(content, cardWidth, 100, borderCol)
        stepCard:SetPoint("TOPLEFT", 0, y)
        table.insert(guidePool, stepCard)

        local pinBtn = CreateBlizzButton(stepCard, 86, 22, "Set Map Pin")
        pinBtn:SetPoint("TOPRIGHT", -10, -10)
        pinBtn:SetNormalFontObject("GameFontNormalSmall")
        pinBtn:SetScript("OnClick", function()
            C.SetMapPin(st.mapID, st.x, st.y, st.title .. " — " .. st.npc)
        end)

        local badgeText = (state == "DONE") and "|cff40bf40[Done]|r"
            or (state == "ACTIVE") and "|cff66ccff[Active]|r"
            or (state == "NEXT") and "|cffffd100[Next Step]|r"
            or "|cff888888[Upcoming]|r"

        local title = stepCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", 12, -10)
        title:SetWidth(cardWidth - 118)
        title:SetJustifyH("LEFT")
        title:SetText(string.format("Step %d: %s  %s", st.step, st.title, badgeText))

        local meta = stepCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        meta:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
        meta:SetWidth(cardWidth - 118)
        meta:SetJustifyH("LEFT")
        local extraLock = ""
        if st.isLockpickingStep then
            extraLock = string.format("  |  Lockpicking: |cffffffff%d / %d|r", s.lockpickingSkill, D.LOCKPICKING_RECOMMENDED_SKILL)
        end
        meta:SetText(string.format("Lv %d+  •  %s  •  %s%s", st.minLevel, st.npc, st.zone, extraLock))

        local sum = stepCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        sum:SetPoint("TOPLEFT", meta, "BOTTOMLEFT", 0, -6)
        sum:SetWidth(cardWidth - 24)
        sum:SetJustifyH("LEFT")
        sum:SetWordWrap(true)
        sum:SetTextColor(0.90, 0.90, 0.88)
        sum:SetText(st.summary)

        local tip = stepCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        tip:SetPoint("TOPLEFT", sum, "BOTTOMLEFT", 0, -5)
        tip:SetWidth(cardWidth - 24)
        tip:SetJustifyH("LEFT")
        tip:SetWordWrap(true)
        tip:SetText("Tip: " .. st.tip)

        local stepH = 10
            + (title:GetStringHeight() or 14) + 3
            + (meta:GetStringHeight() or 12) + 6
            + (sum:GetStringHeight() or 28) + 5
            + (tip:GetStringHeight() or 22) + 12
        stepCard:SetHeight(stepH)

        y = y - stepH - 8
    end

    -- 3. Upcoming & Trainable Poison Ranks Roadmap
    y = y - 6
    local roadHeader = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    roadHeader:SetPoint("TOPLEFT", 4, y)
    roadHeader:SetText("Next Poisons to Unlock  (Trainer: " .. race.trainer.name .. ", " .. race.trainer.zone .. ")")
    table.insert(guidePool, roadHeader)
    y = y - 20

    local upcoming = {}
    for _, fam in ipairs(D.POISON_FAMILIES) do
        for _, r in ipairs(fam.ranks) do
            local st = VC:GetRankUnlockStatus(r)
            if st ~= "UNLOCKED" then
                table.insert(upcoming, { rank = r, status = st })
            end
        end
    end
    table.sort(upcoming, function(a, b)
        if a.status == "TRAINABLE" and b.status ~= "TRAINABLE" then return true end
        if b.status == "TRAINABLE" and a.status ~= "TRAINABLE" then return false end
        if a.rank.reqLevel ~= b.rank.reqLevel then
            return a.rank.reqLevel < b.rank.reqLevel
        end
        return a.rank.reqSkill < b.rank.reqSkill
    end)

    if #upcoming == 0 then
        local allDone = CreateInsetCard(content, cardWidth, 34, { 0.35, 0.60, 0.38, 0.85 })
        allDone:SetPoint("TOPLEFT", 0, y)
        local txt = allDone:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        txt:SetPoint("CENTER", 0, 0)
        txt:SetText("|cff40bf40You have unlocked every tracked poison rank.|r")
        table.insert(guidePool, allDone)
        y = y - 40
    else
        local maxShow = math.min(#upcoming, 8)
        local listCard = CreateInsetCard(content, cardWidth, (maxShow * 26) + 12)
        listCard:SetPoint("TOPLEFT", 0, y)
        table.insert(guidePool, listCard)

        local ry = -8
        for i = 1, maxShow do
            local entry = upcoming[i]
            local r = entry.rank
            local st = entry.status

            local row = CreateFrame("Frame", nil, listCard)
            row:SetPoint("TOPLEFT", 10, ry)
            row:SetSize(cardWidth - 20, 24)

            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            if i % 2 == 0 then
                bg:SetColorTexture(1, 1, 1, 0.03)
            else
                bg:SetColorTexture(0, 0, 0, 0.14)
            end

            local icon = row:CreateTexture(nil, "ARTWORK")
            icon:SetSize(18, 18)
            icon:SetPoint("LEFT", 4, 0)
            icon:SetTexture(r.icon)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

            local name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            name:SetPoint("LEFT", icon, "RIGHT", 8, 0)
            name:SetWidth(145)
            name:SetJustifyH("LEFT")
            name:SetText(r.name)

            local req = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            req:SetPoint("LEFT", name, "RIGHT", 6, 0)
            req:SetWidth(110)
            req:SetJustifyH("LEFT")
            req:SetText(string.format("Lv %d  •  Skill %d", r.reqLevel, r.reqSkill))

            local action = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            action:SetPoint("LEFT", req, "RIGHT", 6, 0)
            if st == "TRAINABLE" then
                action:SetText("|cffffd100Train at " .. race.trainer.name .. "|r")
            elseif st == "QUEST" then
                action:SetText("|cffffae19Complete Level 20 Poisons Quest|r")
            elseif st == "SKILL_LOW" then
                action:SetText(string.format("|cffffae19Raise Poisons to Skill %d|r", r.reqSkill))
            else
                local lvDiff = r.reqLevel - s.level
                action:SetText(string.format("|cff999999Unlocks in %d level%s (Lv %d)|r", lvDiff, lvDiff == 1 and "" or "s", r.reqLevel))
            end

            ry = ry - 26
        end
        y = y - ((maxShow * 26) + 18)
    end

    content:SetHeight(math.max(360, math.abs(y) + 12))
end

-- ============================================================================
-- TAB 3: SETTINGS & CONTROLS (Standard Blizzard Checkboxes & Sliders)
-- ============================================================================
local settingsBuilt = false
local settingsControls = {}
local isSyncingSettings = false

local function CreateCheckbox(parent, x, y, labelText, dbKey, invert)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", x, y)
    cb:SetSize(24, 24)

    local lbl = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    lbl:SetText(labelText)

    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        if invert then
            VenomcraftDB[dbKey] = not checked
        else
            VenomcraftDB[dbKey] = checked
        end
        VC:FireCallback("SETTINGS_CHANGED")
    end)

    cb.dbKey = dbKey
    cb.invert = invert
    settingsControls[invert and ("_inv_" .. dbKey) or dbKey] = cb
    return cb
end

local function CreateSlider(parent, name, x, y, width, labelText, minVal, maxVal, step, dbKey, formatFn)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetPoint("TOPLEFT", x, y)
    holder:SetSize(width, 46)

    local text = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("TOPLEFT", 0, 0)
    text:SetText(labelText)

    local slider = CreateFrame("Slider", name, holder, C.BACKDROP_TEMPLATE)
    slider:SetOrientation("HORIZONTAL")
    slider:SetPoint("TOPLEFT", 0, -16)
    slider:SetSize(width, 14)
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    if slider.SetBackdrop then
        slider:SetBackdrop({
            bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
            edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
            tile = true,
            tileSize = 8,
            edgeSize = 8,
            insets = { left = 3, right = 3, top = 6, bottom = 6 },
        })
    end
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")

    local low = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    low:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -2)
    low:SetText(formatFn(minVal))

    local high = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    high:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", 0, -2)
    high:SetText(formatFn(maxVal))

    slider:SetScript("OnValueChanged", function(self, value)
        local rounded = math.floor((value / step) + 0.5) * step
        text:SetText(labelText .. ": |cffffffff" .. formatFn(rounded) .. "|r")
        if isSyncingSettings then return end
        if VenomcraftDB[dbKey] == rounded then return end
        VenomcraftDB[dbKey] = rounded
        VC:FireCallback("SETTINGS_CHANGED")
    end)

    slider.labelText = labelText
    slider.formatFn = formatFn
    slider.textObj = text
    slider.dbKey = dbKey
    settingsControls[dbKey] = slider
    return slider
end

local function BuildSettingsTab()
    if settingsBuilt then return end
    settingsBuilt = true

    local panel = tabPanels[3]
    local card = CreateInsetCard(panel, 578, 368)
    card:SetPoint("TOPLEFT", 8, -8)
    card:SetPoint("BOTTOMRIGHT", -8, 8)

    local heading1 = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    heading1:SetPoint("TOPLEFT", 16, -14)
    heading1:SetText("HUD & Alert Behavior")

    CreateCheckbox(card, 14, -36,  "Show Quick-HUD Bar", "hudVisible")
    CreateCheckbox(card, 14, -64,  "Lock HUD & Alert Banner Positions", "hudLocked")
    CreateCheckbox(card, 14, -92,  "Show Missing-Poison Alert Banner", "alertVisible")
    CreateCheckbox(card, 14, -120, "Play Audio Warning When Poison Expires", "alertSound")

    CreateCheckbox(card, 294, -36,  "Suppress Alerts in Rested Cities & Inns", "suppressInRested")
    CreateCheckbox(card, 294, -64,  "Only Show HUD When Poison Is Missing/Low", "onlyShowHudWhenMissing")
    CreateCheckbox(card, 294, -92,  "Auto-Upgrade Selected Poison Rank", "autoUpgradeRank")
    CreateCheckbox(card, 294, -120, "Show Minimap Button", "minimapHidden", true)

    local heading2 = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    heading2:SetPoint("TOPLEFT", 16, -162)
    heading2:SetText("Thresholds & Scale")

    CreateSlider(card, "VenomcraftScaleSlider", 18, -186, 162, "HUD Scale", 0.75, 1.50, 0.05, "hudScale", function(v)
        return string.format("%d%%", math.floor(v * 100 + 0.5))
    end)

    CreateSlider(card, "VenomcraftTimeSlider", 206, -186, 162, "Low Time", 1, 15, 1, "lowTimeMinutes", function(v)
        return string.format("%dm", v)
    end)

    CreateSlider(card, "VenomcraftChargeSlider", 394, -186, 162, "Low Charges", 5, 40, 5, "lowCharges", function(v)
        return string.format("%d", v)
    end)

    local heading3 = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    heading3:SetPoint("TOPLEFT", 16, -248)
    heading3:SetText("Utilities")

    local testBtn = CreateBlizzButton(card, 152, 24, "Test Alert Banner")
    testBtn:SetPoint("TOPLEFT", 16, -270)
    testBtn:SetScript("OnClick", function()
        VC:HandleSlashCommand("test")
    end)

    local resetBtn = CreateBlizzButton(card, 152, 24, "Reset HUD Positions")
    resetBtn:SetPoint("LEFT", testBtn, "RIGHT", 10, 0)
    resetBtn:SetScript("OnClick", function()
        VC:HandleSlashCommand("reset")
    end)

    local scanBtn = CreateBlizzButton(card, 152, 24, "Rescan Poisons & Bags")
    scanBtn:SetPoint("LEFT", resetBtn, "RIGHT", 10, 0)
    scanBtn:SetScript("OnClick", function()
        VC:FullRefresh()
        VC:Print("Rescanned bags, weapons, skills, and unlocked poisons.")
    end)

    local slashText = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    slashText:SetPoint("BOTTOMLEFT", 16, 14)
    slashText:SetPoint("BOTTOMRIGHT", -16, 14)
    slashText:SetJustifyH("LEFT")
    slashText:SetText("|cffffd100Slash Commands:|r  /vc (Codex)  •  /vc guide (Unlock Guide)  •  /vc hud  •  /vc lock  •  /vc status  •  /vc test")
end

local function SyncSettingsTab()
    BuildSettingsTab()
    isSyncingSettings = true
    local db = VenomcraftDB
    for _, ctrl in pairs(settingsControls) do
        if ctrl.SetChecked then
            local raw = db[ctrl.dbKey] and true or false
            ctrl:SetChecked(ctrl.invert and (not raw) or raw)
        elseif ctrl.SetValue then
            local val = db[ctrl.dbKey]
            ctrl:SetValue(val)
            if ctrl.textObj then
                ctrl.textObj:SetText(ctrl.labelText .. ": |cffffffff" .. ctrl.formatFn(val) .. "|r")
            end
        end
    end
    isSyncingSettings = false
end

-- ============================================================================
-- CODEX MASTER WINDOW (Standard Blizzard PortraitFrameTemplate + Bottom Tabs)
-- ============================================================================
function X:SelectTab(idx)
    activeTab = idx
    if usePanelTabs and PanelTemplates_SetTab then
        PanelTemplates_SetTab(codexFrame, idx)
    else
        for i, btn in ipairs(tabButtons) do
            if i == idx then
                btn:Disable()
            else
                btn:Enable()
            end
        end
    end
    for i, panel in ipairs(tabPanels) do
        panel:SetShown(i == idx)
    end
    self:RefreshActiveTab()
end

function X:RefreshHeader()
    if not codexFrame then return end
    local s = VC.state
    local faction = s.factionInfo
    local unlocked, trainable, total = VC:GetUnlockCounts()

    codexFrame.crest:SetTexture(faction.crest)
    codexFrame.subtitle:SetText(string.format("%s  —  Level %d %s %s Rogue",
        s.playerName, s.level, faction.name, s.raceDisplay))

    local poisonStat = s.poisonsUnlocked
        and string.format("|cffffd100Poisons:|r %d/%d", s.poisonsSkill, s.poisonsMaxSkill > 0 and s.poisonsMaxSkill or (s.level * 5))
        or "|cffffd100Poisons:|r |cffffae19Locked|r"
    local lockStat = string.format("|cffffd100Lockpicking:|r %d", s.lockpickingSkill)
    local rankStat = string.format("|cffffd100Unlocked Ranks:|r %d/%d%s",
        unlocked, total, trainable > 0 and (" |cff40bf40(" .. trainable .. " trainable)|r") or "")

    codexFrame.statsLine:SetText(poisonStat .. "    |    " .. lockStat .. "    |    " .. rankStat)
end

function X:RefreshActiveTab()
    if not codexFrame or not codexFrame:IsShown() then return end
    self:RefreshHeader()
    if activeTab == 1 then
        PopulateArsenalTab()
    elseif activeTab == 2 then
        PopulateGuideTab()
    elseif activeTab == 3 then
        SyncSettingsTab()
    end
end

local function CreateCodexFrame()
    local hasPortrait = TemplateExists("PortraitFrameTemplate")
    local hasBasicInset = TemplateExists("BasicFrameTemplateWithInset")

    if hasPortrait then
        codexFrame = CreateFrame("Frame", "VenomcraftCodex", UIParent, "PortraitFrameTemplate")
    elseif hasBasicInset then
        codexFrame = CreateFrame("Frame", "VenomcraftCodex", UIParent, "BasicFrameTemplateWithInset")
    else
        codexFrame = CreateFrame("Frame", "VenomcraftCodex", UIParent, C.BACKDROP_TEMPLATE)
        VC.ApplyBlizzardBackdrop(codexFrame, 0.94, nil, true)
    end

    codexFrame:SetSize(630, 505)
    codexFrame:SetPoint("CENTER", 0, 20)
    codexFrame:SetFrameStrata("DIALOG")
    codexFrame:SetClampedToScreen(true)
    codexFrame:EnableMouse(true)
    codexFrame:SetMovable(true)
    codexFrame:RegisterForDrag("LeftButton")
    codexFrame:Hide()

    table.insert(UISpecialFrames, "VenomcraftCodex")

    codexFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    codexFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    -- Set Blizzard window title & portrait safely across Classic / Modern Retail / WoW Forever
    if codexFrame.SetTitle then
        codexFrame:SetTitle("Venomcraft")
    elseif codexFrame.TitleText then
        codexFrame.TitleText:SetText("Venomcraft")
    elseif codexFrame.TitleContainer and codexFrame.TitleContainer.TitleText then
        codexFrame.TitleContainer.TitleText:SetText("Venomcraft")
    end

    if codexFrame.SetPortraitToAsset then
        codexFrame:SetPortraitToAsset("Interface\\Icons\\Trade_BrewPoison")
    elseif codexFrame.PortraitContainer and codexFrame.PortraitContainer.portrait and SetPortraitToTexture then
        SetPortraitToTexture(codexFrame.PortraitContainer.portrait, "Interface\\Icons\\Trade_BrewPoison")
    elseif codexFrame.portrait and SetPortraitToTexture then
        SetPortraitToTexture(codexFrame.portrait, "Interface\\Icons\\Trade_BrewPoison")
    end

    -- Character & Rogue summary strip right under the Blizzard title bar
    local header = CreateFrame("Frame", nil, codexFrame)
    header:SetPoint("TOPLEFT", hasPortrait and 64 or 14, -26)
    header:SetPoint("TOPRIGHT", -14, -26)
    header:SetHeight(34)

    local crest = header:CreateTexture(nil, "ARTWORK")
    crest:SetSize(28, 28)
    crest:SetPoint("LEFT", 0, 0)
    codexFrame.crest = crest

    local subtitle = header:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    subtitle:SetPoint("TOPLEFT", crest, "TOPRIGHT", 8, 0)
    codexFrame.subtitle = subtitle

    local statsLine = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statsLine:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -2)
    codexFrame.statsLine = statsLine

    -- Anchor the built-in Inset (or create one if fallback) cleanly beneath the header strip
    local body = codexFrame.Inset
    if body then
        body:ClearAllPoints()
        body:SetPoint("TOPLEFT", 10, -64)
        body:SetPoint("BOTTOMRIGHT", -10, 12)
    else
        body = CreateInsetCard(codexFrame, 610, 425)
        body:SetPoint("TOPLEFT", 10, -64)
        body:SetPoint("BOTTOMRIGHT", -10, 12)
    end

    for i = 1, 3 do
        local panel = CreateFrame("Frame", nil, body)
        panel:SetAllPoints()
        panel:Hide()
        if i == 1 or i == 2 then
            panel.scroll, panel.content = CreateScrollArea(panel, "VenomcraftScrollTab" .. i, -6, 6)
        end
        tabPanels[i] = panel
    end

    -- Authentic Blizzard Bottom Tabs (just like Character / Spellbook / Guild frames)
    local tabTemplate = nil
    if TemplateExists("PanelTabButtonTemplate") then
        tabTemplate = "PanelTabButtonTemplate"
    elseif TemplateExists("CharacterFrameTabButtonTemplate") then
        tabTemplate = "CharacterFrameTabButtonTemplate"
    end

    local tabNames = { "Poison Arsenal", "Unlock Guide", "Settings" }
    if tabTemplate then
        usePanelTabs = true
        for i, name in ipairs(tabNames) do
            local btn = CreateFrame("Button", "VenomcraftCodexTab" .. i, codexFrame, tabTemplate)
            btn:SetID(i)
            btn:SetText(name)
            if i == 1 then
                btn:SetPoint("TOPLEFT", codexFrame, "BOTTOMLEFT", 14, 2)
            else
                btn:SetPoint("LEFT", tabButtons[i - 1], "RIGHT", -14, 0)
            end
            btn:SetScript("OnClick", function()
                X:SelectTab(i)
            end)
            if PanelTemplates_TabResize then
                PanelTemplates_TabResize(btn, 0)
            end
            tabButtons[i] = btn
        end
        if PanelTemplates_SetNumTabs then
            PanelTemplates_SetNumTabs(codexFrame, #tabNames)
        end
    else
        usePanelTabs = false
        for i, name in ipairs(tabNames) do
            local btn = CreateBlizzButton(codexFrame, 120, 22, name)
            if i == 1 then
                btn:SetPoint("TOPLEFT", codexFrame, "BOTTOMLEFT", 14, -2)
            else
                btn:SetPoint("LEFT", tabButtons[i - 1], "RIGHT", 4, 0)
            end
            btn:SetScript("OnClick", function()
                X:SelectTab(i)
            end)
            tabButtons[i] = btn
        end
    end

    codexFrame:SetScript("OnShow", function()
        VC:FullRefresh()
        X:RefreshActiveTab()
    end)

    X:SelectTab(1)
end

-- Register Codex Callbacks
VC:RegisterCallback("INITIALIZE_UI", function()
    CreateCodexFrame()
end)

VC:RegisterCallback("TOGGLE_CODEX", function()
    if not codexFrame then CreateCodexFrame() end
    if codexFrame:IsShown() then
        codexFrame:Hide()
    else
        if not VC.state.poisonsUnlocked and VC.state.totalPoisonsInBags == 0 then
            X:SelectTab(2)
        end
        codexFrame:Show()
    end
end)

VC:RegisterCallback("OPEN_CODEX_TAB", function(tabIdx)
    if not codexFrame then CreateCodexFrame() end
    X:SelectTab(tabIdx or 1)
    codexFrame:Show()
end)

VC:RegisterCallback("STATE_UPDATED", function()
    if codexFrame and codexFrame:IsShown() then
        X:RefreshActiveTab()
    end
end)

VC:RegisterCallback("SETTINGS_CHANGED", function()
    if codexFrame and codexFrame:IsShown() and activeTab == 3 then
        SyncSettingsTab()
    end
end)

-- Venomcraft: Standard Blizzard-Styled Quick-HUD, Secure Weapon Buttons, Flyout, Alert Banner & Minimap Button
local ADDON_NAME, VC = ...

local C = VC.Compat
local D = VC.Data
local T = D.THEME

VC.HUD = {}
local H = VC.HUD

local hudFrame
local alertFrame
local flyoutFrame
local minimapBtn
local pendingSecureUpdate = false

-- Standard Blizzard tooltip/dialog backdrop helper (replaces flat neon frames)
function VC.ApplyBlizzardBackdrop(frame, bgAlpha, borderColor, useDialogBorder)
    if not frame.SetBackdrop then return end
    if useDialogBorder then
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 24,
            insets = { left = 6, right = 6, top = 6, bottom = 6 },
        })
    else
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
    end
    frame:SetBackdropColor(0.08, 0.08, 0.08, bgAlpha or 0.90)
    if borderColor then
        frame:SetBackdropBorderColor(borderColor[1], borderColor[2], borderColor[3], borderColor[4] or 1.0)
    else
        frame:SetBackdropBorderColor(0.75, 0.70, 0.58, 1.0)
    end
end

-- Backwards-compatible alias used by Codex
VC.ApplyPanelBackdrop = function(frame, bgColor, borderColor)
    local alpha = (bgColor and bgColor[4]) or 0.80
    VC.ApplyBlizzardBackdrop(frame, alpha, borderColor or T.borderMuted, false)
    if bgColor and frame.SetBackdropColor then
        frame:SetBackdropColor(bgColor[1], bgColor[2], bgColor[3], alpha)
    end
end

-- Helper to wrap an icon texture with Blizzard's classic action-button bevel frame
local function ApplyBlizzardIconFrame(parent, size)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(size, size)

    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    holder.icon = icon

    local border = holder:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    border:SetPoint("CENTER", 0, -1)
    border:SetSize(size * 1.68, size * 1.68)
    holder.border = border

    return holder
end

-- Save/restore frame anchor
local function SaveFramePoint(frame, dbKey)
    local point, _, relPoint, x, y = frame:GetPoint(1)
    if point then
        VenomcraftDB[dbKey] = { point, "UIParent", relPoint or point, math.floor(x + 0.5), math.floor(y + 0.5) }
    end
end

local function RestoreFramePoint(frame, dbKey, fallback)
    local pt = (VenomcraftDB and VenomcraftDB[dbKey]) or fallback
    frame:ClearAllPoints()
    frame:SetPoint(pt[1], UIParent, pt[3], pt[4], pt[5])
end

-- Configure secure macro attributes on a button (combat-safe)
local function ApplySecurePoisonAttribute(btn, itemID, slotID)
    if InCombatLockdown() then
        pendingSecureUpdate = true
        return
    end
    local count = itemID and (VC.state.bagCounts[itemID] or 0) or 0
    local usableID = itemID and VC:GetUsableItemID(itemID)
    if usableID and count > 0 and slotID then
        btn:SetAttribute("type1", "macro")
        btn:SetAttribute("macrotext1", string.format("/use item:%d\n/use %d", usableID, slotID))
    else
        btn:SetAttribute("type1", nil)
        btn:SetAttribute("macrotext1", nil)
    end
end

-- Build the Blizzard-styled Quick Poison Picker Flyout (right-click on MH or OH card)
local function CreateFlyoutMenu()
    flyoutFrame = CreateFrame("Frame", "VenomcraftPoisonFlyout", UIParent, C.BACKDROP_TEMPLATE)
    flyoutFrame:SetFrameStrata("DIALOG")
    flyoutFrame:SetClampedToScreen(true)
    flyoutFrame:Hide()
    table.insert(UISpecialFrames, "VenomcraftPoisonFlyout")
    VC.ApplyBlizzardBackdrop(flyoutFrame, 0.95, { 0.80, 0.72, 0.52, 1.0 }, false)

    local title = flyoutFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("TOPLEFT", 12, -10)
    flyoutFrame.title = title

    local sub = flyoutFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("TOPRIGHT", -12, -10)
    sub:SetText("In Bags")
    flyoutFrame.sub = sub

    local divider = flyoutFrame:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("TOPLEFT", 10, -25)
    divider:SetPoint("TOPRIGHT", -10, -25)
    divider:SetHeight(1)
    divider:SetColorTexture(0.55, 0.50, 0.38, 0.45)

    flyoutFrame.rows = {}
    return flyoutFrame
end

local function OpenPoisonFlyout(anchorBtn, handKey)
    if not flyoutFrame then
        CreateFlyoutMenu()
    end

    if flyoutFrame:IsShown() and flyoutFrame.activeHand == handKey then
        flyoutFrame:Hide()
        return
    end

    flyoutFrame.activeHand = handKey
    local handLabel = (handKey == "mh") and "Main Hand Poison" or "Off Hand Poison"
    flyoutFrame.title:SetText(handLabel)

    -- Gather all poisons currently in bags (highest rank first per family)
    local items = {}
    for _, fam in ipairs(D.POISON_FAMILIES) do
        for i = #fam.ranks, 1, -1 do
            local r = fam.ranks[i]
            local count = VC.state.bagCounts[r.itemID] or 0
            if count > 0 then
                table.insert(items, { rank = r, count = count })
            end
        end
    end

    for _, row in ipairs(flyoutFrame.rows) do
        row:Hide()
    end

    local selectedID = (handKey == "mh") and VenomcraftCharDB.selectedMH or VenomcraftCharDB.selectedOH
    local rowHeight = 24
    local width = 228
    local yOffset = -30

    if #items == 0 then
        local row = flyoutFrame.rows[1]
        if not row then
            row = CreateFrame("Button", nil, flyoutFrame)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(18, 18)
            row.icon:SetPoint("LEFT", 4, 0)
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            row.count = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            row.count:SetPoint("RIGHT", -4, 0)
            local hl = row:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints()
            hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
            hl:SetBlendMode("ADD")
            flyoutFrame.rows[1] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 10, yOffset)
        row:SetSize(width - 20, rowHeight)
        row.icon:SetTexture("Interface\\Icons\\Trade_BrewPoison")
        if VC.state.poisonsUnlocked then
            row.label:SetText("No poisons in bags (Open Codex)")
        else
            row.label:SetText("Poisons locked (Open Unlock Guide)")
        end
        row.count:SetText("")
        row:SetScript("OnClick", function()
            flyoutFrame:Hide()
            VC:FireCallback("OPEN_CODEX_TAB", VC.state.poisonsUnlocked and 1 or 2)
        end)
        row:Show()
        yOffset = yOffset - rowHeight - 4
    else
        for idx, entry in ipairs(items) do
            local r = entry.rank
            local row = flyoutFrame.rows[idx]
            if not row then
                row = CreateFrame("Button", nil, flyoutFrame)
                row.bg = row:CreateTexture(nil, "BACKGROUND")
                row.bg:SetAllPoints()
                row.icon = row:CreateTexture(nil, "ARTWORK")
                row.icon:SetSize(18, 18)
                row.icon:SetPoint("LEFT", 4, 0)
                row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
                row.label:SetJustifyH("LEFT")
                row.count = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                row.count:SetPoint("RIGHT", -4, 0)
                local hl = row:CreateTexture(nil, "HIGHLIGHT")
                hl:SetAllPoints()
                hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
                hl:SetBlendMode("ADD")
                flyoutFrame.rows[idx] = row
            end

            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 10, yOffset)
            row:SetSize(width - 20, rowHeight)

            local isSelected = (selectedID == r.itemID)
            if isSelected then
                row.bg:SetColorTexture(0.25, 0.45, 0.22, 0.30)
            else
                row.bg:SetColorTexture(0, 0, 0, 0)
            end

            row.icon:SetTexture(C.GetItemIconByID(r.itemID) or r.icon)
            row.label:SetText((isSelected and "|cffffd100> |r" or "") .. r.name)
            row.count:SetText(string.format("|cffffffffx%d|r", entry.count))

            row:SetScript("OnClick", function()
                VC:SetSelectedPoison(handKey, r.itemID)
                flyoutFrame:Hide()
            end)
            row:Show()
            yOffset = yOffset - rowHeight - 2
        end
    end

    -- Standard Blizzard footer button to open Codex
    local footer = flyoutFrame.footer
    if not footer then
        footer = CreateFrame("Button", nil, flyoutFrame, "UIPanelButtonTemplate")
        flyoutFrame.footer = footer
    end
    footer:ClearAllPoints()
    footer:SetPoint("TOPLEFT", 10, yOffset - 4)
    footer:SetSize(width - 20, 22)
    footer:SetText("Open Venomcraft Codex")
    footer:SetScript("OnClick", function()
        flyoutFrame:Hide()
        VC:FireCallback("OPEN_CODEX_TAB", 1)
    end)

    local totalHeight = math.abs(yOffset) + 36
    flyoutFrame:SetSize(width, totalHeight)
    flyoutFrame:ClearAllPoints()
    flyoutFrame:SetPoint("BOTTOMLEFT", anchorBtn, "TOPLEFT", 0, 6)
    flyoutFrame:Show()
end

-- Create a single Blizzard-styled interactive Secure Weapon Card (MH or OH)
local function CreateWeaponCard(parent, handKey, slotID)
    local templates = C.BACKDROP_TEMPLATE and ("SecureActionButtonTemplate," .. C.BACKDROP_TEMPLATE) or "SecureActionButtonTemplate"
    local btn = CreateFrame("Button", "VenomcraftSlot_" .. handKey, parent, templates)
    btn:SetSize(118, 48)
    btn:SetAttribute("useOnKeyDown", false)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn.handKey = handKey
    btn.slotID = slotID

    VC.ApplyBlizzardBackdrop(btn, 0.72, { 0.50, 0.48, 0.44, 0.85 }, false)

    -- Standard Blizzard action-button framed icon
    local iconHolder = ApplyBlizzardIconFrame(btn, 34)
    iconHolder:SetPoint("LEFT", 7, 1)
    iconHolder.icon:SetTexture("Interface\\Icons\\Trade_BrewPoison")
    btn.iconHolder = iconHolder
    btn.icon = iconHolder.icon

    -- Bag count badge on bottom-right of icon (native NumberFontNormalSmall style)
    local countText = iconHolder:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    countText:SetPoint("BOTTOMRIGHT", -2, 2)
    countText:SetJustifyH("RIGHT")
    btn.countText = countText

    -- Slot label (MH / OH)
    local handTag = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    handTag:SetPoint("TOPLEFT", iconHolder, "TOPRIGHT", 6, 0)
    handTag:SetText(handKey == "mh" and "Main Hand" or "Off Hand")
    btn.handTag = handTag

    -- Active poison / status line
    local nameText = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nameText:SetPoint("TOPLEFT", handTag, "BOTTOMLEFT", 0, -2)
    nameText:SetPoint("RIGHT", -6, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    btn.nameText = nameText

    -- Timer & charges line
    local timerText = btn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    timerText:SetPoint("TOPLEFT", nameText, "BOTTOMLEFT", 0, -1)
    timerText:SetPoint("RIGHT", -6, 0)
    timerText:SetJustifyH("LEFT")
    timerText:SetWordWrap(false)
    btn.timerText = timerText

    -- Subtle Blizzard status bar along bottom edge
    local bar = CreateFrame("StatusBar", nil, btn)
    bar:SetPoint("BOTTOMLEFT", 5, 4)
    bar:SetPoint("BOTTOMRIGHT", -5, 4)
    bar:SetHeight(3)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 1800000)
    bar:SetValue(0)
    btn.bar = bar

    -- Standard subtle hover highlight
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 3, -3)
    hl:SetPoint("BOTTOMRIGHT", -3, 3)
    hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    hl:SetBlendMode("ADD")
    hl:SetAlpha(0.35)

    btn:SetScript("PostClick", function(self, button)
        if button == "RightButton" then
            OpenPoisonFlyout(self, self.handKey)
            return
        end
        if button == "LeftButton" then
            local s = VC.state
            if not s.poisonsUnlocked and s.totalPoisonsInBags == 0 then
                VC:Print("Poisons are not unlocked yet. Opening your faction & race Unlock Guide.")
                VC:FireCallback("OPEN_CODEX_TAB", 2)
            else
                local selID = (self.handKey == "mh") and VenomcraftCharDB.selectedMH or VenomcraftCharDB.selectedOH
                local count = selID and (s.bagCounts[selID] or 0) or 0
                if not selID or count == 0 then
                    OpenPoisonFlyout(self, self.handKey)
                end
            end
        end
    end)

    -- Standard Blizzard GameTooltip
    btn:SetScript("OnEnter", function(self)
        local w = VC.state.weapons[self.handKey]
        local selID = (self.handKey == "mh") and VenomcraftCharDB.selectedMH or VenomcraftCharDB.selectedOH
        local selEntry = selID and D.BY_ITEM_ID[selID]
        local selCount = selID and (VC.state.bagCounts[selID] or 0) or 0

        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Venomcraft — " .. w.label, 1, 0.82, 0)

        if w.status == "NO_WEAPON" then
            GameTooltip:AddLine("No weapon equipped in this slot.", 0.65, 0.65, 0.65)
        elseif w.status == "NON_POISONABLE" then
            GameTooltip:AddLine("Equipped item cannot be coated with poison" .. (w.subType and (" (" .. w.subType .. ").") or "."), 0.65, 0.65, 0.65, true)
        elseif w.status == "LOCKED" then
            GameTooltip:AddLine("Poisons not yet unlocked (Level 20 class quest).", 1, 0.68, 0.1)
            GameTooltip:AddLine("Left-Click to open your Unlock Guide.", 1, 1, 1)
        elseif w.poison then
            GameTooltip:AddDoubleLine("Active Poison:", w.poison.name, 0.75, 0.75, 0.75, 0.25, 0.90, 0.35)
            GameTooltip:AddDoubleLine("Time Remaining:", C.FormatTimeMs(w.expirationMs), 0.75, 0.75, 0.75, 1, 1, 1)
            if w.charges and w.charges > 0 then
                GameTooltip:AddDoubleLine("Charges Left:", tostring(w.charges), 0.75, 0.75, 0.75, 1, 1, 1)
            end
        elseif w.rawPoisonText then
            GameTooltip:AddDoubleLine("Active Poison:", w.rawPoisonText, 0.75, 0.75, 0.75, 0.25, 0.90, 0.35)
        else
            GameTooltip:AddLine("Missing Poison!", 0.95, 0.25, 0.25)
            if w.isOtherEnchant then
                GameTooltip:AddLine("(Weapon stone detected; WoW Forever allows a Poison alongside stones.)", 0.85, 0.80, 0.60, true)
            end
        end

        GameTooltip:AddLine(" ")
        if selEntry then
            local rCol = selCount > 0 and 0.25 or 0.95
            local gCol = selCount > 0 and 0.90 or 0.25
            local bCol = selCount > 0 and 0.35 or 0.25
            GameTooltip:AddDoubleLine("Selected Poison:", selEntry.name, 0.75, 0.75, 0.75, 1, 1, 1)
            GameTooltip:AddDoubleLine("In Bags:", tostring(selCount), 0.75, 0.75, 0.75, rCol, gCol, bCol)
        else
            GameTooltip:AddLine("Selected Poison: None", 0.75, 0.75, 0.75)
        end

        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-Click: Apply Poison", 0.25, 0.90, 0.35)
        GameTooltip:AddLine("Right-Click: Choose Poison", 1, 0.82, 0)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return btn
end

-- Build the Compact Blizzard-Styled Quick-HUD Frame
local function CreateHUDFrame()
    hudFrame = CreateFrame("Frame", "VenomcraftHUD", UIParent, C.BACKDROP_TEMPLATE)
    hudFrame:SetSize(288, 62)
    hudFrame:SetFrameStrata("MEDIUM")
    hudFrame:SetClampedToScreen(true)
    hudFrame:EnableMouse(true)
    hudFrame:SetMovable(true)
    hudFrame:RegisterForDrag("LeftButton")

    VC.ApplyBlizzardBackdrop(hudFrame, 0.88, { 0.72, 0.66, 0.52, 1.0 }, false)

    hudFrame:SetScript("OnDragStart", function(self)
        if not VenomcraftDB.hudLocked then
            self:StartMoving()
        end
    end)
    hudFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveFramePoint(self, "hudPoint")
    end)

    -- Left utility strip: Codex vial button in classic Blizzard icon frame
    local codexBtn = CreateFrame("Button", nil, hudFrame)
    codexBtn:SetSize(28, 28)
    codexBtn:SetPoint("TOPLEFT", 8, -8)

    local iconHolder = ApplyBlizzardIconFrame(codexBtn, 28)
    iconHolder:SetAllPoints()
    iconHolder.icon:SetTexture("Interface\\Icons\\Trade_BrewPoison")

    local hl = codexBtn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hl:SetBlendMode("ADD")

    -- Subtle gold exclamation badge when trainable poisons / unlock quest ready
    local notifDot = codexBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    notifDot:SetPoint("TOPRIGHT", 3, 4)
    notifDot:SetText("|cffffd100!|r")
    notifDot:Hide()
    hudFrame.notifDot = notifDot

    codexBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    codexBtn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            VC:FireCallback("OPEN_CODEX_TAB", 2)
        else
            VC:FireCallback("TOGGLE_CODEX")
        end
    end)
    codexBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Venomcraft Codex", 1, 0.82, 0)
        GameTooltip:AddLine("Left-Click: Open Poison Arsenal", 1, 1, 1)
        GameTooltip:AddLine("Right-Click: Open Unlock Guide", 1, 1, 1)
        if not VenomcraftDB.hudLocked then
            GameTooltip:AddLine("Drag the frame border to move.", 0.65, 0.65, 0.65)
        end
        GameTooltip:Show()
    end)
    codexBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Subtle Lock toggle button beneath Codex icon
    local lockBtn = CreateFrame("Button", nil, hudFrame, "UIPanelButtonTemplate")
    lockBtn:SetSize(28, 16)
    lockBtn:SetPoint("TOP", codexBtn, "BOTTOM", 0, -3)
    lockBtn:SetNormalFontObject("GameFontNormalSmall")
    lockBtn:SetScript("OnClick", function()
        VenomcraftDB.hudLocked = not VenomcraftDB.hudLocked
        VC:FireCallback("SETTINGS_CHANGED")
    end)
    lockBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(VenomcraftDB.hudLocked and "HUD Locked (Click to Unlock)" or "HUD Unlocked (Click to Lock)", 1, 0.82, 0)
        GameTooltip:Show()
    end)
    lockBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    hudFrame.lockBtn = lockBtn

    -- Weapon Cards (Main Hand + Off Hand)
    hudFrame.mhCard = CreateWeaponCard(hudFrame, "mh", 16)
    hudFrame.mhCard:SetPoint("LEFT", 42, 0)

    hudFrame.ohCard = CreateWeaponCard(hudFrame, "oh", 17)
    hudFrame.ohCard:SetPoint("LEFT", hudFrame.mhCard, "RIGHT", 4, 0)

    RestoreFramePoint(hudFrame, "hudPoint", { "CENTER", "UIParent", "CENTER", 0, -170 })
    hudFrame:SetScale(VenomcraftDB.hudScale or 1.0)
end

-- Helper to create a dedicated, permanent secure Coat button for MH (16) or OH (17)
local function CreateAlertCoatButton(parent, name, handKey, slotID, labelText)
    local btn = CreateFrame("Button", name, parent, "SecureActionButtonTemplate,UIPanelButtonTemplate")
    btn:SetSize(70, 24)
    btn:SetAttribute("useOnKeyDown", false)
    btn:RegisterForClicks("LeftButtonUp")
    btn:SetText(labelText)
    btn.handKey = handKey
    btn.slotID = slotID

    btn:SetScript("PostClick", function(self)
        if not self.hasVial then
            VC:FireCallback("OPEN_CODEX_TAB", 1)
        end
    end)

    btn:SetScript("OnEnter", function(self)
        local selID = (self.handKey == "mh") and VenomcraftCharDB.selectedMH or VenomcraftCharDB.selectedOH
        local selEntry = selID and D.BY_ITEM_ID[selID]
        local selCount = selID and (VC.state.bagCounts[selID] or 0) or 0
        local handName = (self.handKey == "mh") and "Main Hand" or "Off Hand"
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Coat " .. handName, 1, 0.82, 0)
        if selEntry and selCount > 0 then
            GameTooltip:AddLine(string.format("%s (%d in bags)", selEntry.name, selCount), 0.25, 0.90, 0.35)
        else
            GameTooltip:AddLine("No selected poison in bags — click to open Codex.", 0.95, 0.45, 0.25)
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return btn
end

-- Build the Blizzard-Styled Missing-Poison Alert Banner (dedicated combat-safe MH & OH buttons)
local function CreateAlertBanner()
    alertFrame = CreateFrame("Frame", "VenomcraftAlertBanner", UIParent, C.BACKDROP_TEMPLATE)
    alertFrame:SetSize(458, 52)
    alertFrame:SetFrameStrata("HIGH")
    alertFrame:SetClampedToScreen(true)
    alertFrame:EnableMouse(true)
    alertFrame:SetMovable(true)
    alertFrame:RegisterForDrag("LeftButton")
    alertFrame:Hide()

    VC.ApplyBlizzardBackdrop(alertFrame, 0.92, { 0.78, 0.65, 0.42, 1.0 }, false)

    alertFrame:SetScript("OnDragStart", function(self)
        if not VenomcraftDB.hudLocked then
            self:StartMoving()
        end
    end)
    alertFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveFramePoint(self, "alertPoint")
    end)

    local iconHolder = ApplyBlizzardIconFrame(alertFrame, 32)
    iconHolder:SetPoint("LEFT", 11, 0)
    iconHolder.icon:SetTexture("Interface\\Icons\\Trade_BrewPoison")
    alertFrame.icon = iconHolder.icon

    -- Two dedicated permanent secure buttons (never swap slot 16/17 attributes during combat!)
    local coatOHBtn = CreateAlertCoatButton(alertFrame, "VenomcraftAlertCoatOHBtn", "oh", 17, "Coat OH")
    coatOHBtn:SetPoint("RIGHT", -10, 0)
    alertFrame.coatOHBtn = coatOHBtn

    local coatMHBtn = CreateAlertCoatButton(alertFrame, "VenomcraftAlertCoatMHBtn", "mh", 16, "Coat MH")
    coatMHBtn:SetPoint("RIGHT", coatOHBtn, "LEFT", -4, 0)
    alertFrame.coatMHBtn = coatMHBtn

    local title = alertFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", iconHolder, "TOPRIGHT", 10, -1)
    title:SetPoint("RIGHT", coatMHBtn, "LEFT", -10, 0)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    title:SetText("Missing Weapon Poison")
    alertFrame.title = title

    local sub = alertFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    sub:SetPoint("RIGHT", coatMHBtn, "LEFT", -10, 0)
    sub:SetJustifyH("LEFT")
    sub:SetWordWrap(false)
    sub:SetText("Your blade is uncoated")
    alertFrame.sub = sub

    RestoreFramePoint(alertFrame, "alertPoint", { "TOP", "UIParent", "TOP", 0, -140 })
end

-- Build the standard circular Blizzard Minimap Vial Button
local function UpdateMinimapButtonPosition()
    if not minimapBtn or not Minimap then return end
    local angle = math.rad(VenomcraftDB.minimapAngle or 215)
    local radius = (Minimap:GetWidth() / 2) + 8
    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function CreateMinimapButton()
    if not Minimap then return end
    minimapBtn = CreateFrame("Button", "VenomcraftMinimapButton", Minimap)
    minimapBtn:SetSize(31, 31)
    minimapBtn:SetFrameStrata("MEDIUM")
    minimapBtn:SetFrameLevel(8)
    minimapBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    minimapBtn:RegisterForDrag("LeftButton")

    local overlay = minimapBtn:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetPoint("TOPLEFT", 0, 0)

    local bg = minimapBtn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("CENTER", 0, 1)

    local icon = minimapBtn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(19, 19)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture("Interface\\Icons\\Trade_BrewPoison")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    minimapBtn.icon = icon

    local hl = minimapBtn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    hl:SetBlendMode("ADD")
    hl:SetAllPoints()

    minimapBtn:SetScript("OnDragStart", function(self)
        self.isDragging = true
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            VenomcraftDB.minimapAngle = math.deg(math.atan2(cy - my, cx - mx))
            UpdateMinimapButtonPosition()
        end)
    end)

    minimapBtn:SetScript("OnDragStop", function(self)
        self.isDragging = false
        self:SetScript("OnUpdate", nil)
    end)

    minimapBtn:SetScript("OnClick", function(_, button)
        if IsShiftKeyDown() then
            VC:FireCallback("OPEN_CODEX_TAB", 2)
        elseif button == "RightButton" then
            VenomcraftDB.hudVisible = not VenomcraftDB.hudVisible
            VC:FireCallback("SETTINGS_CHANGED")
        else
            VC:FireCallback("TOGGLE_CODEX")
        end
    end)

    minimapBtn:SetScript("OnEnter", function(self)
        local s = VC.state
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Venomcraft v" .. VC.VERSION, 1, 0.82, 0)
        GameTooltip:AddDoubleLine("Character:", s.faction .. " " .. s.raceDisplay .. " Rogue", 0.75, 0.75, 0.75, 1, 1, 1)
        if s.missingCount > 0 then
            GameTooltip:AddLine(string.format("%d weapon(s) missing poison!", s.missingCount), 0.95, 0.25, 0.25)
        elseif s.poisonsUnlocked then
            GameTooltip:AddLine("Blades coated and ready.", 0.25, 0.90, 0.35)
        else
            GameTooltip:AddLine("Poisons not yet unlocked.", 1, 0.68, 0.1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-Click: Toggle Codex", 1, 1, 1)
        GameTooltip:AddLine("Right-Click: Toggle Quick-HUD", 1, 1, 1)
        GameTooltip:AddLine("Shift+Click: Open Unlock Guide", 1, 1, 1)
        GameTooltip:Show()
    end)
    minimapBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    UpdateMinimapButtonPosition()
end

-- Update a single weapon card's visuals + secure action attribute
local function RefreshWeaponCard(card)
    local s = VC.state
    local w = s.weapons[card.handKey]
    local selID = (card.handKey == "mh") and VenomcraftCharDB.selectedMH or VenomcraftCharDB.selectedOH
    local selEntry = selID and D.BY_ITEM_ID[selID]
    local selCount = selID and (s.bagCounts[selID] or 0) or 0

    if w.status == "NON_POISONABLE" or w.status == "NO_WEAPON" then
        ApplySecurePoisonAttribute(card, nil, nil)
    else
        ApplySecurePoisonAttribute(card, selID, card.slotID)
    end

    -- Update icon & bag count badge
    if w.status == "NON_POISONABLE" and w.weaponIcon then
        card.icon:SetTexture(w.weaponIcon)
        card.icon:SetDesaturated(true)
    elseif w.poison then
        card.icon:SetTexture(C.GetItemIconByID(w.poison.itemID) or w.poison.icon)
        card.icon:SetDesaturated(false)
    elseif selEntry then
        card.icon:SetTexture(C.GetItemIconByID(selEntry.itemID) or selEntry.icon)
        card.icon:SetDesaturated(w.status == "MISSING" or w.status == "NO_WEAPON" or w.status == "LOCKED")
    elseif w.weaponIcon then
        card.icon:SetTexture(w.weaponIcon)
        card.icon:SetDesaturated(true)
    else
        card.icon:SetTexture("Interface\\Icons\\Trade_BrewPoison")
        card.icon:SetDesaturated(true)
    end

    if selEntry and w.status ~= "NON_POISONABLE" then
        card.countText:Show()
        card.countText:SetText(tostring(selCount))
        if selCount > 0 then
            card.countText:SetTextColor(1, 1, 1)
        else
            card.countText:SetTextColor(0.95, 0.25, 0.25)
        end
    else
        card.countText:Hide()
    end

    -- Restrained Blizzard status colors
    if w.status == "NO_WEAPON" then
        card:SetBackdropBorderColor(0.40, 0.40, 0.40, 0.70)
        card.nameText:SetText("|cff888888Empty|r")
        card.timerText:SetText("|cff666666No Weapon|r")
        card.bar:SetValue(0)

    elseif w.status == "NON_POISONABLE" then
        card:SetBackdropBorderColor(0.40, 0.40, 0.40, 0.70)
        card.nameText:SetText("|cff888888" .. (w.subType or "Non-Weapon") .. "|r")
        card.timerText:SetText("|cff666666Not Poisonable|r")
        card.bar:SetValue(0)

    elseif w.status == "LOCKED" then
        card:SetBackdropBorderColor(0.65, 0.58, 0.42, 0.85)
        card.nameText:SetText("|cffffd100Locked|r")
        card.timerText:SetText(s.level >= D.POISON_UNLOCK_LEVEL and "|cff40bf40Quest Ready|r" or ("Lv " .. D.POISON_UNLOCK_LEVEL .. " Quest"))
        card.bar:SetValue(0)

    elseif w.status == "MISSING" then
        card:SetBackdropBorderColor(0.75, 0.25, 0.22, 0.90)
        card.nameText:SetText("|cffff4040Missing|r")
        if selEntry and selCount > 0 then
            card.timerText:SetText("|cffffffffClick: " .. selEntry.shortName .. "|r")
        else
            card.timerText:SetText("Right-Click")
        end
        card.bar:SetStatusBarColor(0.80, 0.22, 0.20)
        card.bar:SetValue(0)

    elseif w.status == "LOW" or w.status == "OK" then
        local isLow = (w.status == "LOW")
        if isLow then
            card:SetBackdropBorderColor(0.85, 0.62, 0.18, 0.90)
        else
            card:SetBackdropBorderColor(0.55, 0.55, 0.50, 0.85)
        end

        if w.poison then
            card.nameText:SetText("|cffffffff" .. w.poison.shortName .. " " .. w.poison.roman .. "|r")
        else
            card.nameText:SetText("|cff40bf40Poisoned|r")
        end

        local timeStr = C.FormatTimeMs(w.expirationMs)
        local timeColor = isLow and "|cffffae19" or "|cff40bf40"
        if w.charges and w.charges > 0 then
            card.timerText:SetText(string.format("%s%s|r · x%d", timeColor, timeStr, w.charges))
        else
            card.timerText:SetText(timeColor .. timeStr .. "|r")
        end

        if isLow then
            card.bar:SetStatusBarColor(0.95, 0.65, 0.10)
        else
            card.bar:SetStatusBarColor(0.25, 0.78, 0.35)
        end
        card.bar:SetValue(math.min(1800000, w.expirationMs or 0))
    end
end

-- Update Alert Banner visibility, text, and pre-armed dedicated MH / OH secure buttons
local function RefreshAlertBanner()
    if not alertFrame then return end
    local s = VC.state
    local db = VenomcraftDB

    -- Always pre-arm BOTH dedicated secure buttons out of combat (even while hidden!)
    -- so slot 16 (MH) and slot 17 (OH) always work reliably in combat without attribute swaps.
    local mhSelID = VenomcraftCharDB.selectedMH
    local ohSelID = VenomcraftCharDB.selectedOH
    local mhCount = mhSelID and (s.bagCounts[mhSelID] or 0) or 0
    local ohCount = ohSelID and (s.bagCounts[ohSelID] or 0) or 0
    local mhEntry = mhSelID and D.BY_ITEM_ID[mhSelID]
    local ohEntry = ohSelID and D.BY_ITEM_ID[ohSelID]

    alertFrame.coatMHBtn.hasVial = (mhCount > 0)
    alertFrame.coatOHBtn.hasVial = (ohCount > 0)
    ApplySecurePoisonAttribute(alertFrame.coatMHBtn, mhSelID, 16)
    ApplySecurePoisonAttribute(alertFrame.coatOHBtn, ohSelID, 17)

    local isTest = (s.testAlertUntil and GetTime() < s.testAlertUntil)
    local suppressed = (db.suppressInRested and IsResting and IsResting()) or C.IsOnFlightPath()
    local isDead = UnitIsDeadOrGhost("player")
    local shouldShow = isTest or (db.alertVisible and s.missingCount > 0 and not suppressed and not isDead)

    if not InCombatLockdown() then
        if shouldShow then
            alertFrame:Show()
        else
            alertFrame:Hide()
        end
    end

    if not shouldShow then return end

    local mhMissing = (s.weapons.mh.status == "MISSING")
    local ohMissing = (s.weapons.oh.status == "MISSING")

    if isTest and s.missingCount == 0 then
        alertFrame.title:SetText("Missing Poison Alert (Preview)")
        alertFrame.sub:SetText("Click Coat MH or Coat OH to apply poisons.")
    elseif mhMissing and ohMissing then
        alertFrame.title:SetText("Both Weapons Missing Poison")
        alertFrame.sub:SetText("Click Coat MH or Coat OH to coat blades.")
    elseif mhMissing then
        alertFrame.title:SetText("Main Hand Missing Poison")
        alertFrame.sub:SetText("Your primary weapon has no active poison.")
    elseif ohMissing then
        alertFrame.title:SetText("Off Hand Missing Poison")
        alertFrame.sub:SetText("Your off-hand weapon has no active poison.")
    end

    -- Highlight whichever hand(s) need poison; softly dim already-coated hands (combat-safe)
    alertFrame.coatMHBtn:SetText(mhCount > 0 and "Coat MH" or "Codex")
    alertFrame.coatOHBtn:SetText(ohCount > 0 and "Coat OH" or "Codex")
    alertFrame.coatMHBtn:SetAlpha((mhMissing or isTest) and 1.0 or 0.45)
    alertFrame.coatOHBtn:SetAlpha((ohMissing or isTest) and 1.0 or 0.45)

    local iconEntry = (ohMissing and not mhMissing) and ohEntry or (mhEntry or ohEntry)
    if iconEntry then
        alertFrame.icon:SetTexture(C.GetItemIconByID(iconEntry.itemID) or iconEntry.icon)
    else
        alertFrame.icon:SetTexture("Interface\\Icons\\Trade_BrewPoison")
    end
end

-- Master HUD refresh
function H:Refresh()
    if not hudFrame then return end
    local s = VC.state
    local db = VenomcraftDB

    local shouldShowHud = db.hudVisible and (not db.onlyShowHudWhenMissing or s.missingCount > 0 or s.lowCount > 0)
    if not InCombatLockdown() then
        hudFrame:SetScale(db.hudScale or 1.0)
        if shouldShowHud then
            hudFrame:Show()
        else
            hudFrame:Hide()
        end
    end

    hudFrame.lockBtn:SetText(db.hudLocked and "L" or "U")

    local _, trainable = VC:GetUnlockCounts()
    local showDot = (trainable > 0) or (not s.poisonsUnlocked and s.level >= D.POISON_UNLOCK_LEVEL)
    hudFrame.notifDot:SetShown(showDot)

    RefreshWeaponCard(hudFrame.mhCard)
    RefreshWeaponCard(hudFrame.ohCard)
    RefreshAlertBanner()

    if minimapBtn then
        minimapBtn:SetShown(not db.minimapHidden)
    end
end

-- Hook Core callbacks
VC:RegisterCallback("INITIALIZE_UI", function()
    CreateHUDFrame()
    CreateAlertBanner()
    CreateMinimapButton()
    H:Refresh()
end)

VC:RegisterCallback("STATE_UPDATED", function()
    H:Refresh()
end)

VC:RegisterCallback("TICK_UPDATED", function()
    H:Refresh()
end)

VC:RegisterCallback("SETTINGS_CHANGED", function()
    H:Refresh()
end)

VC:RegisterCallback("RESET_POSITIONS", function()
    if hudFrame and not InCombatLockdown() then
        RestoreFramePoint(hudFrame, "hudPoint", { "CENTER", "UIParent", "CENTER", 0, -170 })
    end
    if alertFrame and not InCombatLockdown() then
        RestoreFramePoint(alertFrame, "alertPoint", { "TOP", "UIParent", "TOP", 0, -140 })
    end
end)

VC:RegisterCallback("COMBAT_CHANGED", function(inCombat)
    if not inCombat and pendingSecureUpdate then
        pendingSecureUpdate = false
        H:Refresh()
    end
end)

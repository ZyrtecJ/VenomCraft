-- Venomcraft: Rogue Poison, Race, Faction & Quest Database for WoW Forever
local ADDON_NAME, VC = ...

VC.Data = {}
local D = VC.Data

-- Core Poisons profession spell ID
D.POISONS_SKILL_SPELL_ID = 2842
D.LOCKPICKING_SKILL_SPELL_ID = 1804
D.POISON_UNLOCK_LEVEL = 20
D.LOCKPICKING_RECOMMENDED_SKILL = 70

-- Authentic World of Warcraft Blizzard UI color palette
D.THEME = {
    bgDark       = { 0.08, 0.08, 0.08, 0.90 },
    bgPanel      = { 0.06, 0.06, 0.06, 0.60 },
    bgCard       = { 0.10, 0.10, 0.10, 0.72 },
    bgCardHover  = { 0.18, 0.18, 0.18, 0.82 },
    borderGold   = { 0.78, 0.68, 0.42, 1.00 }, -- Subtle Blizzard bronze-gold
    borderMuted  = { 0.50, 0.50, 0.50, 0.85 }, -- Standard Blizzard tooltip steel/grey
    rogueGold    = { 1.00, 0.82, 0.00, 1.00 }, -- Blizzard GameFontNormal gold (#FFD100)
    venomGreen   = { 0.25, 0.78, 0.35, 1.00 }, -- Restrained Blizzard green
    warnAmber    = { 1.00, 0.68, 0.10, 1.00 }, -- Blizzard amber
    dangerRed    = { 0.85, 0.22, 0.20, 1.00 }, -- Restrained Blizzard crimson
    allianceBlue = { 0.25, 0.56, 0.90, 1.00 },
    hordeRed     = { 0.80, 0.20, 0.20, 1.00 },
    textPrimary  = { 0.96, 0.95, 0.92, 1.00 },
    textMuted    = { 0.66, 0.66, 0.66, 1.00 },
}

-- All 5 Rogue Poison Families and every rank (WoW Forever / Classic)
D.POISON_FAMILIES = {
    {
        key = "INSTANT",
        name = "Instant Poison",
        shortName = "Instant",
        role = "Direct Burst Damage",
        description = "Coats your weapon with a lethal toxin that strikes for immediate Nature damage. Scales with Attack Power in WoW Forever; ideal for leveling, trash, and fast kills.",
        icon = "Interface\\Icons\\Ability_Poisons",
        color = { 0.35, 0.92, 0.48 },
        hex = "|cff59eb7a",
        ranks = {
            { rank = 1, roman = "I",   name = "Instant Poison",     itemID = 6947,  enchantID = 323, spellIDs = { 8681, 8679 },  reqLevel = 20, reqSkill = 1,   reagents = "1x Dust of Decay, 1x Empty Vial" },
            { rank = 2, roman = "II",  name = "Instant Poison II",  itemID = 6949,  enchantID = 324, spellIDs = { 8686, 8685 },  reqLevel = 28, reqSkill = 65,  reagents = "2x Dust of Decay, 1x Leaded Vial" },
            { rank = 3, roman = "III", name = "Instant Poison III", itemID = 6950,  enchantID = 325, spellIDs = { 8691, 8688 },  reqLevel = 36, reqSkill = 120, reagents = "1x Dust of Deterioration, 1x Leaded Vial" },
            { rank = 4, roman = "IV",  name = "Instant Poison IV",  itemID = 8926,  enchantID = 623, spellIDs = { 11341, 11338 },reqLevel = 44, reqSkill = 175, reagents = "2x Dust of Deterioration, 1x Leaded Vial" },
            { rank = 5, roman = "V",   name = "Instant Poison V",   itemID = 8927,  enchantID = 624, spellIDs = { 11342, 11339 },reqLevel = 52, reqSkill = 225, reagents = "3x Dust of Deterioration, 1x Crystal Vial" },
            { rank = 6, roman = "VI",  name = "Instant Poison VI",  itemID = 8928,  enchantID = 625, spellIDs = { 11343, 11340 },reqLevel = 60, reqSkill = 275, reagents = "4x Dust of Deterioration, 1x Crystal Vial" },
        },
    },
    {
        key = "DEADLY",
        name = "Deadly Poison",
        shortName = "Deadly",
        role = "Stacking DoT (Bosses)",
        description = "Applies a stacking Nature damage-over-time toxin (up to 5 stacks). Scales with Attack Power in WoW Forever; excels on bosses and long sustained encounters.",
        icon = "Interface\\Icons\\Ability_Rogue_DualWeild",
        color = { 0.65, 0.90, 0.25 },
        hex = "|cffa6e640",
        ranks = {
            { rank = 1, roman = "I",  name = "Deadly Poison",    itemID = 2892,  enchantID = 7,    spellIDs = { 2835, 2823 },   reqLevel = 30, reqSkill = 80,  reagents = "1x Deathweed, 1x Leaded Vial" },
            { rank = 2, roman = "II", name = "Deadly Poison II", itemID = 2893,  enchantID = 8,    spellIDs = { 2837, 2824 },   reqLevel = 38, reqSkill = 135, reagents = "2x Deathweed, 1x Leaded Vial" },
            { rank = 3, roman = "III",name = "Deadly Poison III",itemID = 8984,  enchantID = 626,  spellIDs = { 11357, 11355 }, reqLevel = 46, reqSkill = 190, reagents = "3x Deathweed, 1x Crystal Vial" },
            { rank = 4, roman = "IV", name = "Deadly Poison IV", itemID = 8985,  enchantID = 627,  spellIDs = { 11358, 11356 }, reqLevel = 54, reqSkill = 245, reagents = "5x Deathweed, 1x Crystal Vial" },
            { rank = 5, roman = "V",  name = "Deadly Poison V",  itemID = 20844, enchantID = 2630, spellIDs = { 25347, 25351 }, reqLevel = 60, reqSkill = 300, reagents = "7x Deathweed, 1x Crystal Vial (AQ20 Manual / Trainer)" },
        },
    },
    {
        key = "CRIPPLING",
        name = "Crippling Poison",
        shortName = "Crippling",
        role = "Movement Slow (PvP / Control)",
        description = "Slows the target's movement speed significantly. Indispensable for PvP, kiting, and stopping humanoid enemies from fleeing into nearby packs.",
        icon = "Interface\\Icons\\Ability_PoisonSting",
        color = { 0.30, 0.78, 0.95 },
        hex = "|cff4dc7f2",
        ranks = {
            { rank = 1, roman = "I",  name = "Crippling Poison",    itemID = 3775, enchantID = 22,  spellIDs = { 3420, 3408 },   reqLevel = 20, reqSkill = 1,   reagents = "1x Essence of Pain, 1x Empty Vial" },
            { rank = 2, roman = "II", name = "Crippling Poison II", itemID = 3776, enchantID = 603, spellIDs = { 11400, 11202 }, reqLevel = 50, reqSkill = 215, reagents = "3x Essence of Agony, 1x Crystal Vial" },
        },
    },
    {
        key = "MINDNUMBING",
        name = "Mind-numbing Poison",
        shortName = "Mind-numb",
        role = "Caster Disruption",
        description = "Increases the enemy's spell casting time. Shuts down dangerous spellcasters in dungeons, raids, and PvP matchups.",
        icon = "Interface\\Icons\\Spell_Nature_NullifyDisease",
        color = { 0.74, 0.52, 0.98 },
        hex = "|cffbd85fa",
        ranks = {
            { rank = 1, roman = "I",   name = "Mind-numbing Poison",     itemID = 5237, enchantID = 35,  spellIDs = { 5763, 5760, 5761 },  reqLevel = 24, reqSkill = 35,  reagents = "1x Dust of Decay, 1x Essence of Pain, 1x Empty Vial" },
            { rank = 2, roman = "II",  name = "Mind-numbing Poison II",  itemID = 6951, enchantID = 23,  spellIDs = { 8694, 8693, 8692 },  reqLevel = 38, reqSkill = 135, reagents = "2x Dust of Decay, 2x Essence of Pain, 1x Leaded Vial" },
            { rank = 3, roman = "III", name = "Mind-numbing Poison III", itemID = 9186, enchantID = 643, spellIDs = { 11401, 11398, 11399 },reqLevel = 52, reqSkill = 230, reagents = "2x Dust of Deterioration, 2x Essence of Agony, 1x Crystal Vial" },
        },
    },
    {
        key = "WOUND",
        name = "Wound Poison",
        shortName = "Wound",
        role = "Anti-Healing Utility",
        description = "Inflicts damage and reduces all healing effects received by the target. Essential against healers and self-healing bosses or PvP foes.",
        icon = "Interface\\Icons\\INV_Misc_Herb_16",
        color = { 0.95, 0.42, 0.42 },
        hex = "|cfff26b6b",
        ranks = {
            { rank = 1, roman = "I",   name = "Wound Poison",     itemID = 10918, enchantID = 703, spellIDs = { 13220, 13218, 13219 }, reqLevel = 32, reqSkill = 95,  reagents = "1x Essence of Pain, 1x Deathweed, 1x Leaded Vial" },
            { rank = 2, roman = "II",  name = "Wound Poison II",  itemID = 10920, enchantID = 704, spellIDs = { 13228, 13225, 13222 }, reqLevel = 40, reqSkill = 150, reagents = "1x Essence of Pain, 2x Deathweed, 1x Leaded Vial" },
            { rank = 3, roman = "III", name = "Wound Poison III", itemID = 10921, enchantID = 705, spellIDs = { 13229, 13226, 13223 }, reqLevel = 48, reqSkill = 205, reagents = "1x Essence of Agony, 2x Deathweed, 1x Crystal Vial" },
            { rank = 4, roman = "IV",  name = "Wound Poison IV",  itemID = 10922, enchantID = 706, spellIDs = { 13230, 13227, 13224 }, reqLevel = 56, reqSkill = 260, reagents = "2x Essence of Agony, 2x Deathweed, 1x Crystal Vial" },
        },
    },
}

-- Fast lookup indexes built automatically on load
D.BY_ITEM_ID = {}
D.BY_ENCHANT_ID = {}
D.BY_SPELL_ID = {}
D.BY_NAME = {}
D.FAMILY_BY_KEY = {}

for _, fam in ipairs(D.POISON_FAMILIES) do
    D.FAMILY_BY_KEY[fam.key] = fam
    for _, r in ipairs(fam.ranks) do
        r.familyKey = fam.key
        r.familyName = fam.name
        r.shortName = fam.shortName
        r.icon = fam.icon
        r.color = fam.color
        r.hex = fam.hex
        r.spellID = r.spellIDs and r.spellIDs[1] or r.spellID
        D.BY_ITEM_ID[r.itemID] = r
        if r.enchantID then
            D.BY_ENCHANT_ID[r.enchantID] = r
        end
        if r.spellIDs then
            for _, sid in ipairs(r.spellIDs) do
                D.BY_SPELL_ID[sid] = r
            end
        elseif r.spellID then
            D.BY_SPELL_ID[r.spellID] = r
        end
        D.BY_NAME[r.name:lower()] = r
    end
end

-- Faction Metadata (Alliance & Horde)
D.FACTIONS = {
    Alliance = {
        name = "Alliance",
        color = D.THEME.allianceBlue,
        hex = "|cff3b94f5",
        crest = "Interface\\TargetingFrame\\UI-PVP-Alliance",
        hubCity = "Stormwind City (SI:7, Old Town)",
        masterTrainer = { name = "Master Mathias Shaw", zone = "Stormwind City", mapID = 1453, x = 75.8, y = 59.8 },
        hubVendor = { name = "Jasper Fel", zone = "Stormwind City (Old Town)", mapID = 1453, x = 75.4, y = 59.2 },
        completionQuestIDs = { 2359, 2607 },
    },
    Horde = {
        name = "Horde",
        color = D.THEME.hordeRed,
        hex = "|cffdc3838",
        crest = "Interface\\TargetingFrame\\UI-PVP-Horde",
        hubCity = "Orgrimmar (Cleft of Shadow)",
        masterTrainer = { name = "Shenthul", zone = "Orgrimmar", mapID = 1454, x = 43.1, y = 53.5 },
        hubVendor = { name = "Rekkul", zone = "Orgrimmar (Cleft of Shadow)", mapID = 1454, x = 42.6, y = 53.4 },
        completionQuestIDs = { 2480, 2478 },
    },
}

-- Race-specific Rogue Trainers, Poison Vendors, Home Cities & Rogue Tips
D.RACES = {
    Human = {
        displayName = "Human",
        homeCity = "Stormwind City",
        quarter = "Old Town — SI:7 Headquarters",
        trainer = { name = "Osborne the Night Man", zone = "Stormwind City", mapID = 1453, x = 74.6, y = 52.8 },
        vendor  = { name = "Jasper Fel", zone = "Stormwind City", mapID = 1453, x = 75.4, y = 59.2 },
        tip = "Stormwind is right on your doorstep! Mathias Shaw (SI:7) starts your level 20 Poisons quest directly in Old Town, and Sword/Mace Specialization boosts weapon hit & poison uptime.",
    },
    Dwarf = {
        displayName = "Dwarf",
        homeCity = "Ironforge",
        quarter = "Forlorn Cavern",
        trainer = { name = "Ormyr Flinteye", zone = "Ironforge", mapID = 1455, x = 52.8, y = 14.8 },
        vendor  = { name = "Tynnus Venomsprout", zone = "Ironforge", mapID = 1455, x = 52.6, y = 14.4 },
        tip = "Take the Deeprun Tram from Ironforge straight to Stormwind at level 20 to meet Mathias Shaw. Stoneform lets you cleanse enemy poisons and bleeds in PvP or towers!",
    },
    Gnome = {
        displayName = "Gnome",
        homeCity = "Ironforge",
        quarter = "Forlorn Cavern",
        trainer = { name = "Hulfgar / Ormyr Flinteye", zone = "Ironforge", mapID = 1455, x = 52.8, y = 14.8 },
        vendor  = { name = "Tynnus Venomsprout", zone = "Ironforge", mapID = 1455, x = 52.6, y = 14.4 },
        tip = "Ride the Deeprun Tram to Stormwind at level 20 to begin Klaven's Tower. Escape Artist pairs great with Crippling Poison to control fights.",
    },
    NightElf = {
        displayName = "Night Elf",
        homeCity = "Darnassus",
        quarter = "Craftsmen's Terrace",
        trainer = { name = "Syurna", zone = "Darnassus", mapID = 1457, x = 36.8, y = 21.8 },
        vendor  = { name = "Androd Fadran", zone = "Darnassus", mapID = 1457, x = 31.8, y = 16.4 },
        tip = "At level 20, sail from Auberdine to Menethil Harbor and travel to Stormwind for Mathias Shaw's Poisons chain. Shadowmeld enhances stealth inside Klaven's Tower!",
    },
    Orc = {
        displayName = "Orc",
        homeCity = "Orgrimmar",
        quarter = "Cleft of Shadow",
        trainer = { name = "Shenthul", zone = "Orgrimmar", mapID = 1454, x = 43.1, y = 53.5 },
        vendor  = { name = "Rekkul", zone = "Orgrimmar", mapID = 1454, x = 42.6, y = 53.4 },
        tip = "Shenthul waits right in Orgrimmar's Cleft of Shadow to start The Shattered Salute at level 20! Blood Fury's Attack Power boost also scales Instant & Deadly Poison damage in WoW Forever.",
    },
    Troll = {
        displayName = "Troll",
        homeCity = "Orgrimmar",
        quarter = "Cleft of Shadow",
        trainer = { name = "Ormok", zone = "Orgrimmar", mapID = 1454, x = 43.8, y = 53.2 },
        vendor  = { name = "Rekkul", zone = "Orgrimmar", mapID = 1454, x = 42.6, y = 53.4 },
        tip = "Head to Shenthul in Orgrimmar at level 20 for your Poison chain. Berserking increases attack speed, rapidly proccing Instant & Deadly Poisons!",
    },
    Scourge = {
        displayName = "Undead",
        homeCity = "Undercity",
        quarter = "The Rogues' Quarter",
        trainer = { name = "Miles Dexter", zone = "Undercity", mapID = 1458, x = 85.0, y = 75.4 },
        vendor  = { name = "Ezekiel Graves", zone = "Undercity", mapID = 1458, x = 75.6, y = 51.6 },
        tip = "Take the zeppelin outside Undercity to Orgrimmar at level 20 to begin Shenthul's chain, then return to Hillsbrad Foothills (right south of Undercity!) for Serge Hinott's final turn-in.",
    },
    BloodElf = {
        displayName = "Blood Elf",
        homeCity = "Silvermoon City",
        quarter = "Murder Row",
        trainer = { name = "Zelanis", zone = "Silvermoon City", mapID = 1954, x = 79.4, y = 52.0 },
        vendor  = { name = "Sleyin", zone = "Silvermoon City", mapID = 1954, x = 82.0, y = 54.0 },
        tip = "Use the Orb of Translocation to Undercity and take the zeppelin to Orgrimmar to meet Shenthul at level 20.",
    },
    Goblin = {
        displayName = "Goblin",
        homeCity = "Orgrimmar",
        quarter = "Cleft of Shadow",
        trainer = { name = "Shenthul", zone = "Orgrimmar", mapID = 1454, x = 43.1, y = 53.5 },
        vendor  = { name = "Rekkul", zone = "Orgrimmar", mapID = 1454, x = 42.6, y = 53.4 },
        tip = "Visit Shenthul in Orgrimmar's Cleft of Shadow at level 20 to unlock Poisons, and enjoy vendor discounts on poison vials and reagents!",
    },
}

-- Faction-Specific Poison Unlock Quest Chains
D.QUEST_CHAINS = {
    Alliance = {
        {
            step = 1,
            title = "Unlock Lockpicking & Reach Skill 70+",
            questIDs = { 2282, 2281 }, -- Alther's Mill / Redridge Rendezvous
            isLockpickingStep = true,
            minLevel = 16,
            npc = "Renzik \"The Shiv\" / Lucius",
            zone = "Stormwind City -> Lakeshire (Redridge)",
            mapID = 1453,
            x = 75.6,
            y = 59.6,
            summary = "Complete your level 16 Lockpicking quest (Alther's Mill) and practice on lockboxes until Lockpicking is at least 70 before attempting Klaven's Tower.",
            tip = "Buy Thieves' Tools from Jasper Fel (SI:7). Practice boxes at Alther's Mill in Redridge easily get you to 75+.",
        },
        {
            step = 2,
            title = "Mathias and the Defias",
            questIDs = { 2360 },
            minLevel = 20,
            npc = "Master Mathias Shaw",
            zone = "Stormwind City (SI:7, Old Town)",
            mapID = 1453,
            x = 75.8,
            y = 59.8,
            summary = "Speak with Master Mathias Shaw inside SI:7 at level 20 to receive your covert mission to meet Agent Kearnen in Westfall.",
            tip = "Agent Kearnen hides behind a broken wall just southeast of Sentinel Hill, overlooking Klaven's Tower.",
        },
        {
            step = 3,
            title = "Klaven's Tower",
            questIDs = { 2359 },
            minLevel = 20,
            npc = "Agent Kearnen",
            zone = "Westfall (Southeast of Sentinel Hill)",
            mapID = 1436,
            x = 68.5,
            y = 70.1,
            summary = "Stealth to the Malformed Defias Drone outside the tower and Pick Pocket the Defias Tower Key. Ascend the tower, defeat or Sap guards, and Lockpick the Duskwood Chest at the top.",
            tip = "Opening the chest inflicts Touch of Zanzil (a 7-day poison preventing Stealth). Bring a Swiftness Potion or Sprint out cleanly and return to Mathias Shaw!",
        },
        {
            step = 4,
            title = "The Touch of Zanzil",
            questIDs = { 2607 },
            minLevel = 20,
            npc = "Doc Mixilpixil",
            zone = "Stormwind City (Barracks Cellar)",
            mapID = 1453,
            x = 77.6,
            y = 70.6,
            summary = "After returning Klaven Mortwake's Journal to Mathias Shaw, descend into the Stormwind Barracks cellar so Doc Mixilpixil can cure Zanzil's poison and finalize your Poisons skill.",
            tip = "Once complete, open your Professions tab (P) for Poisons, grab Thistle Tea, and train Instant & Crippling Poison from your Rogue Trainer!",
        },
    },
    Horde = {
        {
            step = 1,
            title = "Unlock Lockpicking & Reach Skill 70+",
            questIDs = { 2381, 2382 }, -- Plundering the Plunderers / Wrenix of Ratchet
            isLockpickingStep = true,
            minLevel = 16,
            npc = "Shenthul -> Wrenix the Wretched",
            zone = "Orgrimmar -> Ratchet (The Barrens)",
            mapID = 1413,
            x = 63.0,
            y = 36.4,
            summary = "Complete your level 16 Lockpicking quest in Ratchet and train Lockpicking to at least 70+ on the Pirate Ship lockboxes south of Ratchet.",
            tip = "The Buccaneer's Strongboxes inside the ship south of Ratchet respawn quickly and take you right past 75 Lockpicking.",
        },
        {
            step = 2,
            title = "The Shattered Salute",
            questIDs = { 2460 },
            minLevel = 20,
            npc = "Shenthul",
            zone = "Orgrimmar (Cleft of Shadow)",
            mapID = 1454,
            x = 43.1,
            y = 53.5,
            summary = "Speak with Shenthul at level 20, target him, and type /salute to prove yourself to the Shattered Hand.",
            tip = "Make sure Shenthul is actively targeted before typing /salute!",
        },
        {
            step = 3,
            title = "Deep Cover",
            questIDs = { 2458 },
            minLevel = 20,
            npc = "Shenthul -> Taskmaster Fizzule",
            zone = "The Barrens (Sludge Fen Tower)",
            mapID = 1413,
            x = 55.4,
            y = 5.6,
            summary = "Travel northeast of Crossroads to the Venture Co. tower. Stand near Taskmaster Fizzule, fire your Flare Gun TWICE, then target Fizzule and /salute.",
            tip = "Wait until Fizzule turns friendly/yellow before walking right up to him. Do not attack him!",
        },
        {
            step = 4,
            title = "Mission: Possible But Not Probable",
            questIDs = { 2478 },
            minLevel = 20,
            npc = "Taskmaster Fizzule",
            zone = "The Barrens (Venture Co. Tower)",
            mapID = 1413,
            x = 54.8,
            y = 5.8,
            summary = "Clear the tower, Pick Pocket Silixiz's Tower Key, defeat Grand Foreman Puzik Gallywix for his head, and Lockpick his chest (70+ skill) for the Zanzil Cache.",
            tip = "Return to Shenthul in Orgrimmar to claim Recipe: Thistle Tea and begin the final cure step.",
        },
        {
            step = 5,
            title = "Hinott's Assistance",
            questIDs = { 2480, 2479 },
            minLevel = 20,
            npc = "Serge Hinott",
            zone = "Hillsbrad Foothills (Tarren Mill)",
            mapID = 1424,
            x = 61.6,
            y = 19.2,
            summary = "Take the zeppelin to Undercity and ride south to Tarren Mill. Speak with Serge Hinott to cure the Touch of Zanzil and officially unlock your Poisons skill!",
            tip = "After curing the poison, open your Professions tab (P) for Poisons and train Instant & Crippling Poison from any Rogue Trainer.",
        },
    },
}

-- Helper to get player race profile safely (with clean fallback for unknown races)
function D.GetRaceInfo(raceFile, raceDisplay, faction)
    local info = D.RACES[raceFile]
    if info then
        return info
    end
    local f = D.FACTIONS[faction] or D.FACTIONS.Alliance
    return {
        displayName = raceDisplay or raceFile or "Rogue",
        homeCity = f.hubCity,
        quarter = "Rogue Quarter",
        trainer = f.masterTrainer,
        vendor = f.hubVendor,
        tip = "Visit your faction's Rogue Quarter at level 20 to begin your Poisons unlock chain and stock up on vials and reagents.",
    }
end

local L = AtlasLoot.L
local category = "AtlasLootItems"
local sources = AtlasLoot_Data.AtlasLootSources

-- All quest IDs in this file refer to https://octowow.st/db/?quest=<id>.
local function registerRewards(page, zone, zoneKey, previousPage, quests)
    local label = L["Quest Rewards"]
    local zoneLabel = L[zone]
    local rows = {}
    local slot = 1

    for _, quest in ipairs(quests) do
        local name, faction, minimum, choice, rewards, class = unpack(quest)
        local requirements = L[faction]
        if class then
            requirements = requirements..", "..L[class]
        end
        local subtitle = requirements..", "..minimum.."+"
        if choice then
            subtitle = subtitle.." - "..L["Choose one"]
        end

        -- Keep the heading with its rewards when moving to the right column.
        if slot <= 15 and slot + table.getn(rewards) > 15 then
            slot = 16
        end
        local heading = quest.heading or name
        table.insert(rows, { slot, 0, "", "=q6="..heading, "=ds="..subtitle })
        slot = slot + 1

        local source = zoneLabel.." - "..L["Quest Reward"].." - "..name
            .." ("..requirements..", "..L["Level:"].." "..minimum.."+)"
        for _, reward in ipairs(rewards) do
            local id, icon, text, detail = unpack(reward)
            table.insert(rows, { slot, id, icon, text, detail })
            sources[id] = source
            slot = slot + 1
        end
    end

    AtlasLoot_Data[category][page] = rows
    AtlasLoot_TableNames[page] = { zoneLabel.." - "..label, category, AtlasLoot_TableNames[previousPage][3] }
    AtlasLoot_TableNamesBoss[zone][page] = { label, category }
    table.insert(AtlasLoot_HewdropDown_SubTables[zoneKey], { label, page })

    local navigation = AtlasLoot_ButtonRegistry[previousPage]
    AtlasLoot_ButtonRegistry[page] = { Prev_Page = previousPage, Back_Page = navigation.Back_Page }
    navigation.Next_Page = page
end

registerRewards("FMHQuestRewards", "Frostmane Hollow", "FrostmaneHollow", "FMHHailar", {
    -- 42007
    { "The Shattered Disc", "Alliance", 10, false, {
        { 136, "INV_Misc_Lantern_01", "=q2=Archaeologist's Lantern", "=ds=#s15#" },
    } },
    -- 42008
    { "The Finest Pelt", "Alliance", 10, false, {
        { 158, "INV_Misc_Cape_05", "=q2=Thalassian Silk Cape", "=ds=#s4#" },
    } },
    -- 42039
    { "Chieftain Ubukaz", "Alliance", 8, true, {
        { 42323, "INV_Bracer_03", "=q2=Heavy Chain Bracers", "=ds=#s8#, #a3#" },
        { 42324, "INV_Belt_04", "=q2=Sash of Illumination", "=ds=#s10#, #a1#" },
        { 42325, "INV_Misc_Pelt_Bear_02", "=q2=Deep-Thread Shawl", "=ds=#s4#" },
    } },
})

registerRewards("BFDQuestRewards", "Blackfathom Deeps", "BlackfathomDeeps", "BFDTrash", {
    -- 971
    { "Knowledge in the Deeps", "Alliance", 10, false, {
        { 6743, "INV_Jewelry_Ring_08", "=q2=Sustaining Ring", "=ds=#s13#" },
    } },
    -- 1199
    { "Twilight Falls", "Alliance", 20, false, {
        { 6998, "INV_Boots_05", "=q2=Nimbus Boots", "=ds=#s12#, #a1#" },
        { 7000, "INV_Belt_04", "=q2=Heartwood Girdle", "=ds=#s10#, #a2#" },
    } },
    -- 1200, 6561
    { "Blackfathom Villainy", "Both factions", 18, true, {
        { 7001, "INV_Wand_04", "=q3=Gravestone Scepter", "=ds=#w12#" },
        { 7002, "INV_Shield_02", "=q3=Arctic Buckler", "=ds=#h4#, #w8#" },
    } },
    -- 1275
    { "Researching the Corruption", "Alliance", 18, true, {
        { 7003, "INV_Bracer_06", "=q2=Beetle Clasps", "=ds=#s8#, #a3#" },
        { 7004, "INV_Misc_Cape_18", "=q2=Prelacy Cape", "=ds=#s4#" },
    } },
    -- 6565
    { "Allegiance to the Old Gods", "Horde", 17, true, {
        { 17694, "INV_Jewelry_Ring_02", "=q2=Band of the Fist", "=ds=#s13#" },
        { 17695, "INV_Shoulder_09", "=q2=Chestnut Mantle", "=ds=#s3#, #a1#" },
    } },
    -- 41812
    { "The Moonshrine Ruins", "Both factions", 18, false, {
        { 41919, "INV_Jewelry_Ring_12", "=q2=Starbloom Ring", "=ds=#s13#" },
    } },
})

registerRewards("WHCQuestRewards", "Windhorn Canyon", "WindhornCanyon", "WHCChieftan", {
    -- 41977
    { "Relics of the Windhorn Tribe", "Horde", 20, false, {
        { 42263, "INV_Jewelry_Necklace_14", "=q2=Sagh's Pendant", "=ds=#s2#" },
    } },
    -- 41978
    { "The Wrath of Malgan", "Horde", 20, true, {
        { 42264, "INV_Chest_Plate16", "=q2=Hauberk of Bloodshed", "=ds=#s5#, #a3#" },
        { 42265, "INV_Misc_Cape_17", "=q2=Cloudtotem Cloak", "=ds=#s4#" },
    } },
    -- 41982
    { "Destroy the Deathtotem", "Horde", 24, true, {
        { 42268, "INV_Belt_12", "=q3=Bloodhoof Sash", "=ds=#s10#, #a1#" },
        { 42269, "INV_Bracer_17", "=q3=Stormhoof Shackles", "=ds=#s8#, #a3#" },
        { 42270, "INV_Boots_Cloth_08", "=q3=Stonemane Boots", "=ds=#s12#, #a2#" },
    } },
    -- 41939
    { "Vortalus’ Edict", "Horde", 20, true, {
        { 58127, "INV_Mace_01", "=q2=Hammer of Earthfury", "=ds=#h3#, #w6#" },
        { 58128, "INV_Axe_04", "=q2=Axe of Raging Winds", "=ds=#h2#, #w1#" },
        { 58129, "INV_Weapon_ShortBlade_27", "=q2=Claw of Tempered Fire", "=ds=#h3#, #w13#" },
    }, "Shaman" },
})

registerRewards("DMRQuestRewards", "Dragonmaw Retreat", "DragonmawRetreat", "DMRTrash", {
    -- 41749
    { "Stone Golem Salvage", "Both factions", 22, true, {
        { 41826, "INV_Belt_03", "=q2=Mosshide Cinch", "=ds=#s10#, #a2#" },
        { 41827, "INV_Gauntlets_18", "=q2=Fenwater Gloves", "=ds=#s9#, #a1#" },
        { 41828, "INV_Bracer_12", "=q2=Mosschain Bracers", "=ds=#s8#, #a3#" },
    } },
    -- 41750
    { "Gowlfang's Defeat", "Both factions", 20, false, {
        { 41830, "INV_Belt_17", "=q2=Mosshide Ring", "=ds=#s13#" },
    } },
    -- 41751
    { "The Dragonmaw Brood", "Both factions", 24, true, {
        { 41831, "INV_Weapon_ShortBlade_25", "=q3=Runebound Dagger", "=ds=#h3#, #w4#" },
        { 41832, "INV_Belt_04", "=q3=Flameweave Sash", "=ds=#s10#, #a1#" },
        { 41833, "INV_Bracer_02", "=q3=Cuffs of Burning Rage", "=ds=#s8#, #a3#" },
    } },
    -- 41753
    { "A Blaze Unending", "Horde", 24, false, {
        { 41836, "INV_Jewelry_Necklace_15", "=q3=Ancient Flame Pendant", "=ds=#s2#" },
    } },
    -- 41755
    { "The Redbrand Lie", "Alliance", 22, true, {
        { 41838, "INV_Pants_09", "=q2=Gravelweave Pantaloons", "=ds=#s11#, #a1#" },
        { 41839, "INV_Shield_05", "=q2=Defender of Dorgal", "=ds=#h4#, #w8#" },
        { 41840, "INV_Belt_04", "=q2=Gemlaced Sash", "=ds=#s10#, #a2#" },
    } },
    -- 41757
    { "Blackheart's Demise", "Alliance", 23, true, {
        { 41842, "INV_Boots_Plate_09", "=q3=Menethil Greaves", "=ds=#s12#, #a3#" },
        { 41843, "INV_Misc_Cape_18", "=q3=Stoutheart Shawl", "=ds=#s4#" },
        { 41844, "INV_Bracer_07", "=q3=Torwyll's Cuffs", "=ds=#s8#, #a2#" },
    } },
})

registerRewards("TCGQuestRewards", "The Crescent Grove", "TheCrescentGrove", "TCGTrash", {
    -- 40090
    { "The Unwise Elders", "Both factions", 32, false, {
        { 60179, "INV_Jewelry_Ring_12", "=q3=Grol's Band", "=ds=#s13#" },
    } },
    -- 40091
    { "The Crescent Grove", "Alliance", 32, true, {
        { 60180, "INV_Chest_Chain_12", "=q3=Sentinel Chain", "=ds=#s5#, #a3#" },
        { 60181, "INV_Misc_Cape_09", "=q3=Groveweave Cloak", "=ds=#s4#" },
        { 60182, "INV_Shoulder_05", "=q3=Epaulets of Forest Wisdom", "=ds=#s3#, #a1#" },
        { 60183, "INV_Helmet_32", "=q3=Bushstalker Mask", "=ds=#s1#, #a2#" },
    } },
    -- 40147
    { "Rooting Out Evil", "Horde", 26, true, {
        { 60213, "INV_Chest_Chain_07", "=q3=Outrider Chain", "=ds=#s5#, #a3#" },
        { 60214, "INV_Misc_Cape_18", "=q3=Strongwind Cloak", "=ds=#s4#" },
        { 60215, "INV_Shoulder_04", "=q3=Foreststrider Spaulders", "=ds=#s3#, #a2#" },
        { 60216, "INV_Helmet_15", "=q3=Hat of Forest Medicine", "=ds=#s1#, #a1#" },
    } },
})

registerRewards("SWRQuestRewards", "Stormwrought Ruins", "StormwroughtRuins", "SWRTrashOctoExtra", {
    -- 41760
    { "Skull And Bones", "Both factions", 28, false, {
        { 58073, "INV_Misc_Rune_01", "=q2=Grahan Family Seal", "=ds=#s14#" },
    } },
    -- 41787
    { "Heart of Darkness", "Both factions", 32, true, {
        { 58080, "INV_Drink_03", "=q3=Rufus' Trusty Tankard", "=ds=#h1#, #w6#" },
        { 58081, "INV_Weapon_ShortBlade_14", "=q3=Kinrial's Scalpel", "=ds=#h1#, #w4#" },
        { 58082, "INV_Misc_Book_11", "=q3=Noppsy's Compendium", "=ds=#s15#" },
        { 58083, "INV_Weapon_Rifle_02", "=q3=Nippsy's Precision Rifle", "=ds=#w5#" },
    } },
    -- 41814
    { "The Late Duke Balor", "Both factions", 28, true, {
        { 58261, "INV_Misc_Horn_01", "=q3=Drinking Halfhorn", "=ds=#s14#" },
        { 58262, "INV_Sword_39", "=q3=Enchanted Glass Kopis", "=ds=#h1#, #w10#" },
    } },
    -- 41841
    { "Artifact of the Dark Lady", "Horde", 32, true, {
        { 58277, "INV_Wand_06", "=q2=Lady Winter's Touch", "=ds=#w12#" },
        { 58278, "INV_Belt_35", "=q2=Ring of Judgement", "=ds=#s13#" },
    } },
    -- 41842
    { "Antiquities", "Alliance", 29, true, {
        { 58279, "INV_Weapon_ShortBlade_27", "=q2=Antiquated Slasher", "=ds=#h3#, #w13#" },
        { 58280, "INV_Chest_Chain_07", "=q2=Chainmail of Many Pockets", "=ds=#s5#, #a3#" },
    } },
    -- 41844
    { "The Dead Can’t Complain", "Both factions", 28, false, {
        { 58281, "INV_ThrowingKnife_03", "=q2=Trusty Goblin Shiv", "=ds=#w11#" },
    } },
    -- 41879
    { "Crystal Clear Impression", "Both factions", 34, false, {
        { 41980, "INV_Jewelry_Necklace_12", "=q2=Slatebeard Amulet", "=ds=#s2#" },
    } },
})

registerRewards("HQQuestRewards", "Hateforge Quarry", "HateforgeQuarry", "HQTrash", {
    -- 40463
    { "The True High Foreman", "Both factions", 45, true, {
        { 60665, "BTNHarbingerRing", "=q3=Deepblaze Signet", "=ds=#s13#" },
        { 60666, "INV_Boots_07", "=q3=Sternrock Trudgers", "=ds=#s12#, #a2#" },
        { 60667, "INV_Pants_12", "=q3=Firepike's Lucky Trousers", "=ds=#s11#, #a1#" },
    } },
    -- 40468
    { "Miners Union Mutiny II", "Both factions", 45, false, {
        { 60673, "INV_Bracer_14", "=q2=Cuffs of Justice", "=ds=#s8#, #a4#" },
    } },
    -- 40489
    { "Assaulting Hateforge", "Alliance", 45, true, {
        { 60694, "INV_Crown_01", "=q3=Crown of Grobi", "=ds=#s1#, #a3#" },
        { 60695, "INV_Jewelry_Ring_43", "=q3=Sigil of Heritage", "=ds=#s13#" },
        { 60696, "INV_Hammer_04", "=q3=Rubyheart Mallet", "=ds=#h1#, #w6#" },
    } },
    -- 40490
    { "Rumors of Hateforge Brew", "Alliance", 45, false, {
        { 60699, "INV_Gauntlets_15", "=q2=Varlag's Clutches", "=ds=#s9#, #a2#" },
    } },
    -- 40504
    { "Of New and Old IV", "Horde", 45, true, {
        { 60734, "INV_Weapon_ShortBlade_05", "=q3=Blade of the Warleader", "=ds=#h3#, #w10#" },
        { 60735, "BTNEmptyAmulet", "=q3=Obsidian Gem Choker", "=ds=#s2#" },
        { 60736, "INV_Helmet_10", "=q3=Battlemaster Helm", "=ds=#s1#, #a4#" },
    } },
    -- 40539
    { "Hunting Engineer Figgles", "Horde", 48, true, {
        { 60771, "INV_Gauntlets_18", "=q2=Pyrehand Gloves", "=ds=#s9#, #a1#" },
        { 60772, "INV_Misc_Cape_04", "=q2=Fur of Navakesh", "=ds=#s4#" },
        { 60773, "INV_Mace_12", "=q2=Blackrock Authority", "=ds=#h1#, #w6#" },
        { 60774, "INV_Belt_03", "=q2=Girdle of Galron", "=ds=#s10#, #a3#" },
    } },
})

registerRewards("SWVQuestRewards", "Stormwind Vault", "StormwindVault", "SWVTrash", {
    -- 40425
    { "The Tome of Arcane Intricacies and Magical Phenomenon IX", "Alliance", 58, false, {
        { 60622, "INV_Jewelry_Ring_48Naxxramas", "=q3=Ring of the Academy", "=ds=#s13#" },
    }, heading = "The Tome of Arcane Intricacies" },
    -- 40427, 41139
    { "Ending Arc'Tiras", "Both factions", 58, true, {
        { 60624, "INV_Weapon_Crossbow_03", "=q3=Goldplated Royal Crossbow", "=ds=#w3#" },
        { 60625, "INV_Gauntlets_04", "=q3=Golden Gauntlets of Stormwind", "=ds=#s9#, #a4#" },
        { 60626, "INV_Belt_07", "=q3=Regal Goldthreaded Sash", "=ds=#s10#, #a1#" },
    } },
})

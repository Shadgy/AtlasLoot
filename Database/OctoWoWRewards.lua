local L = AtlasLoot.L
local eventCategory = "AtlasLootWorldEvents"
local questCategory = "AtlasLootItems"
local octoMenu = "OCTOMENU"
local octoQuestMenu = "OCTOQUESTREWARDSMENU"
local sources = AtlasLoot_Data.AtlasLootSources

-- The source strings are shared by the loot page, search results, and item links.
-- Retain entries already supplied by other pages when adding another source.
local additionalSources = {}

local function addSource(id, headline, detail)
    local source = headline
    if detail and detail ~= "" then
        source = source.." - "..detail
    end
    local recorded = additionalSources[id]
    if not recorded then
        recorded = {}
        additionalSources[id] = recorded
    end
    if recorded[source] or sources[id] == source then
        return
    end
    recorded[source] = true
    sources[id] = sources[id] and sources[id].."\n"..source or source
end

local function registerMenuLink(menu, slot, target, icon, name)
    table.insert(AtlasLoot_Data.MENUS[menu], { slot, target, icon, name })
end

-- Like existing loot pages, each column has 15 slots. Keep a heading and its
-- rewards in the same column, even when that moves the group to another page.
local function registerPages(category, page, title, backPage, groups, previousPage)
    local rows = {}
    local pageNumber, slot = 1, 1
    local key = page
    local parent = AtlasLoot_TableNames[backPage][1]

    local function savePage()
        AtlasLoot_Data[category][key] = rows
        local label = pageNumber > 1 and title.." ("..pageNumber..")" or title
        AtlasLoot_TableNames[key] = { label, category, parent }
        AtlasLoot_ButtonRegistry[key] = { Prev_Page = previousPage, Back_Page = backPage }
        if previousPage then
            AtlasLoot_ButtonRegistry[previousPage].Next_Page = key
        end
    end

    for _, group in ipairs(groups) do
        local name, requirement, headline, items = unpack(group)
        local groupSize = table.getn(items) + 1
        if slot <= 15 and slot + groupSize - 1 > 15 then
            slot = 16
        end
        if slot + groupSize - 1 > 30 then
            savePage()
            previousPage = key
            pageNumber = pageNumber + 1
            key = page.."Page"..pageNumber
            rows = {}
            slot = 1
        end

        table.insert(rows, { slot, 0, "", "=q6="..name, "=ds="..(requirement or "") })
        slot = slot + 1
        for _, item in ipairs(items) do
            local id, icon, text, description, sourceDetail = unpack(item)
            table.insert(rows, { slot, id, icon, text, "=ds="..description })
            if sourceDetail ~= false then
                addSource(id, headline, sourceDetail)
            end
            slot = slot + 1
        end
    end
    savePage()
end

local function questGroup(name, faction, level, choice, items, class, requirement)
    local requirements = L[faction]
    if class then
        requirements = requirements..", "..L[class]
    end
    if level and level > 0 then
        requirements = requirements..", "..level.."+"
    end
    if requirement then
        requirements = requirements..", "..requirement
    end
    local rewardType = choice and " - "..L["Choose one"] or ""
    return { name, requirements..rewardType,
        L["Quest Reward"].." - "..name.." ("..requirements..rewardType..")", items }
end

AtlasLoot_Data.MENUS[octoQuestMenu] = {}
AtlasLoot_TableNames[octoQuestMenu] = { L["Quest Rewards"], "MENUS", L["OctoWoW"] }
AtlasLoot_ButtonRegistry[octoQuestMenu] = { Back_Page = octoMenu }
registerMenuLink(octoMenu, 7, octoQuestMenu, "INV_Scroll_03", L["Quest Rewards"])
table.insert(AtlasLoot_HewdropDown[1][octoMenu], { { L["Quest Rewards"], octoQuestMenu } })

local function registerQuestZone(slot, page, zone, groups)
    registerMenuLink(octoQuestMenu, slot, page, "INV_Misc_Book_04", zone)
    registerPages(questCategory, page, zone.." - "..L["Quest Rewards"], octoQuestMenu, groups)
end

-- Quest IDs and reward choices follow the public OctoWoW database.
-- https://octowow.st/db/?quest=<id>

registerQuestZone(1, "OctoZoneRewards1584", "Blackrock Depths", {
    -- 3907
    questGroup("Disharmony of Fire", "Horde", 48, true, {
        { 12113, "INV_Misc_Cape_08", "=q2=Sunborne Cape", "#s4#" },
        { 12114, "INV_Gauntlets_17", "=q2=Nightfall Gloves", "#s9#, #a2#" },
        { 12112, "INV_Bracer_17", "=q2=Crypt Demon Bracers", "#s8#, #a3#" },
        { 12115, "INV_Belt_34", "=q2=Stalwart Clutch", "#s10#, #a4#" },
    }),
    -- 4004
    questGroup("The Princess Saved?", "Horde", 48, true, {
        { 12544, "INV_Jewelry_Ring_05", "=q3=Thrall's Resolve", "#s13#" },
        { 12545, "INV_Jewelry_Ring_05", "=q3=Eye of Orgrimmar", "#s13#" },
    }),
    -- 4024
    questGroup("A Taste of Flame", "Both factions", 52, true, {
        { 12066, "INV_Misc_Cape_02", "=q2=Shaleskin Cape", "#s4#" },
        { 12082, "INV_Shoulder_16", "=q2=Wyrmhide Spaulders", "#s3#, #a2#" },
        { 12083, "INV_Belt_11", "=q2=Valconian Sash", "#s10#, #a1#" },
    }),
    -- 4063
    questGroup("The Rise of the Machines", "Horde", 52, true, {
        { 12109, "INV_Shoulder_02", "=q2=Azure Moon Amice", "#s3#, #a1#" },
        { 12110, "INV_Misc_Cape_16", "=q2=Raincaster Drape", "#s4#" },
        { 12108, "INV_Chest_Chain_16", "=q2=Basaltscale Armor", "#s5#, #a3#" },
        { 12111, "INV_Gauntlets_26", "=q2=Lavaplate Gauntlets", "#s9#, #a4#" },
    }),
    -- 4126
    questGroup("Hurley Blackbreath", "Alliance", 50, false, {
        { 12003, "INV_Drink_05", "=q1=Dark Dwarven Lager", "x10" },
    }),
    -- 4126
    questGroup("Hurley Blackbreath", "Alliance", 50, true, {
        { 11964, "INV_Mace_08", "=q2=Swiftstrike Cudgel", "#h3#, #w6#" },
        { 12000, "INV_Axe_02", "=q2=Limb Cleaver", "#h2#, #w1#" },
    }),
    -- 4132
    questGroup("Operation: Death to Angerforge", "Horde", 52, false, {
        { 12059, "INV_Jewelry_Amulet_03", "=q3=Conqueror's Medallion", "#s2#" },
    }),
    -- 4134
    questGroup("Lost Thunderbrew Recipe", "Horde", 50, false, {
        { 3928, "INV_Potion_53", "=q1=Superior Healing Potion", "x5" },
        { 6149, "INV_Potion_73", "=q1=Greater Mana Potion", "x5" },
    }),
    -- 4134
    questGroup("Lost Thunderbrew Recipe", "Horde", 50, true, {
        { 11964, "INV_Mace_08", "=q2=Swiftstrike Cudgel", "#h3#, #w6#" },
        { 12000, "INV_Axe_02", "=q2=Limb Cleaver", "#h2#, #w1#" },
    }),
    -- 4136
    questGroup("Ribbly Screwspigot", "Both factions", 48, true, {
        { 11865, "INV_Boots_02", "=q2=Rancor Boots", "#s12#, #a1#" },
        { 11963, "INV_Shoulder_25", "=q2=Penance Spaulders", "#s3#, #a2#" },
        { 12049, "INV_Chest_Chain_16", "=q2=Splintsteel Armor", "#s5#, #a3#" },
    }),
    -- 4201
    questGroup("The Love Potion", "Both factions", 50, true, {
        { 11962, "INV_Bracer_13", "=q3=Manacle Cuffs", "#s8#, #a1#" },
        { 11866, "INV_Belt_11", "=q3=Nagmara's Whipping Belt", "#s10#, #a2#" },
    }),
    -- 4242
    questGroup("Abandoned Hope", "Alliance", 48, true, {
        { 12018, "INV_Helmet_01", "=q2=Conservator Helm", "#s1#, #a3#" },
        { 12021, "INV_Boots_Plate_01", "=q2=Shieldplate Sabatons", "#s12#, #a4#" },
        { 12041, "INV_Pants_13", "=q2=Windshear Leggings", "#s11#, #a2#" },
    }),
    -- 4263
    questGroup("Incendius!", "Alliance", 48, true, {
        { 12113, "INV_Misc_Cape_08", "=q2=Sunborne Cape", "#s4#" },
        { 12114, "INV_Gauntlets_17", "=q2=Nightfall Gloves", "#s9#, #a2#" },
        { 12112, "INV_Bracer_17", "=q2=Crypt Demon Bracers", "#s8#, #a3#" },
        { 12115, "INV_Belt_34", "=q2=Stalwart Clutch", "#s10#, #a4#" },
    }),
    -- 4322
    questGroup("Jail Break!", "Alliance", 50, false, {
        { 12065, "INV_Jewelry_Talisman_02", "=q2=Ward of the Elements", "#s14#" },
    }),
    -- 4322
    questGroup("Jail Break!", "Alliance", 50, true, {
        { 12061, "INV_Sword_26", "=q2=Blade of Reckoning", "#h1#, #w10#" },
        { 12062, "INV_Sword_21", "=q2=Skilled Fighting Blade", "#h1#, #w4#" },
    }),
    -- 4363
    questGroup("The Princess's Surprise", "Alliance", 50, true, {
        { 12548, "INV_Jewelry_Ring_05", "=q3=Magni's Will", "#s13#" },
        { 12543, "INV_Jewelry_Ring_05", "=q3=Songstone of Ironforge", "#s13#" },
    }),
    -- 7201
    questGroup("The Last Element", "Horde", 48, false, {
        { 12038, "INV_Jewelry_Ring_03", "=q2=Lagrave's Seal", "#s13#" },
    }),
    -- 40464
    questGroup("Senatorial Revenge", "Both factions", 45, false, {
        { 60668, "btn_cr_gcoin", "=q2=Badge of Shadowforge", "#s14#" },
    }),
    -- 40467
    questGroup("The Arcane Golem Core", "Both factions", 45, false, {
        { 60672, "INV_Misc_Gem_Pearl_01", "=q2=Energized Golem Core", "#s14#" },
    }),
})

registerQuestZone(2, "OctoZoneRewards25", "Blackrock Mountain", {
    -- 41451
    questGroup("Head of Transcendence", "Both factions", 60, true, {
        { 47206, "inv_trahelm_v2", "=q4=Coronet of Transcendence", "#s1#, #a1#" },
        { 33008, "inv_helmet_24", "=q4=Crown of Transcendence", "#s1#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41453
    questGroup("Chest of Transcendence", "Both factions", 60, true, {
        { 47208, "inv_trachest_v2", "=q4=Raiments of Transcendence", "#s5#, #a1#" },
        { 33010, "inv_chest_cloth_03", "=q4=Vestments of Transcendence", "#s5#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41454
    questGroup("Wrists of Transcendence", "Both factions", 60, true, {
        { 47209, "inv_trawrist_v2", "=q4=Bracers of Transcendence", "#s8#, #a1#" },
        { 33011, "inv_bracer_09", "=q4=Wristbands of Transcendence", "#s8#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41455
    questGroup("Hands of Transcendence", "Both factions", 60, true, {
        { 47210, "inv_trahands_v2", "=q4=Gloves of Transcendence", "#s9#, #a1#" },
        { 33012, "inv_gauntlets_14", "=q4=Handwraps of Transcendence", "#s9#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41456
    questGroup("Waist of Transcendence", "Both factions", 60, true, {
        { 47211, "inv_trabelt_v2", "=q4=Sash of Transcendence", "#s10#, #a1#" },
        { 33013, "inv_belt_22", "=q4=Cord of Transcendence", "#s10#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41457
    questGroup("Legs of Transcendence", "Both factions", 60, true, {
        { 47212, "inv_tralegs_v2", "=q4=Pants of Transcendence", "#s11#, #a1#" },
        { 33014, "inv_pants_08", "=q4=Trousers of Transcendence", "#s11#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41458
    questGroup("Boots of Transcendence", "Both factions", 60, true, {
        { 47213, "inv_traboots_v2", "=q4=Sandals of Transcendence", "#s12#, #a1#" },
        { 33015, "inv_boots_07", "=q4=Slippers of Transcendence", "#s12#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41459
    questGroup("Head of Prophecy", "Both factions", 60, true, {
        { 47198, "inv_prohelm_v2", "=q4=Coronet of Prophecy", "#s1#, #a1#" },
        { 33000, "inv_helmet_34", "=q4=Crown of Prophecy", "#s1#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41461
    questGroup("Chest of Prophecy", "Both factions", 60, true, {
        { 47200, "inv_prochest_v2", "=q4=Raiments of Prophecy", "#s5#, #a1#" },
        { 33002, "inv_chest_cloth_03", "=q4=Vestments of Prophecy", "#s5#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41462
    questGroup("Wrists of Prophecy", "Both factions", 60, true, {
        { 47201, "inv_prowrist_v2", "=q4=Bracers of Prophecy", "#s8#, #a1#" },
        { 33003, "inv_bracer_09", "=q4=Bindings of Prophecy", "#s8#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41463
    questGroup("Hands of Prophecy", "Both factions", 60, true, {
        { 47202, "inv_prohands_v2", "=q4=Handguards of Prophecy", "#s9#, #a1#" },
        { 33004, "inv_gauntlets_14", "=q4=Handwraps of Prophecy", "#s9#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41464
    questGroup("Waist of Prophecy", "Both factions", 60, true, {
        { 47203, "inv_probelt_v2", "=q4=Sash of Prophecy", "#s10#, #a1#" },
        { 33005, "inv_belt_22", "=q4=Cord of Prophecy", "#s10#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41465
    questGroup("Legs of Prophecy", "Both factions", 60, true, {
        { 47204, "inv_propants_v2", "=q4=Trousers of Prophecy", "#s11#, #a1#" },
        { 33006, "inv_pants_08", "=q4=Leggings of Prophecy", "#s11#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
    -- 41466
    questGroup("Boots of Prophecy", "Both factions", 60, true, {
        { 47205, "inv_proboots_v2", "=q4=Sandals of Prophecy", "#s12#, #a1#" },
        { 33007, "inv_boots_07", "=q4=Slippers of Prophecy", "#s12#, #a1#" },
    }, "Priest", "Raid piece trade-in"),
})

registerQuestZone(3, "OctoZoneRewards1583", "Blackrock Spire", {
    -- 4701
    questGroup("Put Her Down", "Alliance", 55, true, {
        { 15824, "INV_Chest_Cloth_07", "=q2=Astoria Robes", "#s5#, #a1#" },
        { 15825, "INV_Chest_Plate06", "=q2=Traphook Jerkin", "#s5#, #a2#" },
        { 15827, "inv_misc_desecrated_mailchest", "=q2=Jadescale Breastplate", "#s5#, #a3#" },
    }),
    -- 4724
    questGroup("The Pack Mistress", "Horde", 55, true, {
        { 15824, "INV_Chest_Cloth_07", "=q2=Astoria Robes", "#s5#, #a1#" },
        { 15825, "INV_Chest_Plate06", "=q2=Traphook Jerkin", "#s5#, #a2#" },
        { 15827, "inv_misc_desecrated_mailchest", "=q2=Jadescale Breastplate", "#s5#, #a3#" },
    }),
    -- 4765
    questGroup("Delivery to Ridgewell", "Alliance", 57, true, {
        { 15861, "INV_Boots_07", "=q2=Swiftfoot Treads", "#s12#, #a2#" },
        { 15860, "INV_Bracer_17", "=q2=Blinkstrike Armguards", "#s8#, #a4#" },
    }),
    -- 4768
    questGroup("The Darkstone Tablet", "Horde", 57, true, {
        { 15861, "INV_Boots_07", "=q2=Swiftfoot Treads", "#s12#, #a2#" },
        { 15860, "INV_Bracer_17", "=q2=Blinkstrike Armguards", "#s8#, #a4#" },
    }),
    -- 4866
    questGroup("Mother's Milk", "Both factions", 55, false, {
        { 15873, "INV_Drink_03", "=q3=Ragged John's Neverending Cup", "#s14#" },
    }),
    -- 4867
    questGroup("Urok Doomhowl", "Both factions", 55, false, {
        { 15867, "INV_Misc_Gem_Variety_02", "=q2=Prismcharm", "#s14#" },
    }),
    -- 4903
    questGroup("Warlord's Command", "Horde", 55, true, {
        { 13958, "INV_Bracer_04", "=q3=Wyrmthalak's Shackles", "#s8#, #a1#" },
        { 13959, "INV_Belt_13", "=q3=Omokk's Girth Restrainer", "#s10#, #a4#" },
        { 13961, "INV_Shoulder_24", "=q3=Halycon's Muzzle", "#s3#, #a2#" },
        { 13962, "INV_Belt_15", "=q3=Vosh'gajin's Strand", "#s10#, #a2#" },
        { 13963, "INV_Gauntlets_15", "=q3=Voone's Vice Grips", "#s9#, #a3#" },
    }),
    -- 4983
    questGroup("Bijou's Reconnaissance Report", "Horde", 55, true, {
        { 15858, "INV_Gauntlets_16", "=q2=Freewind Gloves", "#s9#, #a1#" },
        { 15859, "INV_Belt_23", "=q2=Seapost Girdle", "#s10#, #a3#" },
    }),
    -- 5081
    questGroup("Maxwell's Mission", "Alliance", 55, true, {
        { 13958, "INV_Bracer_04", "=q3=Wyrmthalak's Shackles", "#s8#, #a1#" },
        { 13959, "INV_Belt_13", "=q3=Omokk's Girth Restrainer", "#s10#, #a4#" },
        { 13961, "INV_Shoulder_24", "=q3=Halycon's Muzzle", "#s3#, #a2#" },
        { 13962, "INV_Belt_15", "=q3=Vosh'gajin's Strand", "#s10#, #a2#" },
        { 13963, "INV_Gauntlets_15", "=q3=Voone's Vice Grips", "#s9#, #a3#" },
    }),
    -- 40495
    questGroup("Forest Troll Scum", "Horde", 48, false, {
        { 60715, "INV_Misc_Bandage_06", "=q2=Taskmaster Whip", "#s14#" },
    }),
    -- 40498
    questGroup("Raider's Raid", "Horde", 50, true, {
        { 60717, "INV_Belt_12", "=q2=Worg Rider Sash", "#s10#, #a2#" },
        { 60718, "INV_Boots_Fabric_01", "=q2=Sootwalker Sandals", "#s12#, #a1#" },
        { 60719, "INV_Axe_24", "=q2=Axe of Fargosh", "#h3#, #w1#" },
    }),
    -- 40509
    questGroup("The Final Crack", "Horde", 50, false, {
        { 60739, "btnlancelot_ring", "=q3=Tarnished Lancelot Ring", "#s13#" },
    }),
})

registerQuestZone(4, "OctoZoneRewards2557", "Dire Maul", {
    -- 1318
    questGroup("Unfinished Gordok Business", "Both factions", 60, true, {
        { 18366, "INV_Gauntlets_09", "=q3=Gordok's Handguards", "#s9#, #a4#" },
        { 18367, "INV_Gauntlets_09", "=q3=Gordok's Gauntlets", "#s9#, #a3#" },
        { 18368, "INV_Gauntlets_01", "=q3=Gordok's Gloves", "#s9#, #a2#" },
        { 18369, "INV_Gauntlets_06", "=q3=Gordok's Handwraps", "#s9#, #a1#" },
    }),
    -- 7441
    questGroup("Pusillin and the Elder Azj'Tordin", "Both factions", 54, true, {
        { 18411, "INV_Boots_06", "=q2=Spry Boots", "#s12#, #a2#" },
        { 18410, "INV_Sword_28", "=q2=Sprinter's Sword", "#h2#, #w10#" },
    }),
    -- 7462
    questGroup("The Treasure of the Shen'dralar", "Alliance", 57, true, {
        { 18420, "INV_Mace_02", "=q3=Bonecrusher", "#h2#, #w6#" },
        { 18421, "INV_Helmet_19", "=q3=Backwood Helm", "#s1#, #a3#" },
        { 18424, "INV_Boots_05", "=q3=Sedge Boots", "#s12#, #a2#" },
    }),
    -- 7488
    questGroup("Lethtendris's Web", "Alliance", 54, false, {
        { 18491, "INV_Weapon_ShortBlade_21", "=q3=Lorespinner", "#h3#, #w4#" },
    }),
    -- 7489
    questGroup("Lethtendris's Web", "Horde", 54, false, {
        { 18491, "INV_Weapon_ShortBlade_21", "=q3=Lorespinner", "#h3#, #w4#" },
    }),
    -- 7703
    questGroup("Unfinished Gordok Business", "Both factions", 60, true, {
        { 18366, "INV_Gauntlets_09", "=q3=Gordok's Handguards", "#s9#, #a4#" },
        { 18367, "INV_Gauntlets_09", "=q3=Gordok's Gauntlets", "#s9#, #a3#" },
        { 18368, "INV_Gauntlets_01", "=q3=Gordok's Gloves", "#s9#, #a2#" },
        { 18369, "INV_Gauntlets_06", "=q3=Gordok's Handwraps", "#s9#, #a1#" },
    }),
    -- 7877
    questGroup("The Treasure of the Shen'dralar", "Horde", 57, true, {
        { 18420, "INV_Mace_02", "=q3=Bonecrusher", "#h2#, #w6#" },
        { 18421, "INV_Helmet_19", "=q3=Backwood Helm", "#s1#, #a3#" },
        { 18424, "INV_Boots_05", "=q3=Sedge Boots", "#s12#, #a2#" },
    }),
    -- 8949
    questGroup("Falrin's Vendetta", "Both factions", 58, true, {
        { 22150, "INV_Jewelry_Amulet_05", "=q3=Beads of Ogre Might", "#s2#" },
        { 22149, "INV_Jewelry_Amulet_05", "=q3=Beads of Ogre Mojo", "#s2#" },
    }),
    -- 41016
    questGroup("The Wildshaper", "Both factions", 55, false, {
        { 61199, "INV_Misc_Gem_Stone_01", "=q3=Bright Dream Shard", "" },
        { 61703, "INV_Jewelry_Necklace_13", "=q3=Talisman of the Dreamshaper", "#s2#" },
    }),
})

registerQuestZone(5, "OctoZoneRewards133", "Gnomeregan", {
    -- 2841
    questGroup("Rig Wars", "Horde", 25, true, {
        { 9623, "INV_Chest_Cloth_18", "=q3=Civinad Robes", "#s5#, #a1#" },
        { 9624, "INV_Pants_08", "=q3=Triprunner Dungarees", "#s11#, #a2#" },
        { 9625, "INV_Pants_03", "=q3=Dual Reinforced Leggings", "#s11#, #a3#" },
    }),
    -- 2904
    questGroup("A Fine Mess", "Both factions", 20, true, {
        { 9535, "INV_Bracer_02", "=q2=Fire-welded Bracers", "#s8#, #a3#" },
        { 9536, "INV_Shoulder_02", "=q2=Fairywing Mantle", "#s3#, #a1#" },
    }),
    -- 2928
    questGroup("Gyrodrillmatic Excavationators", "Alliance", 20, true, {
        { 9608, "INV_Misc_Wrench_01", "=q2=Shoni's Disarming Tool", "#h4#, #w1#" },
        { 9609, "INV_Gauntlets_27", "=q2=Shilly Mitts", "#s9#, #a1#" },
    }),
    -- 2929
    questGroup("The Grand Betrayal", "Alliance", 25, true, {
        { 9623, "INV_Chest_Cloth_18", "=q3=Civinad Robes", "#s5#, #a1#" },
        { 9624, "INV_Pants_08", "=q3=Triprunner Dungarees", "#s11#, #a2#" },
        { 9625, "INV_Pants_03", "=q3=Dual Reinforced Leggings", "#s11#, #a3#" },
    }),
    -- 2930
    questGroup("Data Rescue", "Alliance", 25, false, {
        { 9605, "INV_Misc_Cape_06", "=q2=Repairman's Cape", "#s4#" },
        { 9604, "INV_Mace_04", "=q2=Mechanic's Pipehammer", "#h2#, #w6#" },
    }),
    -- 40856
    questGroup("Backup System Activation", "Alliance", 25, true, {
        { 61383, "inv_weapon_rifle_twow_01_gold_noglow", "=q3=Intricate Gnomish Blunderbuss", "#w5#" },
        { 61384, "INV_Gauntlets_29", "=q3=Ionized Metal Grips", "#s9#, #a3#" },
        { 61385, "INV_Belt_27", "=q3=Magnetic Band", "#s13#" },
    }),
    -- 40861
    questGroup("High Energy Regulator", "Alliance", 25, false, {
        { 61393, "INV_Gizmo_06", "=q2=Low Energy Regulator", "#s14#" },
    }),
})

registerQuestZone(6, "OctoZoneRewards2100", "Maraudon", {
    -- 7028
    questGroup("Twisted Evils", "Both factions", 41, true, {
        { 17775, "INV_Chest_Cloth_49", "=q2=Acumen Robes", "#s5#, #a1#" },
        { 17776, "INV_Helmet_35", "=q2=Sprightring Helm", "#s1#, #a2#" },
        { 17777, "INV_Chest_Chain_07", "=q2=Relentless Chain", "#s5#, #a3#" },
        { 17779, "INV_Shoulder_23", "=q2=Hulkstone Pauldrons", "#s3#, #a4#" },
    }),
    -- 7029
    questGroup("Vyletongue Corruption", "Horde", 41, true, {
        { 17768, "INV_Jewelry_Ring_18", "=q2=Woodseed Hoop", "#s13#" },
        { 17778, "INV_Belt_25", "=q2=Sagebrush Girdle", "#s10#, #a2#" },
        { 17770, "INV_Gauntlets_30", "=q2=Branchclaw Gauntlets", "#s9#, #a4#" },
    }),
    -- 7041
    questGroup("Vyletongue Corruption", "Alliance", 41, true, {
        { 17768, "INV_Jewelry_Ring_18", "=q2=Woodseed Hoop", "#s13#" },
        { 17778, "INV_Belt_25", "=q2=Sagebrush Girdle", "#s10#, #a2#" },
        { 17770, "INV_Gauntlets_30", "=q2=Branchclaw Gauntlets", "#s9#, #a4#" },
    }),
    -- 7064
    questGroup("Corruption of Earth and Seed", "Horde", 45, true, {
        { 17705, "INV_Sword_36", "=q3=Thrash Blade", "#h1#, #w10#" },
        { 17743, "INV_Staff_Goldfeathered_01", "=q3=Resurgence Rod", "#h2#, #w9#" },
        { 17753, "INV_Weapon_Bow_03", "=q3=Verdant Keeper's Aim", "#w2#" },
    }),
    -- 7065
    questGroup("Corruption of Earth and Seed", "Alliance", 45, true, {
        { 17705, "INV_Sword_36", "=q3=Thrash Blade", "#h1#, #w10#" },
        { 17743, "INV_Staff_Goldfeathered_01", "=q3=Resurgence Rod", "#h2#, #w9#" },
        { 17753, "INV_Weapon_Bow_03", "=q3=Verdant Keeper's Aim", "#w2#" },
    }),
    -- 7067
    questGroup("The Pariah's Instructions", "Both factions", 39, false, {
        { 17774, "INV_Jewelry_Talisman_08", "=q2=Mark of the Chosen", "#s14#" },
    }),
    -- 7068
    questGroup("Shadowshard Fragments", "Horde", 39, true, {
        { 17772, "INV_Jewelry_Necklace_06", "=q2=Zealous Shadowshard Pendant", "#s2#" },
        { 17773, "INV_Jewelry_Necklace_06", "=q2=Prodigious Shadowshard Pendant", "#s2#" },
    }),
    -- 7070
    questGroup("Shadowshard Fragments", "Alliance", 39, true, {
        { 17772, "INV_Jewelry_Necklace_06", "=q2=Zealous Shadowshard Pendant", "#s2#" },
        { 17773, "INV_Jewelry_Necklace_06", "=q2=Prodigious Shadowshard Pendant", "#s2#" },
    }),
    -- 41052
    questGroup("Harness of Chimaeran", "Alliance", 38, false, {
        { 61517, "INV_Misc_Gem_Emerald_02", "=q3=Chimaera's Eye", "#s14#" },
    }),
    -- 41943
    questGroup("Foul Waters", "Horde", 41, true, {
        { 33863, "INV_Wand_11", "=q2=Spiritwater Orb", "#s15#" },
        { 33864, "INV_Misc_Cape_16", "=q2=Drape of Elusiveness", "#s4#" },
        { 33865, "INV_Jewelry_Ring_03", "=q2=Tempestria's Crown", "#s1#, #a1#" },
    }),
})

registerQuestZone(7, "OctoZoneRewards2437", "Ragefire Chasm", {
    -- 5724
    questGroup("Returning the Lost Satchel", "Horde", 9, true, {
        { 15452, "INV_Bracer_08", "=q2=Featherbead Bracers", "#s8#, #a1#" },
        { 15453, "INV_Bracer_07", "=q2=Savannah Bracers", "#s8#, #a2#" },
    }),
    -- 5725
    questGroup("The Power to Destroy...", "Horde", 9, true, {
        { 15449, "INV_Pants_14", "=q2=Ghastly Trousers", "#s11#, #a1#" },
        { 15450, "INV_Pants_07", "=q2=Dredgemire Leggings", "#s11#, #a2#" },
        { 15451, "INV_Pants_03", "=q2=Gargoyle Leggings", "#s11#, #a3#" },
    }),
})

registerQuestZone(8, "OctoZoneRewards722", "Razorfen Downs", {
    -- 3341
    questGroup("Bring the End", "Horde", 37, false, {
        { 10823, "INV_Sword_35", "=q3=Vanquisher's Sword", "#h1#, #w10#" },
        { 10824, "INV_Jewelry_Necklace_07", "=q3=Amberglow Talisman", "#s2#" },
    }),
    -- 3525
    questGroup("Extinguishing the Idol", "Both factions", 32, false, {
        { 10710, "INV_Jewelry_Ring_04", "=q3=Dragonclaw Ring", "#s13#" },
    }),
    -- 3636
    questGroup("Bring the Light", "Alliance", 39, false, {
        { 10823, "INV_Sword_35", "=q3=Vanquisher's Sword", "#h1#, #w10#" },
        { 10824, "INV_Jewelry_Necklace_07", "=q3=Amberglow Talisman", "#s2#" },
    }),
})

registerQuestZone(9, "OctoZoneRewards796", "Scarlet Monastery", {
    -- 1048
    questGroup("Into The Scarlet Monastery", "Horde", 33, true, {
        { 6802, "INV_Sword_19", "=q3=Sword of Omen", "#h1#, #w10#" },
        { 6803, "INV_Staff_01", "=q3=Prophetic Cane", "#s15#" },
        { 10711, "INV_Jewelry_Necklace_02", "=q3=Dragon's Blood Necklace", "#s2#" },
    }),
    -- 1049
    questGroup("Compendium of the Fallen", "Horde", 28, true, {
        { 7747, "INV_Shield_02", "=q2=Vile Protector", "#h4#, #w8#" },
        { 17508, "INV_Shield_02", "=q2=Forcestone Buckler", "#h4#, #w8#" },
        { 7749, "INV_Misc_Orb_03", "=q2=Omega Orb", "#s15#" },
    }),
    -- 1050
    questGroup("Mythology of the Titans", "Alliance", 28, false, {
        { 7746, "INV_Jewelry_Talisman_01", "=q2=Explorers' League Commendation", "#s2#" },
    }),
    -- 1051
    questGroup("Vorrel's Revenge", "Horde", 25, false, {
        { 7751, "INV_Boots_03", "=q2=Vorrel's Boots", "#s12#, #a2#" },
    }),
    -- 1051
    questGroup("Vorrel's Revenge", "Horde", 25, true, {
        { 7750, "INV_Shoulder_23", "=q2=Mantle of Woe", "#s3#, #a1#" },
        { 4643, "INV_Misc_Cape_02", "=q2=Grimsteel Cape", "#s4#" },
    }),
    -- 1053
    questGroup("In the Name of the Light", "Alliance", 34, true, {
        { 6829, "INV_Sword_27", "=q3=Sword of Serenity", "#h1#, #w10#" },
        { 6830, "INV_Axe_04", "=q3=Bonebiter", "#h2#, #w1#" },
        { 6831, "INV_Sword_13", "=q3=Black Menace", "#h1#, #w4#" },
        { 11262, "INV_Misc_Orb_01", "=q3=Orb of Lorica", "#s15#" },
    }),
    -- 40233
    questGroup("The Orb of Kaladus", "Alliance", 30, true, {
        { 60316, "INV_Shoulder_28", "=q3=Truthkeeper Mantle", "#s3#, #a4#" },
        { 60317, "INV_Mace_06", "=q3=Lightgraced Mallet", "#h3#, #w6#" },
        { 60318, "INV_Belt_11", "=q3=Sorrowguard Clutch", "#s10#, #a2#" },
    }),
    -- 40935
    questGroup("Scarlet Corruption", "Alliance", 35, false, {
        { 61478, "INV_Jewelry_Ring_23", "=q2=Ring of Holy Sacrament", "#s13#" },
    }),
    -- 60116
    questGroup("Paint the Roses Red", "Horde", 27, true, {
        { 51832, "INV_Axe_13", "=q3=Nathrezim Wedge", "#h3#, #w1#" },
        { 51833, "INV_Staff_22", "=q3=Femur Staff", "#h2#, #w9#" },
        { 51834, "INV_Hammer_07", "=q3=Scarlet Pillar", "#h2#, #w6#" },
    }),
})

registerQuestZone(10, "OctoZoneRewards2057", "Scholomance", {
    -- 4771
    questGroup("Dawn's Gambit", "Both factions", 57, true, {
        { 15853, "INV_Axe_08", "=q3=Windreaper", "#h1#, #w1#" },
        { 15854, "INV_Staff_07", "=q3=Dancing Sliver", "#h2#, #w9#" },
    }),
    -- 5384
    questGroup("Kirtonos the Herald", "Both factions", 55, false, {
        { 13544, "INV_Misc_Orb_05", "=q2=Spectral Essence", "#s14#" },
    }),
    -- 5384
    questGroup("Kirtonos the Herald", "Both factions", 55, true, {
        { 15805, "INV_Misc_Flower_04", "=q3=Penelope's Rose", "#s15#" },
        { 15806, "INV_Sword_34", "=q3=Mirah's Song", "#h1#, #w10#" },
    }),
    -- 5466
    questGroup("The Lich, Ras Frostwhisper", "Both factions", 57, false, {
        { 14002, "INV_Shield_05", "=q3=Darrowshire Strongguard", "#h4#, #w8#" },
    }),
    -- 5466
    questGroup("The Lich, Ras Frostwhisper", "Both factions", 57, true, {
        { 13982, "INV_Sword_39", "=q3=Warblade of Caer Darrow", "#h2#, #w10#" },
        { 13986, "INV_Crown_01", "=q3=Crown of Caer Darrow", "#s1#, #a1#" },
        { 13984, "INV_Weapon_ShortBlade_21", "=q3=Darrowspike", "#h1#, #w4#" },
    }),
})

registerQuestZone(11, "OctoZoneRewards209", "Shadowfang Keep", {
    -- 1013
    questGroup("The Book of Ur", "Horde", 16, true, {
        { 6335, "INV_Boots_03", "=q2=Grizzled Boots", "#s12#, #a2#" },
        { 4534, "INV_Bracer_06", "=q2=Steel-clasped Bracers", "#s8#, #a3#" },
    }),
    -- 1014
    questGroup("Arugal Must Die", "Horde", 18, false, {
        { 6414, "INV_Jewelry_Ring_15", "=q3=Seal of Sylvanas", "#s13#" },
    }),
    -- 1098
    questGroup("Deathstalkers in Shadowfang", "Horde", 18, false, {
        { 3324, "INV_Shoulder_09", "=q2=Ghostly Mantle", "#s3#, #a1#" },
    }),
    -- 41366
    questGroup("Too Late to Prelate", "Horde", 16, false, {
        { 70225, "INV_Belt_18", "=q2=Necklace of Redemption", "#s2#" },
    }),
    -- 60108
    questGroup("Arugal's Folly", "Alliance", 22, false, {
        { 51805, "INV_Jewelry_Ring_24", "=q3=Signet of Arugal", "#s13#" },
    }),
})

registerQuestZone(12, "OctoZoneRewards2017", "Stratholme", {
    -- 5125
    questGroup("Aurius' Reckoning", "Both factions", 55, true, {
        { 17044, "INV_Jewelry_Talisman_07", "=q3=Will of the Martyr", "#s2#" },
        { 17045, "INV_Jewelry_Ring_25", "=q3=Blood of the Martyr", "#s13#" },
    }),
    -- 5213
    questGroup("The Active Agent", "Both factions", 55, true, {
        { 13209, "INV_Misc_ArmorKit_18", "=q3=Seal of the Dawn", "#s14#" },
        { 19812, "inv_misc_rune_01_yellow", "=q3=Rune of the Dawn", "#s14#" },
    }),
    -- 5243
    questGroup("Houses of the Holy", "Both factions", 55, false, {
        { 3928, "INV_Potion_53", "=q1=Superior Healing Potion", "x5" },
        { 6149, "INV_Potion_73", "=q1=Greater Mana Potion", "x5" },
    }),
    -- 5243
    questGroup("Houses of the Holy", "Both factions", 55, true, {
        { 13216, "INV_Helmet_06", "=q2=Crown of the Penitent", "#s1#, #a1#" },
        { 13217, "INV_Jewelry_Ring_30", "=q2=Band of the Penitent", "#s13#" },
    }),
    -- 5282
    questGroup("The Restless Souls", "Both factions", 55, false, {
        { 13315, "INV_Misc_Book_06", "=q2=Testament of Hope", "#s15#" },
    }),
    -- 6163
    questGroup("Ramstein", "Horde", 56, true, {
        { 18022, "INV_Jewelry_Ring_30", "=q3=Royal Seal of Alexis", "#s13#" },
        { 17001, "INV_Jewelry_Ring_29", "=q2=Elemental Circle", "#s13#" },
    }),
})

registerQuestZone(13, "OctoZoneRewards1417", "Sunken Temple", {
    -- 1445
    questGroup("The Temple of Atal'Hakkar", "Horde", 38, false, {
        { 1490, "INV_Jewelry_Talisman_05", "=q2=Guardian Talisman", "#s14#" },
    }),
    -- 1446
    questGroup("Jammal'an the Prophet", "Both factions", 38, true, {
        { 11123, "INV_Pants_08", "=q3=Rainstrider Leggings", "#s11#, #a1#" },
        { 11124, "INV_Helmet_21", "=q3=Helm of Exile", "#s1#, #a3#" },
    }),
    -- 1475
    questGroup("Into The Temple of Atal'Hakkar", "Alliance", 38, false, {
        { 1490, "INV_Jewelry_Talisman_05", "=q2=Guardian Talisman", "#s14#" },
    }),
    -- 3528
    questGroup("The God Hakkar", "Both factions", 40, true, {
        { 10749, "INV_Helmet_22", "=q3=Avenguard Helm", "#s1#, #a4#" },
        { 10750, "INV_Sword_21", "=q3=Lifeforce Dirk", "#h1#, #w4#" },
        { 10751, "INV_Crown_01", "=q3=Gemburst Circlet", "#s1#, #a1#" },
    }),
})

registerQuestZone(14, "OctoZoneRewards1581", "The Deadmines", {
    -- 166
    questGroup("The Defias Brotherhood", "Alliance", 14, true, {
        { 6087, "INV_Pants_03", "=q3=Chausses of Westfall", "#s11#, #a3#" },
        { 2041, "INV_Chest_Leather_07", "=q3=Tunic of Westfall", "#s5#, #a2#" },
        { 2042, "INV_Staff_10", "=q3=Staff of Westfall", "#h2#, #w9#" },
    }),
    -- 167
    questGroup("Oh Brother. . .", "Alliance", 15, false, {
        { 1893, "INV_Pick_03", "=q2=Miner's Revenge", "#h2#, #w1#" },
    }),
    -- 168
    questGroup("Collecting Memories", "Alliance", 14, true, {
        { 2037, "INV_Boots_01", "=q2=Tunneler's Boots", "#s12#, #a3#" },
        { 2036, "INV_Gauntlets_05", "=q2=Dusty Mining Gloves", "#s9#, #a2#" },
    }),
    -- 214
    questGroup("Red Silk Bandanas", "Alliance", 14, true, {
        { 2074, "INV_Sword_23", "=q2=Solid Shortblade", "#h1#, #w10#" },
        { 2089, "INV_Weapon_ShortBlade_01", "=q2=Scrimshaw Dagger", "#h1#, #w4#" },
        { 6094, "INV_ThrowingAxe_01", "=q2=Piercing Axe", "#h2#, #w1#" },
    }),
    -- 2040
    questGroup("Underground Assault", "Alliance", 15, true, {
        { 7606, "INV_Gauntlets_04", "=q2=Polar Gauntlets", "#s9#, #a3#" },
        { 7607, "INV_Staff_02", "=q2=Sable Wand", "#w12#" },
    }),
    -- 40396
    questGroup("Captain Grayson's Revenge", "Both factions", 15, false, {
        { 70070, "INV_Helmet_30", "=q2=Grayson's Hat", "#s1#, #a1#" },
    }),
    -- 40478
    questGroup("The Harvest Golem Mystery", "Alliance", 15, true, {
        { 60684, "INV_Belt_06", "=q2=Tinkering Belt", "#s10#, #a2#" },
        { 60685, "INV_Bracer_10", "=q2=Safety Wraps", "#s8#, #a1#" },
        { 60686, "INV_Mace_04", "=q2=Harvest Golem Arm", "#h2#, #w6#" },
    }),
    -- 41392
    questGroup("Turning Off The Tap", "Alliance", 14, true, {
        { 70239, "INV_Misc_Cape_07", "=q2=Operative Cloak", "#s4#" },
        { 70240, "INV_Bracer_11", "=q2=Cuffs of Integrity", "#s8#, #a1#" },
    }),
    -- 55005
    questGroup("Prototype Thievery", "Horde", 16, true, {
        { 81316, "INV_Axe_21", "=q2=Foe Chopper", "#h2#, #w1#" },
        { 81317, "INV_Misc_Lantern_01", "=q2=Shining Electro-lantern", "#s15#" },
    }),
})

registerQuestZone(15, "OctoZoneRewards717", "The Stockade", {
    -- 377
    questGroup("Crime and Punishment", "Alliance", 22, true, {
        { 2033, "INV_Boots_08", "=q2=Ambassador's Boots", "#s12#, #a2#" },
        { 2906, "INV_Pants_03", "=q2=Darkshire Mail Leggings", "#s11#, #a3#" },
    }),
    -- 378
    questGroup("The Fury Runs Deep", "Alliance", 22, true, {
        { 3562, "INV_Belt_05", "=q2=Belt of Vindication", "#s10#, #a2#" },
        { 1264, "INV_Mace_07", "=q2=Headbasher", "#h2#, #w6#" },
    }),
    -- 386
    questGroup("What Comes Around...", "Alliance", 22, true, {
        { 3400, "INV_Sword_20", "=q2=Lucine Longsword", "#h3#, #w10#" },
        { 1317, "INV_Staff_16", "=q2=Hardened Root Staff", "#h2#, #w9#" },
    }),
})

registerQuestZone(16, "OctoZoneRewards718", "Wailing Caverns", {
    -- 914
    questGroup("Leaders of the Fang", "Horde", 10, true, {
        { 6505, "INV_Staff_04", "=q3=Crescent Staff", "#h2#, #w9#" },
        { 6504, "INV_Sword_16", "=q3=Wingblade", "#h3#, #w10#" },
    }),
    -- 962
    questGroup("Serpentbloom", "Horde", 14, false, {
        { 10919, "INV_Gauntlets_06", "=q2=Apothecary Gloves", "#s9#, #a1#" },
    }),
    -- 1486
    questGroup("Deviate Hides", "Both factions", 13, true, {
        { 6480, "INV_Pants_02", "=q2=Slick Deviate Leggings", "#s11#, #a2#" },
        { 918, "INV_Misc_Bag_07_Black", "=q1=Deviate Hide Pack", "" },
    }),
    -- 1487
    questGroup("Deviate Eradication", "Both factions", 15, true, {
        { 6476, "INV_Scroll_06", "=q2=Pattern: Deviate Scale Belt", "" },
        { 8071, "INV_Staff_02", "=q2=Sizzle Stick", "#w12#" },
        { 6481, "INV_Gauntlets_05", "=q2=Dagmire Gauntlets", "#s9#, #a3#" },
    }),
    -- 41367
    questGroup("Against the Kolkar Dream", "Horde", 17, false, {
        { 70224, "INV_Misc_Cape_08", "=q3=Kolkar Drape", "#s4#" },
    }),
    -- 60124
    questGroup("Trapped in the Nightmare", "Alliance", 16, true, {
        { 51848, "INV_Chest_Cloth_03", "=q3=Ancient Elven Robes", "#s5#, #a1#" },
        { 51849, "INV_Sword_17", "=q3=Thunderhorn", "#h2#, #w10#" },
    }),
    -- 60125
    questGroup("Serpentbloom", "Alliance", 16, true, {
        { 51850, "INV_Belt_25", "=q2=Greenweave Sash", "#s10#, #a1#" },
        { 51851, "INV_Boots_03", "=q2=Verdant Boots", "#s12#, #a3#" },
    }),
})

registerQuestZone(17, "OctoZoneRewards978", "Zul'Farrak", {
    -- 2768
    questGroup("Divino-matic Rod", "Both factions", 40, true, {
        { 9533, "INV_Jewelry_Ring_03", "=q3=Masons Fraternity Ring", "#s13#" },
        { 9534, "INV_Helmet_33", "=q3=Engineer's Guild Headpiece", "#s1#, #a2#" },
    }),
    -- 2770
    questGroup("Gahz'rilla", "Both factions", 40, false, {
        { 11122, "INV_Misc_Food_54", "=q2=Carrot on a Stick", "#s14#" },
    }),
    -- 2846
    questGroup("Tiara of the Deep", "Both factions", 40, false, {
        { 9527, "INV_Wand_11", "=q2=Spellshifter Rod", "#h2#, #w9#" },
        { 9531, "INV_Shoulder_23", "=q2=Gemshale Pauldrons", "#s3#, #a4#" },
    }),
    -- 40519
    questGroup("Drifting Across the Sand", "Both factions", 40, false, {
        { 60759, "INV_Jewelry_Necklace_13", "=q2=Southmoon Pendant", "#s2#" },
    }),
    -- 40527
    questGroup("End Ukorz Sandscalp", "Horde", 40, true, {
        { 60764, "INV_Sword_36", "=q2=The Dune Blade", "#h3#, #w10#" },
        { 60765, "INV_Pants_03", "=q2=Sandmoon Greaves", "#s11#, #a3#" },
    }),
    -- 41811
    questGroup("The Farraki Ancient", "Both factions", 40, true, {
        { 41916, "INV_Chest_Samurai", "=q2=Dune Wanderer's Hauberk", "#s5#, #a3#" },
        { 41917, "INV_Pants_09", "=q2=Desert Seeker's Pants", "#s11#, #a1#" },
    }),
})

-- https://octowow.st/index.php/challenges
registerPages(eventCategory, "OctoChallengeMilestones", L["Challenge Rewards"], octoMenu, {
    { "Speedy's Starter Pack", "Level 10", "Slow & Steady", {
        { 51217, "INV_Misc_Ribbon_01", "=q2=Fashion Coin", "x5", false },
        { 964, "INV_Shirt_02", "=q1=Finely-Tailored Linen Shirt", "#s6#", "Speedy's Starter Pack (Level 10)" },
        { 4981, "INV_Misc_Bag_09_Black", "=q1=Adventurer's Belt Pouch", "", "Speedy's Starter Pack (Level 10)" },
    } },
    { "Speedy's Momentum Bundle", "Level 20", "Slow & Steady", {
        { 51217, "INV_Misc_Ribbon_01", "=q2=Fashion Coin", "x5", false },
        { 50049, "Spell_Fire_Fire", "=q1=Treasure Seeking Torch", "#s15#", "Speedy's Momentum Bundle (Level 20)" },
        { 7013, "spell_shaman_hex", "=q1=Croak Cannon", "", "Speedy's Momentum Bundle (Level 20)" },
    } },
    { "Speedy's Steady Supply", "Level 30", "Slow & Steady", {
        { 51217, "INV_Misc_Ribbon_01", "=q2=Fashion Coin", "x5", false },
        { 3762, "INV_Misc_Bag_07", "=q1=Adventurer's Satchel", "", "Speedy's Steady Supply (Level 30)" },
        { 50058, "INV_Misc_Food_02", "=q1=Black Piglet", "", "Speedy's Steady Supply (Level 30)" },
    } },
    { "Speedy's Endurance Crate", "Level 40", "Slow & Steady", {
        { 51217, "INV_Misc_Ribbon_01", "=q2=Fashion Coin", "x5", false },
        { 23714, "INV_Misc_MissileSmall_Purple", "=q1=Everlasting Firework", "", "Speedy's Endurance Crate (Level 40)" },
        { 67004, "inv_mace_01", "=q1=Decorative Flail", "#h1#", "Speedy's Endurance Crate (Level 40)" },
    } },
    { "Speedy's Patience Package", "Level 50", "Slow & Steady", {
        { 51217, "INV_Misc_Ribbon_01", "=q2=Fashion Coin", "x10", false },
        { 10683, "INV_Misc_Bag_19", "=q1=Adventurer's Knapsack", "", "Speedy's Patience Package (Level 50)" },
        { 49990, "inv_shield_21", "=q1=Turtle Shell Pauldrons", "#s3#, #a1#", "Speedy's Patience Package (Level 50)" },
    } },
    { "Speedy's Victory Chest", "Level 60", "Slow & Steady", {
        { 51217, "INV_Misc_Ribbon_01", "=q2=Fashion Coin", "x10", false },
        { 50708, "btnturtlependant", "=q1=Tiny Turtle Figurine", "", "Speedy's Victory Chest (Level 60)" },
        { 30040, "Ability_Hunter_Pet_Turtle", "=q3=Admiral Grumbleshell", "", "Speedy's Victory Chest (Level 60)" },
    } },
    { "Traveling Craftsman", "Level 20", "Traveling Craftsman", {
        { 50006, "INV_Misc_EngGizmos_swissArmy", "=q1=Gnomish Army Knife", "", "Level 20" },
    } },
    { "Traveling Craftsman", "Level 40", "Traveling Craftsman", {
        { 31825, "Spell_Fire_LavaSpawn", "=q3=Blazing Forge Kit", "", "Level 40" },
    } },
    { "Vagrant's Endeavor", "Level 60", "Vagrant's Endeavor", {
        { 50007, "Ability_Mount_RidingHorse", "=q1=Forworn Mule", "Alliance", "Level 60, Alliance" },
        { 51421, "Ability_Mount_Kodo_01", "=q1=Caravan Kodo", "Horde", "Level 60, Horde" },
    } },
    { "Brewmaster", "Level 60", "Brewmaster", {
        { 81234, "Ability_Mount_MountainRam", "=q3=Brewfest Ram", "Alliance", "Level 60, Alliance" },
        { 80455, "Ability_Mount_Kodo_03", "=q3=Brewfest Kodo", "Horde", "Level 60, Horde" },
    } },
    { "Boaring Adventure", "Level 60", "Boaring Adventure", {
        { 69173, "ability_mount_blueboar", "=q4=Black Boar", "", "Level 60" },
    } },
    { "Boaring Adventure", "Level 60, Boaring Adventure + Exhaustion + Slow & Steady", "Boaring Adventure", {
        { 50094, "INV_Sword_62", "=q1=Sword of a Thousand Truths", "#h1#, #w10#", "Level 60, Boaring Adventure + Exhaustion + Slow & Steady" },
    } },
}, "OctoChallengeItems")

addSource(51217, "Slow & Steady - Level 10/20/30/40 (5 each), 50/60 (10 each)")

local function registerOctoPage(slot, page, title, icon, groups)
    registerMenuLink(octoMenu, slot, page, icon, title)
    table.insert(AtlasLoot_HewdropDown[1][octoMenu], { { title, page } })
    registerPages(eventCategory, page, title, octoMenu, groups)
end

-- Source and faction mapping confirmed by the vendor's OctoWoW database page.
registerPages(eventCategory, "OctoVendorStock", L["Vendor Items"], octoMenu, {
    -- NPC 2849
    { "Qixdi Goodstitch", "Booty Bay", "Qixdi Goodstitch", {
        { 7337, "INV_Jewelry_Ring_31", "=q1=The Rock", "#s13#", "Booty Bay" },
        { 7339, "INV_Jewelry_Ring_07", "=q1=Miniscule Diamond Ring", "#s13#", "Booty Bay" },
        { 7340, "INV_Jewelry_Ring_10", "=q1=Flawless Diamond Solitaire", "#s13#", "Booty Bay" },
        { 7341, "INV_Jewelry_Ring_05", "=q1=Cubic Zirconia Ring", "#s13#", "Booty Bay" },
        { 7342, "INV_Belt_33", "=q1=Silver Piffeny Band", "#s13#", "Booty Bay" },
        { 29939, "INV_Jewelry_Ring_23", "=q1=Lucky Ring", "#s13#", "Booty Bay" },
        { 29940, "INV_Jewelry_Ring_13", "=q1=Swashbuckler's Signet", "#s13#", "Booty Bay" },
        { 29941, "INV_Jewelry_Ring_20", "=q1=Band of Sudden Wisdom", "#s13#", "Booty Bay" },
    } },
    -- NPC 14921
    { "Rin'wosho the Trader", "Zandalar Tribe - Revered", "Rin'wosho the Trader", {
        { 41400, "INV_Scroll_01", "=q1=Ramblings of Ol' Gazeno", "", "Zandalar Tribe - Revered" },
    } },
    -- NPC 11536, 10856, 10857
    { "Argent Dawn Quartermasters", "Honored", "Argent Dawn Quartermasters", {
        { 22014, "INV_Misc_EngGizmos_21", "=q1=Hallowed Brazier", "", "Honored" },
    } },
    -- NPC 13216, 13217
    { "Alterac Valley Supply Officers", "Alliance / Horde", "Alterac Valley Supply Officers", {
        { 19484, "INV_Misc_Book_04", "=q1=The Frostwolf Artichoke", "", "Alliance / Horde" },
    } },
}, "OctoVendorItems")

-- Each recipe below has an explicit vendor, quest reward, or drop source.
-- The two rare recipes also list other drop locations on their OctoWoW item pages.
registerOctoPage(9, "OctoRecipeSources", "Recipe Sources", "INV_Misc_Note_01", {
    { "Recipe Vendors", "Jewelcrafting", "Recipe Vendors", {
        { 70178, "INV_Misc_Note_01", "=q3=Plans: Dark Iron Signet Ring", "Jewelcrafting", "Lokhtos Darkbargainer (Blackrock Depths)" },
        { 70216, "INV_Misc_Note_01", "=q3=Plans: Orb of Clairvoyance", "Argent Dawn - Honored", "Argent Dawn quartermasters (Honored)" },
        { 56024, "INV_Misc_Note_01", "=q2=Plans: Blue Starfire", "Jewelcrafting", "Gonzo Snaphands (Tanaris); Gallitrea (Winterspring)" },
    } },
    { "Quest Recipes", "Jewelcrafting", "Quest Recipes", {
        { 70181, "INV_Misc_Note_01", "=q3=Plans: Ornate Mithril Bracelets", "Jewelcrafting", "Brittle Gnome More" },
    } },
    { "Recipe Drops", "Jewelcrafting", "Recipe Drops", {
        { 70129, "INV_Misc_Note_01", "=q3=Plans: Gemstone Compendium", "Jewelcrafting", "Blackrock Spire trash; Enthelar Valebranch (Winterspring)" },
        { 70189, "INV_Misc_Note_01", "=q3=Plans: Fangclaw Relic", "Jewelcrafting", "Shadowfang Keep trash; Son of Arugal; Lieutenant Alverold and Sir Danuvis" },
    } },
})

-- https://octowow.st/db/?zone=5130
registerOctoPage(11, "OctoWinterVeilVale", "Winter Veil Vale", "INV_Holiday_Christmas_Present_01", {
    -- 40743
    questGroup("Exchanging Foreign Food", "Both factions", 5, false, {
        { 60984, "btncookie01", "=q1=Icepaw Cookie", "x10" },
    }, nil, "Winter Veil"),
    -- 40744
    questGroup("Gifts to Wrap", "Both factions", 5, false, {
        { 60985, "Spell_Misc_ConjureManaJewel", "=q2=Icepaw Talisman", "#s14#" },
    }, nil, "Winter Veil"),
    -- 40746
    questGroup("The Evil Winter Grell", "Both factions", 5, false, {
        { 51060, "INV_Holiday_Christmas_Present_01", "=q1=Winter Veil Gift Box", "" },
    }, nil, "Winter Veil"),
    -- 40772
    questGroup("The Abominable Yeti", "Both factions", 50, false, {
        { 61082, "INV_Jewelry_Necklace_04", "=q2=Coldhowl's Necklace", "#s2#" },
    }, nil, "Winter Veil"),
    -- 40778
    questGroup("Zoki is No Thief!", "Both factions", 55, false, {
        { 21254, "INV_Misc_Food_62", "=q1=Winter Veil Cookie", "x10" },
        { 21241, "INV_Drink_16", "=q1=Winter Veil Eggnog", "x10" },
    }, nil, "Winter Veil"),
    -- 40779
    questGroup("The Terrible Krampus", "Both factions", 55, false, {
        { 84038, "INV_Misc_Bone_04", "=q1=Mini Krampus", "" },
    }, nil, "Winter Veil"),
    -- 40779
    questGroup("The Terrible Krampus", "Both factions", 55, true, {
        { 61086, "INV_Helmet_67", "=q3=Reveler's Hat", "#s1#, #a1#" },
        { 61087, "INV_Hammer_16", "=q3=Winter Veil Branch", "#h2#, #w6#" },
        { 61088, "INV_Belt_04", "=q3=Greatfather Winter's Belt", "#s10#, #a2#" },
    }, nil, "Winter Veil"),
    -- 40784
    questGroup("A Voucher Of A Lifetime!", "Both factions", 10, false, {
        { 21044, "INV_Misc_Branch_01", "=q3=Winter Veil Reindeer", "" },
    }, nil, "Winter Veil"),
    -- 50318
    questGroup("Bracing The Inevitable", "Both factions", 1, false, {
        { 51060, "INV_Holiday_Christmas_Present_01", "=q1=Winter Veil Gift Box", "" },
    }, nil, "Winter Veil"),
    -- 50319
    questGroup("Snowball Wars: Episode I", "Both factions", 1, false, {
        { 51060, "INV_Holiday_Christmas_Present_01", "=q1=Winter Veil Gift Box", "" },
    }, nil, "Winter Veil"),
    -- 50321
    questGroup("The Icy Menace", "Both factions", 1, false, {
        { 51250, "INV_Misc_Food_62", "=q2=Miniature Winter Veil Tree", "" },
        { 51251, "Ability_EyeOfTheOwl", "=q1=Hedwig", "" },
    }, nil, "Winter Veil"),
    -- 50326
    questGroup("Grizzlore Wants Thunder", "Both factions", 1, false, {
        { 51253, "INV_Misc_Book_02", "=q1=Tome of Disguise: Furbolg", "" },
    }, nil, "Winter Veil"),
    -- 50328
    questGroup("Jolly Holly Dances Prolly", "Both factions", 1, false, {
        { 21519, "INV_Misc_Herb_09", "=q1=Mistletoe", "x10" },
        { 21721, "INV_Potion_20", "=q1=Moonglow", "x10" },
    }, nil, "Winter Veil"),
    -- 80606
    questGroup("Revenge on Game Masters!", "Both factions", 1, false, {
        { 84039, "INV_Misc_Food_54", "=q2=Tinsel's Carrot", "#s14#" },
    }, nil, "Winter Veil"),
})

-- Hatchling sources: https://octowow.st/forum/viewtopic.php?t=3295
registerOctoPage(13, "OctoWorldDrops", "Open World Drops", "INV_Misc_Bag_10", {
    { "Winterspring", "", "Winterspring", {
        { 42282, "INV_Misc_Gem_Pearl_01", "=q1=Cracked Warden Orb", "Quest Item - 4%", "Tideblade Mistress, Tideblade Marauder, Tideblade Hunter, Tideblade Slave (4%)" },
    } },
    { "Spider Hatchlings", "", "Spider Hatchlings", {
        { 37003, "INV_Misc_MonsterSpiderCarapace_01", "=q1=Tarantula Hatchling", "Companion - 0.5%", "Tarantula, Greater Tarantula, Chatter (0.5%)" },
        { 37004, "INV_Misc_MonsterSpiderCarapace_01", "=q1=Timberweb Hatchling", "Companion - 0.5%", "Timberweb Recluse (0.5%)" },
        { 37007, "INV_Misc_MonsterSpiderCarapace_01", "=q1=Black Widow Hatchling", "Companion - 0.5%", "Black Widow Hatchling (0.5%)" },
        { 37008, "INV_Misc_MonsterSpiderCarapace_01", "=q1=Night Web Hatchling", "Companion - 0.5%", "Young Night Web Spider, Night Web Spider, Vicious Night Web Spider, Night Web Matriarch (0.5%)" },
        { 37013, "INV_Misc_MonsterSpiderCarapace_01", "=q1=Darkmist Hatchling", "Companion - 0.5%", "Darkmist Spider, Darkmist Lurker, Darkmist Recluse, Darkmist Silkspinner, Darkmist Widow (0.5%)" },
    } },
})

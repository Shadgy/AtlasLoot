-- Run from the addon's root with Lua 5.0: lua tests/octowow.lua
local openedPage
AtlasLoot = {
    L = setmetatable({}, { __index = function(_, key) return key end }),
    ShowItemsFrame = function(page) openedPage = page end,
}
AtlasLootCharDB = { WishlistGroupedByDungeon = true }
AtlasLoot_Data = {}
RED_FONT_COLOR_CODE = "|cffff2020"
GREEN_FONT_COLOR_CODE = "|cff00ff00"
NORMAL_FONT_COLOR_CODE = "|cffffd200"
ITEM_QUALITY_COLORS = {
    [0] = { hex = "|cff9d9d9d" }, { hex = "|cffffffff" }, { hex = "|cff1eff00" },
    { hex = "|cff0070dd" }, { hex = "|cffa335ee" }, { hex = "|cffff8000" }, { hex = "|cffe6cc80" },
}
ITEM_SPELL_CHARGES_P1 = "%d Charges"
ITEM_RANDOM_ENCHANT = "Random Enchantment"
format = string.format
getn = table.getn
tinsert = table.insert
strlen = string.len
GetItemInfo = function() end
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

dofile("Core/HelperFunctions.lua")
dofile("Core/TextParsing.lua")
dofile("Core/WishList.lua")
dofile("Core/Search.lua")

local function loadDatabase(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("*a")
    file:close()
    -- Standalone Lua requires removing the BOM present in upstream tables.
    if string.sub(source, 1, 3) == "\239\187\191" then
        source = string.sub(source, 4)
    end
    assert(loadstring(source, "@"..path))()
end

local addonVersion
for line in io.lines("AtlasLoot.toc") do
    local _, _, version = string.find(line, "^## Version:%s*(%S+)")
    addonVersion = version or addonVersion
    local path = string.gsub(line, "%s+$", "")
    if string.find(path, "^Database\\.*%.lua$") then
        loadDatabase((string.gsub(path, "\\", "/")))
    end
end
assert(addonVersion, "AtlasLoot.toc has no version")

local function linksTo(rows, target)
    for _, row in ipairs(rows) do
        if row[2] == target then return true end
    end
    return false
end

local function checkRegistration(page, category)
    local metadata = AtlasLoot_TableNames[page]
    assert(metadata and metadata[2] == category and type(metadata[1]) == "string" and metadata[1] ~= "",
        page.." has no registered title or category")
end

local function checkSource(id, text)
    local source = AtlasLoot_Data.AtlasLootSources[id]
    assert(type(source) == "string" and source ~= "", id.." has no tooltip source")
    if text then
        assert(string.find(source, text, 1, true), id.." is missing "..text.." from its tooltip source")
    end
end

local excluded = { [3008] = true, [7338] = true, [33218] = true }

local function checkLootPage(page, category)
    checkRegistration(page, category)
    local rows = assert(AtlasLoot_Data[category][page], page.." is missing")
    local usedSlots = {}
    local itemNames = {}
    local itemCount = 0
    for _, row in ipairs(rows) do
        local slot, id = row[1], row[2]
        assert(type(slot) == "number" and slot >= 1 and slot <= 30 and slot == math.floor(slot),
            page.." contains an invalid item slot")
        assert(not usedSlots[slot], page.." repeats item slot "..slot)
        usedSlots[slot] = true
        if type(id) == "number" and id > 0 then
            assert(not excluded[id], page.." includes an item held back from verification")
            assert(not itemNames[id], page.." repeats item "..id)
            local name = string.gsub(row[4], "=q%d+=", "")
            assert(name ~= "" and type(row[3]) == "string" and row[3] ~= "", id.." has no name or icon")
            itemNames[id] = name
            itemCount = itemCount + 1

            checkSource(id)
            openedPage = nil
            AtlasLoot.Search(name)
            local found, _, _, _, sourcePage = AtlasLoot.GetOriginalDataFromSearchResult(id)
            assert(openedPage == "SearchResultPage1" and found == id and sourcePage == page.."|"..category,
                name.." ("..id..") cannot be found on "..page.." through AtlasLoot search")
        end
    end
    assert(itemCount > 0, page.." has no items")
    return itemNames, itemCount
end

local expectedPages = {
    SWVQuestRewards = {
        [60622] = "Ring of the Academy", [60624] = "Goldplated Royal Crossbow",
        [60625] = "Golden Gauntlets of Stormwind", [60626] = "Regal Goldthreaded Sash",
    },
    WHCQuestRewards = {[42264] = "Hauberk of Bloodshed", [42265] = "Cloudtotem Cloak"},
    BFDQuestRewards = {[41919] = "Starbloom Ring"},
    OctoChallengeItems = {[90051] = "Bokken", [90060] = "Ring of Friendship", [90061] = "Ring of Friendship"},
    OctoVendorItems = {[90053] = "Simple Katana"},
}

local function checkExpectedItems(page, presentItems)
    for id, name in pairs(expectedPages[page] or {}) do
        assert(presentItems[id] == name, page.." is missing "..name.." ("..id..")")
    end
end

checkRegistration("OCTOMENU", "MENUS")
assert(linksTo(AtlasLoot_Data.MENUS.MAINMENU, "OCTOMENU"), "Missing Octo entry in main menu")
assert(AtlasLoot_ButtonRegistry.OCTOMENU.Back_Page == "MAINMENU", "Octo menu cannot return to main menu")

local extraItems = 0
for _, page in ipairs({"OctoChallengeItems", "OctoVendorItems"}) do
    assert(linksTo(AtlasLoot_Data.MENUS.OCTOMENU, page), page.." is missing from the Octo menu")
    assert(AtlasLoot_ButtonRegistry[page].Back_Page == "OCTOMENU", page.." has no return link")
    local itemNames, count = checkLootPage(page, "AtlasLootWorldEvents")
    checkExpectedItems(page, itemNames)
    extraItems = extraItems + count
end

local questPages = 0
local questItems = 0
for page in pairs(AtlasLoot_Data.AtlasLootItems) do
    if string.find(page, "QuestRewards%d*$") then
        local navigation = assert(AtlasLoot_ButtonRegistry[page], page.." has no navigation registration")
        local previous = navigation.Prev_Page and AtlasLoot_ButtonRegistry[navigation.Prev_Page]
        assert(previous and previous.Next_Page == page, page.." cannot be reached from the preceding loot page")
        assert(navigation.Back_Page and AtlasLoot_Data.MENUS[navigation.Back_Page], page.." has no return link")
        assert(AtlasLoot.GetLootTableParentName(page), page.." has no grouped instance")

        local inDropdown = false
        for _, rows in pairs(AtlasLoot_HewdropDown_SubTables) do
            if linksTo(rows, page) then
                inDropdown = true
                break
            end
        end
        assert(inDropdown, page.." is missing from the instance dropdown")

        local itemNames, count = checkLootPage(page, "AtlasLootItems")
        checkExpectedItems(page, itemNames)
        questPages = questPages + 1
        questItems = questItems + count
    end
end
for _, page in ipairs({"SWVQuestRewards", "WHCQuestRewards", "BFDQuestRewards"}) do
    assert(AtlasLoot_Data.AtlasLootItems[page], page.." is missing")
end
assert(questItems == 79, "Expected 79 quest items, found "..questItems)
assert(extraItems == 4, "Expected four Octo menu items, found "..extraItems)

checkSource(55055, "Shen'dralar Provisioner")
checkSource(55059, "Shen'dralar Provisioner")
checkSource(55056, "Tailoring")
checkSource(55060, "Jewelcrafting")
for id = 58251, 58259 do
    checkSource(id, "Elisandra Spellbinder")
end

local function findLootRow(page, item)
    for _, entry in ipairs(AtlasLoot_Data.AtlasLootItems[page]) do
        if entry[2] == item then return entry end
    end
end

local ward = assert(findLootRow("ZGJindo", 83005), "Hexxer's Ward is missing from Jin'do")
assert(not findLootRow("AQ20Moam", 83005) and not ward[6], "Hexxer's Ward is a conditional Jin'do quest drop")
checkSource(83005, "Jin'do the Hexxer")
AtlasLoot.Search("Hexxer's Ward")
local wardID, _, _, _, wardPage = AtlasLoot.GetOriginalDataFromSearchResult(83005)
assert(wardID == 83005 and wardPage == "ZGJindo|AtlasLootItems", "Search must open Jin'do for Hexxer's Ward")
assert(findLootRow("TCGWardens", 83230)[6] == "33.3%", "Warden's Vest must show the wardens' per-item rate")
assert(findLootRow("LKHBroodQueenAraxxna", 37011)[6] == "20%", "Araxxna's Hatchling is missing its drop rate")
assert(AtlasLoot_ButtonRegistry.SWRTrash.Next_Page == "SWRTrashOctoExtra"
    and AtlasLoot_ButtonRegistry.SWRTrashOctoExtra.Next_Page == "SWRQuestRewards",
    "Stormwrought navigation should reach both the extra loot and quest rewards pages")

assert(linksTo(AtlasLoot_Data.MENUS.OCTOMENU, "OCTOQUESTREWARDSMENU"), "Missing OctoWoW quest rewards menu")
assert(linksTo(AtlasLoot_Data.MENUS.OCTOQUESTREWARDSMENU, "OctoZoneRewards1581"), "Missing Deadmines quest page")
assert(findLootRow("OctoZoneRewards1581", 6087), "Deadmines quest page is missing Chausses of Westfall")
checkSource(6087, "The Defias Brotherhood")
checkSource(6087, "Choose one")
checkSource(51217, "Slow & Steady")
checkSource(70216, "Argent Dawn quartermasters")
assert(AtlasLoot_ButtonRegistry.OctoChallengeItems.Next_Page == "OctoChallengeMilestones", "Missing challenge reward continuation")

local function checkBwlDrop(page, id, name, rate, source)
    local row = assert(findLootRow(page, id), "Missing Blackwing Lair drop "..id)
    assert(row[6] == rate, "Unexpected drop rate for "..id)
    checkSource(id, source)
    AtlasLoot.Search(name)
    local found, _, _, _, sourcePage = AtlasLoot.GetOriginalDataFromSearchResult(id)
    assert(found == id and sourcePage == page.."|AtlasLootItems", "Search opened the wrong source for "..id)
end

checkBwlDrop("BWLLashlayer", 33083, "Elementium Sharpening Stone", "25%", "Broodlord Lashlayer (25%)")
checkBwlDrop("BWLChromaggus", 33084, "Pristine Chromatic Scale", "25%", "Chromaggus (25%)")
assert(not findLootRow("TMHKronn", 33084), "Chromaggus scale should not be offered at an unconfirmed encounter")
checkBwlDrop("BWLNefarianExtra", 61760, 'Burnt Copy of "Vorgendor"', nil, "Scythe of the Goddess")
for _, id in ipairs({17962, 17963, 17964, 17965, 17969}) do
    assert(findLootRow("BWLNefarianExtra", id)[6] == "20%", "Sack of Gems should be one of the five 20% rolls")
    checkSource(id, "Nefarian (20%)")
end
for _, id in ipairs({21138, 21142}) do
    assert(findLootRow("BWLNefarianExtra", id)[6] == nil, "Conditional loot should not show an unconditional rate")
    checkSource(id, "Nefarian")
end
assert(findLootRow("BWLNefarian", "BWLNefarianExtra"), "The Nefarian page needs a link to Additional Loot")
assert(linksTo(AtlasLoot_HewdropDown_SubTables.BlackwingLair, "BWLNefarianExtra"), "Missing Additional Loot submenu")
assert(AtlasLoot.GetLootTableParentName("BWLNefarianExtra") == "Blackwing Lair", "Missing Nefarian page group")
assert(AtlasLoot_ButtonRegistry.BWLNefarian.Next_Page == "BWLNefarianExtra"
    and AtlasLoot_ButtonRegistry.BWLNefarianExtra.Back_Page == "BWLNefarian",
    "Missing navigation between Nefarian loot pages")

checkRegistration("OctoCapyReferences", "AtlasLootWorldEvents")
assert(linksTo(AtlasLoot_Data.MENUS.OCTOMENU, "OctoCapyReferences"), "Missing Capy DB references menu entry")
assert(AtlasLoot_ButtonRegistry.OctoCapyReferences.Back_Page == "OCTOMENU", "Missing Capy DB return link")
assert(AtlasLoot_Data.AtlasLootSources[33218] == nil, "Capy lead must not enter verified sources")
assert(AtlasLoot_Data.AtlasLootCapySources[3008] == nil and AtlasLoot_Data.AtlasLootCapySources[7338] == nil,
    "Independently verified items must not be labeled Capy-only")
AtlasLoot.Search("Field Medic's Band")
local found, _, _, _, sourcePage = AtlasLoot.GetOriginalDataFromSearchResult(33218)
assert(found == 33218 and sourcePage == "OctoCapyReferences|AtlasLootWorldEvents", "Capy reference is not searchable")

local searchRows = AtlasLoot.GetSearchResultPage(1)
assert(getn(searchRows) > 0, "A successful search should populate the results page")

AtlasLoot.Search(" Veteran's Plate Shoulderguards ")
local setItem, setIcon, setName, _, setSource = AtlasLoot.GetOriginalDataFromSearchResult(33417)
assert(setItem == 33417 and setIcon == "INV_Shoulder_20" and setName == "=q4=Veteran's Plate Shoulderguards",
    "An uncached set item should use its bundled name, quality and icon")
assert(setSource == "PVPSET|MENUS" and AtlasLoot.GetOriginalDataFromSearchResult(33693) == 33693,
    "Both original IDs must remain available in the search data")

local function displayedItemIDs()
    local ids = {}
    local rows = AtlasLoot.GetSearchResultPage(1)
    for _, entry in ipairs(rows) do
        if type(entry[2]) == "number" and entry[2] > 0 then table.insert(ids, entry[2]) end
    end
    return ids
end

local shown = displayedItemIDs()
local variants = assert(AtlasLoot.GetSearchResultVariants(shown[1]))
assert(getn(shown) == 1 and getn(variants) == 2, "Equivalent gear should show one result with both variants")
assert(variants[1][2] == 33417 and variants[2][2] == 33693, "A collapsed result must keep the original IDs")

local savedVariantResults = AtlasLootCharDB.SearchResult
UnitFactionGroup = function() return "Horde" end
AtlasLoot.SearchResult = nil
shown = displayedItemIDs()
assert(getn(shown) == 1 and shown[1] == 33693, "Restored results should prefer the player's faction")
assert(AtlasLootCharDB.SearchResult == savedVariantResults and getn(savedVariantResults) == 2,
    "Collapsing and restoring results must preserve the stored rows")
variants = assert(AtlasLoot.GetSearchResultVariants(33693))

local choices, selectedItem, selectedSource = {}, nil, nil
AtlasLoot.OpenItemSource = function(id, source) selectedItem, selectedSource = id, source end
AtlasLoot.Hewdrop = {
    Open = function(_, _, _, _, _, addChoices) addChoices() end,
    AddLine = function(_, ...) table.insert(choices, arg) end,
}
AtlasLoot.ShowSearchResultVariants({}, variants)
assert(getn(choices) == 3 and string.find(choices[2][2], "Alliance", 1, true)
    and string.find(choices[3][2], "Horde", 1, true), "Both original variants must appear in the choice menu")
for index, id in ipairs({33417, 33693}) do
    local choice = choices[index + 1]
    for i = 1, getn(choice), 2 do
        if choice[i] == "func" then choice[i + 1]() end
    end
    assert(selectedItem == id and selectedSource == "PVPSET|MENUS", "The variant menu must open the exact source ID")
end
UnitFactionGroup = nil

AtlasLoot.Search("Ring of Friendship")
shown = displayedItemIDs()
assert(getn(shown) == 2, "Same-name items with different gameplay must remain separate")

local battery = 0
for _, entry in ipairs(AtlasLoot_Data.AtlasLootItems.GnMekgineerThermaplugg) do
    if entry[2] == 60098 then
        battery = battery + 1
        assert(not entry[6] and string.find(entry[4], "=q3=", 1, true), "The battery is a crafted blue item")
    end
end
assert(battery == 1, "The battery must appear only once on the Thermaplugg page")
checkSource(60098, "Engineering")

local defaultGetItemInfo = GetItemInfo
GetItemInfo = function(id)
    if id == 33417 then return "Cached Shoulder Name", nil, 4, nil, nil, nil, nil, nil, "Interface\\Icons\\INV_Shoulder_21" end
end
AtlasLoot.Search("Cached Shoulder Name")
local cachedSetItem, cachedSetIcon, cachedSetName = AtlasLoot.GetOriginalDataFromSearchResult(33417)
assert(cachedSetItem == 33417 and cachedSetIcon == "INV_Shoulder_21" and cachedSetName == "=q4=Cached Shoulder Name",
    "Set search should prefer localized names and icons from the client cache")
GetItemInfo = defaultGetItemInfo

AtlasLoot.Search("Blackened Defias Armor")
local namedSetItem, _, _, _, namedSetSource = AtlasLoot.GetOriginalDataFromSearchResult(10399)
assert(namedSetItem == 10399 and namedSetSource ~= "PRE60SET|MENUS" and getn(AtlasLootCharDB.SearchResult) == 1,
    "A named loot row should win over its set drawer and only appear once")

AtlasLootCharDB.PartialMatching = true
AtlasLoot.Search("Veteran")
local firstSetPage, setPageCount = AtlasLoot.GetSearchResultPage(1)
assert(setPageCount > 1 and getn(firstSetPage) == 30, "Set search results should paginate")
local lastSetPage = AtlasLoot.GetSearchResultPage(setPageCount)
assert(getn(lastSetPage) > 0 and getn(lastSetPage) <= 30, "The last set results page should contain items")
AtlasLootCharDB.PartialMatching = false

AtlasLoot.Search("zz_octo_missing_test_item")
local emptyRows, emptyPageCount = AtlasLoot.GetSearchResultPage(0)
assert(getn(emptyRows) == 0 and emptyPageCount == 1, "An empty search should clear stale rows and stay on page one")

local function fakeTooltip(name)
    return {
        GetFrameType = function() return "GameTooltip" end,
        GetName = function() return name end,
        NumLines = function(self)
            for index, text in ipairs(self.lines) do
                local line = text
                _G[name.."TextLeft"..index] = { GetText = function() return line end }
            end
            return table.getn(self.lines)
        end,
        RegisterEvent = function() end,
        SetScript = function(self, name, script) self[name] = script end,
        GetScript = function(self, name) return self[name] end,
        SetOwner = function(self) self.lines = {} end,
        SetHyperlink = function(self)
            self.lines = {}
            for _, line in ipairs(self.nativeLines or {}) do table.insert(self.lines, line) end
        end,
        SetText = function(self, line) self.lines = { line } end,
        AddLine = function(self, line) table.insert(self.lines, line) end,
        Show = function() end,
        IsOwned = function() return false end,
    }
end

GetAddOnMetadata = function() return addonVersion end
AceLibrary = function() return {} end
StaticPopupDialogs = {}
SlashCmdList = {}
CreateFrame = fakeTooltip
SetTooltipMoney = function() end
GetItemQualityColor = function() return 1, 1, 1, "|cffffffff" end
RED_FONT_COLOR = { r = 1, g = 0, b = 0 }
GameTooltip = fakeTooltip("GameTooltip")
ItemRefTooltip = fakeTooltip("ItemRefTooltip")
AtlasLootTooltip = fakeTooltip("AtlasLootTooltip")
AtlasLootTooltip2 = fakeTooltip("AtlasLootTooltip2")

local savedData, savedSettings = AtlasLoot_Data, AtlasLootCharDB
dofile("Core/AtlasLoot.lua")
dofile("Core/Tooltip.lua")
ItemRefTooltip:SetHyperlink("item:33218:0:0:0")
assert(table.getn(ItemRefTooltip.lines) == 0, "Tooltip hook should tolerate uninitialized source tables")
AtlasLoot_Data, AtlasLootCharDB = savedData, savedSettings

-- Saved lists from older releases should open Jin'do for the corrected item.
local wishlist, searchResult = AtlasLootCharDB.WishList, AtlasLootCharDB.SearchResult
local function oldWard()
    return { 1, 83005, "INV_Misc_Gem_Stone_01", "=q1=Perfect Obsidian Shard", "", "AQ20Moam|AtlasLootItems" }
end
AtlasLootCharDB.WishList = { oldWard() }
AtlasLootCharDB.SearchResult = { oldWard() }
AtlasLootCharDB.FirstTime = false
UISpecialFrames = {}
IsAddOnLoaded = function() return false end
AtlasLoot.Options_OnLoad = function() end
AtlasLootItemsFrame_Background = { SetTexture = function() end }
AtlasLootItemsFrame = { SetBackdropColor = function() end }
local registeredMenu = {}
AtlasLoot.HewdropRegister = function() error(registeredMenu) end
local loaded, menuReason = pcall(AtlasLoot.ItemsFrame_OnEvent, { UnregisterEvent = function() end }, "PLAYER_ENTERING_WORLD")
assert(not loaded and menuReason == registeredMenu, "Saved item migration failed before menu initialization: "..tostring(menuReason))
for _, list in ipairs({ AtlasLootCharDB.WishList, AtlasLootCharDB.SearchResult }) do
    assert(list[1][4] == ward[4] and list[1][6] == "ZGJindo|AtlasLootItems", "Saved Hexxer's Ward must show the corrected name and source")
end
AtlasLootCharDB.WishList, AtlasLootCharDB.SearchResult = wishlist, searchResult

-- Stop at the first rendering call after the original page key is normalized.
local rendering = {}
AtlasLootItemsFrame = { refresh = {}, queue = {} }
AtlasLootItemsFrameContainer = { IsShown = function() return false end }
UIFrameIsFading = function() error(rendering) end
local ok, reason = pcall(AtlasLoot.ShowItemsFrame, "SearchResult")
assert(not ok and reason == rendering and AtlasLootCharDB.LastBoss == "SearchResultPage1",
    "An older saved search key should open page one without a Lua error")

local row = { itemID = 33218, GetWidth = function() return 30 end }
local function tooltipContains(tooltip, text)
    for _, line in ipairs(tooltip.lines) do
        if string.find(line, text, 1, true) then return true end
    end
end

local function assertCapyLine(tooltip)
    assert(tooltipContains(tooltip, "Capy DB only - Skirmisher's Cache (OctoWoW source unverified)"), "Capy hover note missing")
end

AtlasLootCharDB.ShowSource = false
ItemRefTooltip:SetHyperlink("item:33218:0:0:0")
assertCapyLine(ItemRefTooltip)
ItemRefTooltip:SetHyperlink("item:60622:0:0:0")
assert(table.getn(ItemRefTooltip.lines) == 0 and ItemRefTooltip.atlasLootLine == nil,
    "Hovering a different item should clear the previous Capy note")
ItemRefTooltip:SetHyperlink("item:33218:0:0:0")
assertCapyLine(ItemRefTooltip)
ItemRefTooltip:OnHide()
assert(ItemRefTooltip.itemID == nil and ItemRefTooltip.atlasLootLine == nil, "Hiding the tooltip should clear provenance")
AtlasLoot.ItemButton_OnEnter(row)
assert(tooltipContains(AtlasLootTooltip, "Item stats unavailable from the client"), "Uncached item tooltip must explain missing stats")
assertCapyLine(AtlasLootTooltip)

GetItemInfo = function() return "Field Medic's Band" end
AtlasLoot.ItemButton_OnEnter(row)
assert(table.getn(AtlasLootTooltip.lines) == 1, "Cached Capy tooltip should show just one source note")
assertCapyLine(AtlasLootTooltip)

row.itemID = 60622
AtlasLoot.ItemButton_OnEnter(row)
assert(table.getn(AtlasLootTooltip.lines) == 0, "Verified source should respect the tooltip setting")
AtlasLootCharDB.ShowSource = true
AtlasLoot.ItemButton_OnEnter(row)
assert(string.find(AtlasLootTooltip.lines[1], "Stormwind Vault", 1, true), "Verified source missing from the addon tooltip")
assert(not string.find(AtlasLootTooltip.lines[1], "Capy", 1, true), "Verified source mislabeled as Capy")

local handwraps = {
    itemID = 33240,
    itemIDName = "|cff0070ddFurbolg Medicine Handwraps|r",
    itemIDExtra = "Hands, Cloth",
    droprate = "16.24%",
    sourcePage = "TMHKarrsh|AtlasLootItems",
    GetWidth = row.GetWidth,
}
GetItemInfo = function() end
AtlasLoot.ItemButton_OnEnter(handwraps)
local archivedStats = "Tortoise-WoW archive (OctoWoW stats unverified)"
for _, text in ipairs({ "Furbolg Medicine Handwraps", "Hands, Cloth", "16.24%", "Karrsh the Sentinel",
    "OctoWoW roadmap: Phase 5", archivedStats, "66 Armor", "+14 Stamina", "+8 Intellect", "+16 Spirit" }) do
    assert(tooltipContains(AtlasLootTooltip, text), "Missing uncached Timbermaw tooltip field: "..text)
end
assert(not tooltipContains(AtlasLootTooltip, "Retrieving item information"), "Future items should show a catalog preview")

local defenders = { itemID = 33237, sourcePage = "TMHKarrsh|AtlasLootItems", GetWidth = row.GetWidth }
AtlasLoot.ItemButton_OnEnter(defenders)
for _, text in ipairs({ "Timbermaw Defenders", "581 Armor", "+15 Strength", "+20 Stamina", "+10 Shadow Resistance",
    "Defense +6", "Requires Level 60", "16.43%", archivedStats }) do
    assert(tooltipContains(AtlasLootTooltip, text), "Missing Timbermaw Defenders tooltip field: "..text)
end
assert(not tooltipContains(AtlasLootTooltip, "Item stats unavailable from the client"), "The archive should replace the missing-stats message")

AtlasLoot.ItemButton_OnEnter({ itemID = 33242, sourcePage = "TMHKarrsh|AtlasLootItems", GetWidth = row.GetWidth })
assert(tooltipContains(AtlasLootTooltip, "81 - 151 Damage") and tooltipContains(AtlasLootTooltip, "Speed 2.10")
    and tooltipContains(AtlasLootTooltip, "200 to 240 Physical damage"), "The archive should show weapon damage, speed and proc text")

GetItemInfo = function() return "Furbolg Medicine Handwraps", "item:33240:0:0:0", 3 end
AtlasLoot.ItemButton_OnEnter(handwraps)
assert(not tooltipContains(AtlasLootTooltip, archivedStats) and not tooltipContains(AtlasLootTooltip, "66 Armor"),
    "Cached items must use only the client tooltip")

assert(AtlasLoot.GetOctoLootPhase("TMHKarrsh|AtlasLootItems", 33240) == 5, "Missing roadmap mapping for Timbermaw raid")
assert(not AtlasLoot.GetOctoLootPhase("Timbermaw|AtlasLootRepItems", 16768), "Timbermaw reputation should not inherit the raid phase")
assert(not AtlasLoot.GetOctoLootPhase("LKHGrizikil|AtlasLootItems", 61251), "Lower Karazhan should not inherit the Tower's phase")
assert(not AtlasLoot.GetOctoLootPhase("KARASET|MENUS", 61251), "The mixed Karazhan set menu should respect the item's source")

GetItemInfo = function() end
AtlasLoot.ContainerItem_OnEnter({
    itemID = 22428, sourcePage = "T3SET|MENUS",
    GetWidth = row.GetWidth, GetHeight = row.GetWidth,
})
assert(tooltipContains(AtlasLootTooltip, "Redemption Helm") and tooltipContains(AtlasLootTooltip, "OctoWoW roadmap: Phase 6"),
    "Set drawers should use the catalog item name and raid phase when the cache is empty")
assert(tooltipContains(AtlasLootTooltip, archivedStats), "Set drawers should show archived stats too")
assert(tooltipContains(AtlasLootTooltip, "8 pieces:"), "Set drawers should show set bonuses")

local avenger = { itemID = 47035, sourcePage = "AQ40Paladin|AtlasLootSetItems", GetWidth = row.GetWidth }
AtlasLoot.ItemButton_OnEnter(avenger)
assert(AtlasLoot.ItemToPreviewSet[47035] == 645 and AtlasLoot.ItemToPreviewSet[47040] == 646,
    "The tank and healer T2.5 variants must map to distinct sets")
assert(tooltipContains(AtlasLootTooltip, "Avenger's Battleplate") and tooltipContains(AtlasLootTooltip, "3 pieces:")
    and tooltipContains(AtlasLootTooltip, "Judgement of Righteousness") and tooltipContains(AtlasLootTooltip, "5 pieces:")
    and tooltipContains(AtlasLootTooltip, "46"), "An uncached tank T2.5 piece should show both set bonuses")

GetItemInfo = function() return "Avenger's Legguards", "item:47035:0:0:0", 4 end
AtlasLootTooltip.nativeLines = { "Avenger's Legguards", "(3) Set: Native set bonus" }
AtlasLoot.ItemButton_OnEnter(avenger)
assert(tooltipContains(AtlasLootTooltip, "Native set bonus") and not tooltipContains(AtlasLootTooltip, "Avenger's Battleplate"),
    "Native set bonuses must take precedence over addon data")
AtlasLootTooltip.nativeLines = { "Avenger's Legguards", "Set: Active native bonus" }
AtlasLoot.ItemButton_OnEnter(avenger)
assert(tooltipContains(AtlasLootTooltip, "Active native bonus") and not tooltipContains(AtlasLootTooltip, "3 pieces:"),
    "An active native bonus must also suppress the supplement")
AtlasLootTooltip.nativeLines = { "Avenger's Legguards", "796 Armor" }
AtlasLoot.ItemButton_OnEnter(avenger)
assert(tooltipContains(AtlasLootTooltip, "796 Armor") and tooltipContains(AtlasLootTooltip, "Avenger's Battleplate"),
    "A cached item without native bonuses should receive the set section")
local function countTankBonuses(tooltip)
    local count = 0
    for _, line in ipairs(tooltip.lines) do
        if string.find(line, "pieces:", 1, true) then count = count + 1 end
    end
    return count
end
AtlasLoot.AddItemTooltipDetails(AtlasLootTooltip, 47035)
assert(countTankBonuses(AtlasLootTooltip) == 2, "Adding tooltip details twice must not duplicate set bonuses")
ItemRefTooltip:SetHyperlink("item:47035:0:0:0")
assert(countTankBonuses(ItemRefTooltip) == 2, "Item links should show the same missing set bonuses")
ItemRefTooltip:SetHyperlink("item:70540:0:0:0")
assert(countTankBonuses(ItemRefTooltip) == 0, "Matching names alone must never select a set")
AtlasLootTooltip.nativeLines = nil

local showItemsFrame = AtlasLoot.ShowItemsFrame
local refreshed = 0
AtlasLoot.ShowItemsFrame = function() refreshed = refreshed + 1 end
local waiting = { refreshTime = 1, queue = { [33240] = true }, refresh = { "TMHKarrsh", "AtlasLootItems", "Karrsh" } }
GetItemInfo = function() end
AtlasLoot.ItemsFrame_OnUpdate(waiting, 2)
assert(refreshed == 0 and not waiting.refreshTime and not next(waiting.queue), "Expired requests must stop when the cache has no new data")
waiting.refreshTime, waiting.queue = 1, { [33240] = true, [33241] = true }
GetItemInfo = function(id) if id == 33240 then return "Furbolg Medicine Handwraps" end end
AtlasLoot.ItemsFrame_OnUpdate(waiting, 2)
assert(refreshed == 1, "Items that resolve before the deadline should refresh the page")
AtlasLoot.ShowItemsFrame = showItemsFrame

print(string.format("OctoWoW integration passed for %d quest pages, %d catalog items, Blackwing Lair drops and 1 Capy reference.", questPages, questItems + extraItems))

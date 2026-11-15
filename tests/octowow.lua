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
ITEM_SPELL_CHARGES_P1 = "%d Charges"
ITEM_RANDOM_ENCHANT = "Random Enchantment"
format = string.format
getn = table.getn
GetItemInfo = function() end
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

dofile("Core/HelperFunctions.lua")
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

for line in io.lines("AtlasLoot.toc") do
    local path = string.gsub(line, "%s+$", "")
    if string.find(path, "^Database\\.*%.lua$") then
        loadDatabase((string.gsub(path, "\\", "/")))
    end
end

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
AtlasLoot.Search("zz_octo_missing_test_item")
local emptyRows, emptyPageCount = AtlasLoot.GetSearchResultPage(0)
assert(getn(emptyRows) == 0 and emptyPageCount == 1, "An empty search should clear stale rows and stay on page one")

local function fakeTooltip()
    return {
        GetFrameType = function() return "GameTooltip" end,
        RegisterEvent = function() end,
        SetScript = function(self, name, script) self[name] = script end,
        GetScript = function(self, name) return self[name] end,
        SetOwner = function(self) self.lines = {} end,
        SetHyperlink = function(self) self.lines = {} end,
        SetText = function(self, line) self.lines = { line } end,
        AddLine = function(self, line) table.insert(self.lines, line) end,
        Show = function() end,
        IsOwned = function() return false end,
    }
end

GetAddOnMetadata = function() return "4.2.3" end
AceLibrary = function() return {} end
StaticPopupDialogs = {}
SlashCmdList = {}
CreateFrame = fakeTooltip
SetTooltipMoney = function() end
GetItemQualityColor = function() return 1, 1, 1, "|cffffffff" end
RED_FONT_COLOR = { r = 1, g = 0, b = 0 }
GameTooltip = fakeTooltip()
ItemRefTooltip = fakeTooltip()
AtlasLootTooltip = fakeTooltip()
AtlasLootTooltip2 = fakeTooltip()

local savedData, savedSettings = AtlasLoot_Data, AtlasLootCharDB
dofile("Core/AtlasLoot.lua")
dofile("Core/Tooltip.lua")
ItemRefTooltip:SetHyperlink("item:33218:0:0:0")
assert(table.getn(ItemRefTooltip.lines) == 0, "Tooltip hook should tolerate uninitialized source tables")
AtlasLoot_Data, AtlasLootCharDB = savedData, savedSettings

-- Stop at the first rendering call after the original page key is normalized.
local rendering = {}
AtlasLootItemsFrame = { refresh = {}, queue = {} }
AtlasLootItemsFrameContainer = { IsShown = function() return false end }
UIFrameIsFading = function() error(rendering) end
local ok, reason = pcall(AtlasLoot.ShowItemsFrame, "SearchResult")
assert(not ok and reason == rendering and AtlasLootCharDB.LastBoss == "SearchResultPage1",
    "An older saved search key should open page one without a Lua error")

local row = { itemID = 33218, GetWidth = function() return 30 end }
local function assertCapyLine(tooltip)
    assert(string.find(tooltip.lines[table.getn(tooltip.lines)],
        "Capy DB only - Skirmisher's Cache (OctoWoW source unverified)", 1, true), "Capy hover note missing")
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
assert(AtlasLootTooltip.lines[1] == "Retrieving item information", "Uncached item tooltip must retain its status")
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

print(string.format("OctoWoW integration passed for %d quest pages, %d catalog items, Blackwing Lair drops and 1 Capy reference.", questPages, questItems + extraItems))

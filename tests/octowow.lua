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

print(string.format("OctoWoW integration passed for %d quest pages and %d new items.", questPages, questItems + extraItems))

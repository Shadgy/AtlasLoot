local L = AtlasLoot.L

local GREY = "|cff999999"
local RED = RED_FONT_COLOR_CODE
local WHITE = "|cffFFFFFF"
local GREEN = GREEN_FONT_COLOR_CODE
local PURPLE = "|cff9F3FFF"
local BLUE = "|cff0070dd"
local ORANGE = "|cffFF8400"

local currentPage = 1
local searchVariants = {}
AtlasLoot.SearchResult = nil

local function BuildSearchResults(results)
    local displayRows, groups = {}, {}
    local aliases = AtlasLoot.ItemSearchAliases or {}
    local sides = AtlasLoot.ItemSearchVariantSides or {}
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    searchVariants = {}

    local function variantPriority(itemID, groupID)
        if faction and sides[itemID] == faction then return 1 end
        if itemID == groupID then return 2 end
        return 3
    end

    for _, row in ipairs(results) do
        local itemID = row[2]
        local groupID = aliases[itemID]
        if groupID then
            local group = groups[groupID]
            if not group then
                group = { row = row, variants = {} }
                groups[groupID] = group
                table.insert(displayRows, group)
            else
                local priority = variantPriority(itemID, groupID)
                local currentPriority = variantPriority(group.row[2], groupID)
                if priority < currentPriority or (priority == currentPriority and itemID < group.row[2]) then
                    group.row = row
                end
            end
            table.insert(group.variants, row)
        else
            table.insert(displayRows, { row = row })
        end
    end

    local display = {}
    for _, entry in ipairs(displayRows) do
        local row = entry.row
        table.insert(display, { row[1], row[2], row[3], row[4], row[5], row[6] })
        if entry.variants and getn(entry.variants) > 1 then
            table.sort(entry.variants, function(a, b) return a[2] < b[2] end)
            searchVariants[row[2]] = entry.variants
        end
    end
    return AtlasLoot.CategorizeWishList(display)
end

function AtlasLoot.GetSearchResultVariants(itemID)
    return searchVariants[itemID]
end

function AtlasLoot.ShowSearchResultVariants(button, variants)
    AtlasLoot.Hewdrop:Open(button,
        "point", function() return "BOTTOMLEFT", "BOTTOMRIGHT" end,
        "children", function()
            AtlasLoot.Hewdrop:AddLine("text", L["Choose an item variant"], "isTitle", true, "notCheckable", true)
            for _, variant in ipairs(variants) do
                local itemID, sourcePage = variant[2], variant[6]
                local side = AtlasLoot.ItemSearchVariantSides and AtlasLoot.ItemSearchVariantSides[itemID]
                local text = (side and L[side].." - " or "")..L["ItemID:"].." "..itemID
                local membership = AtlasLoot.ItemToPreviewSet
                local sets = AtlasLoot.ItemSetPreviews
                local set = membership and sets and sets[membership[itemID]]
                local _, _, page = string.find(sourcePage or "", "^([^|]+)|")
                local source = page and AtlasLoot_TableNames[page] and AtlasLoot_TableNames[page][1]
                AtlasLoot.Hewdrop:AddLine(
                    "text", text,
                    "notCheckable", true,
                    "tooltipTitle", set and set.name or AtlasLoot.DecompressText(variant[4]),
                    "tooltipText", source,
                    "func", function() AtlasLoot.OpenItemSource(itemID, sourcePage) end
                )
            end
        end
    )
end

function AtlasLoot.ShowSearchResult()
    AtlasLoot.Hewdrop:Close(1)
    AtlasLoot.ShowItemsFrame("SearchResultPage"..currentPage)
end

function AtlasLoot.Search(text)
    if not text then return end
    text = AtlasLoot.strtrim(text)
    if text == "" then return end
    text = string.lower(text)

    local results, seen = {}, {}
    AtlasLootCharDB["SearchResult"] = results
    AtlasLoot.SearchResult = nil
    searchVariants = {}
    currentPage = 1
    AtlasLootCharDB.LastSearchedText = text

    local partial = AtlasLootCharDB.PartialMatching
    local function matches(name)
        name = string.lower(name)
        if partial then return string.find(name, text, 1, true) end
        return name == text
    end
    local function addResult(id, icon, name, description, page)
        table.insert(results, { 0, id, icon, name, description, page })
        seen[id] = true
    end

    for dataSource, data in pairs(AtlasLoot_Data) do
        for dataID, record in pairs(data) do
            if type(record) == "table" then
                for _, value in ipairs(record) do
                    local mainData = value[2]
                    if not seen[mainData] then
                        local iconData = value[3]
                        local textData = value[4]
                        local subTextData = value[5]
                        -- item
                        if type(mainData) == "number" and mainData > 0 and type(textData) == "string" then
                            local itemName, _, quality = GetItemInfo(mainData)
                            if not itemName then
                                itemName = string.gsub(textData, "=q%d+=", "")
                                local _, _, q = string.find(textData, "=q(%d+)=")
                                quality = q
                            end
                            if matches(itemName) then
                                if quality then itemName = "=q"..quality.."="..itemName end
                                addResult(mainData, iconData, itemName, subTextData, dataID.."|"..dataSource)
                            end
                            -- enchant or spell
                        elseif type(mainData) == "string" and (string.sub(mainData, 1, 1) == "e" or string.sub(mainData, 1, 1) == "s") then
                            local spellName = string.gsub(textData, "=ds=", "")
                            spellName = string.gsub(textData, "=q%d=", "")
                            if matches(spellName) then
                                spellName = string.sub(textData, 1, 4)..spellName
                                addResult(mainData, iconData, spellName, subTextData, dataID.."|"..dataSource)
                            end
                        end
                    end
                end
            end
        end
    end

    -- Set drawers are numeric item arrays attached to menu rows. Their menu page
    -- is the source so clicking a result can open the correct drawer.
    local setItems = AtlasLoot.SetItemNames or {}
    for page, rows in pairs(AtlasLoot_Data.MENUS or {}) do
        for _, row in ipairs(rows) do
            local container = row[8]
            if type(container) == "table" then
                for _, group in ipairs(container) do
                    for _, id in ipairs(group) do
                        if not seen[id] then
                            local metadata = setItems[id]
                            local name, _, quality, _, _, _, _, _, icon = GetItemInfo(id)
                            name = name or metadata and metadata[1]
                            if name and matches(name) then
                                quality = quality or metadata and metadata[2]
                                icon = icon or metadata and metadata[3]
                                if icon then icon = string.gsub(icon, "^.+\\", "") end
                                if quality then name = "=q"..quality.."="..name end
                                addResult(id, icon or "INV_Misc_QuestionMark", name, row[4], page.."|MENUS")
                            end
                        end
                    end
                end
            end
        end
    end

    if getn(results) == 0 then
        DEFAULT_CHAT_FRAME:AddMessage("["..ORANGE..L["AtlasLoot"].."|r] "..L["No match found for"].." \""..text.."\".")
    else
        AtlasLoot.SearchResult = BuildSearchResults(results)
        AtlasLoot.ShowItemsFrame("SearchResultPage1")
    end
end

function AtlasLoot.ShowSearchOptions(self)
    if AtlasLoot.Hewdrop:IsOpen(self) then
        AtlasLoot.Hewdrop:Close(1)
        return
    end
    AtlasLoot.Hewdrop:Open(self,
        'point', function(parent)
            return "BOTTOMLEFT", "BOTTOMRIGHT"
        end,
        "children", function()
            AtlasLoot.Hewdrop:AddLine(
                "text", L["Search options"],
                "isTitle", true,
                "notCheckable", true
            )
            AtlasLoot.Hewdrop:AddLine(
                "text", L["Partial matching"],
                "checked", AtlasLootCharDB.PartialMatching,
                "tooltipTitle", L["Partial matching"],
                "tooltipText", L["If checked, AtlasLoot searches item names for a partial match."],
                "func", function() AtlasLootCharDB.PartialMatching = not AtlasLootCharDB.PartialMatching end
            )
        end
    )
end

function AtlasLoot.GetOriginalDataFromSearchResult(itemID)
    for i, v in ipairs(AtlasLootCharDB["SearchResult"]) do
        if v[2] == itemID then return v[2], v[3], v[4], v[5], v[6] end
    end
end

local SearchResultSlice = {}
-- Copied and modified from AtlasLoot.GetWishListPage
function AtlasLoot.GetSearchResultPage(page)
    if not AtlasLoot.SearchResult then
        AtlasLoot.SearchResult = BuildSearchResults(AtlasLootCharDB["SearchResult"])
    end

    -- Calc for maximal pages
    local pageMax = math.max(1, math.ceil(getn(AtlasLoot.SearchResult) / 30))
    page = math.min(math.max(1, tonumber(page) or 1), pageMax)
    currentPage = page

    AtlasLoot.wipe(SearchResultSlice)
    local start = (page - 1) * 30 + 1
    for i = start, start + 29 do
        if not AtlasLoot.SearchResult[i] then break end
        table.insert(SearchResultSlice, AtlasLoot.SearchResult[i])
    end

    return SearchResultSlice, pageMax
end

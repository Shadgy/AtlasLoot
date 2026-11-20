-- extra info on GameTooltip and ItemRefTooltip
local L = AtlasLoot.L
local GREY = "|cff999999"
local GOLD = "|cffffd200"
local statPreviewColors = { { 1, 1, 1 }, { 0.2, 1, 0.2 }, { 1, 0.82, 0 } }

local original_SetTooltipMoney = SetTooltipMoney
function SetTooltipMoney(frame, money)
    if frame.insideHook then
        frame.tooltipMoney = tonumber(money) or 0
    else
        original_SetTooltipMoney(frame, money)
    end
end

function AtlasLoot.AddItemSourceToTooltip(tooltip, itemID)
    itemID = tonumber(itemID)
    if not itemID then return end

    local sources = AtlasLoot_Data.AtlasLootSources
    local capySources = AtlasLoot_Data.AtlasLootCapySources
    local source = sources and sources[itemID]
    local capySource = capySources and capySources[itemID]
    local line
    if source and AtlasLootCharDB.ShowSource then
        line = GREY..source.."|r"
    elseif not source and capySource then
        line = GOLD..string.format(L["Capy DB only - %s (OctoWoW source unverified)"], capySource).."|r"
    end
    if line then
        tooltip:AddLine(line, 1, 1, 1, 1)
    end
    return line
end

local function SetBonusPattern(formatString)
    local prefix = string.gsub(formatString, "%%s.*$", "")
    if prefix == "" then return end
    prefix = string.gsub(prefix, "([%%%^%$%(%)%.%[%]%*%+%-%?])", "%%%1")
    prefix = string.gsub(prefix, "%%%%d", "%%d+")
    return "^%s*"..prefix
end

local setBonusPatterns = {
    SetBonusPattern(ITEM_SET_BONUS or "Set: %s"),
    SetBonusPattern(ITEM_SET_BONUS_GRAY or "(%d) Set: %s"),
    SetBonusPattern(L["%d pieces: %s"]),
}

local function HasSetBonusLines(tooltip)
    if not tooltip.NumLines or not tooltip.GetName then return end
    local name = tooltip:GetName()
    if not name then return end
    for index = 1, tooltip:NumLines() do
        local line = _G[name.."TextLeft"..index]
        if not line then return end
        local text = line:GetText()
        if text then
            text = string.gsub(string.gsub(text, "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
            for _, pattern in pairs(setBonusPatterns) do
                if string.find(text, pattern) then return true end
            end
        end
    end
    return false
end

local function AddItemSetBonuses(tooltip, itemID, catalogTooltip)
    local membership = AtlasLoot.ItemToPreviewSet
    local sets = AtlasLoot.ItemSetPreviews
    local set = membership and sets and sets[membership[tonumber(itemID)]]
    if not set or not set.bonuses[1] then return end
    if not catalogTooltip and HasSetBonusLines(tooltip) ~= false then return end

    local provenance = L["Set bonuses from the Tortoise-WoW archive"]
    if set.source == "client" then
        provenance = L["Set bonuses from OctoWoW client data"]
    elseif set.source == "octo" or set.verified then
        provenance = L["Set bonuses from OctoWoW data"]
    end
    tooltip:AddLine(" ")
    tooltip:AddLine(set.name, 1, 0.82, 0, 1)
    tooltip:AddLine(provenance, 0.65, 0.65, 0.65, 1)
    for _, bonus in ipairs(set.bonuses) do
        tooltip:AddLine(string.format(L["%d pieces: %s"], bonus[1], bonus[2]), 0.9, 0.9, 0.9, 1)
    end
    return true
end

function AtlasLoot.AddItemTooltipDetails(tooltip, itemID)
    local setAdded = AddItemSetBonuses(tooltip, itemID)
    return AtlasLoot.AddItemSourceToTooltip(tooltip, itemID), setAdded
end

local function FindCatalogRow(rows, itemID)
    if type(rows) ~= "table" then return end
    for _, row in ipairs(rows) do
        if type(row) == "table" and row[2] == itemID and type(row[4]) == "string" then
            return row
        end
    end
end

local catalogRows = {}
local function FindAnyCatalogRow(itemID)
    if catalogRows[itemID] ~= nil then return catalogRows[itemID] end
    for _, category in pairs(AtlasLoot_Data) do
        if type(category) == "table" then
            for _, rows in pairs(category) do
                local row = FindCatalogRow(rows, itemID)
                if row then
                    catalogRows[itemID] = row
                    return row
                end
            end
        end
    end
    catalogRows[itemID] = false
end

function AtlasLoot.SetCatalogItemTooltip(tooltip, itemID, sourcePage, name, detail, dropRate)
    itemID = tonumber(itemID)
    if not itemID or itemID <= 0 then return end
    local page, category
    if sourcePage then
        local _, _, pageKey, categoryKey = string.find(sourcePage, "^([^|]+)|(.+)$")
        page, category = pageKey, categoryKey
    end
    local catalog = category and AtlasLoot_Data[category]
    local row = FindCatalogRow(catalog and catalog[page], itemID)
    if row and type(row[6]) == "string" and string.find(row[6], "%", 1, true) then
        dropRate = row[6]
    end

    local metadata = AtlasLoot.SetItemNames and AtlasLoot.SetItemNames[itemID]
    -- Items inside set drawers may have a normal named row elsewhere. Reuse
    -- the item fields, while leaving the source and rate tied to this page.
    if not row and not metadata and (not name or name == "" or category == "MENUS") then
        row = FindAnyCatalogRow(itemID)
    end
    if row then
        name = AtlasLoot.DecompressText(row[4]) or name
        detail = AtlasLoot.DecompressText(row[5])
    elseif category == "MENUS" then
        -- The saved search subtitle is a set name, not the item's type.
        detail = nil
    end

    local r, g, b = 1, 1, 1
    if not name or name == "" then
        if metadata then
            name = metadata[1]
            r, g, b = GetItemQualityColor(metadata[2])
        else
            name = L["ItemID:"].." "..itemID
        end
    end
    tooltip:SetText(name, r, g, b)
    if detail and detail ~= "" then
        tooltip:AddLine(detail, 1, 1, 1, 1)
    end
    local preview = AtlasLoot.ItemStatPreviews and AtlasLoot.ItemStatPreviews[itemID]
    if preview then
        tooltip:AddLine(L["Tortoise-WoW archive (OctoWoW stats unverified)"], 1, 0.82, 0, 1)
        for _, line in ipairs(preview) do
            local color = statPreviewColors[line[1]]
            tooltip:AddLine(line[2], color[1], color[2], color[3], 1)
        end
    end
    AddItemSetBonuses(tooltip, itemID, true)
    if dropRate then
        tooltip:AddLine(L["Drop Rate: "]..dropRate, 1, 1, 0)
    end
    if AtlasLootCharDB.ItemIDs and name ~= L["ItemID:"].." "..itemID then
        tooltip:AddLine(L["ItemID:"].." "..itemID)
    end

    local phase, raid
    if AtlasLoot.GetOctoLootPhase then
        phase, raid = AtlasLoot.GetOctoLootPhase(sourcePage, itemID)
    end
    local pageInfo = page and AtlasLoot_TableNames[page]
    local source = raid
    if pageInfo and (category == "AtlasLootItems" or category == "AtlasLootWBItems") and pageInfo[1] ~= raid then
        source = raid and raid.." - "..pageInfo[1] or pageInfo[1]
    end
    local sources = AtlasLoot_Data.AtlasLootSources
    local sourceLine
    if not raid or not (sources and sources[itemID]) then
        sourceLine = AtlasLoot.AddItemSourceToTooltip(tooltip, itemID)
    end
    if source and AtlasLootCharDB.ShowSource and (raid or not sourceLine) then
        tooltip:AddLine(string.format(L["Source: %s"], source), 0.6, 0.6, 0.6, 1)
    end
    if phase then
        local roadmap = string.format(L["OctoWoW roadmap: Phase %d"], phase)
        if raid and not AtlasLootCharDB.ShowSource then
            roadmap = roadmap.." ("..raid..")"
        end
        tooltip:AddLine(roadmap, 1, 0.82, 0, 1)
    end
    if not preview then
        tooltip:AddLine(L["Item stats unavailable from the client"], 0.6, 0.6, 0.6, 1)
    end
end

local function ExtendTooltip(tooltip)
    local line, setAdded = AtlasLoot.AddItemTooltipDetails(tooltip, tooltip.itemID)
    tooltip.atlasLootLine = line
    if line or setAdded then
        tooltip:Show()
    end
    local money = tonumber(tooltip.tooltipMoney) or 0
    if money > 0 then
        original_SetTooltipMoney(tooltip, money)
    end
end

local function HookTooltip(tooltip)
    if not (tooltip and type(tooltip.GetFrameType) == "function" and tooltip:GetFrameType() == "GameTooltip") then
        return
    end

    if type(tooltip.HookScript) == "function" then
        tooltip:HookScript("OnTooltipSetItem", function(self)
            local itemName, itemLink, itemID = self:GetItem()
            self.itemID = itemID or AtlasLoot.GetIDFromItemLink(itemLink)
        end)
        tooltip:HookScript("OnTooltipCleared", function(self)
            self.itemID = nil
            self.atlasLootLine = nil
            self.tooltipMoney = 0
        end)
        for _, method in pairs({
            "SetBagItem","SetInventoryItem","SetLootRollItem","SetLootItem","SetMerchantItem","SetQuestLogItem",
            "SetQuestItem","SetHyperlink","SetInboxItem","SetCraftItem","SetCraftSpell","SetTradeSkillItem",
            "SetAuctionItem","SetAuctionSellItem","SetTradePlayerItem","SetTradeTargetItem","SetAction","SetBuybackItem"
        }) do
            hooksecurefunc(tooltip, method, ExtendTooltip)
        end
        return
    end

    local original_SetBagItem = tooltip.SetBagItem
    function tooltip.SetBagItem(self, container, slot)
        self.insideHook = true
        local hasCooldown, repairCost = original_SetBagItem(self, container, slot)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetContainerItemLink(container, slot))
        ExtendTooltip(self)
        return hasCooldown, repairCost
    end

    local original_SetInventoryItem = tooltip.SetInventoryItem
    function tooltip.SetInventoryItem(self, unit, slot, nameOnly)
        self.insideHook = true
        local hasItem, hasCooldown, repairCost = original_SetInventoryItem(self, unit, slot, nameOnly)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetInventoryItemLink(unit, slot))
        ExtendTooltip(self)
        return hasItem, hasCooldown, repairCost
    end

    local original_SetLootRollItem = tooltip.SetLootRollItem
    function tooltip.SetLootRollItem(self, rollID)
        self.insideHook = true
        original_SetLootRollItem(self, rollID)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetLootRollItemLink(rollID))
        ExtendTooltip(self)
    end

    local original_SetLootItem = tooltip.SetLootItem
    function tooltip.SetLootItem(self, slot)
        self.insideHook = true
        original_SetLootItem(self, slot)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetLootSlotLink(slot))
        ExtendTooltip(self)
    end

    local original_SetMerchantItem = tooltip.SetMerchantItem
    function tooltip.SetMerchantItem(self, merchantIndex)
        self.insideHook = true
        original_SetMerchantItem(self, merchantIndex)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetMerchantItemLink(merchantIndex))
        ExtendTooltip(self)
    end

    local original_SetQuestLogItem = tooltip.SetQuestLogItem
    function tooltip.SetQuestLogItem(self, itemType, index)
        self.insideHook = true
        original_SetQuestLogItem(self, itemType, index)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetQuestLogItemLink(itemType, index))
        ExtendTooltip(self)
    end

    local original_SetQuestItem = tooltip.SetQuestItem
    function tooltip.SetQuestItem(self, itemType, index)
        self.insideHook = true
        original_SetQuestItem(self, itemType, index)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetQuestItemLink(itemType, index))
        ExtendTooltip(self)
    end

    local original_SetHyperlink = tooltip.SetHyperlink
    function tooltip.SetHyperlink(self, arg1)
        self.insideHook = true
        original_SetHyperlink(self, arg1)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(arg1)
        ExtendTooltip(self)
    end

    local original_SetInboxItem = tooltip.SetInboxItem
    function tooltip.SetInboxItem(self, mailID, attachmentIndex)
        self.insideHook = true
        original_SetInboxItem(self, mailID, attachmentIndex)
        self.insideHook = nil
        if GetInboxItemLink then
            self.itemID = AtlasLoot.GetIDFromItemLink(GetInboxItemLink(mailID, attachmentIndex))
        else
            self.itemID = AtlasLoot.GetItemIDByName(GetInboxItem(mailID, attachmentIndex))
        end
        ExtendTooltip(self)
    end

    local original_SetCraftItem = tooltip.SetCraftItem
    function tooltip.SetCraftItem(self, skill, slot)
        self.insideHook = true
        original_SetCraftItem(self, skill, slot)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetCraftReagentItemLink(skill, slot))
        ExtendTooltip(self)
    end

    local original_SetCraftSpell = tooltip.SetCraftSpell
    function tooltip.SetCraftSpell(self, slot)
        self.insideHook = true
        original_SetCraftSpell(self, slot)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetCraftItemLink(slot))
        ExtendTooltip(self)
    end

    local original_SetTradeSkillItem = tooltip.SetTradeSkillItem
    function tooltip.SetTradeSkillItem(self, skillIndex, reagentIndex)
        self.insideHook = true
        original_SetTradeSkillItem(self, skillIndex, reagentIndex)
        self.insideHook = nil
        if reagentIndex then
            self.itemID = AtlasLoot.GetIDFromItemLink(GetTradeSkillReagentItemLink(skillIndex, reagentIndex))
        else
            self.itemID = AtlasLoot.GetIDFromItemLink(GetTradeSkillItemLink(skillIndex))
        end
        ExtendTooltip(self)
    end

    local original_SetAuctionItem = tooltip.SetAuctionItem
    function tooltip.SetAuctionItem(self, atype, index)
        self.insideHook = true
        original_SetAuctionItem(self, atype, index)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetAuctionItemLink(atype, index))
        ExtendTooltip(self)
    end

    local original_SetAuctionSellItem = tooltip.SetAuctionSellItem
    function tooltip.SetAuctionSellItem(self)
        self.insideHook = true
        original_SetAuctionSellItem(self)
        self.insideHook = nil
        local name, texture, count, quality, canUse, price, maxStack, itemLink = GetAuctionSellItemInfo()
        if itemLink then
            self.itemID = AtlasLoot.GetIDFromItemLink(itemLink)
        else
            self.itemID = AtlasLoot.GetItemIDByName(name)
        end
        ExtendTooltip(self)
    end

    local original_SetTradePlayerItem = tooltip.SetTradePlayerItem
    function tooltip.SetTradePlayerItem(self, index)
        self.insideHook = true
        original_SetTradePlayerItem(self, index)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetTradePlayerItemLink(index))
        ExtendTooltip(self)
    end

    local original_SetTradeTargetItem = tooltip.SetTradeTargetItem
    function tooltip.SetTradeTargetItem(self, index)
        self.insideHook = true
        original_SetTradeTargetItem(self, index)
        self.insideHook = nil
        self.itemID = AtlasLoot.GetIDFromItemLink(GetTradeTargetItemLink(index))
        ExtendTooltip(self)
    end

    local original_OnHide = tooltip:GetScript("OnHide")
    tooltip:SetScript("OnHide", function()
        if original_OnHide then original_OnHide(tooltip) end
        tooltip.itemID = nil
        tooltip.atlasLootLine = nil
        tooltip.tooltipMoney = 0
    end)
end

local AtlasLootTip = CreateFrame("Frame", "AtlasLootTip", GameTooltip)
AtlasLootTip:SetScript("OnShow", function()
    if not (aux_frame and aux_frame:IsShown()) then return end
    local focus = GetMouseFocus()
    if not focus then return end
    local parent = focus:GetParent()
    if not (parent and parent.row and parent.row.record) then return end
    GameTooltip.itemID = tonumber(parent.row.record.item_id)
    ExtendTooltip(GameTooltip)
end)

AtlasLoot.HookAddonOrVariable("Tmog", function()
    HookTooltip(TmogTooltip)
end)

HookTooltip(GameTooltip)
HookTooltip(ItemRefTooltip)

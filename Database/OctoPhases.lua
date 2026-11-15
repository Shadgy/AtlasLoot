local L = AtlasLoot.L

-- https://octowow.st/roadmap
-- These phases describe the source, since an item can have several sources.
-- The client still supplies the live item tooltip whenever it has item data.
local emeraldSanctum = { 3, L["Emerald Sanctum"] }
local aq20 = { 4, L["Ruins of Ahn'Qiraj"] }
local aq40 = { 4, L["Temple of Ahn'Qiraj"] }
local timbermaw = { 5, L["Timbermaw Hold"] }
local naxxramas = { 6, L["Naxxramas"] }
local upperKarazhan = { 7, L["Upper Karazhan Halls"] }

local raidPhases = {
    ["Emerald Sanctum"] = emeraldSanctum,
    ["The Ruins of Ahn'Qiraj"] = aq20,
    ["Temple of Ahn'Qiraj"] = aq40,
    ["Timbermaw Hold"] = timbermaw,
    ["Naxxramas"] = naxxramas,
    ["Upper Karazhan Halls"] = upperKarazhan,
}
local pagePhases = {
    AQ20SET = aq20,
    AQ40SET = aq40,
    TMHSET = timbermaw,
    T3SET = naxxramas,
}
for raid, phase in pairs(raidPhases) do
    for page in pairs(AtlasLoot_TableNamesBoss[raid]) do
        pagePhases[page] = phase
    end
end

-- Search and saved lists can point to the class set tables directly.
local setPhases = { AQ20 = aq20, AQ40 = aq40, TMH = timbermaw, T3 = naxxramas, T35 = upperKarazhan }
for page in pairs(AtlasLoot_Data.AtlasLootSetItems) do
    local _, _, family = string.find(page, "^([A-Z]+%d+)")
    if string.sub(page, 1, 3) == "TMH" then family = "TMH" end
    pagePhases[page] = pagePhases[page] or setPhases[family]
end

-- The Karazhan set menu can also contain pieces from Lower Karazhan Halls.
local karazhanSetItems = {}
for _, menuRow in ipairs(AtlasLoot_Data.MENUS.KARASET) do
    for _, group in ipairs(menuRow[8]) do
        for _, id in ipairs(group) do
            karazhanSetItems[id] = true
        end
    end
end
for page in pairs(AtlasLoot_TableNamesBoss["Lower Karazhan Halls"]) do
    for _, row in ipairs(AtlasLoot_Data.AtlasLootItems[page]) do
        karazhanSetItems[row[2]] = nil
    end
end

function AtlasLoot.GetOctoLootPhase(page, itemID)
    if type(page) ~= "string" then return end
    page = string.gsub(page, "|.*$", "")
    local phase = pagePhases[page]
    if page == "KARASET" and karazhanSetItems[tonumber(itemID)] then
        phase = upperKarazhan
    end
    if phase then
        return phase[1], phase[2]
    end
end

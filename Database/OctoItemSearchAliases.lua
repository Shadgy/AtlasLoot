-- OctoWoW database tooltips audited on 2026-11-20.
-- Each pair lists Alliance first and Horde second. The IDs remain distinct
-- in loot tables, sets, links, wish lists and exported builds.
local factionPairs = {
    { 33404, 33680 }, -- Combatant's Plate Helm
    { 33405, 33681 }, -- Combatant's Plate Shoulderguards
    { 33406, 33682 }, -- Combatant's Plate Armor
    { 33407, 33683 }, -- Combatant's Plate Gauntlets
    { 33408, 33684 }, -- Combatant's Plate Legguards
    { 33409, 33685 }, -- Combatant's Plate Boots
    { 33410, 33686 }, -- Partisan's Plate Helm
    { 33411, 33687 }, -- Partisan's Plate Shoulderguards
    { 33412, 33688 }, -- Partisan's Plate Armor
    { 33413, 33689 }, -- Partisan's Plate Gauntlets
    { 33414, 33690 }, -- Partisan's Plate Legguards
    { 33415, 33691 }, -- Partisan's Plate Boots
    { 33416, 33692 }, -- Veteran's Plate Helm
    { 33417, 33693 }, -- Veteran's Plate Shoulderguards
    { 33418, 33694 }, -- Veteran's Plate Armor
    { 33419, 33695 }, -- Veteran's Plate Gauntlets
    { 33420, 33696 }, -- Veteran's Plate Legguards
    { 33421, 33697 }, -- Veteran's Plate Boots
    { 33422, 33698 }, -- Tactician's Coronet
    { 33423, 33699 }, -- Tactician's Silk Spaulders
    { 33424, 33700 }, -- Tactician's Silk Vestments
    { 33425, 33701 }, -- Tactician's Silk Gloves
    { 33426, 33702 }, -- Tactician's Silk Leggings
    { 33427, 33703 }, -- Tactician's Silk Footwraps
    { 33428, 33704 }, -- Strategist's Coronet
    { 33429, 33705 }, -- Strategist's Silk Spaulders
    { 33430, 33706 }, -- Strategist's Silk Vestments
    { 33431, 33707 }, -- Strategist's Silk Gloves
    { 33432, 33708 }, -- Strategist's Silk Leggings
    { 33433, 33709 }, -- Strategist's Silk Footwraps
    { 33434, 33710 }, -- Executor's Coronet
    { 33435, 33711 }, -- Executor's Silk Spaulders
    { 33436, 33712 }, -- Executor's Silk Vestments
    { 33437, 33713 }, -- Executor's Silk Gloves
    { 33438, 33714 }, -- Executor's Silk Leggings
    { 33439, 33715 }, -- Executor's Silk Footwraps
    { 33440, 33716 }, -- Combatant's Chain Helm
    { 33441, 33717 }, -- Combatant's Chain Spaulders
    { 33442, 33718 }, -- Combatant's Chain Breastplate
    { 33443, 33719 }, -- Combatant's Chain Grips
    { 33444, 33720 }, -- Combatant's Chain Legguards
    { 33445, 33721 }, -- Combatant's Chain Boots
    { 33446, 33722 }, -- Partisan's Chain Helm
    { 33447, 33723 }, -- Partisan's Chain Spaulders
    { 33448, 33724 }, -- Partisan's Chain Breastplate
    { 33449, 33725 }, -- Partisan's Chain Grips
    { 33450, 33726 }, -- Partisan's Chain Legguards
    { 33451, 33727 }, -- Partisan's Chain Boots
    { 33452, 33728 }, -- Veteran's Chain Helm
    { 33453, 33729 }, -- Veteran's Chain Spaulders
    { 33454, 33730 }, -- Veteran's Chain Breastplate
    { 33455, 33731 }, -- Veteran's Chain Grips
    { 33456, 33732 }, -- Veteran's Chain Legguards
    { 33457, 33733 }, -- Veteran's Chain Boots
    { 33458, 33734 }, -- Tactician's Coronal
    { 33459, 33735 }, -- Tactician's Dreadweave Shoulders
    { 33460, 33736 }, -- Tactician's Dreadweave Robe
    { 33461, 33737 }, -- Tactician's Dreadweave Gloves
    { 33462, 33738 }, -- Tactician's Dreadweave Leggings
    { 33463, 33739 }, -- Tactician's Dreadweave Boots
    { 33464, 33740 }, -- Strategist's Coronal
    { 33465, 33741 }, -- Strategist's Dreadweave Shoulders
    { 33466, 33742 }, -- Strategist's Dreadweave Robe
    { 33467, 33743 }, -- Strategist's Dreadweave Gloves
    { 33468, 33744 }, -- Strategist's Dreadweave Leggings
    { 33469, 33745 }, -- Strategist's Dreadweave Boots
    { 33470, 33746 }, -- Executor's Coronal
    { 33471, 33747 }, -- Executor's Dreadweave Shoulders
    { 33472, 33748 }, -- Executor's Dreadweave Robe
    { 33473, 33749 }, -- Executor's Dreadweave Gloves
    { 33474, 33750 }, -- Executor's Dreadweave Leggings
    { 33475, 33751 }, -- Executor's Dreadweave Boots
    { 33530, 33752 }, -- Combatant's Dragonhide Helmet
    { 33531, 33753 }, -- Combatant's Dragonhide Epaulets
    { 33532, 33754 }, -- Combatant's Dragonhide Hauberk
    { 33533, 33755 }, -- Combatant's Dragonhide Gloves
    { 33534, 33756 }, -- Combatant's Dragonhide Leggings
    { 33535, 33757 }, -- Combatant's Dragonhide Boots
    { 33536, 33758 }, -- Partisan's Dragonhide Helmet
    { 33537, 33759 }, -- Partisan's Dragonhide Epaulets
    { 33538, 33760 }, -- Partisan's Dragonhide Hauberk
    { 33539, 33761 }, -- Partisan's Dragonhide Gloves
    { 33540, 33762 }, -- Partisan's Dragonhide Leggings
    { 33541, 33763 }, -- Partisan's Dragonhide Boots
    { 33542, 33764 }, -- Veteran's Dragonhide Helmet
    { 33543, 33765 }, -- Veteran's Dragonhide Epaulets
    { 33544, 33766 }, -- Veteran's Dragonhide Hauberk
    { 33545, 33767 }, -- Veteran's Dragonhide Gloves
    { 33546, 33768 }, -- Veteran's Dragonhide Leggings
    { 33547, 33769 }, -- Veteran's Dragonhide Boots
    { 33548, 33770 }, -- Tactician's Dragonhide Helmet
    { 33549, 33771 }, -- Tactician's Dragonhide Epaulets
    { 33550, 33772 }, -- Tactician's Dragonhide Hauberk
    { 33551, 33773 }, -- Tactician's Dragonhide Gloves
    { 33552, 33774 }, -- Tactician's Dragonhide Leggings
    { 33553, 33775 }, -- Tactician's Dragonhide Boots
    { 33554, 33776 }, -- Strategist's Dragonhide Helmet
    { 33555, 33777 }, -- Strategist's Dragonhide Epaulets
    { 33556, 33778 }, -- Strategist's Dragonhide Hauberk
    { 33557, 33779 }, -- Strategist's Dragonhide Gloves
    { 33558, 33780 }, -- Strategist's Dragonhide Leggings
    { 33559, 33781 }, -- Strategist's Dragonhide Boots
    { 33560, 33782 }, -- Executor's Dragonhide Helmet
    { 33561, 33783 }, -- Executor's Dragonhide Epaulets
    { 33562, 33784 }, -- Executor's Dragonhide Hauberk
    { 33563, 33785 }, -- Executor's Dragonhide Gloves
    { 33564, 33786 }, -- Executor's Dragonhide Leggings
    { 33565, 33787 }, -- Executor's Dragonhide Boots
    { 33566, 33788 }, -- Corpsman's Dragonhide Helmet
    { 33567, 33789 }, -- Corpsman's Dragonhide Epaulets
    { 33568, 33790 }, -- Corpsman's Dragonhide Hauberk
    { 33569, 33791 }, -- Corpsman's Dragonhide Gloves
    { 33570, 33792 }, -- Corpsman's Dragonhide Leggings
    { 33571, 33793 }, -- Corpsman's Dragonhide Boots
    { 33572, 33794 }, -- Physician's Dragonhide Helmet
    { 33573, 33795 }, -- Physician's Dragonhide Epaulets
    { 33574, 33796 }, -- Physician's Dragonhide Hauberk
    { 33575, 33797 }, -- Physician's Dragonhide Gloves
    { 33576, 33798 }, -- Physician's Dragonhide Leggings
    { 33577, 33799 }, -- Physician's Dragonhide Boots
    { 33578, 33800 }, -- Field Medic's Dragonhide Helmet
    { 33579, 33801 }, -- Field Medic's Dragonhide Epaulets
    { 33580, 33802 }, -- Field Medic's Dragonhide Hauberk
    { 33581, 33803 }, -- Field Medic's Dragonhide Gloves
    { 33582, 33804 }, -- Field Medic's Dragonhide Leggings
    { 33583, 33805 }, -- Field Medic's Dragonhide Boots
    { 33620, 33806 }, -- Tactician's Headdress
    { 33621, 33807 }, -- Tactician's Satin Mantle
    { 33622, 33808 }, -- Tactician's Satin Vestments
    { 33623, 33809 }, -- Tactician's Satin Gloves
    { 33624, 33810 }, -- Tactician's Satin Pants
    { 33625, 33811 }, -- Tactician's Satin Sandals
    { 33626, 33812 }, -- Strategist's Headdress
    { 33627, 33813 }, -- Strategist's Satin Mantle
    { 33628, 33814 }, -- Strategist's Satin Vestments
    { 33629, 33815 }, -- Strategist's Satin Gloves
    { 33630, 33816 }, -- Strategist's Satin Pants
    { 33631, 33817 }, -- Strategist's Satin Sandals
    { 33632, 33818 }, -- Executor's Headdress
    { 33633, 33819 }, -- Executor's Satin Mantle
    { 33634, 33820 }, -- Executor's Satin Vestments
    { 33635, 33821 }, -- Executor's Satin Gloves
    { 33636, 33822 }, -- Executor's Satin Pants
    { 33637, 33823 }, -- Executor's Satin Sandals
    { 33638, 33824 }, -- Corpsman's Headdress
    { 33639, 33825 }, -- Corpsman's Satin Mantle
    { 33640, 33826 }, -- Corpsman's Satin Vestments
    { 33641, 33827 }, -- Corpsman's Satin Gloves
    { 33642, 33828 }, -- Corpsman's Satin Pants
    { 33643, 33829 }, -- Corpsman's Satin Sandals
    { 33644, 33830 }, -- Physician's Headdress
    { 33645, 33831 }, -- Physician's Satin Mantle
    { 33646, 33832 }, -- Physician's Satin Vestments
    { 33647, 33833 }, -- Physician's Satin Gloves
    { 33648, 33834 }, -- Physician's Satin Pants
    { 33649, 33835 }, -- Physician's Satin Sandals
    { 33650, 33836 }, -- Field Medic's Headdress
    { 33651, 33837 }, -- Field Medic's Satin Mantle
    { 33652, 33838 }, -- Field Medic's Satin Vestments
    { 33653, 33839 }, -- Field Medic's Satin Gloves
    { 33654, 33840 }, -- Field Medic's Satin Pants
    { 33655, 33841 }, -- Field Medic's Satin Sandals
    { 33656, 33842 }, -- Combatant's Leather Mask
    { 33657, 33843 }, -- Combatant's Leather Epaulets
    { 33658, 33844 }, -- Combatant's Leather Chestpiece
    { 33659, 33845 }, -- Combatant's Leather Handgrips
    { 33660, 33846 }, -- Combatant's Leather Leggings
    { 33661, 33847 }, -- Combatant's Leather Footguards
    { 33662, 33848 }, -- Partisan's Leather Mask
    { 33663, 33849 }, -- Partisan's Leather Epaulets
    { 33664, 33850 }, -- Partisan's Leather Chestpiece
    { 33665, 33851 }, -- Partisan's Leather Handgrips
    { 33666, 33852 }, -- Partisan's Leather Leggings
    { 33667, 33853 }, -- Partisan's Leather Footguards
    { 33668, 33854 }, -- Veteran's Leather Mask
    { 33669, 33855 }, -- Veteran's Leather Epaulets
    { 33670, 33856 }, -- Veteran's Leather Chestpiece
    { 33671, 33857 }, -- Veteran's Leather Handgrips
    { 33672, 33858 }, -- Veteran's Leather Leggings
    { 33673, 33859 }, -- Veteran's Leather Footguards
}

AtlasLoot.ItemSearchAliases = {}
AtlasLoot.ItemSearchVariantSides = {}
local aliases = AtlasLoot.ItemSearchAliases
local sides = AtlasLoot.ItemSearchVariantSides
for _, pair in ipairs(factionPairs) do
    local alliance, horde = pair[1], pair[2]
    aliases[alliance], aliases[horde] = alliance, alliance
    sides[alliance], sides[horde] = "Alliance", "Horde"
end

local GetSpellInfo = GetSpellInfo
local pairs = pairs

local Gladdy = LibStub("Gladdy")

-- Signature spells per class. An enemy that was never targeted / moused over has no unit id,
-- so its class can only be read off the spells it casts in the combat log.
local CLASS_SPELLS = {
    WARRIOR = { 12294, 1715, 772, 78, 6673, 1680, 23881, 7386, 6343, 5308, 7384, 1160, 469, 1464, 34428, 100, 20252, 6552, 72, 18499, 12292, 676, 871, 23920, 3411, 5246, 12809, 12328, 1719, 2687, 71, 2457, 2458 },
    ROGUE = { 1752, 16511, 53, 2098, 5938, 1329, 8676, 703, 1943, 5171, 8647, 1833, 408, 1776, 6770, 1784, 14278, 26679, 32645, 1766, 2094, 1856, 5277, 2983, 31224, 14185, 36554, 13750, 13877, 14177, 14183, 1725 },
    HUNTER = { 75, 34120, 3044, 2643, 1978, 3034, 19434, 5116, 2974, 2973, 1130, 13165, 34074, 5118, 1495, 34026, 136, 34490, 19503, 3045, 19263, 781, 5384, 1499, 13809, 14311, 19386, 19574, 23989, 1543, 3043, 13159 },
    MAGE = { 116, 133, 2136, 5143, 118, 30455, 122, 120, 2948, 1449, 30451, 1953, 1463, 7302, 30482, 6117, 30449, 475, 10, 11366, 1459, 31589, 2139, 45438, 12472, 31687, 12043, 11129, 31661, 12042, 11958, 12051, 66, 543, 6143, 11426, 11113 },
    WARLOCK = { 686, 172, 980, 348, 5782, 1454, 689, 5138, 18265, 30108, 1714, 18223, 5676, 29722, 27243, 6789, 5484, 28176, 706, 17877, 17962, 1490, 755, 6353, 30283, 18708, 19028, 603, 702, 1120, 6229, 710, 688, 697, 712, 691, 30146, 18288 },
    PRIEST = { 17, 139, 2061, 2060, 589, 8092, 15407, 527, 32375, 33076, 8122, 8129, 585, 14914, 32379, 34914, 15286, 1243, 588, 586, 32546, 34861, 34433, 33206, 552, 2944, 10060, 15487, 15473, 6346, 605, 2050, 596, 528, 14751, 724 },
    PALADIN = { 19750, 635, 20473, 20271, 4987, 853, 1044, 1022, 642, 20375, 31892, 35395, 26573, 6940, 24275, 633, 31884, 20216, 21082, 20217, 19740, 20066, 31842, 498, 1152, 19742, 20164, 20154, 20165, 20166, 31935, 10326, 879, 2812 },
    SHAMAN = { 403, 421, 8042, 8056, 8050, 8004, 331, 1064, 370, 17364, 974, 24398, 324, 2645, 8177, 2484, 8143, 8512, 2825, 32182, 16190, 16166, 30823, 526, 2870, 8012, 5730, 8071, 3599, 5394, 8190, 2894, 2062, 30706, 25547 },
    DRUID = { 774, 8936, 33763, 5185, 18562, 8921, 5176, 2912, 5570, 339, 33786, 770, 16857, 33876, 33878, 5221, 1822, 1079, 22568, 6807, 5211, 9005, 768, 5487, 9634, 783, 2893, 22812, 16979, 5215, 2637, 1126, 467, 33891, 33831, 29166, 2782, 8946, 740, 16914, 22570, 5229, 1850 },
}

-- spell name -> class token; a name two classes share (Nature's Swiftness) is dropped
function Gladdy:GetClassSpells()
    local map, shared = {}, {}

    local function add(class, id)
        local name = GetSpellInfo(id)
        if (name and not shared[name]) then
            if (map[name] and map[name] ~= class) then
                map[name] = nil
                shared[name] = true
            else
                map[name] = class
            end
        end
    end

    for class, ids in pairs(CLASS_SPELLS) do
        for i = 1, #ids do
            add(class, ids[i])
        end
    end

    -- the cooldown list is keyed by class too (race keys are skipped)
    if (self.cooldownSpells) then
        for class, ids in pairs(self.cooldownSpells) do
            if (CLASS_SPELLS[class]) then
                for id in pairs(ids) do
                    add(class, id)
                end
            end
        end
    end

    return map
end

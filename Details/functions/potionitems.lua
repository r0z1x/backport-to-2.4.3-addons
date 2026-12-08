--[[ Potion spell -> item, for icons and names.
     Consumables are recorded from the cast, so all a row has is the spell
     that the potion triggered ("Restore Mana"). Its icon and name belong to
     the effect, not to the bottle: showing them makes every mana potion look
     alike. This maps the spell back to the item it came from, so a row can
     show the potion the player actually drank. Generated from the world
     database (tbc_mangos.item_template joined on spellid_1 / spellid_2);
     where several items share one spell the plain potion wins over its
     injector and quest variants.
]]

local _detalhes = _G._detalhes

_detalhes.potion_item = {
	[3169] = 3387, --Limited Invulnerability Potion
	[6615] = 5634, --Free Action Potion
	[15235] = 11565, --Crystal Yield
	[16666] = 12662, --Demonic Rune
	[17528] = 13442, --Mighty Rage Potion
	[17531] = 13444, --Major Mana Potion
	[17534] = 13446, --Major Healing Potion
	[17540] = 13455, --Greater Stoneshield Potion
	[17543] = 13457, --Greater Fire Protection Potion
	[17544] = 13456, --Greater Frost Protection Potion
	[17545] = 13460, --Greater Holy Protection Potion
	[17546] = 13458, --Greater Nature Protection Potion
	[17548] = 13459, --Greater Shadow Protection Potion
	[17549] = 13461, --Greater Arcane Protection Potion
	[22729] = 18253, --Major Rejuvenation Potion
	[24361] = 20004, --Major Troll's Blood Potion
	[24364] = 20008, --Living Action Potion
	[27869] = 20520, --Dark Rune
	[28492] = 22826, --Sneaking Potion
	[28494] = 22828, --Insane Strength Potion
	[28495] = 22829, --Super Healing Potion
	[28499] = 22832, --Super Mana Potion
	[28506] = 22837, --Heroic Potion
	[28507] = 22838, --Haste Potion
	[28508] = 22839, --Destruction Potion
	[28511] = 22841, --Major Fire Protection Potion
	[28512] = 22842, --Major Frost Protection Potion
	[28513] = 22844, --Major Nature Protection Potion
	[28515] = 22849, --Ironshield Potion
	[28517] = 22850, --Super Rejuvenation Potion
	[28536] = 22845, --Major Arcane Protection Potion
	[28537] = 22846, --Major Shadow Protection Potion
	[28538] = 22847, --Major Holy Protection Potion
	[28548] = 22871, --Shrouding Potion
	[35474] = 29532, --Drums of Panic
	[35475] = 29528, --Drums of War
	[35476] = 29529, --Drums of Battle
	[35477] = 29530, --Drums of Speed
	[35478] = 29531, --Drums of Restoration
	[38908] = 31676, --Fel Regeneration Potion
	[38929] = 31677, --Fel Mana Potion
	[40309] = 32426, --Testing Darkrune
	[41617] = 32903, --Cenarion Mana Salve
	[45051] = 34440, --Mad Alchemist's Potion

	--healing and mana potions of the lower ranks, draughts, salves
	[439] = 118, [440] = 858, [441] = 929, [2024] = 1710, [4042] = 3928, [21393] = 17348, [21394] = 17349,
	[41619] = 32904, [41620] = 32905, [437] = 2455, [438] = 3385, [2023] = 3827, [11903] = 6149, [17530] = 13443,
	[41618] = 32902,
	--rage potions, Thistle Tea, Nightmare Seed
	[6612] = 5631, [6613] = 5633, [9512] = 7676, [28726] = 22797,
	--healthstones
	[6262] = 5512, [6263] = 5511, [5720] = 5509, [5723] = 5510, [11732] = 9421, [23468] = 19004, [23469] = 19005,
	[23472] = 19008, [23473] = 19009, [23474] = 19010, [23475] = 19011, [23476] = 19012, [23477] = 19013,
	[27235] = 22103, [27236] = 22104, [27237] = 22105,
	--mana gems
	[5405] = 5514, [10052] = 5513, [10057] = 8007, [10058] = 8008, [27103] = 22044,
	--bandages
	[746] = 1251, [1159] = 2581, [3267] = 3530, [3268] = 3531, [7926] = 6450, [7927] = 6451, [10838] = 8544,
	[10839] = 8545, [18608] = 14529, [18610] = 14530, [23567] = 19066, [23568] = 19067, [23569] = 19068,
	[23696] = 19307, [24412] = 20067, [24413] = 20065, [24414] = 20066, [27030] = 21990, [27031] = 21991,
}

--> item icon and name for a potion spell, falling back to the spell itself
--> when the potion is not one this table knows
function _detalhes:GetPotionItemInfo (spellid)
	local itemId = spellid and _detalhes.potion_item [spellid]
	if (itemId) then
		local itemName, _, _, _, _, _, _, _, _, itemIcon = GetItemInfo (itemId)
		--GetItemInfo is empty until the client has seen the item once
		if (itemName and itemIcon) then
			return itemName, itemIcon
		end
	end

	local spellName, _, spellIcon = GetSpellInfo (spellid)
	return spellName, spellIcon
end

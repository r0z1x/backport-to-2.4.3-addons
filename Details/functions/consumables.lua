--[[ Consumables tracked by the "Potions used" display.
     Moved here from Libs\DF\spells.lua: that folder is a vendored library and an update of it would
     silently drop the lists. Everything is counted from the use itself (SPELL_CAST_SUCCESS), one use =
     one count; only the buff potions are also picked up by the pre-pot aura scan at the pull.
]]

local DF = _G.DetailsFramework
if (not DF) then
	return
end

-- TBC 2.4.3 consumable list. The upstream list is Wrath-only: of its 16 ids
-- exactly two (28494, 38929) exist in this client, which is why the "Potions
-- used" display came up empty.
--
-- DF.PotionAuraIDs -- consumables that apply a buff. These are the only ones a
-- pre-pot scan can find, since an aura is what survives into the pull.
DF.PotionAuraIDs = {
	--combat potions
	[28494] = true, -- Insane Strength Potion
	[28506] = true, -- Heroic Potion
	[28507] = true, -- Haste Potion
	[28508] = true, -- Destruction Potion
	[28515] = true, -- Ironshield Potion
	[17528] = true, -- Mighty Rage Potion
	[17540] = true, -- Greater Stoneshield Potion
	[3169]  = true, -- Limited Invulnerability Potion
	[6615]  = true, -- Free Action Potion
	[24364] = true, -- Living Action Potion
	[24361] = true, -- Major Troll's Blood Potion
	[38908] = true, -- Fel Regeneration Potion
	[45051] = true, -- Mad Alchemist's Potion
	[28492] = true, -- Sneaking Potion
	[28548] = true, -- Shrouding Potion

	--leatherworking drums: raid-wide buffs, tracked like a consumable because
	--that is what they are rotated as in TBC
	[35476] = true, -- Drums of Battle
	[35477] = true, -- Drums of Speed
	[35478] = true, -- Drums of Restoration
	[35475] = true, -- Drums of War
	[35474] = true, -- Drums of Panic

	--school protection potions
	[28511] = true, -- Major Fire Protection Potion
	[28512] = true, -- Major Frost Protection Potion
	[28513] = true, -- Major Nature Protection Potion
	[28536] = true, -- Major Arcane Protection Potion
	[28537] = true, -- Major Shadow Protection Potion
	[28538] = true, -- Major Holy Protection Potion
	[17543] = true, -- Greater Fire Protection Potion
	[17544] = true, -- Greater Frost Protection Potion
	[17546] = true, -- Greater Nature Protection Potion
	[17549] = true, -- Greater Arcane Protection Potion
	[17548] = true, -- Greater Shadow Protection Potion
	[17545] = true, -- Greater Holy Protection Potion
}

-- DF.PotionInstantIDs -- consumables that only restore health/mana and leave no
-- aura behind. An aura scan can never see these; they are caught from the cast
-- itself, which is also what makes the runes countable.
DF.PotionInstantIDs = {
	--healing
	[28495] = true, -- Super Healing Potion (also Auchenai/Crystal)
	[17534] = true, -- Major Healing Potion (also Volatile)
	[22729] = true, -- Major Rejuvenation Potion
	[28517] = true, -- Super Rejuvenation Potion

	--mana
	[28499] = true, -- Super Mana Potion (also Auchenai/Crystal)
	[17531] = true, -- Major Mana Potion (also Unstable)
	[38929] = true, -- Fel Mana Potion
	[41617] = true, -- Cenarion Mana Salve

	--runes: mana for health, tracked alongside potions on request
	[27869] = true, -- Dark Rune
	[16666] = true, -- Demonic Rune
	[40309] = true, -- Crystalforged Darkrune

	--Un'Goro Crater crystal: debuffs the target's armor, so it leaves no aura on
	--the user and only the use itself is countable.
	[15235] = true, -- Crystal Yield
}

-- Drums are a subset of the aura list: the buff lands on the whole raid, so
-- only the player who actually beat them may be credited.
DF.DrumIDs = {
	[35476] = true, -- Drums of Battle
	[35477] = true, -- Drums of Speed
	[35478] = true, -- Drums of Restoration
	[35475] = true, -- Drums of War
	[35474] = true, -- Drums of Panic
}

-- Protection potions share their aura name with a class buff of the same school
-- (a priest's Shadow Protection, a paladin's resistance aura, and so on). The
-- pre-pot scan on 2.4.3 only ever sees an aura name, never a spellid, so it
-- cannot tell the two apart and would credit a raid buff as a potion. Like the
-- drums, these are counted from the use itself and skipped by the scan.
DF.PotionAmbiguousAuraIDs = {
	[28511] = true, -- Major Fire Protection Potion
	[28512] = true, -- Major Frost Protection Potion
	[28513] = true, -- Major Nature Protection Potion
	[28536] = true, -- Major Arcane Protection Potion
	[28537] = true, -- Major Shadow Protection Potion
	[28538] = true, -- Major Holy Protection Potion
	[17543] = true, -- Greater Fire Protection Potion
	[17544] = true, -- Greater Frost Protection Potion
	[17546] = true, -- Greater Nature Protection Potion
	[17549] = true, -- Greater Arcane Protection Potion
	[17548] = true, -- Greater Shadow Protection Potion
	[17545] = true, -- Greater Holy Protection Potion
}

-- Everything above, kept under the original name so existing display scripts
-- and third-party plugins that read DF.PotionIDs keep working.
DF.PotionIDs = {}
for spellId in pairs(DF.PotionAuraIDs) do
	DF.PotionIDs[spellId] = true
end
for spellId in pairs(DF.PotionInstantIDs) do
	DF.PotionIDs[spellId] = true
end

-- aura name -> spellid, for the pre-pot scan: UnitBuff on 2.4.3 hands back a
-- name and no spellid, so the buff has to be matched the other way around.
-- Built on first use because GetSpellInfo is not answering yet at load time.
DF.PotionAuraNames = setmetatable({}, {
	__index = function(self, auraName)
		if(type(auraName) ~= "string") then
			return nil
		end

		local resolved = false
		for spellId in pairs(DF.PotionAuraIDs) do
			--> drums buff the whole raid, so their aura says nothing about who
			--> beat them, and protection potions share a name with a class buff:
			--> both are counted from the cast only, never from a scan.
			if(not DF.DrumIDs[spellId] and not DF.PotionAmbiguousAuraIDs[spellId]) then
				local spellName = GetSpellInfo(spellId)
				if(spellName) then
					rawset(self, spellName, spellId)
					resolved = true
				end
			end
		end

		--> keep retrying while the client resolves nothing, otherwise the table
		--> would stay empty for the whole session.
		if(resolved) then
			setmetatable(self, nil)
		end

		return rawget(self, auraName)
	end,
})


-- Counted from the use only, like the potions above that leave no aura: the other things a player
-- presses in a fight. Ids checked against the world database (spell_template / item_template).
local more_instant = {
	--healing potions and draughts
	[439] = "POTION", [440] = "POTION", [441] = "POTION", [2024] = "POTION", [4042] = "POTION",
	[21393] = "POTION", [21394] = "POTION", [41619] = "POTION", [41620] = "POTION",
	--mana potions
	[437] = "POTION", [438] = "POTION", [2023] = "POTION", [11903] = "POTION", [17530] = "POTION", [41618] = "POTION",
	--rage potions, Thistle Tea, Nightmare Seed
	[6612] = "POTION", [6613] = "POTION", [9512] = "POTION", [28726] = "POTION",
	--healthstones, every rank and every Improved Healthstone variant
	[6262] = "HEALTHSTONE", [6263] = "HEALTHSTONE", [5720] = "HEALTHSTONE", [5723] = "HEALTHSTONE", [11732] = "HEALTHSTONE",
	[23468] = "HEALTHSTONE", [23469] = "HEALTHSTONE", [23472] = "HEALTHSTONE", [23473] = "HEALTHSTONE", [23474] = "HEALTHSTONE",
	[23475] = "HEALTHSTONE", [23476] = "HEALTHSTONE", [23477] = "HEALTHSTONE", [27235] = "HEALTHSTONE", [27236] = "HEALTHSTONE",
	[27237] = "HEALTHSTONE",
	--mage mana gems
	[5405] = "MANAGEM", [10052] = "MANAGEM", [10057] = "MANAGEM", [10058] = "MANAGEM", [27103] = "MANAGEM",
	--bandages
	[746] = "BANDAGE", [1159] = "BANDAGE", [3267] = "BANDAGE", [3268] = "BANDAGE", [7926] = "BANDAGE", [7927] = "BANDAGE",
	[10838] = "BANDAGE", [10839] = "BANDAGE", [18608] = "BANDAGE", [18610] = "BANDAGE", [23567] = "BANDAGE", [23568] = "BANDAGE",
	[23569] = "BANDAGE", [23696] = "BANDAGE", [24412] = "BANDAGE", [24413] = "BANDAGE", [24414] = "BANDAGE", [27030] = "BANDAGE",
	[27031] = "BANDAGE",
}

-- spellid -> category, for grouping in the tooltip
DF.ConsumableCategory = {}
for spellId in pairs(DF.PotionAuraIDs) do
	DF.ConsumableCategory[spellId] = DF.DrumIDs[spellId] and "DRUM" or "POTION"
end
for spellId in pairs(DF.PotionInstantIDs) do
	DF.ConsumableCategory[spellId] = "POTION"
end
DF.ConsumableCategory[27869] = "RUNE" -- Dark Rune
DF.ConsumableCategory[16666] = "RUNE" -- Demonic Rune
DF.ConsumableCategory[40309] = "RUNE" -- Crystalforged Darkrune
DF.ConsumableCategory[15235] = "OTHER" -- Crystal Yield

for spellId, category in pairs(more_instant) do
	DF.PotionInstantIDs[spellId] = true
	DF.PotionIDs[spellId] = true
	DF.ConsumableCategory[spellId] = category
end

DF.ConsumableCategoryOrder = {"POTION", "HEALTHSTONE", "RUNE", "MANAGEM", "DRUM", "BANDAGE", "OTHER"}

do
	local AceLocale = LibStub and LibStub("AceLocale-3.0", true)
	local Loc = AceLocale and AceLocale:GetLocale("Details", true)
	local fallback = {POTION = "Potions", HEALTHSTONE = "Healthstones", RUNE = "Runes", MANAGEM = "Mana gems", DRUM = "Drums", BANDAGE = "Bandages", OTHER = "Other"}
	DF.ConsumableCategoryNames = {}
	for key, name in pairs(fallback) do
		DF.ConsumableCategoryNames[key] = Loc and rawget(Loc, "STRING_MW_CONS_" .. key) or name
	end
end

-- search key: ~pullbuffs
-- What a player brings into the fight rather than presses during it: flask, elixirs, food, scrolls.
-- These are not "uses" - counting them would bury the potion count - so they are kept apart from the
-- lists above and shown by their own display ("Raid Preparation"). UnitBuff on 2.4.3 gives a name
-- and an icon but no spellid, so an aura is recognised by its name; the ids below only serve to get
-- those names in the client's language. Ids taken from the world database (item_template class 0,
-- subclass 2/3/4 and the food buffs the food spells trigger).
-- The low level "Agility" / "Strength" / "Armor" elixirs are left out on purpose: their aura shares
-- its name with the scrolls.
local pull_buff_ids = {
	FLASK = {
		28518, 28519, 28520, 28521, 28540, 42735,	-- Fortification, Mighty Restoration, Relentless Assault, Blinding Light, Pure Death, Chromatic Wonder
		41608, 41609, 41610, 41611, 46837, 46839,	-- Shattrath flasks
		40567, 40568, 40572, 40573, 40575, 40576,	-- Unstable flasks (Blade's Edge)
		17626, 17627, 17628, 17629,			-- Titans, Distilled Wisdom, Supreme Power, Chromatic Resistance
	},
	ELIXIR = {
		28490, 28491, 28493, 28497, 28501, 28502, 28503, 28509, 28514,	-- Major Strength, Healing Power, Major Frost Power, Major Agility, Major Firepower, Major Defense, Major Shadow Power, Major Mageblood, Empowerment
		33720, 33721, 33726, 38954, 39625, 39626, 39627, 39628, 45373,	-- Onslaught, Adept's, Mastery, Fel Strength, Major Fortitude, Earthen, Draenic Wisdom, Ironskin, Bloodberry
		17535, 17537, 17538, 17539, 17038, 11348, 11406, 11474, 26276,	-- Sages, Brute Force, Mongoose, Greater Arcane, Winterfall Firewater, Superior Defense, Demonslaying, Shadow Power, Greater Firepower
		11371, 11334, 11405, 11390, 11396, 21920, 3593,			-- Gift of Arthas, Greater Agility, Giants, Arcane, Greater Intellect, Frost Power, Fortitude
	},
	FOOD = {
		19705, 18191, 18192, 18193, 18194, 18222, 22730, 43722,		-- Well Fed, Increased Stamina / Agility / Spirit, Mana Regeneration, Health Regeneration, Increased Intellect, Enlightened
	},
	SCROLL = {
		33077, 33078, 33079, 33080, 33081, 33082,			-- Agility, Intellect, Protection (Armor), Spirit, Stamina, Strength
	},
}

DF.PullBuffOrder = {"FLASK", "ELIXIR", "FOOD", "SCROLL"}
-- localized text with an English fallback (this file loads without a hard dependency on the locale)
local function mw_text (key, fallback)
	local AceLocale = LibStub and LibStub ("AceLocale-3.0", true)
	local Loc = AceLocale and AceLocale:GetLocale ("Details", true)
	return Loc and rawget (Loc, key) or fallback
end

DF.PullBuffNames = {
	FLASK = mw_text ("STRING_MW_PREP_FLASK", "Flask"),
	ELIXIR = mw_text ("STRING_MW_PREP_ELIXIR", "Elixirs"),
	FOOD = mw_text ("STRING_MW_PREP_FOOD", "Food"),
	SCROLL = mw_text ("STRING_MW_PREP_SCROLL", "Scrolls"),
}
DF.PullBuffText = {
	NONE = mw_text ("STRING_MW_PREP_NONE", "none"),
	NOFLASK = mw_text ("STRING_MW_PREP_NOFLASK", "No flask or elixir"),
	NOFOOD = mw_text ("STRING_MW_PREP_NOFOOD", "No food buff"),
}

-- aura name -> category. Built on first use (GetSpellInfo does not answer at load time) and retried
-- until the client resolves at least one name.
local pull_buff_by_name
function DF.GetPullBuffCategory (auraName)
	if (not pull_buff_by_name) then
		local built, any = {}, false
		for _, category in ipairs (DF.PullBuffOrder) do
			local ids = pull_buff_ids [category]
			for i = 1, #ids do
				local spellName = GetSpellInfo (ids [i])
				if (type (spellName) == "string" and spellName ~= "") then
					--> the first category to claim a name keeps it
					built [spellName] = built [spellName] or category
					any = true
				end
			end
		end
		if (not any) then
			return nil
		end
		pull_buff_by_name = built
	end

	return auraName and pull_buff_by_name [auraName]
end

-- readiness of one actor: a flask (or two elixirs) is worth 2, food 1
function DF.GetPullBuffScore (pull_buffs)
	if (not pull_buffs) then
		return 0, 0
	end

	local count, elixirs = 0, 0
	for category, auras in pairs (pull_buffs) do
		for _ in pairs (auras) do
			count = count + 1
			if (category == "ELIXIR") then
				elixirs = elixirs + 1
			end
		end
	end

	local score = 0
	if (pull_buffs.FLASK and next (pull_buffs.FLASK)) then
		score = 2
	else
		score = math.min (elixirs, 2)
	end
	if (pull_buffs.FOOD and next (pull_buffs.FOOD)) then
		score = score + 1
	end

	return score, count
end

-- search key: ~unused
-- Survival buttons shown in the death log as "not used this fight" when the dead player never
-- pressed them in the segment. Only abilities every spec of the class learns from a trainer (checked
-- against npc_trainer in the world database) - a talent the player may not have would be a false
-- accusation. Each entry is one button: any of its ranks counts as used.
DF.SurvivalCooldowns = {
	WARRIOR = {
		{871},					-- Shield Wall
	},
	PALADIN = {
		{642, 1020, 498, 5573},			-- Divine Shield / Divine Protection (they share Forbearance)
	},
	ROGUE = {
		{5277, 26669},				-- Evasion
		{31224},				-- Cloak of Shadows
	},
	DRUID = {
		{22812},				-- Barkskin
	},
	MAGE = {
		{45438},				-- Ice Block
	},
}

-- healing potions among the instant consumables above (the rest restore mana or rage)
DF.HealingPotionIDs = {
	[28495] = true, [17534] = true, [22729] = true, [28517] = true,
	[439] = true, [440] = true, [441] = true, [2024] = true, [4042] = true,
	[21393] = true, [21394] = true, [41619] = true, [41620] = true,
}

-- search key: ~tbccooldowns
-- The cooldown tables in Libs\DF\spells.lua come from a later expansion: they know one rank of
-- each spell and miss what only exists in TBC. The Cooldowns display counts a use from the cast of
-- a spell found in DF.CooldownsAllDeffensive, so the missing ranks and spells are added here
-- (this file is ours, the library is vendored). Ids from the world database.
do
	local personal = {
		1020, 5573,					-- Divine Shield r2, Divine Protection r2
		26669, 1857, 26889,				-- Evasion r2, Vanish r2-r3
		22842, 22895, 22896, 26999,			-- Frenzied Regeneration
		19263, 23920,					-- Deterrence, Spell Reflection
		13908, 19236, 19238, 19240, 19241, 19242, 19243, 25437,	-- Desperate Prayer
	}
	local external = {
		1022, 5599,					-- Blessing of Protection r1-r2 (r3 is in the library)
		20729, 27147, 27148,				-- Blessing of Sacrifice r2-r4
		633, 2800, 10310, 27154,			-- Lay on Hands
		6346,						-- Fear Ward
	}
	local raid = {
		740, 8918, 9862, 9863, 26983,			-- Tranquility
		19752,						-- Divine Intervention
	}

	if (DF.CooldownsAllDeffensive and DF.CooldownsDeffense and DF.CooldownsExternals and DF.CooldownsRaid) then
		for i = 1, #personal do
			DF.CooldownsDeffense [personal [i]] = true
			DF.CooldownsAllDeffensive [personal [i]] = true
		end
		for i = 1, #external do
			DF.CooldownsExternals [external [i]] = true
			DF.CooldownsAllDeffensive [external [i]] = true
		end
		for i = 1, #raid do
			DF.CooldownsRaid [raid [i]] = true
			DF.CooldownsAllDeffensive [raid [i]] = true
		end
	end
end

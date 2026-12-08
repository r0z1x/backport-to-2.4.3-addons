-- Server-driven boss registration. Malacrass also fights with four random
-- player-class adds whose abilities the server sends under their own names
-- (shown unfiltered). spellIds from boss_hexlord.cpp.
--
-- Siphon Soul: when Malacrass steals a player's soul the server sends a banner
-- bar with the stolen class name (on the Siphon Soul spellId) and a countdown
-- bar for each of that class's three copied abilities. The copied-ability spells
-- are all timeronly: we only want their cooldown bars, the boss's own re-casts of
-- them are hidden. The bar text comes from the server label, so the spellId only
-- has to be catalogued here for the per-boss checkbox to pass.
--
-- The copied abilities are a long list, so each class is registered as its own
-- collapsible "+" sub-group in the boss options panel (subgroup sections).

MoonwellRaidAnnouncer:RegisterServerCasts("Hex Lord Malacrass", "Zul'Aman", {
	sections = {
		{ casts = {
			{ 43383, timeronly = true }, -- Spirit Bolts: countdown bar only
			44131,                 -- Drain Power
			43501,                 -- Siphon Soul (also carries the stolen-class banner bar)
		}},

		-- Copied class abilities (cooldown bars while that soul is active),
		-- collapsible per class.
		{ subgroup = "Warrior", casts = {
			{ 43443, timeronly = true }, -- Spell Reflection
			{ 43442, timeronly = true }, -- Whirlwind
			{ 43441, timeronly = true }, -- Mortal Strike
		}},
		{ subgroup = "Paladin", casts = {
			{ 43429, timeronly = true }, -- Consecration
			{ 43451, timeronly = true }, -- Holy Light
			{ 43430, timeronly = true }, -- Avenging Wrath
		}},
		{ subgroup = "Hunter", casts = {
			{ 43444, timeronly = true }, -- Explosive Trap
			{ 43447, timeronly = true }, -- Freezing Trap
			{ 43449, timeronly = true }, -- Snake Trap
		}},
		{ subgroup = "Rogue", casts = {
			{ 39665, timeronly = true }, -- Wound Poison
			{ 43547, timeronly = true }, -- Slice and Dice
			{ 43433, timeronly = true }, -- Blind
		}},
		{ subgroup = "Priest", casts = {
			{ 33206, timeronly = true }, -- Pain Suppression
			{ 43431, timeronly = true }, -- Flash Heal: the stolen priest heal (boss_malacrass.cpp, was Heal 41372)
			{ 43432, timeronly = true }, -- Psychic Scream
		}},
		{ subgroup = "Shadow Priest", casts = {
			{ 43550, timeronly = true }, -- Mind Control
			{ 41374, timeronly = true }, -- Mind Blast
			{ 41375, timeronly = true }, -- Shadow Word: Death
		}},
		{ subgroup = "Shaman", casts = {
			{ 43436, timeronly = true }, -- Fire Nova
			{ 43548, timeronly = true }, -- Healing Wave
			{ 43435, timeronly = true }, -- Chain Lightning
		}},
		{ subgroup = "Mage", casts = {
			{ 43426, timeronly = true }, -- Frost Nova
			{ 43428, timeronly = true }, -- Frostbolt
			{ 43427, timeronly = true }, -- Ice Lance
		}},
		{ subgroup = "Warlock", casts = {
			{ 43439, timeronly = true }, -- Curse of Doom
			{ 43440, timeronly = true }, -- Rain of Fire
			{ 35183, timeronly = true }, -- Unstable Affliction
		}},
		{ subgroup = "Druid", casts = {
			{ 43421, timeronly = true }, -- Lifebloom
			{ 43420, timeronly = true }, -- Thorns
			{ 43545, timeronly = true }, -- Moonfire
		}},
	},
})

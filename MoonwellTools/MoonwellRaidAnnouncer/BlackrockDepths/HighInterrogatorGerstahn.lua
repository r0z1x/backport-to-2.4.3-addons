-- Server-driven boss registration. spellIds from boss_high_interrogator_gerstahn.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("High Interrogator Gerstahn", "Blackrock Depths", {
	sections = {
		{ casts = {
			10894, -- Shadow Word: Pain
			10876, -- Mana Burn
			8122,  -- Psychic Scream
			22417, -- Shadow Shield
		}},
	},
})

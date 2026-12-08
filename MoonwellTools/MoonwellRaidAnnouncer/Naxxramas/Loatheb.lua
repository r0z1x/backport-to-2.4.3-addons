-- Server-driven boss registration. spellIds from boss_loatheb.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Loatheb", "Naxxramas", {
	sections = {
		{ casts = {
			29201, -- Corrupted Mind (necrotic aura cycle)
			29204, -- Inevitable Doom
		}},
	},
})

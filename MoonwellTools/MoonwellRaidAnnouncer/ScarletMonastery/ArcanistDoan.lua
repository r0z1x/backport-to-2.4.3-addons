-- Server-driven boss registration. spellIds from boss_arcanist_doan.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Arcanist Doan", "Scarlet Monastery", {
	sections = {
		{ casts = {
			9438,  -- Detonation (Arcane Bubble)
			8988,  -- Silence
			1953,  -- Blink
			21162, -- Fireball
		}},
	},
})

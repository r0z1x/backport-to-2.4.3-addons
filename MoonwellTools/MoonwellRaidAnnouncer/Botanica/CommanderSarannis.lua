-- Server-driven boss registration. spellIds from boss_commander_sarannis.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Commander Sarannis", "The Botanica", {
	sections = {
		{ casts = {
			34799, -- Arcane Devastation
			34974, -- Arcane Resonance
		}},
	},
})

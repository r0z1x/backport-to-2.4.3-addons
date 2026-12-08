-- Server-driven boss registration. spellIds from boss_murmur.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Murmur", "Shadow Labyrinth", {
	sections = {
		{ casts = {
			33331, -- Sonic Boom (Murmur's Wrath)
			33332, -- Suppression Blast
			33689, -- Magnetic Pull
			33657, -- Resonance
			38797, -- Sonic Shock
		}},
	},
})

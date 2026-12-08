-- Server-driven boss registration. spellIds from boss_vectus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Vectus", "Scholomance", {
	sections = {
		{ casts = {
			19626, -- Fire Shield
			13021, -- Blast Wave
			28371, -- Frenzy
		}},
	},
})

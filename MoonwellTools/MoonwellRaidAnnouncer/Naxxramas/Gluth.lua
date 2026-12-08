-- Server-driven boss registration. spellIds from boss_gluth.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Gluth", "Naxxramas", {
	sections = {
		{ casts = {
			28374, -- Decimate
			25646, -- Mortal Wound
			29685, -- Terrifying Roar
			28371, -- Enrage / Frenzy
			26662, -- Berserk
		}},
	},
})

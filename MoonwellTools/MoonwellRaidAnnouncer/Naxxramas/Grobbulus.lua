-- Server-driven boss registration. spellIds from boss_grobbulus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Grobbulus", "Naxxramas", {
	sections = {
		{ casts = {
			28169, -- Mutating Injection
			28157, -- Slime Spray
			28240, -- Poison Cloud
			26662, -- Berserk
		}},
	},
})

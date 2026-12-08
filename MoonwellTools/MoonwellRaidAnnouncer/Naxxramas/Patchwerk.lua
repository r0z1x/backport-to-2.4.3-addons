-- Server-driven boss registration. spellIds from boss_patchwerk.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Patchwerk", "Naxxramas", {
	sections = {
		{ casts = {
			26662, -- Berserk (Hateful Strike soft enrage)
			32309, -- Slime Bolt (during berserk)
		}},
	},
})

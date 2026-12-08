-- Server-driven boss registration. spellIds from boss_flamegor.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Flamegor", "Blackwing Lair", {
	sections = {
		{ casts = {
			22539, -- Shadow Flame
			23339, -- Wing Buffet
			23342, -- Frenzy
		}},
	},
})

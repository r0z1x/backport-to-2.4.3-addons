-- Server-driven boss registration. spellIds from boss_firemaw.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Firemaw", "Blackwing Lair", {
	sections = {
		{ casts = {
			22539, -- Shadow Flame
			23339, -- Wing Buffet
			23341, -- Flame Buffet
			{ 3391, off = true }, -- Thrash: extra-attack filler
		}},
	},
})

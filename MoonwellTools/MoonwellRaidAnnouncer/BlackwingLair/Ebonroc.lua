-- Server-driven boss registration. spellIds from boss_ebonroc.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Ebonroc", "Blackwing Lair", {
	sections = {
		{ casts = {
			22539, -- Shadow Flame
			23340, -- Shadow of Ebonroc
			18500, -- Wing Buffet
			{ 3391, off = true }, -- Thrash: extra-attack filler
		}},
	},
})

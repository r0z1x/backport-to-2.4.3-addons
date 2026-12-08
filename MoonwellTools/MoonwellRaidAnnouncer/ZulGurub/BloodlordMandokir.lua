-- Server-driven boss registration. spellIds from boss_mandokir.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Bloodlord Mandokir", "Zul'Gurub", {
	sections = {
		{ casts = {
			24314, -- Watch (Overwatch)
			24236, -- Whirlwind
			24316, -- Guillotine (Charge)
			23537, -- Enrage
		}},
	},
})

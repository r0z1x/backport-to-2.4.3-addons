-- Server-driven boss registration. spellIds from boss_herod.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Herod", "Scarlet Monastery", {
	sections = {
		{ casts = {
			8989,  -- Whirlwind
			8269,  -- Frenzy (Enrage)
			8260,  -- Rushing Charge
		}},
	},
})

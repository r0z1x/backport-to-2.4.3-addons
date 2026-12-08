-- Server-driven boss registration. spellIds from boss_kelidan_the_breaker.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Keli'dan the Breaker", "The Blood Furnace", {
	sections = {
		{ casts = {
			30940, -- Burning Nova
			30938, -- Corruption
			30510, -- Shadow Bolt Volley
			30937, -- Mark of Shadow
		}},
	},
})

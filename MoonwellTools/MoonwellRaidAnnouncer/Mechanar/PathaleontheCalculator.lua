-- Server-driven boss registration. spellIds from boss_pathaleon_the_calculator.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Pathaleon the Calculator", "The Mechanar", {
	sections = {
		{ casts = {
			36021, -- Mana Tap
			36022, -- Arcane Torrent
			35280, -- Domination (mind control)
			36992, -- Frenzy
		}},
	},
})

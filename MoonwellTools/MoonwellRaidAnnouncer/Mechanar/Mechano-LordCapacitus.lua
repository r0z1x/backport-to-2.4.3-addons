-- Server-driven boss registration. spellIds from boss_mechanolord_capacitus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Mechano-Lord Capacitus", "The Mechanar", {
	sections = {
		{ casts = {
			39096, -- Polarity Shift
			35161, -- Head Crack
			35159, -- Reflective Damage Shield
			35158, -- Reflective Magic Shield
		}},
	},
})

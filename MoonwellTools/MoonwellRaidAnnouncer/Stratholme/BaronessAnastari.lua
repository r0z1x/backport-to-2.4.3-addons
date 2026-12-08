-- Server-driven boss registration. spellIds from boss_baroness_anastari.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Baroness Anastari", "Stratholme", {
	sections = {
		{ casts = {
			17244, -- Possess
			16867, -- Banshee Curse
			18327, -- Silence
		}},
	},
})

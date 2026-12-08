-- Server-driven boss registration. spellIds from boss_hydromancer_thespia.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Hydromancer Thespia", "The Steamvault", {
	sections = {
		{ casts = {
			25033, -- Lightning Cloud
			31481, -- Lung Burst
			31718, -- Enveloping Winds
			34449, -- Water Bolt Volley
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_akilzon.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Akil'zon", "Zul'Aman", {
	sections = {
		{ casts = {
			43648, -- Electrical Storm
			43622, -- Static Disruption
			45078, -- Berserk
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 43621, timeronly = true }, -- Gust of Wind
		}},
	},
})

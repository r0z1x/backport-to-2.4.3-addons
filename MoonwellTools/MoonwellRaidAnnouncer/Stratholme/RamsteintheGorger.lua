-- Server-driven boss registration. spellIds from boss_ramstein_the_gorger.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Ramstein the Gorger", "Stratholme", {
	sections = {
		{ casts = {
			17307, -- Knockout
			5568,  -- Trample
		}},
	},
})

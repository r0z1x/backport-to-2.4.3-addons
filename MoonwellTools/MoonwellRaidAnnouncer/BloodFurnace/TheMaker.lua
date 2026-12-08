-- Server-driven boss registration. spellIds from boss_the_maker.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("The Maker", "The Blood Furnace", {
	sections = {
		{ casts = {
			30923, -- Domination (mind control)
			38153, -- Acid Spray
			20276, -- Knockdown
		}},
	},
})

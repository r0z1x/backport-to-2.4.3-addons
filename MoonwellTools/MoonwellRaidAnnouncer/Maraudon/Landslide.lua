-- Server-driven boss registration. spellIds from boss_landslide.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Landslide", "Maraudon", {
	sections = {
		{ casts = {
			21808, -- Landslide
			18670, -- Knock Away
			5568,  -- Trample
		}},
	},
})

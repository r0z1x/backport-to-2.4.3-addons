-- Server-driven boss registration. spellIds from boss_gahzranka.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Gahz'ranka", "Zul'Gurub", {
	sections = {
		{ casts = {
			22421, -- Massive Geyser
			21099, -- Frost Breath
			24326, -- Slam
		}},
	},
})

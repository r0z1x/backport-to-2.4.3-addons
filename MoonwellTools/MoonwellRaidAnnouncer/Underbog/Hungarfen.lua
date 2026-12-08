-- Server-driven boss registration. spellIds from boss_hungarfen.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Hungarfen", "The Underbog", {
	sections = {
		{ casts = {
			31690, -- Putrid Mushroom
			38739, -- Acid Geyser
			31673, -- Foul Spores
		}},
	},
})

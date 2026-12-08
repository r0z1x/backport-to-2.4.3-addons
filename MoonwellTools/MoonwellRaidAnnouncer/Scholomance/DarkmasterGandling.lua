-- Server-driven boss registration. spellIds from boss_darkmaster_gandling.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Darkmaster Gandling", "Scholomance", {
	sections = {
		{ casts = {
			18702, -- Curse (Shadow Portal)
			15791, -- Arcane Missiles
			22417, -- Shadow Shield
		}},
	},
})

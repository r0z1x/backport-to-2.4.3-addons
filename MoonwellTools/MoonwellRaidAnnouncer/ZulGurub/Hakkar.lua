-- Server-driven boss registration. spellIds from boss_hakkar.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Hakkar", "Zul'Gurub", {
	sections = {
		{ casts = {
			24322, -- Blood Siphon
			24328, -- Corrupted Blood
			24178, -- Will of Hakkar
			24318, -- Enrage
		}},
	},
})

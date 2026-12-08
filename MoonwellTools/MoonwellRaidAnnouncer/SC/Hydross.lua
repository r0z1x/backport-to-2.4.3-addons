-- Server-driven boss registration. spellIds from boss_hydross_the_unstable.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Hydross the Unstable", "Serpentshrine Cavern", {
	sections = {
		{ casts = {
			38235, -- Water Tomb
			38246, -- Vile Sludge
			27680, -- Enrage
		}},
	},
})

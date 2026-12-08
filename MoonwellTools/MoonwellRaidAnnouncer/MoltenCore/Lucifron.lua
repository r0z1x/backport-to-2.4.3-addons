-- Server-driven boss registration. spellIds from boss_lucifron.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Lucifron", "Molten Core", {
	sections = {
		{ casts = {
			19702, -- Impending Doom
			19703, -- Lucifron's Curse
			20603, -- Shadow Shock
		}},
	},
})

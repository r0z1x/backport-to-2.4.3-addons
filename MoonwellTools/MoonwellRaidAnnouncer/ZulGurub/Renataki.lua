-- Server-driven boss registration. spellIds from boss_renataki.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Renataki", "Zul'Gurub", {
	sections = {
		{ casts = {
			24337, -- Ambush
			24649, -- Thousand Blades
		}},
	},
})

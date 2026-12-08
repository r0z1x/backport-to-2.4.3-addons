-- Server-driven boss registration. spellIds from boss_nethermancer_sepethrea.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Nethermancer Sepethrea", "The Mechanar", {
	sections = {
		{ casts = {
			35250, -- Dragon's Breath
			35314, -- Arcane Blast
			35267, -- Solarburn
		}},
	},
})

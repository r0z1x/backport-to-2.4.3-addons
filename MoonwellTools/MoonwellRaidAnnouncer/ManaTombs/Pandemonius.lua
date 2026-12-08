-- Server-driven boss registration. spellIds from boss_pandemonius.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Pandemonius", "Mana-Tombs", {
	sections = {
		{ casts = {
			32325, -- Void Blast
			32358, -- Dark Shell
		}},
	},
})

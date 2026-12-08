-- Server-driven boss registration. spellIds from boss_darkweaver_syth.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Darkweaver Syth", "Sethekk Halls", {
	sections = {
		{ casts = {
			15659, -- Chain Lightning
			21401, -- Frost Shock
			34354, -- Flame Shock
			30138, -- Shadow Shock
			37132, -- Arcane Shock
		}},
	},
})

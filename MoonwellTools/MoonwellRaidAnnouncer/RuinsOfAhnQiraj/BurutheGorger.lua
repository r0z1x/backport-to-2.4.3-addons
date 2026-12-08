-- Server-driven boss registration. spellIds from boss_buru.cpp.
-- Transform (full-speed chase phase) is also pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("Buru the Gorger", "Ruins of Ahn'Qiraj", {
	sections = {
		{ casts = {
			20512, -- Creeping Plague
			1557,  -- Full Speed
			25640, -- Thorns
		}},
	},
})

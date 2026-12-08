-- Server-driven boss registration. spellIds from boss_rend_blackhand.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Warchief Rend Blackhand", "Upper Blackrock Spire", {
	sections = {
		{ casts = {
			26038, -- Whirlwind
			23931, -- Thunderclap
			{ 20691, off = true }, -- Cleave: melee filler
		}},
	},
})

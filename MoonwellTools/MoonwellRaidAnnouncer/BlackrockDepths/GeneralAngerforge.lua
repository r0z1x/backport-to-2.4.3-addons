-- Server-driven boss registration. spellIds from boss_general_angerforge.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("General Angerforge", "Blackrock Depths", {
	sections = {
		{ casts = {
			14099, -- Mighty Blow
			9080,  -- Hamstring
			{ 20691, off = true }, -- Cleave: melee filler
		}},
	},
})

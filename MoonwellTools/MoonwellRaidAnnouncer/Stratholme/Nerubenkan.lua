-- Server-driven boss registration. spellIds from boss_nerubenkan.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Nerub'enkan", "Stratholme", {
	sections = {
		{ casts = {
			4962,  -- Encasing Webs
			6016,  -- Pierce Armor
			31602, -- Crypt Scarabs
		}},
	},
})

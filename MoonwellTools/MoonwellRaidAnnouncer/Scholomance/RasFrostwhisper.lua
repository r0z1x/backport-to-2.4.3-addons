-- Server-driven boss registration. spellIds from boss_ras_frostwhisper.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Ras Frostwhisper", "Scholomance", {
	sections = {
		{ casts = {
			18099, -- Chill Nova
			18763, -- Frostbolt (Freeze)
			26070, -- Fear
			8398,  -- Frost Volley
		}},
	},
})

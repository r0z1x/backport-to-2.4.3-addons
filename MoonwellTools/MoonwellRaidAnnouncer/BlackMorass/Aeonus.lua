-- Server-driven boss registration. spellIds from boss_aeonus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Aeonus", "The Black Morass", {
	sections = {
		{ casts = {
			31422, -- Time Stop
			31473, -- Sand Breath
			37605, -- Enrage
			40504, -- Cleave
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_magmus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Magmus", "Blackrock Depths", {
	sections = {
		{ casts = {
			13900, -- Fiery Burst
			24375, -- War Stomp
		}},
	},
})

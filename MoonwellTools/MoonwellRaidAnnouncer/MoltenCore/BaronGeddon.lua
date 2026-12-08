-- Server-driven boss registration. spellIds from boss_baron_geddon.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Baron Geddon", "Molten Core", {
	sections = {
		{ casts = {
			19695, -- Inferno
			19659, -- Ignite Mana
			20475, -- Living Bomb
			20478, -- Armageddon (suicide cast at low health)
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_gatewatcher_gyrokill.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Gatewatcher Gyro-Kill", "The Mechanar", {
	sections = {
		{ casts = {
			35318, -- Saw Blade
			35311, -- Stream of Machine Fluid
			35322, -- Shadow Power
		}},
	},
})

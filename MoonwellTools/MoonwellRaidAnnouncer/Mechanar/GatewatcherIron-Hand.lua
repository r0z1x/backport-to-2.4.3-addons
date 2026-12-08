-- Server-driven boss registration. spellIds from boss_gatewatcher_ironhand.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Gatewatcher Iron-Hand", "The Mechanar", {
	sections = {
		{ casts = {
			35327, -- Jackhammer
			35326, -- Hammer Punch
			35311, -- Stream of Machine Fluid
			35322, -- Shadow Power
		}},
	},
})

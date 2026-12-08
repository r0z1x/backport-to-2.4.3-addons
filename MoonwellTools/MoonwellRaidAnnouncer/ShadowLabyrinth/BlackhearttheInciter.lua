-- Server-driven boss registration. spellIds from boss_blackheart_the_inciter.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Blackheart the Inciter", "Shadow Labyrinth", {
	sections = {
		{ casts = {
			33676, -- Incite Chaos
			33709, -- Charge
			33707, -- War Stomp
		}},
	},
})

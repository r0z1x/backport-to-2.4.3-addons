-- Server-driven boss registration. spellIds from boss_the_beast.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("The Beast", "Upper Blackrock Spire", {
	sections = {
		{ casts = {
			16785, -- Flame Break
			20294, -- Immolate
			14100, -- Terrifying Roar
		}},
	},
})

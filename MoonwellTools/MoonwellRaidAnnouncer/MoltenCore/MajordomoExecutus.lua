-- Server-driven boss registration. spellIds from boss_majordomo_executus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Majordomo Executus", "Molten Core", {
	sections = {
		{ casts = {
			20619, -- Magic Reflection
			21075, -- Damage Reflection
			20229, -- Blast Wave
			20618, -- Teleport
		}},
	},
})

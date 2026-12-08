-- Server-driven boss registration. spellIds from boss_rage_winterchill.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Rage Winterchill", "Hyjal Summit", {
	sections = {
		{ casts = {
			31249, -- Icebolt
			31258, -- Death and Decay
			31250, -- Frost Nova
			28498, -- Berserk
		}},
	},
})

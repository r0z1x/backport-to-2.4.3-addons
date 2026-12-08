-- Server-driven boss registration. spellIds from boss_anetheron.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Anetheron", "Hyjal Summit", {
	sections = {
		{ casts = {
			31306, -- Carrion Swarm
			31298, -- Sleep
			31299, -- Inferno
		}},
	},
})

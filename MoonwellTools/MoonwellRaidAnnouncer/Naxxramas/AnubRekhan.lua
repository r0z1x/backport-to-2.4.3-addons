-- Server-driven boss registration. spellIds from boss_anubrekhan.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Anub'Rekhan", "Naxxramas", {
	sections = {
		{ casts = {
			28783, -- Impale
			28785, -- Locust Swarm
		}},
	},
})

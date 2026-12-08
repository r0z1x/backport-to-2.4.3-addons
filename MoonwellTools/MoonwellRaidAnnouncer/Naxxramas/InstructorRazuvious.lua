-- Server-driven boss registration. spellIds from boss_razuvious.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Instructor Razuvious", "Naxxramas", {
	sections = {
		{ casts = {
			26613, -- Unbalancing Strike
			29107, -- Disrupting Shout
		}},
	},
})

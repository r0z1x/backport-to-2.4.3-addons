-- Server-driven boss registration. spellIds from boss_ironaya.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Ironaya", "Uldaman", {
	sections = {
		{ casts = {
			39144, -- Arcing Smash
			22893, -- Knock Away
			16727, -- War Stomp
		}},
	},
})

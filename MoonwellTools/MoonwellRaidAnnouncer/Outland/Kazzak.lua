-- Server-driven boss registration. spellIds from boss_doomlord_kazzak.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Doom Lord Kazzak", "Hellfire Peninsula", {
	sections = {
		{ casts = {
			32960, -- Mark of Kazzak
			39329, -- Void Bolt
			36706, -- Thunderclap
			21063, -- Twisted Reflection
			32964, -- Enrage
		}},
	},
})

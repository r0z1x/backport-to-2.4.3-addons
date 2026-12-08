-- Server-driven boss registration. spellIds from boss_yor.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Yor", "Mana-Tombs", {
	sections = {
		{ casts = {
			38361, -- Double Breath
			36405, -- Stomp
		}},
	},
})

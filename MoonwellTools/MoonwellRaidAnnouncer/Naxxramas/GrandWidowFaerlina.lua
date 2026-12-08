-- Server-driven boss registration. spellIds from boss_faerlina.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Grand Widow Faerlina", "Naxxramas", {
	sections = {
		{ casts = {
			28798, -- Enrage / Frenzy
			28794, -- Rain of Fire
			28796, -- Poison Bolt Volley
		}},
	},
})

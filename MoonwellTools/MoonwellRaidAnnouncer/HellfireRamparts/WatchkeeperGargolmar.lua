-- Server-driven boss registration. spellIds from boss_watchkeeper_gargolmar.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Watchkeeper Gargolmar", "Hellfire Ramparts", {
	sections = {
		{ casts = {
			30641, -- Mortal Wound
			34645, -- Surge
			32154, -- Overpower
			22857, -- Retaliation
		}},
	},
})

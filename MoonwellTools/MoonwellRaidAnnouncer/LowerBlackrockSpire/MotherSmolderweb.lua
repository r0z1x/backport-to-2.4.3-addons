-- Server-driven boss registration. spellIds from boss_mother_smolderweb.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Mother Smolderweb", "Lower Blackrock Spire", {
	sections = {
		{ casts = {
			16104, -- Crystalize
			16468, -- Mother's Milk
		}},
	},
})

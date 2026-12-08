-- Server-driven boss registration. spellIds from boss_aku_mai.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Aku'mai", "Blackfathom Deeps", {
	sections = {
		{ casts = {
			3815, -- Poison Cloud
			3490, -- Frenzied Rage
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_highlord_omokk.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Highlord Omokk", "Lower Blackrock Spire", {
	sections = {
		{ casts = {
			24375, -- War Stomp
			18368, -- Strike
			18106, -- Rend
			20686, -- Knock Away
			22356, -- Slow
		}},
	},
})

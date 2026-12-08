-- Server-driven boss registration. spellIds from boss_broggok.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Broggok", "The Blood Furnace", {
	sections = {
		{ casts = {
			30916, -- Poison Cloud
		}},
	},
})

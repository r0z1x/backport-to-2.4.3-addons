-- Server-driven boss registration. spellIds from boss_gehennas.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Gehennas", "Molten Core", {
	sections = {
		{ casts = {
			19716, -- Gehennas' Curse
			19717, -- Rain of Fire
			{ 19728, off = true }, -- Shadow Bolt: filler
		}},
	},
})

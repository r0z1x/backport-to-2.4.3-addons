-- Server-driven boss registration. spellIds from boss_lorekeeper_polkelt.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Lorekeeper Polkelt", "Scholomance", {
	sections = {
		{ casts = {
			24928, -- Volatile Infection
			18270, -- Dark Plague
			23313, -- Corrosive Acid
			18151, -- Noxious Catalyst
		}},
	},
})

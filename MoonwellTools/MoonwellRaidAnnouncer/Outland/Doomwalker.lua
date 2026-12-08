-- Server-driven boss registration. spellIds from boss_doomwalker.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Doomwalker", "Shadowmoon Valley", {
	sections = {
		{ casts = {
			32686, -- Earthquake
			32636, -- Overrun
			33665, -- Chain Lightning
			33661, -- Sunder Armor
			33653, -- Enrage
		}},
	},
})

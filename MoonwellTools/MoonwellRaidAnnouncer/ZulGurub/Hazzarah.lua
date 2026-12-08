-- Server-driven boss registration. spellIds from boss_hazzarah.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Hazza'rah", "Zul'Gurub", {
	sections = {
		{ casts = {
			26046, -- Mana Burn
			24664, -- Sleep
		}},
	},
})

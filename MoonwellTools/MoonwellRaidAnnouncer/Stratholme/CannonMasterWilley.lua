-- Server-driven boss registration. spellIds from boss_cannon_master_willey.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Cannon Master Willey", "Stratholme", {
	sections = {
		{ casts = {
			10101, -- Knock Away
			15615, -- Pummel
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_maleki_the_pallid.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Maleki the Pallid", "Stratholme", {
	sections = {
		{ casts = {
			16869, -- Ice Tomb
			20743, -- Drain Life
			17243, -- Drain Mana
			{ 17503, off = true }, -- Frostbolt: filler
		}},
	},
})

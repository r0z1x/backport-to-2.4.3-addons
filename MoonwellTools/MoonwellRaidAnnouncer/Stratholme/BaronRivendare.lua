-- Server-driven boss registration. spellIds from boss_baron_rivendare.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Baron Rivendare", "Stratholme", {
	sections = {
		{ casts = {
			15708, -- Mortal Strike
			17393, -- Shadow Bolt
			17473, -- Raise Dead
			{ 15284, off = true }, -- Cleave: melee filler
		}},
	},
})

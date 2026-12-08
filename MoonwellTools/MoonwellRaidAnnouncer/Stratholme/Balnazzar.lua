-- Server-driven boss registration. spellIds from boss_dathrohan_balnazzar.cpp.
-- Two phases: Crusader Dathrohan, then Balnazzar after transforming.

MoonwellRaidAnnouncer:RegisterServerCasts("Balnazzar", "Stratholme", {
	sections = {
		{ header = "Dathrohan", casts = {
			17286, -- Crusader's Hammer
			17281, -- Crusader Strike
			17287, -- Mind Blast
			17284, -- Holy Strike
		}},
		{ header = "Balnazzar", casts = {
			15398, -- Psychic Scream
			24777, -- Deep Sleep
			20741, -- Shadow Bolt Volley
			20603, -- Shadow Shock
		}},
	},
})

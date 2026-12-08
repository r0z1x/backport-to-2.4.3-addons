-- Server-driven boss registration. spellIds from boss_bloodmage_thalnos.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Bloodmage Thalnos", "Scarlet Monastery", {
	sections = {
		{ casts = {
			16079, -- Fire Nova
			8814,  -- Flame Spike
			865,   -- Frost Nova
		}},
	},
})

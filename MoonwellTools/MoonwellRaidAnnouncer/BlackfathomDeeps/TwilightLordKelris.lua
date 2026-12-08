-- Server-driven boss registration. spellIds from boss_kelris.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Twilight Lord Kelris", "Blackfathom Deeps", {
	sections = {
		{ casts = {
			8399,  -- Sleep
			15587, -- Mind Blast
		}},
	},
})

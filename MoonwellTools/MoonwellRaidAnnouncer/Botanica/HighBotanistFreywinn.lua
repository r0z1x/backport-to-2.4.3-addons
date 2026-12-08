-- Server-driven boss registration. spellIds from boss_high_botanist_freywinn.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("High Botanist Freywinn", "The Botanica", {
	sections = {
		{ casts = {
			34551, -- Tree Form (plants seeds)
			34550, -- Tranquility
		}},
	},
})

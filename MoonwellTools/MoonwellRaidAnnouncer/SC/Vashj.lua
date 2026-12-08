-- Server-driven boss registration. spellIds from boss_lady_vashj.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Lady Vashj", "Serpentshrine Cavern", {
	sections = {
		{ casts = {
			38509,                 -- Shock Blast
			38044,                 -- Surge
			38316,                 -- Entangle
			38280,                 -- Static Charge
			38112,                 -- Magic Barrier
			38511,                 -- Persuasion
			38575,                 -- Toxic Spores
			{ 38145, off = true }, -- Forked Lightning: filler
		}},
	},
})

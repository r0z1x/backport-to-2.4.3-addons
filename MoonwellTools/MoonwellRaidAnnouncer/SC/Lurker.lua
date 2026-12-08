-- Server-driven boss registration. spellIds from boss_lurker_below.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("The Lurker Below", "Serpentshrine Cavern", {
	sections = {
		{ casts = {
			37550,                 -- Submerge (90s phase-change countdown)
			37433,                 -- Spout
			37478,                 -- Geyser
			37660,                 -- Whirl
			{ 37138, off = true }, -- Water Bolt: filler
		}},
	},
})

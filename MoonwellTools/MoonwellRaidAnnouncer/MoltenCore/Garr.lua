-- Server-driven boss registration. spellIds from boss_garr.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Garr", "Molten Core", {
	sections = {
		{ casts = {
			19492, -- Antimagic Pulse
			19496, -- Magma Shackles
			19516, -- Enrage
		}},
	},
})

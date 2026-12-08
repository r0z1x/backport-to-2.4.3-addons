-- Server-driven boss registration. spellIds from boss_astromancer.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("High Astromancer Solarian", "The Eye", {
	sections = {
		{ casts = {
			42783,                 -- Wrath of the Astromancer
			33009,                 -- Blinding Light
			29321,                 -- Fear
			39329,                 -- Void Bolt
			{ 33031, off = true }, -- Arcane Missiles: filler
		}},
	},
})

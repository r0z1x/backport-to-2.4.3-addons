-- Server-driven boss registration. spellIds from boss_harbinger_skyriss.cpp.
-- Spawns mirror images at 66% / 33%.

MoonwellRaidAnnouncer:RegisterServerCasts("Harbinger Skyriss", "The Arcatraz", {
	sections = {
		{ casts = {
			36924, -- Mind Rend
			37162, -- Domination (mind control)
			39415, -- Fear
		}},
	},
})

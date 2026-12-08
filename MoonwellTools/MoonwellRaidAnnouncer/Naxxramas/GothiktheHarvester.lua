-- Server-driven boss registration. spellIds from boss_gothik.cpp.
-- Adds phase / Gothik Active are pushed as phase changes.

MoonwellRaidAnnouncer:RegisterServerCasts("Gothik the Harvester", "Naxxramas", {
	sections = {
		{ casts = {
			28679, -- Harvest Soul
			29317, -- Shadow Bolt
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 28026, timeronly = true }, -- Teleport Right
		}},
	},
})

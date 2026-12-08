-- Server-driven boss registration. spellIds from boss_skeram.cpp.
-- Images mirror the boss but are guarded server-side, so only the real Skeram
-- broadcasts.

MoonwellRaidAnnouncer:RegisterServerCasts("The Prophet Skeram", "Ahn'Qiraj", {
	sections = {
		{ casts = {
			785,   -- True Fulfillment (mind control)
			26192, -- Arcane Explosion
			26194, -- Earth Shock
			28391, -- Blink
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 4801, timeronly = true }, -- Teleport
		}},
	},
})

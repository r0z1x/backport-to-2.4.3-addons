-- Server-driven boss registration. spellIds from boss_vexallus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Vexallus", "Magisters' Terrace", {
	sections = {
		{ casts = {
			44352, -- Overload
			44335, -- Energy Feedback
			46156, -- Energy Bolt (Pure Energy adds)
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 44318, timeronly = true }, -- Chain Lightning
			{ 44319, timeronly = true }, -- Arcane Shock
		}},
	},
})

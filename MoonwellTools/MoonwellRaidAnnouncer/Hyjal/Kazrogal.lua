-- Server-driven boss registration. spellIds from boss_kazrogal.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Kaz'rogal", "Hyjal Summit", {
	sections = {
		{ casts = {
			31447,                 -- Mark of Kaz'rogal
			38911,                 -- War Stomp
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 31436, timeronly = true }, -- Malevolent Cleave
			{ 31477, timeronly = true }, -- Cripple
		}},
	},
})

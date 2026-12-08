-- Server-driven boss registration. spellIds from boss_morogrim_tidewalker.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Morogrim Tidewalker", "Serpentshrine Cavern", {
	sections = {
		{ casts = {
			37730, -- Tidal Wave
			38049, -- Watery Grave
			37764, -- Earthquake
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 37854, timeronly = true }, -- Summon Water Globule
		}},
	},
})

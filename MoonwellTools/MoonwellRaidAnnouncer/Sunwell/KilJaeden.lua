-- Server-driven boss registration. spellIds from boss_kiljaeden.h.

MoonwellRaidAnnouncer:RegisterServerCasts("Kil'jaeden", "Sunwell Plateau", {
	sections = {
		{ casts = {
			46605,                 -- Darkness of a Thousand Souls
			45664,                 -- Legion Lightning
			45641,                 -- Fire Bloom
			45737,                 -- Flame Dart
			45785,                 -- Sinister Reflection
			45909,                 -- Armageddon
			{ 45442, off = true }, -- Soul Flay: spammed all fight
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 46680, timeronly = true }, -- Shadow Spike
			-- Dragon Orb: the time until Kalecgos empowers the next orb, sent at the start of each
			-- phase transition (the orbs follow the boss's health, so no time is known before it)
			{ 45839, timeronly = true }, -- Vengeance of the Blue Flight
		}},
	},
})

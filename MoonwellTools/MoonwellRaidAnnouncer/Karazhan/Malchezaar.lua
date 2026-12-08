-- Server-driven boss registration. spellIds from boss_prince_malchezaar.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Prince Malchezaar", "Karazhan", {
	sections = {
		{ casts = {
			30843,                 -- Enfeeble
			30852,                 -- Shadow Nova
			39095,                 -- Amplify Damage (phase 3)
			30901,                 -- Sunder Armor (phase 2)
			{ 30854, off = true }, -- Shadow Word: Pain
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 30834, timeronly = true }, -- Infernal Relay
		}},
	},
})

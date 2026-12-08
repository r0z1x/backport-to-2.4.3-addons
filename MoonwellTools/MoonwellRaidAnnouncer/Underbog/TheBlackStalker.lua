-- Server-driven boss registration. spellIds from boss_the_black_stalker.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("The Black Stalker", "The Underbog", {
	sections = {
		{ casts = {
			31704, -- Levitate
			31717, -- Chain Lightning
			31715, -- Static Charge
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 38755, timeronly = true }, -- Summon Spore Strider
		}},
	},
})

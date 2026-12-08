-- Server-driven boss registration. spellIds from boss_selin_fireheart.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Selin Fireheart", "Magisters' Terrace", {
	sections = {
		{ casts = {
			44314, -- Fel Explosion
			44320, -- Mana Rage (draining a Fel Crystal)
			46153, -- Drain Mana
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 44294, timeronly = true }, -- Drain Life
		}},
	},
})

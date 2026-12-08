-- Server-driven boss registration. spellIds from boss_nalorakk.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Nalorakk", "Zul'Aman", {
	sections = {
		{ casts = {
			42377, -- Bear Form (troll<->bear transformation)
			42402,                      -- Surge
			{ 42398, timeronly = true }, -- Deafening Roar: timer bar only, hide the cast bar
			45078,                      -- Berserk
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 42384, timeronly = true }, -- Brutal Swipe
			{ 42389, timeronly = true }, -- Mangle
			{ 42395, timeronly = true }, -- Lacerating Slash
			{ 42397, timeronly = true }, -- Rend Flesh
		}},
	},
})

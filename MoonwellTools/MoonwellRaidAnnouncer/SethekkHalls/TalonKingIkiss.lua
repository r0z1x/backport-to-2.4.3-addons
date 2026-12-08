-- Server-driven boss registration. spellIds from boss_tailonking_ikiss.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Talon King Ikiss", "Sethekk Halls", {
	sections = {
		{ casts = {
			38194, -- Blink (followed by Arcane Explosion)
			38197, -- Arcane Explosion
			35059, -- Arcane Volley
			38245, -- Polymorph
			38151, -- Mana Shield
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 35032, timeronly = true }, -- Slow
		}},
	},
})

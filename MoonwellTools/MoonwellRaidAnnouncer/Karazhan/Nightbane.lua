-- Server-driven boss registration. spellIds from boss_nightbane.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Nightbane", "Karazhan", {
	sections = {
		{ casts = {
			39427,                 -- Bellowing Roar
			30129,                 -- Charred Earth
			30210,                 -- Smoldering Breath
			25653,                 -- Tail Sweep
			37098,                 -- Rain of Bones (air phase)
			30282,                 -- Fireball Barrage (air phase)
			30127,                 -- Searing Cinders
			{ 30131, off = true }, -- Cleave: filler
			{ 30130, off = true }, -- Distracting Ash
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 37057, timeronly = true }, -- Smoking Blast
		}},
	},
})

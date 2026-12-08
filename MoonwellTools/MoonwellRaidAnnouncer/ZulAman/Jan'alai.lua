-- Server-driven boss registration. spellIds from boss_janalai.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Jan'alai", "Zul'Aman", {
	sections = {
		{ casts = {
			43140, -- Flame Breath
			44779, -- Enrage
			45078, -- Berserk
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 42621, timeronly = true }, -- Fire Bomb
		}},
	},
	timers = {
		-- Label-only timers (no spell of their own), driven from boss_janalai.cpp.
		{ label = "Hatchers", key = "hatchers", name = "Hatchers", icon = "Interface\\Icons\\Ability_Hunter_Pet_Raptor" },
		{ label = "Bombs explode", key = "bombs", name = "Bombs explode", icon = "Interface\\Icons\\Spell_Fire_SelfDestruct" },
	},
})

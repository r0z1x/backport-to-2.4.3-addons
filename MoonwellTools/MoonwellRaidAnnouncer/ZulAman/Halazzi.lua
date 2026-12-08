-- Server-driven boss registration. spellIds from boss_halazzi.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Halazzi", "Zul'Aman", {
	sections = {
		{ casts = {
			{ 43267, timeronly = true }, -- Saber Lash: timer bar only, hide the cast bar
			{ 43303, timeronly = true }, -- Flame Shock: countdown bar only, no cast bar
			{ 43305, timeronly = true }, -- Earth Shock: countdown bar only, no cast bar
			43142,                 -- Transform (Split)
			{ 43302, timeronly = true }, -- Summon Totem: countdown to next totem only
			45078,                 -- Berserk
			{ 43139, timeronly = true }, -- Frenzy: bar counting down to the next Frenzy
		}},
	},
})

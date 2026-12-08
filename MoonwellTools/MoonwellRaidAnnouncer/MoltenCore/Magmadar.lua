-- Server-driven boss registration. spellIds from boss_magmadar.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Magmadar", "Molten Core", {
	sections = {
		{ casts = {
			19451, -- Frenzy
			19428, -- Lava Bomb
			19408, -- Panic
			{ 19449, off = true }, -- Magma Spit: melee debuff filler
		}},
	},
})

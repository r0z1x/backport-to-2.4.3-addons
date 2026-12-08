-- Server-driven boss registration. spellIds from boss_golemagg.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Golemagg the Incinerator", "Molten Core", {
	sections = {
		{ casts = {
			20228, -- Pyroblast
			19798, -- Earthquake
			19953, -- Enrage
			{ 13879, off = true }, -- Magma Splash: stacking melee debuff filler
		}},
	},
})

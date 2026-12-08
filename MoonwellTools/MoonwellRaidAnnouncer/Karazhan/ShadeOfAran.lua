-- Server-driven boss registration. spellIds from boss_shade_of_aran.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Shade of Aran", "Karazhan", {
	sections = {
		{ casts = {
			30004,                 -- Flame Wreath
			29969,                 -- Summon Blizzard
			29973,                 -- Arcane Explosion
			29964,                 -- Dragon's Breath
			30035,                 -- Mass Slow
			29991,                 -- Chains of Ice
			29963,                 -- Mass Polymorph
			29978,                 -- Pyroblast
			-- countdowns bound in boss_shade_of_aran.cpp: "Counterspell / Chains" (secondary spell roll)
			-- and "Elementals despawn" (90 s summon duration); bars only, no cast bar
			{ 29961, timeronly = true }, -- Counterspell
			{ 29962, timeronly = true }, -- Summon Water Elementals
			{ 29954, off = true }, -- Frostbolt: filler
			{ 29953, off = true }, -- Fireball: filler
			{ 29955, off = true }, -- Arcane Missiles: filler
		}},
	},
})

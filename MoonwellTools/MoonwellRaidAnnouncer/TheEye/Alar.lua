-- Server-driven boss registration. spellIds from boss_alar.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Al'ar", "The Eye", {
	sections = {
		{ casts = {
			34229,                 -- Flame Quills
			35410,                 -- Melt Armor
			35412,                 -- Charge
			35181,                 -- Dive Bomb
			35380,                 -- Flame Patch
			34133,                 -- Ember Blast
			45078,                 -- Berserk
			{ 34121, off = true }, -- Flame Buffet: every 1.5s
		}},
	},
})

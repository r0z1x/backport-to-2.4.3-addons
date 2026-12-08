-- Server-driven boss registration. spellIds from boss_sulfuron_harbinger.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Sulfuron Harbinger", "Molten Core", {
	sections = {
		{ casts = {
			19778, -- Demoralizing Shout
			19779, -- Inspire
			19780, -- Knockdown
			19781, -- Flame Spear
			{ 19777, off = true }, -- Dark Strike: melee filler
		}},
	},
})

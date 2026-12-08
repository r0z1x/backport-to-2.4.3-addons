-- Server-driven boss registration. spellIds from boss_gyth.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Gyth", "Upper Blackrock Spire", {
	sections = {
		{ casts = {
			20712, -- Flame Breath
			16359, -- Corrosive Acid
			16350, -- Freeze
			10101, -- Knock Away
		}},
	},
})

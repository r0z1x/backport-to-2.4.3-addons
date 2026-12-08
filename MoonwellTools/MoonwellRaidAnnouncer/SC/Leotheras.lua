-- Server-driven boss registration. spellIds from boss_leotheras_the_blind.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Leotheras the Blind", "Serpentshrine Cavern", {
	sections = {
		{ casts = {
			37640, -- Whirlwind
			37674, -- Chaos Blast
			37676, -- Insidious Whisper
			38007, -- Soul Link
			26662, -- Berserk
		}},
	},
})

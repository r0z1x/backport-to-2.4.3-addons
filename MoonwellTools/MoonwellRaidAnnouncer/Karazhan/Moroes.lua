-- Server-driven boss registration. spellIds from boss_moroes.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Moroes", "Karazhan", {
	sections = {
		{ casts = {
			29448, -- Vanish
			37066, -- Garrote
			34694, -- Blind
			29425, -- Gouge
			37023, -- Frenzy
		}},
	},
})

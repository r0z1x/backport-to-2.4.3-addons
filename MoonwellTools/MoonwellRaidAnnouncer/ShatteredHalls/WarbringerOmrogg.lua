-- Server-driven boss registration. spellIds from boss_warbringer_omrogg.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Warbringer O'mrogg", "The Shattered Halls", {
	sections = {
		{ casts = {
			30600, -- Blast Wave
			30584, -- Fear
			30633, -- Thunderclap
			30598, -- Burning Maul
		}},
	},
})

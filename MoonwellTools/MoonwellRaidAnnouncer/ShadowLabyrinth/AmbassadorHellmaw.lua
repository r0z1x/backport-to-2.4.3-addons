-- Server-driven boss registration. spellIds from boss_ambassador_hellmaw.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Ambassador Hellmaw", "Shadow Labyrinth", {
	sections = {
		{ casts = {
			33551, -- Corrosive Acid
			33547, -- Fear
			26662, -- Enrage
			34970, -- Enrage (the id this server casts)
		}},
	},
})

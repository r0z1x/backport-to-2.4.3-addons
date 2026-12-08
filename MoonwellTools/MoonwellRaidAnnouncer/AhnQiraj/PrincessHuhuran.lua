-- Server-driven boss registration. spellIds from boss_huhuran.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Princess Huhuran", "Ahn'Qiraj", {
	sections = {
		{ casts = {
			26051, -- Frenzy
			26068, -- Berserk
			26180, -- Wyvern Sting
			26053, -- Noxious Poison
			{ 26052, off = true }, -- Poison Bolt Volley: filler
		}},
	},
})

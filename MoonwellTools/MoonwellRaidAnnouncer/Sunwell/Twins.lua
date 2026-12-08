-- Server-driven boss registration for the Eredar Twins (Lady Sacrolash and
-- Grand Warlock Alythess). The server sends each one's own name, mapped here via
-- ServerEvents' ENCOUNTER table. spellIds from boss_eredar_twins.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("The Eredar Twins", "Sunwell Plateau", {
	triggers = {
		"Lady Sacrolash",
		"Grand Warlock Alythess",
	},
	sections = {
		{ header = "Lady Sacrolash", casts = {
			45329, -- Shadow Nova
			45256, -- Confounding Blow
			45248, -- Shadow Blades
			45347, -- Dark Touched
		}},
		{ header = "Grand Warlock Alythess", casts = {
			45342, -- Conflagration
			45235, -- Blaze
			45230, -- Pyrogenics
			46771, -- Flame Sear
			45348, -- Flame Touched
		}},
		{ header = "Both", casts = {
			45345, -- Dark Flame
			45366, -- Empower
			46587, -- Enrage
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_emperor_dagran_thaurissan.cpp
-- and boss_moira_bronzebeard.cpp. Princess Moira fights alongside the Emperor and
-- folds under this module via the ENCOUNTER map in ServerEvents.

MoonwellRaidAnnouncer:RegisterServerCasts("Emperor Dagran Thaurissan", "Blackrock Depths", {
	triggers = {
		"Emperor Dagran Thaurissan",
		"Princess Moira Bronzebeard",
	},
	sections = {
		{ header = "Emperor Dagran Thaurissan", casts = {
			17492, -- Hand of Thaurissan
			15636, -- Avatar of Flame
		}},
		{ header = "Princess Moira Bronzebeard", casts = {
			10947, -- Mind Blast
			10894, -- Shadow Word: Pain
			10934, -- Smite
		}},
	},
})

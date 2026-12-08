-- Server-driven boss registration. spellIds from boss_thaddius.cpp.
-- The Stalagg/Feugen add phase folds under this module via the ENCOUNTER map.

MoonwellRaidAnnouncer:RegisterServerCasts("Thaddius", "Naxxramas", {
	triggers = {
		"Thaddius",
		"Stalagg",
		"Feugen",
	},
	sections = {
		{ header = "Thaddius", casts = {
			28089, -- Polarity Shift
			28299, -- Ball Lightning
			28167, -- Chain Lightning
			27680, -- Berserk
		}},
		{ header = "Stalagg / Feugen", casts = {
			28134, -- Power Surge
			28135, -- Static Field
			28099, -- Shock
		}},
	},
})

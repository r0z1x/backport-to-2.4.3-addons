-- Server-driven boss registration. spellIds from boss_priestess_delrissa.cpp.
-- Delrissa is the healer; her four randomized guests are not catalogued here.

MoonwellRaidAnnouncer:RegisterServerCasts("Priestess Delrissa", "Magisters' Terrace", {
	sections = {
		{ casts = {
			17843, -- Flash Heal
			27609, -- Dispel Magic
			27610, -- Psychic Scream
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 44174, timeronly = true }, -- Renew
			{ 44175, timeronly = true }, -- Power Word: Shield
			{ 14032, timeronly = true }, -- Shadow Word: Pain
		}},
	},
})

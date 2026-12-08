-- Server-driven boss registration. spellIds from boss_overlord_wyrmthalak.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Overlord Wyrmthalak", "Lower Blackrock Spire", {
	sections = {
		{ casts = {
			11130, -- Blast Wave
			23511, -- Shout
			20686, -- Knock Away
			{ 20691, off = true }, -- Cleave: melee filler
		}},
	},
})

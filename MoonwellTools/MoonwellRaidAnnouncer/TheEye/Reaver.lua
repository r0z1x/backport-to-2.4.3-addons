-- Server-driven boss registration. spellIds from boss_void_reaver.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Void Reaver", "The Eye", {
	sections = {
		{ casts = {
			34162, -- Pounding
			34172, -- Arcane Orb
			25778, -- Knock Away
			27680, -- Berserk
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_thorngrin_the_tender.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Thorngrin the Tender", "The Botanica", {
	sections = {
		{ casts = {
			34661, -- Sacrifice
			34659, -- Hellfire
			34670, -- Enrage
		}},
	},
})

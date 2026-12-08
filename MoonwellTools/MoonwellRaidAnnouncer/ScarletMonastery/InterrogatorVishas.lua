-- Server-driven boss registration. spellIds from boss_interrogator_vishas.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Interrogator Vishas", "Scarlet Monastery", {
	sections = {
		{ casts = {
			6065, -- Power Word: Shield
		}},
	},
})

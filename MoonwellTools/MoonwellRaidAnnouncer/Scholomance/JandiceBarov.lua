-- Server-driven boss registration. spellIds from boss_jandice_barov.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Jandice Barov", "Scholomance", {
	sections = {
		{ casts = {
			17773, -- Summon Illusions
			24673, -- Curse of Blood
			8994,  -- Banish
		}},
	},
})

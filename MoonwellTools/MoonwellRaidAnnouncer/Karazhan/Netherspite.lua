-- Server-driven boss registration. spellIds from boss_netherspite.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Netherspite", "Karazhan", {
	sections = {
		{ casts = {
			37063, -- Void Zone
			38523, -- Netherbreath
			38684, -- Netherspite Roar (Banish phase)
			38549, -- Empowerment
			38688, -- Nether Infusion (enrage)
		}},
	},
})

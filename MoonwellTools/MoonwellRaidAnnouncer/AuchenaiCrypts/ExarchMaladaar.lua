-- Server-driven boss registration. spellIds from boss_exarch_maladaar.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Exarch Maladaar", "Auchenai Crypts", {
	sections = {
		{ casts = {
			32346, -- Stolen Soul
			32421, -- Soul Scream
			32422, -- Ribbon of Souls
		}},
	},
})

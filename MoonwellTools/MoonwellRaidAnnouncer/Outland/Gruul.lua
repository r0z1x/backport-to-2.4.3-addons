-- Server-driven boss registration. spellIds from boss_gruul.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Gruul the Dragonkiller", "Gruul's Lair", {
	sections = {
		{ casts = {
			33525,                 -- Ground Slam
			33654,                 -- Shatter
			36297,                 -- Reverberation (AoE silence)
			36240,                 -- Cave In
			36300,                 -- Growth
			{ 33813, off = true }, -- Hurtful Strike: frequent tank hit
		}},
	},
})

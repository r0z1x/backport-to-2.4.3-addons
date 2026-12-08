-- Server-driven boss registration. spellIds from boss_sartura.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Battleguard Sartura", "Ahn'Qiraj", {
	sections = {
		{ casts = {
			26083, -- Whirlwind
			26027, -- Knockback
			28798, -- Enrage (hard)
		}},
	},
})

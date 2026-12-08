-- Server-driven boss registration. spellIds from boss_ouro.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Ouro", "Ahn'Qiraj", {
	sections = {
		{ casts = {
			26102, -- Sand Blast
			26103, -- Sweep
			26615, -- Berserk
			26063, -- Submerge
		}},
	},
})

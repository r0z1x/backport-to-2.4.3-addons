-- Server-driven boss registration. spellIds from boss_fankriss.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Fankriss the Unyielding", "Ahn'Qiraj", {
	sections = {
		{ casts = {
			28467, -- Mortal Wound
			28858, -- Entangle (Root)
			28798, -- Enrage
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_kurinnaxx.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Kurinnaxx", "Ruins of Ahn'Qiraj", {
	sections = {
		{ casts = {
			25646, -- Mortal Wound
			25648, -- Sand Trap
			26527, -- Enrage
		}},
	},
})

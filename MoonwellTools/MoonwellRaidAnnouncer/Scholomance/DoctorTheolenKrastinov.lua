-- Server-driven boss registration. spellIds from boss_doctor_theolen_krastinov.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Doctor Theolen Krastinov", "Scholomance", {
	sections = {
		{ casts = {
			18103, -- Backhand (Bludgeon)
			18106, -- Rend
			28371, -- Frenzy
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_ossirian.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Ossirian the Unscarred", "Ruins of Ahn'Qiraj", {
	sections = {
		{ casts = {
			25195, -- Curse of Tongues (Silence)
			25189, -- Cyclone
			25188, -- Stomp
			25176, -- Supreme (enrage)
		}},
	},
})

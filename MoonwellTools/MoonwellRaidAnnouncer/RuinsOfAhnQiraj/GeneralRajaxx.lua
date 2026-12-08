-- Server-driven boss registration. spellIds from boss_rajaxx.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("General Rajaxx", "Ruins of Ahn'Qiraj", {
	sections = {
		{ casts = {
			25599, -- Thundercrash
			25516, -- Aura of Command
			6713,  -- Disarm
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_ayamiss.cpp.
-- Air -> Ground transition is also pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("Ayamiss the Hunter", "Ruins of Ahn'Qiraj", {
	sections = {
		{ casts = {
			25749, -- Stinger Spray
			25748, -- Poison Stinger
			25725, -- Paralyze
			25852, -- Lash
		}},
	},
})

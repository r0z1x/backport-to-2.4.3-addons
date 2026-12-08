-- Server-driven boss registration. spellIds from boss_viscidus.cpp.
-- Frozen / Exploded transitions are pushed by the server as phase changes.

MoonwellRaidAnnouncer:RegisterServerCasts("Viscidus", "Ahn'Qiraj", {
	sections = {
		{ casts = {
			25991, -- Poison Bolt Volley
			25993, -- Poison Shock
			26575, -- Toxin
		}},
	},
})

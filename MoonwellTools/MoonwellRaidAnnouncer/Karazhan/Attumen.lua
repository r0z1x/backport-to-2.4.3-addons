-- Server-driven boss registration. The fight starts on the horse Midnight;
-- Attumen joins and later mounts her. The server sends each NPC's own name,
-- mapped to this module via ServerEvents' ENCOUNTER table. spellIds from
-- boss_midnight.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Attumen the Huntsman", "Karazhan", {
	triggers = {
		"Attumen the Huntsman",
		"Midnight",
	},
	sections = {
		{ header = "Attumen the Huntsman", casts = {
			29832, -- Shadow Cleave
			29833, -- Intangible Presence
			22886, -- Berserker Charge (while mounted)
		}},
		{ header = "Midnight", casts = {
			29711, -- Knockdown
		}},
	},
})

-- Server-driven boss registration. Phase 1 is five Hellfire Channelers; phase 2
-- is Magtheridon himself. The server sends each NPC's own name; ServerEvents
-- maps the channelers to this module (see its ENCOUNTER table). spellIds from
-- boss_magtheridon.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Magtheridon", "Magtheridon's Lair", {
	triggers = {
		"Magtheridon",
		"Hellfire Channeler",
	},
	sections = {
		{ header = "Magtheridon", casts = {
			30616,                 -- Blast Nova
			30576,                 -- Quake
			30541,                 -- Blaze
			30632,                 -- Debris
			27680,                 -- Berserk
			{ 30619, off = true }, -- Cleave: tank filler
		}},
		{ header = "Hellfire Channeler", casts = {
			30510,                 -- Shadow Bolt Volley
			30528,                 -- Dark Mending
			30530,                 -- Fear
			30511,                 -- Burning Abyssal
			30531,                 -- Soul Transfer
		}},
	},
})

-- Server-driven boss registration for Kael'thas Sunstrider (The Eye). Four
-- advisors fought one-by-one then together, then Kael himself across phases 4-5.
-- The server sends each NPC's own name; ServerEvents maps them all to this
-- module (see its ENCOUNTER table). Panel: one section per advisor, then Kael
-- split into his phase-4 and phase-5 kits. spellIds from boss_kaelthas.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Kael'thas Sunstrider", "The Eye", {
	triggers = {
		"Kael'thas Sunstrider",
		"Thaladred the Darkener",
		"Lord Sanguinar",
		"Grand Astromancer Capernian",
		"Master Engineer Telonicus",
	},
	sections = {
		{ header = "Thaladred the Darkener", casts = {
			36966, -- Psychic Blow
			30225, -- Silence
			36965, -- Rend
		}},
		{ header = "Lord Sanguinar", casts = {
			40636, -- Bellowing Roar
		}},
		{ header = "Grand Astromancer Capernian", casts = {
			37018,                 -- Conflagration
			36970,                 -- Arcane Explosion
			{ 36971, off = true }, -- Fireball: filler
		}},
		{ header = "Master Engineer Telonicus", casts = {
			37036, -- Bomb
			37027, -- Remote Toy
		}},
		{ header = "Kael'thas - Phase 4", casts = {
			36819,                 -- Pyroblast
			36735,                 -- Flame Strike
			36834,                 -- Arcane Disruption
			36815,                 -- Shock Barrier
			36797,                 -- Mind Control
			36723,                 -- Summon Phoenix
			{ 36805, off = true }, -- Fireball: filler nuke
		}},
		{ header = "Kael'thas - Phase 5", casts = {
			34480, -- Gravity Lapse
			35873, -- Nether Beam
		}},
	},
})

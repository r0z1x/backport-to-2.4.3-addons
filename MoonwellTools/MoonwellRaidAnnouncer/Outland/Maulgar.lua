-- Server-driven boss registration for the High King Maulgar council (5 NPCs).
-- The server sends each member's own name; ServerEvents maps them to this module
-- (see its ENCOUNTER table). One panel section per member. spellIds from
-- boss_high_king_maulgar.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("High King Maulgar", "Gruul's Lair", {
	triggers = {
		"High King Maulgar",
		"Kiggler the Crazed",
		"Blindeye the Seer",
		"Olm the Summoner",
		"Krosh Firehand",
	},
	sections = {
		{ header = "High King Maulgar", casts = {
			39144,                 -- Arcing Smash
			33230,                 -- Mighty Blow
			33238,                 -- Whirlwind
			26561,                 -- Berserker Charge
			16508,                 -- Intimidating Roar
			{ 33232, off = true }, -- Flurry: passive haste
		}},
		{ header = "Olm the Summoner", casts = {
			33129, -- Dark Decay
			33130, -- Death Coil
			33131, -- Summon Wild Felhunter
		}},
		{ header = "Kiggler the Crazed", casts = {
			33173,                 -- Greater Polymorph
			33175,                 -- Arcane Shock
			33237,                 -- Arcane Explosion
			{ 36152, off = true }, -- Lightning Bolt: filler
		}},
		{ header = "Blindeye the Seer", casts = {
			33147,                 -- Greater Power Word: Shield
			33152,                 -- Prayer of Healing
			{ 33144, off = true }, -- Heal: filler
		}},
		{ header = "Krosh Firehand", casts = {
			33051, -- Greater Fireball
			33054, -- Spellshield
			33061, -- Blast Wave
		}},
	},
})

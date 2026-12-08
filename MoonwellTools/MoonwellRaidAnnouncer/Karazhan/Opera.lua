-- Server-driven boss registration for the Opera Event (Karazhan). The event is
-- one of three random performances; rather than three separate menu entries,
-- everything lives under one "Opera Event" boss with a section per NPC -- the
-- same shape as the Illidari Council. The server sends each NPC's own name,
-- mapped to this module via ServerEvents' ENCOUNTER table. spellIds from
-- bosses_opera.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Opera Event", "Karazhan", {
	triggers = {
		-- The Wizard of Oz
		"Dorothee", "Roar", "Strawman", "Tinhead", "The Crone",
		-- Romulo and Julianne
		"Romulo", "Julianne",
		-- The Big Bad Wolf
		"The Big Bad Wolf",
	},
	sections = {
		-- The Wizard of Oz
		{ header = "Oz: Dorothee", casts = {
			31012, -- Waterbolt
			31013, -- Scream
			31014, -- Summon Tito
		}},
		{ header = "Oz: Strawman", casts = {
			31046, -- Brain Bash
			31069, -- Brain Wipe
			31075, -- Burning Straw
		}},
		{ header = "Oz: Tinhead", casts = {
			31043, -- Cleave
			31086, -- Rust
		}},
		{ header = "Oz: Roar", casts = {
			31041, -- Mangle
			31042, -- Shred
		}},
		{ header = "Oz: The Crone", casts = {
			32337, -- Chain Lightning
			32334, -- Knockback
			32332, -- Cyclone
		}},
		-- Romulo and Julianne
		{ header = "Julianne", casts = {
			30890, -- Blinding Passion
			30887, -- Devotion
			30878, -- Eternal Affection
			30889, -- Powerful Attraction
			30907, -- Drink Poison
		}},
		{ header = "Romulo", casts = {
			30815, -- Backward Lunge
			30841, -- Daring
			30817, -- Deadly Swathe
			30822, -- Poison Thrust
		}},
		{ header = "Romulo & Julianne: Both", casts = {
			30951, -- Undying Love
		}},
		-- The Big Bad Wolf
		{ header = "The Big Bad Wolf", casts = {
			30768, -- Little Red Riding Hood
			30752, -- Terrifying Howl
			30761, -- Wide Swipe
		}},
	},
})

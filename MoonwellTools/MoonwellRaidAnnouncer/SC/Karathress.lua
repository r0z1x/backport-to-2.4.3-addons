-- Server-driven boss registration for Fathom-Lord Karathress and his three
-- Fathom-Guards. The server sends each NPC's own name; ServerEvents maps them to
-- this module (see its ENCOUNTER table). One panel section per NPC. spellIds
-- from boss_fathomlord_karathress.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Fathom-Lord Karathress", "Serpentshrine Cavern", {
	triggers = {
		"Fathom-Lord Karathress",
		"Fathom-Guard Sharkkis",
		"Fathom-Guard Tidalvess",
		"Fathom-Guard Caribdis",
	},
	sections = {
		{ header = "Fathom-Lord Karathress", casts = {
			38441, -- Cataclysmic Bolt
			38445, -- Sear Nova
			38449, -- Blessing of the Tides
			35595, -- Enrage
		}},
		{ header = "Fathom-Guard Sharkkis", casts = {
			38373,                 -- The Beast Within
			38433,                 -- Summon Fathom Lurker
			38431,                 -- Summon Fathom Sporebat
			29436,                 -- Leeching Throw
			{ 38366, off = true }, -- Multi-Shot: filler
		}},
		{ header = "Fathom-Guard Tidalvess", casts = {
			38234, -- Frost Shock
			38236, -- Spitfire Totem
			38306, -- Poison Cleansing Totem
			38304, -- Earthbind Totem
		}},
		{ header = "Fathom-Guard Caribdis", casts = {
			38335,                 -- Water Bolt Volley
			38358,                 -- Tidal Surge
			38337,                 -- Summon Cyclone
			{ 38330, off = true }, -- Heal: filler
		}},
	},
})

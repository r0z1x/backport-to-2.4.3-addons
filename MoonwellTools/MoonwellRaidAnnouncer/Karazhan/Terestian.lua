-- Server-driven boss registration. Terestian plus his imp Kil'rek; the server
-- sends each NPC's own name, mapped to this module via ServerEvents' ENCOUNTER
-- table. spellIds from boss_terestian_illhoof.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Terestian Illhoof", "Karazhan", {
	triggers = {
		"Terestian Illhoof",
		"Kil'rek",
	},
	sections = {
		{ header = "Terestian Illhoof", casts = {
			30115, -- Sacrifice
			30055, -- Shadow Bolt
			30120, -- Summon Demon Chains
			30171, -- Fiendish Portal
			30066, -- Summon Imp (Kil'rek)
			32965, -- Berserk
		}},
		{ header = "Kil'rek", casts = {
			30065, -- Broken Pact
			30053, -- Amplify Flames
		}},
	},
})

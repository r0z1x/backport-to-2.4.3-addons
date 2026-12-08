-- Server-driven boss registration. spellIds from boss_nefarian.cpp and
-- boss_victor_nefarius.cpp. Phase 1 is Lord Victor Nefarius (caster), phase 2
-- is Nefarian himself, phase 3 spawns the Bone Constructs (server phase event).
-- Victor Nefarius folds under this module via the ENCOUNTER map in ServerEvents.

MoonwellRaidAnnouncer:RegisterServerCasts("Nefarian", "Blackwing Lair", {
	triggers = {
		"Nefarian",
		"Lord Victor Nefarius",
	},
	sections = {
		{ header = "Phase 1 - Lord Victor Nefarius", casts = {
			22665, -- Shadow Bolt Volley
			22666, -- Silence
			22678, -- Fear
			22681, -- Shadow Blink
		}},
		{ header = "Phase 2 - Nefarian", casts = {
			22539, -- Shadowflame
			22686, -- Bellowing Roar
			22687, -- Veil of Shadow
			23364, -- Tail Lash
			{ 20691, off = true }, -- Cleave: melee filler
		}},
		{ header = "Class Calls", casts = {
			23397, -- Warrior: Berserk
			23398, -- Druid: Cat Form
			23401, -- Priest: Corrupted Healing
			23410, -- Mage: Wild Polymorph
			23414, -- Rogue: Paralyze
			23418, -- Paladin: Siphon Blessing
			23425, -- Shaman: totems
			23427, -- Warlock: Corrupted Pets
			23436, -- Hunter: weapon jam
		}},
	},
})

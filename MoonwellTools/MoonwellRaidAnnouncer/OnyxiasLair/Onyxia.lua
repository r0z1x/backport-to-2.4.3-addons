-- Server-driven boss registration. spellIds from boss_onyxia.cpp.
-- Ground -> Air -> Ground (Whelps) are pushed as phase changes.

MoonwellRaidAnnouncer:RegisterServerCasts("Onyxia", "Onyxia's Lair", {
	sections = {
		{ header = "Ground (Phase 1 & 3)", casts = {
			18435, -- Flame Breath
			18500, -- Wing Buffet
			15847, -- Tail Sweep
			19633, -- Knock Away
			18431, -- Bellowing Roar (Fear)
		}},
		{ header = "Air (Phase 2)", casts = {
			23461, -- Deep Breath
			18392, -- Fireball
			17646, -- Summon Whelps
		}},
	},
})

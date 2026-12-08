-- Server-driven boss registration. spellIds from boss_ragnaros.cpp.
-- Two recurring states: Emerged (active) and Submerged (Sons of Flame), pushed
-- by the server as phase changes; the casts are grouped to match.

MoonwellRaidAnnouncer:RegisterServerCasts("Ragnaros", "Molten Core", {
	sections = {
		{ header = "Ragnaros - Emerged", casts = {
			20566, -- Wrath of Ragnaros (knockback)
			19780, -- Hand of Ragnaros
			21158, -- Lava Burst
			20564, -- Elemental Fire
		}},
		{ header = "Ragnaros - Submerged", casts = {
			21108, -- Sons of Flame
		}},
	},
})

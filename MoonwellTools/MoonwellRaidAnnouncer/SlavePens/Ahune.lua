-- Server-driven boss registration. spellIds from boss_lord_ahune.cpp.
-- Submerged / Core Exposed cycle is pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("Ahune", "The Slave Pens", {
	sections = {
		{ casts = {
			45954, -- Ahune's Shield
			46416, -- Self Stun (Core Exposed)
			46360, -- Ice Spear Knockback
			45945, -- Slippery Floor
		}},
	},
})

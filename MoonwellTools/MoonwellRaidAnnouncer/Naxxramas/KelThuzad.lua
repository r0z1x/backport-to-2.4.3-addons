-- Server-driven boss registration. spellIds from boss_kelthuzad.cpp.
-- Phase 2 (Kel'Thuzad) and phase 3 (Guardians) are pushed as phase changes.

MoonwellRaidAnnouncer:RegisterServerCasts("Kel'Thuzad", "Naxxramas", {
	sections = {
		{ casts = {
			28410, -- Chains of Kel'Thuzad
			27808, -- Frost Blast
			27819, -- Mana Detonation
			27810, -- Shadow Fissure
			28479, -- Frost Bolt Nova
			{ 28478, off = true }, -- Frost Bolt: single-target filler
		}},
	},
})

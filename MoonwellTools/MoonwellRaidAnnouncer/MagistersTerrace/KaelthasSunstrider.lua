-- Server-driven boss registration. spellIds from boss_felblood_kaelthas.cpp.
-- Gravity Lapse (phase 2) is pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("Felblood Kael'thas", "Magisters' Terrace", {
	sections = {
		{ header = "Phase 1", casts = {
			36819, -- Pyroblast
			44194, -- Phoenix
			46165, -- Shock Barrier
		}},
		{ header = "Phase 2 - Gravity Lapse", casts = {
			44224, -- Gravity Lapse
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_twinemperors.cpp.
-- Two bosses share one module; member names map here via the ENCOUNTER table
-- in ServerEvents ("The Twin Emperors").

MoonwellRaidAnnouncer:RegisterServerCasts("The Twin Emperors", "Ahn'Qiraj", {
	triggers = {
		"Emperor Vek'lor",
		"Emperor Vek'nilash",
	},
	sections = {
		{ header = "Emperor Vek'lor (caster)", casts = {
			26607, -- Blizzard
			26006, -- Shadow Bolt
			568,   -- Arcane Burst
		}},
		{ header = "Emperor Vek'nilash (melee)", casts = {
			26613, -- Unbalancing Strike
			26007, -- Uppercut
		}},
		{ header = "Shared", casts = {
			800,   -- Twin Teleport
			26662, -- Berserk
		}},
	},
})

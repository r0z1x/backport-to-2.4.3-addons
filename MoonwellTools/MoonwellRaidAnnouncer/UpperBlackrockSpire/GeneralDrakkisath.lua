-- Server-driven boss registration. spellIds from boss_drakkisath.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("General Drakkisath", "Upper Blackrock Spire", {
	sections = {
		{ casts = {
			23462, -- Fire Nova
			16805, -- Conflagration
			15548, -- Thunderclap
			{ 20691, off = true }, -- Cleave: melee filler
		}},
	},
})

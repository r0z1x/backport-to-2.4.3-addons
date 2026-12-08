-- Server-driven boss registration. spellIds from boss_grilek.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Gri'lek", "Zul'Gurub", {
	sections = {
		{ casts = {
			24646, -- Avatar
			6524,  -- Ground Tremor
		}},
	},
})

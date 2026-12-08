-- Server-driven boss registration. spellIds from boss_thekal.cpp.
-- Transition to Tiger form is pushed as a phase change. Zealot adds are skipped.

MoonwellRaidAnnouncer:RegisterServerCasts("High Priest Thekal", "Zul'Gurub", {
	sections = {
		{ header = "Troll", casts = {
			22859, -- Mortal Cleave
			23207, -- Silence
			24173, -- Resurrect
		}},
		{ header = "Tiger", casts = {
			24408, -- Charge
			23342, -- Frenzy
			24183, -- Summon Tigers
		}},
	},
})

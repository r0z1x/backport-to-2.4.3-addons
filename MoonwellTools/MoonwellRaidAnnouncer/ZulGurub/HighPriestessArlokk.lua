-- Server-driven boss registration. spellIds from boss_arlokk.cpp.
-- Transition to Panther form is pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("High Priestess Arlokk", "Zul'Gurub", {
	sections = {
		{ casts = {
			24210, -- Mark of Arlokk
			23952, -- Shadow Word: Pain
			24698, -- Gouge
			24190, -- Panther Transform
			{ 26350, off = true }, -- Cleave: melee filler
		}},
	},
})

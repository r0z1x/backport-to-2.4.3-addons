-- Server-driven boss registration. spellIds from boss_pyroguard_emberseer.cpp.
-- "Released" (the combat phase after the channel) is pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("Pyroguard Emberseer", "Upper Blackrock Spire", {
	sections = {
		{ casts = {
			16079, -- Fire Nova
			17274, -- Pyroblast
			16536, -- Flame Buffet
		}},
	},
})

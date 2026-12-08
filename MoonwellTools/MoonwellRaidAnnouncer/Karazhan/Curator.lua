-- Server-driven boss registration. spellIds from boss_curator.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("The Curator", "Karazhan", {
	sections = {
		{ casts = {
			30383, -- Hateful Bolt
			30254, -- Evocation
			30403, -- Arcane Infusion
			30407, -- Berserk
			-- Astral Flare: "Astral Flare" countdown bound to 30234 in boss_curator.cpp (the flare action casts one of four summons)
			{ 30234, timeronly = true },
		}},
	},
})

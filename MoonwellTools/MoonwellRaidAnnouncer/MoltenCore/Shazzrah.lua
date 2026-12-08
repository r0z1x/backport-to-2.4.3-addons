-- Server-driven boss registration. spellIds from boss_shazzrah.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Shazzrah", "Molten Core", {
	sections = {
		{ casts = {
			19712, -- Arcane Explosion
			19713, -- Shazzrah's Curse
			19714, -- Deaden Magic
			19715, -- Counterspell
		}},
	},
})

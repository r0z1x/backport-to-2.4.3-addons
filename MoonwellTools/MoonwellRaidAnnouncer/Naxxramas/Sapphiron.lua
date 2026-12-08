-- Server-driven boss registration. spellIds from boss_sapphiron.cpp.
-- Ground / Air transitions are pushed as phase changes.

MoonwellRaidAnnouncer:RegisterServerCasts("Sapphiron", "Naxxramas", {
	sections = {
		{ header = "Ground", casts = {
			28542, -- Life Drain
			28560, -- Blizzard
			29318, -- Frost Breath (Frost Aura tail/cleave)
		}},
		{ header = "Air", casts = {
			28522, -- Ice Bolt
			26662, -- Berserk
		}},
	},
})

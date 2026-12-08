-- Server-driven boss registration. spellIds from boss_maexxna.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Maexxna", "Naxxramas", {
	sections = {
		{ casts = {
			28622, -- Web Wrap
			29484, -- Web Spray
			28776, -- Necrotic Poison
			28747, -- Frenzy
			{ 28741, off = true }, -- Poison Shock: filler
		}},
	},
})

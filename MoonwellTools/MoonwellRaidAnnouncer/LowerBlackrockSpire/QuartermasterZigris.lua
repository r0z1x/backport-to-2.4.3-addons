-- Server-driven boss registration. spellIds from boss_quartermaster_zigris.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Quartermaster Zigris", "Lower Blackrock Spire", {
	sections = {
		{ casts = {
			16497, -- Stun Bomb
			15609, -- Hooked Net
		}},
	},
})

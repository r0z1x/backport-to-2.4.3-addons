-- Server-driven boss registration. spellIds from boss_warmaster_voone.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("War Master Voone", "Lower Blackrock Spire", {
	sections = {
		{ casts = {
			16856, -- Mortal Strike
			16075, -- Throw Axe
			10966, -- Uppercut
			15615, -- Pummel
			15618, -- Snap Kick
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_warlord_kalithresh.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Warlord Kalithresh", "The Steamvault", {
	sections = {
		{ casts = {
			31543, -- Warlord's Rage (channel from Naga Distiller)
			39061, -- Impale
			31534, -- Spell Reflection
		}},
	},
})

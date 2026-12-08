-- Server-driven boss registration. spellIds from boss_wushoolay.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Wushoolay", "Zul'Gurub", {
	sections = {
		{ casts = {
			25033, -- Lightning Cloud
			24819, -- Lightning Wave
		}},
	},
})

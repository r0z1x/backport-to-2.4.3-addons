-- Server-driven boss registration. spellIds from boss_heigan.cpp.
-- Ground / Platform (Dance) transitions are pushed as phase changes.

MoonwellRaidAnnouncer:RegisterServerCasts("Heigan the Unclean", "Naxxramas", {
	sections = {
		{ casts = {
			29998, -- Decrepit Fever
			29310, -- Spell Disruption
			30211, -- Teleport (to platform)
		}},
	},
})

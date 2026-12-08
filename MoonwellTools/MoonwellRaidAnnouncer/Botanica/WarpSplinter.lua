-- Server-driven boss registration. spellIds from boss_warp_splinter.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Warp Splinter", "The Botanica", {
	sections = {
		{ casts = {
			34741, -- Summon Treants (Sapling adds)
		}},
	},
})

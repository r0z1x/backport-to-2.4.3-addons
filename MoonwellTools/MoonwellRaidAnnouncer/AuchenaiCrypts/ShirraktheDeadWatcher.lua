-- Server-driven boss registration. spellIds from boss_shirrak_the_dead_watcher.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Shirrak the Dead Watcher", "Auchenai Crypts", {
	sections = {
		{ casts = {
			32265, -- Attract Magic
			36383, -- Carnivorous Bite
			32264, -- Inhibit Magic
		}},
	},
})

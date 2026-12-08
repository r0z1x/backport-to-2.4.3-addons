-- Server-driven boss registration. spellIds from boss_mekgineer_steamrigger.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Mekgineer Steamrigger", "The Steamvault", {
	sections = {
		{ casts = {
			31485, -- Super Shrink Ray
			31486, -- Saw Blade
			35107, -- Electrified Net
		}},
	},
})

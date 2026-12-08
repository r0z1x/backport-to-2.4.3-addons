-- Server-driven boss registration. spellIds from boss_vaelastrasz.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Vaelastrasz the Corrupt", "Blackwing Lair", {
	sections = {
		{ casts = {
			23620, -- Burning Adrenaline
			23461, -- Flame Breath
			23462, -- Fire Nova
			{ 20684, off = true }, -- Cleave: melee filler
		}},
	},
})

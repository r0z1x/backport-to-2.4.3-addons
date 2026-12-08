-- Server-driven boss registration. spellIds from boss_jindo.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Jin'do the Hexxer", "Zul'Gurub", {
	sections = {
		{ casts = {
			24053, -- Hex
			24262, -- Brainwash Totem
			24309, -- Powerful Healing Ward
			24306, -- Delusions of Jin'do
		}},
	},
})

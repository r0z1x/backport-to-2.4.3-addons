-- Server-driven boss registration. spellIds from boss_anzu.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Anzu", "Sethekk Halls", {
	sections = {
		{ casts = {
			40184, -- Paralyzing Screech
			40303, -- Spell Bomb
			40321, -- Cyclone of Feathers
			40237, -- Banish (Protection of the Hawk)
		}},
	},
})

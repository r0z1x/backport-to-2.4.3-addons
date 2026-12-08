-- Server-driven boss registration. spellIds from boss_temporus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Temporus", "The Black Morass", {
	sections = {
		{ casts = {
			31464, -- Mortal Wound
			31458, -- Haste
			31475, -- Wing Buffet
			38592, -- Spell Reflection
		}},
	},
})

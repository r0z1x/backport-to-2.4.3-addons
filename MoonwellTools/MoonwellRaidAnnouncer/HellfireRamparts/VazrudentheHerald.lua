-- Server-driven boss registration. spellIds from boss_vazruden_the_herald.cpp.
-- Nazan (dragon) and Vazruden (rider) share the encounter.

MoonwellRaidAnnouncer:RegisterServerCasts("Vazruden the Herald", "Hellfire Ramparts", {
	sections = {
		{ casts = {
			34653, -- Fireball
			30926, -- Cone of Fire
			39427, -- Bellowing Roar
			19130, -- Revenge
			30621, -- Kidney Shot
		}},
	},
})

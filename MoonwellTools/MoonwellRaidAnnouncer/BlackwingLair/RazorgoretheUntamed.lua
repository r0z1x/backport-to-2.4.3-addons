-- Server-driven boss registration. spellIds from boss_razorgore.cpp.
-- (Phase-2 abilities, once the orb-controlled egg phase is over.)

MoonwellRaidAnnouncer:RegisterServerCasts("Razorgore the Untamed", "Blackwing Lair", {
	sections = {
		{ casts = {
			23023, -- Conflagration
			22425, -- Fireball Volley
			24375, -- War Stomp
			{ 19632, off = true }, -- Cleave: melee filler
		}},
	},
})

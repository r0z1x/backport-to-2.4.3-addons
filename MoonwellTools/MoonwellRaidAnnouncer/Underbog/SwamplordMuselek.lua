-- Server-driven boss registration. spellIds from boss_swamplord_muselek.cpp.
-- Musel'ek and his bear pet Claw share the fight.

MoonwellRaidAnnouncer:RegisterServerCasts("Swamplord Musel'ek", "The Underbog", {
	triggers = {
		"Swamplord Musel'ek",
		"Claw",
	},
	sections = {
		{ header = "Musel'ek", casts = {
			34974, -- Multi-Shot
			31946, -- Freezing Trap
			18813, -- Knock Away
		}},
		{ header = "Claw (bear)", casts = {
			34662, -- Bear Command
			31429, -- Echoing Roar
			34298, -- Maul
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_four_horsemen.cpp.
-- Four bosses share one module; member names map here via the ENCOUNTER table.

MoonwellRaidAnnouncer:RegisterServerCasts("The Four Horsemen", "Naxxramas", {
	triggers = {
		"Highlord Mograine",
		"Thane Korth'azz",
		"Lady Blaumeux",
		"Sir Zeliek",
	},
	sections = {
		{ header = "Marks", casts = {
			28834, -- Mark of Mograine
			28832, -- Mark of Korth'azz
			28833, -- Mark of Blaumeux
			28835, -- Mark of Zeliek
		}},
		{ header = "Abilities", casts = {
			26558, -- Meteor (Korth'azz)
			28863, -- Void Zone (Blaumeux)
			28883, -- Holy Wrath (Zeliek)
		}},
	},
})

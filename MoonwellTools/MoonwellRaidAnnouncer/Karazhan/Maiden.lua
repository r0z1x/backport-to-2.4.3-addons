-- Server-driven boss registration. spellIds from boss_maiden_of_virtue.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Maiden of Virtue", "Karazhan", {
	sections = {
		{ casts = {
			29511, -- Repentance
			29522, -- Holy Fire
			32445, -- Holy Wrath
			29512, -- Holy Ground
			26662, -- Berserk
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_broodlord_lashlayer.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Broodlord Lashlayer", "Blackwing Lair", {
	sections = {
		{ casts = {
			24573, -- Mortal Strike
			23331, -- Blast Wave
			25778, -- Knock Back
			{ 26350, off = true }, -- Cleave: melee filler
		}},
	},
})

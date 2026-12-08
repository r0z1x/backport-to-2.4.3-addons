-- Server-driven boss registration. spellIds from boss_azgalor.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Azgalor", "Hyjal Summit", {
	sections = {
		{ casts = {
			31347,                 -- Doom
			31340,                 -- Rain of Fire
			31344,                 -- Howl of Azgalor
			26662,                      -- Berserk
			{ 31345, timeronly = true }, -- Cleave: timer bar only, hide the cast bar
		}},
	},
})

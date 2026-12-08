-- Server-driven boss registration. spellIds from boss_leutenant_drake.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Lieutenant Drake", "Old Hillsbrad Foothills", {
	sections = {
		{ casts = {
			31911, -- Mortal Strike
			31909, -- Whirlwind
			33789, -- Frightening Shout
			33792, -- Exploding Shot
			9080,  -- Hamstring
		}},
	},
})

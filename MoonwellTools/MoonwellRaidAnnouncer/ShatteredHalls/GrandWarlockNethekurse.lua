-- Server-driven boss registration. spellIds from boss_nethekurse.cpp.
-- Shadow Cleave (melee phase, after the trash taunts) is pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("Grand Warlock Nethekurse", "The Shattered Halls", {
	sections = {
		{ casts = {
			30500, -- Death Coil
			30495, -- Shadow Cleave
			30496, -- Shadow Fissure
			30505, -- Shadow Bolt
		}},
	},
})

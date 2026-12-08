-- Server-driven boss registration. spellIds from boss_omor_the_unscarred.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Omor the Unscarred", "Hellfire Ramparts", {
	sections = {
		{ casts = {
			30695, -- Bane of Treachery
			30637, -- Orbital Strike
			30707, -- Summon Fiendish Hound
			31901, -- Demonic Shield
		}},
	},
})

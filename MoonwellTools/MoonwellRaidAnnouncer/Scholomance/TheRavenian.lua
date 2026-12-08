-- Server-driven boss registration. spellIds from boss_the_ravenian.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("The Ravenian", "Scholomance", {
	sections = {
		{ casts = {
			25174, -- Sunder Armor (Cleave)
			15550, -- Trample
			10101, -- Knock Away
			{ 20691, off = true }, -- Cleave: melee filler
		}},
	},
})

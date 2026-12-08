-- Server-driven boss registration. spellIds from boss_jeklik.cpp.
-- Bat form -> Troll form is pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("High Priestess Jeklik", "Zul'Gurub", {
	sections = {
		{ header = "Bat", casts = {
			22911, -- Charge
			23918, -- Sonic Burst
			6605,  -- Screech
		}},
		{ header = "Troll", casts = {
			23953, -- Mind Flay
			23952, -- Shadow Word: Pain
			23954, -- Greater Heal
		}},
	},
})

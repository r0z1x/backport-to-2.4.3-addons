-- Server-driven boss registration. Zul'jin cycles through five forms (Troll,
-- Bear, Eagle, Lynx, Dragonhawk); one panel section per form. spellIds from
-- boss_zuljin.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Zul'jin", "Zul'Aman", {
	sections = {
		{ header = "Zul'jin - Troll", casts = {
			43093, -- Grievous Throw
			17207, -- Whirlwind
			45078, -- Berserk (hard enrage, all forms)
		}},
		{ header = "Zul'jin - Bear", casts = {
			43095, -- Creeping Paralysis
		}},
		{ header = "Zul'jin - Dragonhawk", casts = {
			43216, -- Summon Pillar
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 43213, timeronly = true }, -- Flame Whirl
			{ 43215, timeronly = true }, -- Flame Breath
		}},
	},
})

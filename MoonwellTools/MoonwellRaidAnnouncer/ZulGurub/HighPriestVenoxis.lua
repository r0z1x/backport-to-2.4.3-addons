-- Server-driven boss registration. spellIds from boss_venoxis.cpp.
-- Transition to Serpent form is pushed as a phase change.

MoonwellRaidAnnouncer:RegisterServerCasts("High Priest Venoxis", "Zul'Gurub", {
	sections = {
		{ header = "Troll", casts = {
			23860, -- Holy Fire
			28883, -- Holy Wrath
			23895, -- Renew
		}},
		{ header = "Serpent", casts = {
			23862, -- Venom Spit
			23861, -- Poison Cloud
		}},
	},
})

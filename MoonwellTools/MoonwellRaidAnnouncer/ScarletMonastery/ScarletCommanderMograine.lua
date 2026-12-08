-- Server-driven boss registration. spellIds from boss_mograine_and_whitemane.cpp.
-- Mograine falls, then Whitemane resurrects him (server phase changes).

MoonwellRaidAnnouncer:RegisterServerCasts("Scarlet Commander Mograine", "Scarlet Monastery", {
	sections = {
		{ casts = {
			35395, -- Crusader Strike
			5589,  -- Hammer of Justice
			20922, -- Consecration
			3472,  -- Holy Light
		}},
	},
})

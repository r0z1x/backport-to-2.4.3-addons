-- Server-driven boss registration. spellIds from boss_mograine_and_whitemane.cpp.
-- Whitemane sleeps the raid and resurrects Mograine at ~50% HP.

MoonwellRaidAnnouncer:RegisterServerCasts("High Inquisitor Whitemane", "Scarlet Monastery", {
	sections = {
		{ casts = {
			9256,  -- Deep Sleep
			9232,  -- Scarlet Resurrection
			10916, -- Flash Heal
			6065,  -- Power Word: Shield
		}},
	},
})

-- Server-driven boss registration. spellIds from boss_noth.cpp.
-- Ground / Balcony teleport transitions are pushed as phase changes.

MoonwellRaidAnnouncer:RegisterServerCasts("Noth the Plaguebringer", "Naxxramas", {
	sections = {
		{ casts = {
			29212, -- Cripple
			29213, -- Curse of the Plaguebringer
			29208, -- Blink
			29216, -- Teleport (to balcony)
			26662, -- Berserk
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 29231, timeronly = true }, -- Teleport Return
		}},
	},
})

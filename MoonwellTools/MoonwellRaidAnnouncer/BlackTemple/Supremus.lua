-- Server-driven boss registration. spellIds from boss_supremus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Supremus", "Black Temple", {
	sections = {
		{ casts = {
			41926, -- Hateful Strike
			41581, -- Charge (Gaze phase)
			-- Fixate: the chase-phase gaze. The server pushes this as a cast aimed
			-- at the chosen player, so it shows "Fixate -> <name>" like Hateful
			-- Strike. icon overrides the spell's own art (marks who is chased).
			{ 40892, icon = "Interface\\Icons\\Ability_Hunter_MarkedForDeath" },
			27680, -- Berserk
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 40126, timeronly = true }, -- Molten Punch
			{ 40276, timeronly = true }, -- Volcanic Eruption
		}},
	},
	timers = {
		-- Phase-2 gaze: 10s countdown to each new fixate target. Bound to the
		-- Fixate cast (40892) so a single "Fixate" checkbox controls both the
		-- countdown bar and the on-target cast bar, and the countdown borrows the
		-- cast's icon instead of the generic clock.
		{ label = "Next: Fixate", bind = 40892 },
	},
})

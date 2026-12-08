-- Server-driven boss registration. spellIds from boss_archimonde.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Archimonde", "Hyjal Summit", {
	-- Air Burst throws a random non-tank player into the air; that player has to
	-- catch themselves with a Tear of the Goddess. Announce who it landed on (and
	-- their raid subgroup) so the raid can react.
	-- First format arg is the target name, second is their subgroup number.
	raidwarn = {
		[32014] = "Air Burst: %s  [группа %d]",
	},
	sections = {
		{ casts = {
			32014,                      -- Air Burst
			31972,                      -- Grip of the Legion
			{ 31970, timeronly = true }, -- Fear: self-cast, keep only the "next Fear" timer
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 31903, timeronly = true }, -- Doomfire Strike
		}},
	},
	timers = {
		-- Hard enrage (10 min) -- no spell of its own, driven by a server label.
		{ label = "Enrage", key = "enrage", name = "Enrage", icon = "Interface\\Icons\\Spell_Shadow_UnholyFrenzy" },
	},
})

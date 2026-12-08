-- Server-driven boss registration. spellIds from boss_bloodboil.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Gurtogg Bloodboil", "Black Temple", {
	-- Rename the server's phase-countdown bars and phase announcements to read as
	-- the phase itself ("Fel Rage phase" / "Normal phase").
	phaselabels = {
		["Next: Fel Rage"] = { text = "Fel Rage phase", icon = 40594 }, -- Fel Rage icon
		["Next: Normal"]   = "Normal phase",
		["Fel Rage"]       = "Fel Rage phase",
		["Normal"]         = "Normal phase",
	},
	sections = {
		{ casts = {
			42005,  -- Bloodboil
			45078,  -- Berserk
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 40457, timeronly = true }, -- Arcing Smash
			{ 40508, timeronly = true }, -- Fel-Acid Breath
			{ 40491, timeronly = true }, -- Bewildering Strike
			{ 40486, timeronly = true }, -- Eject
		}},
	},
})

-- Server-driven boss registration for the four-NPC Illidari Council. The server
-- sends each member's own name; ServerEvents maps all four to this module (see
-- its ENCOUNTER table). One panel section per member. spellIds from
-- illidari_council.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("The Illidari Council", "Black Temple", {
	triggers = {
		"Gathios the Shatterer",
		"High Nethermancer Zerevor",
		"Lady Malande",
		"Veras Darkshadow",
	},
	-- Veras's two Vanish bars share spell 41476 but want different icons.
	labelicons = {
		["Vanish"] = "Interface\\Icons\\Ability_Vanish",
		["Rogue unstealth"] = "Interface\\Icons\\Ability_Stealth",
	},
	sections = {
		{ header = "Gathios the Shatterer", casts = {
			{ 41541, timeronly = true }, -- Consecration: only the next-cast countdown (the cast bar would stomp it)
			{ 41468, timeronly = true }, -- Hammer of Justice: only the next-cast countdown
			{ 41451, timeronly = true }, -- Blessing of Spellward: shown as an "immune magic" bar on whoever it lands (see illidari_council.cpp), hide the raw cast
			{ 41450, timeronly = true }, -- Blessing of Protection: shown as an "immune melee" bar on whoever it lands, hide the raw cast
			41467,                       -- Judgement
		}},
		{ header = "High Nethermancer Zerevor", casts = {
			{ 41478, timeronly = true }, -- Dampen Magic: bar shows the remaining buff duration on Zerevor (see illidari_council.cpp), hide the raw cast bar
		}},
		{ header = "Lady Malande", casts = {
			{ 41455, timeronly = true }, -- Circle of Healing: only the next-cast countdown (the cast bar would stomp it)
			-- Reflective Shield (41475), Empowered Smite (41471), Divine Wrath (41472) removed per request
		}},
		{ header = "Veras Darkshadow", casts = {
			{ 41476, timeronly = true, icon = "Interface\\Icons\\Ability_Vanish" }, -- Vanish: two labelled bars ("Vanish" to next vanish, "Rogue unstealth" to reappear) from illidari_council.cpp; hide the raw cast; explicit Vanish icon since the 2.4.3 client may not know spell 41476
		}},
		{ header = "Council", casts = {
			45078, -- Berserk: shared enrage
		}},
		-- Next-cast countdowns the boss script binds explicitly (AddEncounterTimer);
		-- timer bar only, no cast bar
		{ header = "Countdowns", casts = {
			{ 41482, timeronly = true }, -- Blizzard
			{ 41481, timeronly = true }, -- Flamestrike
		}},
	},
})

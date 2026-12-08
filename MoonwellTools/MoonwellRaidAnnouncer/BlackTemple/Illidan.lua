-- Server-driven boss registration for Illidan Stormrage. Multi-phase, with two
-- helper NPCs (Flame of Azzinoth in phase 2, Shadow Demons in phase 4) that the
-- server sends under their own names -- mapped to this module via ServerEvents'
-- ENCOUNTER table. Panel grouped by phase / sub-creature. spellIds from
-- boss_illidan.h.

MoonwellRaidAnnouncer:RegisterServerCasts("Illidan Stormrage", "Black Temple", {
	triggers = {
		"Illidan Stormrage",
		"Flame of Azzinoth",
		"Shadow Demon",
	},
	-- Give the phase-countdown bars a real icon instead of the generic clock.
	phaselabels = {
		["Next: Demon Form"] = { icon = "Interface\\Icons\\Spell_Shadow_SummonFelGuard" },
	},
	-- Named timer bars with their OWN checkbox in the panel.
	timers = {
		{ key = "cagetrap", name = "Cage Trap", label = "Cage Trap",
		  icon = "Interface\\Icons\\Spell_Frost_ChainsOfIce" },
	},
	sections = {
		{ header = "Illidan - Phase 1 & 3 (Melee)", casts = {
			41032, -- Shear
			40832, -- Flame Crash
			40904, -- Draw Soul
			41917, -- Parasitic Shadowfiend
			40932, -- Agonizing Flames
		}},
		{ header = "Illidan - Phase 2 (Flight)", casts = {
			40585, -- Dark Barrage
			39908, -- Eye Blast
			-- Throw Glaive (39849) and Fireball (40598) removed per request
		}},
		{ header = "Flame of Azzinoth", casts = {
			-- Flame Blast 40631: per-Flame tagged countdown ("Flame Blast {skull/cross}") from
			-- boss_illidan.cpp. Blaze 40637 lands under the victim with every Flame Blast,
			-- so this one bar times both (the old Blaze 40609 timer is gone from the server).
			-- timeronly hides the cast bar, only the countdown shows.
			{ 40631, timeronly = true },
		}},
		{ header = "Illidan - Phase 4 (Demon)", casts = {
			{ 41126, timeronly = true }, -- Flame Burst: only the next-cast countdown (the cast bar was stomping it -> "showed once then gone")
			41117, -- Summon Shadow Demons
			-- Shadow Prison (40647): now a "Boss active" countdown sent during the Maiev
			-- intermission (boss_illidan.cpp). timeronly hides the instant auto-mirror
			-- cast bar so only the countdown shows.
			{ 40647, timeronly = true, icon = "Interface\\Icons\\Spell_Shadow_Cripple" },
			-- Shadow Blast (41078) removed per request
		}},
		-- Shadow Demon section (Paralyze 41083) removed per request
		{ header = "Illidan", casts = {
			40683, -- Enrage
			45078, -- Berserk
		}},
	},
})

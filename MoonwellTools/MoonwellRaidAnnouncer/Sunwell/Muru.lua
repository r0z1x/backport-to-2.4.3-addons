-- Server-driven boss registration. Phase 1 is M'uru; phase 2 is Entropius. The
-- server sends each NPC's own name, mapped here via ServerEvents' ENCOUNTER
-- table. spellIds from boss_muru.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("M'uru", "Sunwell Plateau", {
	triggers = {
		"M'uru",
		"Entropius",
	},
	sections = {
		{ header = "M'uru", casts = {
			45988, -- Summon Void Sentinel
			46009, -- Negative Energy
			45998, -- Darkness
			46177, -- Open All Portals
			26662, -- Berserk (enrage; shared with Entropius)
			{ 46037, timeronly = true }, -- Humanoid wave: only the countdown to the next wave (each wave is six summon casts)
			{ 46217, timeronly = true }, -- Summon Entropius: only the countdown to phase 2
		}},
		{ header = "Entropius", casts = {
			46282, -- Black Hole
			46269, -- Darkness
			46284, -- Negative Energy
		}},
	},
})

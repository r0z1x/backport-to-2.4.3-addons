-- Server-driven boss registration. Casts/phases/pull timers come from the
-- Moonwell server and are rendered by the ServerEvents plugin; this declares
-- which casts the plugin may surface (one checkbox each in the boss panel).
-- spellIds from boss_warlord_najentus.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("High Warlord Naj'entus", "Black Temple", {
	sections = {
		{ casts = {
			39837,                 -- Impaling Spine: frees a pinned player
			39872,                 -- Tidal Shield: break it with a thrown spine
			45078,                 -- Berserk: hard enrage
		}},
	},
})

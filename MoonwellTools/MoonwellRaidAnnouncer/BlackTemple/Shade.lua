-- Server-driven boss registration. Events from boss_shade_of_akama.cpp.
--
-- Minimal module: no per-cast bars are surfaced (the fight's damage comes from
-- many short-lived Ashtongue adds, not from the Shade itself). It exists to give
-- the encounter its own panel entry and a single "phases" toggle that gates:
--   * the phase announcements  ("Channelers" -> "Burn the Shade"), and
--   * the "Next: Adds" countdown the server sends on every Ashtongue wave,
-- so the raid is warned each time a new wave spawns. The per-wave "Ashtongue
-- wave incoming!" warning is a server message (always shown when server casts
-- are enabled).
MoonwellRaidAnnouncer:RegisterServerCasts("Shade of Akama", "Black Temple", {
	sections = {},
	-- Persistent on-screen readout: how many channeling mobs (initial Channelers
	-- plus the Sorcerers that re-channel during the fight) are still alive and
	-- must be killed to free Akama. The server polls and refreshes it every second.
	status = { key = "channelers", name = "Channelers-to-free-Akama counter" },
})

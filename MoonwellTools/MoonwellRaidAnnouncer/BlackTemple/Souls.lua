-- Server-driven boss registration. The Reliquary fight is three Essences fought
-- in sequence (Suffering -> Desire -> Anger); the server sends each Essence's
-- own name, mapped to this module via ServerEvents' ENCOUNTER table. One panel
-- section per Essence. spellIds from boss_reliquary_of_souls.cpp.

MoonwellRaidAnnouncer:RegisterServerCasts("Reliquary of Souls", "Black Temple", {
	triggers = {
		"Essence of Suffering",
		"Essence of Desire",
		"Essence of Anger",
	},
	sections = {
		{ header = "Essence of Suffering", casts = {
			{ 41303, timeronly = true }, -- Soul Drain: self-cast, so hide the cast bar; keep the next-cast + per-victim timers
			41305,                       -- Frenzy
		}},
		{ header = "Essence of Desire", casts = {
			{ 41426, timeronly = true }, -- Spirit Shock: only the next-cast timer, not the chain cast
			{ 41410, timeronly = true }, -- Deaden: only the next-cast timer
			{ 41431, timeronly = true }, -- Rune Shield: self-cast, hide the cast bar so its 15s timer isn't overwritten
		}},
		{ header = "Essence of Anger", casts = {
			{ 41545, timeronly = true }, -- Soul Scream: no-target cast, hide cast bar so the 10s timer shows
			{ 41376, timeronly = true }, -- Spite: no-target cast, hide cast bar so the 20s timer shows
			41520,                       -- Seethe
		}},
	},
})
